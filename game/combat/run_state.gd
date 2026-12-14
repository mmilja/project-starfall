extends RefCounted

signal lives_changed(remaining_lives: int)
signal loadout_changed
signal defeated
signal core_damage_accepted(event: Dictionary)
signal life_lost(cause: StringName, remaining_lives: int)
signal pickup_applied(kind: int, before: Dictionary, after: Dictionary)

enum Rules { LEGACY, CORE_V1 }
enum TerminalTie { FATAL_CONTACT, CORE_DESTRUCTION }
enum ContactSource { RAIL, BOSS, BOLT, TETHER, MINE, DIVE }

const CORE_ENTRY_TIER := 3
const CORE_GRACE_SECONDS := 0.55

enum Pickup { WEAPON, SHIELD, MISSILE, SCORE }

const STARTING_LIVES := 3
const INVULNERABILITY_SECONDS := 1.5
const TIME_EPSILON := 0.000001
const MAX_PRIMARY_TIER := 3
const MAX_MISSILE_CHARGES := 2
const MAX_SHIELD_ENERGY := 100.0
const SHIELD_PICKUP_ENERGY := 35.0
const ENEMY_KILL_POINTS := 100
const WAVE_CLEAR_POINTS := 250
const SCORE_PICKUP_POINTS := 50
const WEAPON_CAP_POINTS := SCORE_PICKUP_POINTS

var _rules := Rules.LEGACY
var _terminal_tie := TerminalTie.FATAL_CONTACT
var _core_shield_cap := 0
var _internal_shield_reserve := false
var _allow_internal_shield_reserve := false
var _core_grace := CORE_GRACE_SECONDS
var passive_shields := 0
var passive_shield_cap: int:
	get: return _core_shield_cap + (1 if _internal_shield_reserve else 0)
var _core_unshielded_contacts := 0
var core_unshielded_contacts: int:
	get: return _core_unshielded_contacts
var _core_alive := true
var _core_victory := false
var _core_step := 0
var _settled_step := -1
var _core_contacts: Array[Dictionary] = []
var _accepted_sources: Dictionary[StringName, bool] = {}
var lives_lost := 0
var lives := STARTING_LIVES
var elapsed_time := 0.0
var invulnerability_remaining := 0.0
var primary_tier := 1
# Default remains the production cap; only the internal GF05 fixture opts in.
var primary_tier_cap := MAX_PRIMARY_TIER
var protected_floor := 1
var _queued_floor := 1
var _floor_credits: Dictionary[int, bool] = {}
var _tier_credits: Dictionary[StringName, bool] = {}
var _queued_tier_credits: Array[Dictionary] = []
var missile_capacity := MAX_MISSILE_CHARGES
var missile_charges := MAX_MISSILE_CHARGES
var shield_capacity := MAX_SHIELD_ENERGY
var shield_energy := MAX_SHIELD_ENERGY
var score := 0
var pending_unlocks: Dictionary[StringName, String] = {}
var _credited_enemies: Dictionary[int, bool] = {}
var _credited_waves: Dictionary[int, bool] = {}


## Opt-in supplied by the non-public fixture at the start of an attempt.
func configure_rules(rule: Rules, tie := TerminalTie.FATAL_CONTACT, shield_cap := 0, contact_grace := CORE_GRACE_SECONDS, allow_internal_reserve := false) -> void:
	_rules = rule
	_terminal_tie = tie
	_core_shield_cap = clampi(shield_cap, 0, 3) if uses_core_rules() else 0
	_internal_shield_reserve = false
	_allow_internal_shield_reserve = allow_internal_reserve and uses_core_rules()
	_core_grace = clampf(contact_grace, 0.35, 0.85)


## Internal E12 reserve opens one empty slot. No public cap or charge grant.
func enable_internal_shield_reserve() -> void:
	if _allow_internal_shield_reserve and uses_core_rules() and _core_shield_cap == 3 and is_alive():
		_internal_shield_reserve = true


func uses_core_rules() -> bool:
	return _rules == Rules.CORE_V1


func is_alive() -> bool:
	return _core_alive if uses_core_rules() else lives > 0


func allows_terminal_victory(core_destroyed: bool) -> bool:
	return core_destroyed and (not uses_core_rules() or _core_victory)


func queue_core_contact(source: ContactSource, serial: int, id: StringName, cause: StringName, fraction := -1.0) -> void:
	if not uses_core_rules() or not is_alive() or _core_victory or _settled_step == _core_step or id.is_empty() or _accepted_sources.has(id):
		return
	_core_contacts.append({"source": source, "serial": serial, "id": id, "cause": cause, "fraction": fraction})


## Exact swept contacts can be ordered by entry fraction. Other detectors
## use the enumerated source order, then stable source serial and identity.
func settle_core_contacts(core_destroyed := false) -> void:
	if not uses_core_rules() or not is_alive() or _core_victory or _settled_step == _core_step:
		return
	_settled_step = _core_step
	if invulnerability_remaining == 0.0 and not _core_contacts.is_empty():
		_core_contacts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			if a.fraction >= 0.0 and b.fraction >= 0.0 and a.fraction != b.fraction:
				return a.fraction < b.fraction
			if (a.fraction >= 0.0) != (b.fraction >= 0.0):
				return a.fraction >= 0.0
			if a.source != b.source:
				return a.source < b.source
			if a.serial != b.serial:
				return a.serial < b.serial
			return String(a.id) < String(b.id))
		var event := _core_contacts[0].duplicate()
		_accepted_sources[event.id] = true
		var before := primary_tier
		var shield_before := passive_shields
		if passive_shields > 0:
			passive_shields -= 1
		else:
			_core_unshielded_contacts += 1
			primary_tier = maxi(1, before - 1)
			_core_alive = before > 1
		_core_victory = core_destroyed and (_core_alive or _terminal_tie == TerminalTie.CORE_DESTRUCTION)
		invulnerability_remaining = _core_grace if _core_alive and not _core_victory else 0.0
		if not _core_alive and not _core_victory:
			pending_unlocks.clear()
		event.merge({"step": _core_step, "before": before, "after": primary_tier, "fatal": not _core_alive,
			"shield_before": shield_before, "shield_after": passive_shields, "absorbed": shield_before > 0})
		event.make_read_only()
		core_damage_accepted.emit(event)
		loadout_changed.emit()
		if not _core_alive and not _core_victory:
			defeated.emit()
	elif core_destroyed:
		_core_victory = true
	_core_contacts.clear()


func reset(core_entry_tier := CORE_ENTRY_TIER) -> void:
	lives_lost = 0
	lives = 0 if uses_core_rules() else STARTING_LIVES
	_core_alive = true
	_core_unshielded_contacts = 0
	_core_victory = false
	_core_step = 0
	_settled_step = -1
	_core_contacts.clear()
	_accepted_sources.clear()
	elapsed_time = 0.0
	invulnerability_remaining = 0.0
	primary_tier = clampi(core_entry_tier, 1, primary_tier_cap) if uses_core_rules() else 1
	protected_floor = 1
	_queued_floor = 1
	_floor_credits.clear()
	_tier_credits.clear()
	_queued_tier_credits.clear()
	missile_charges = missile_capacity
	shield_energy = 0.0 if uses_core_rules() else shield_capacity
	passive_shields = 0
	_internal_shield_reserve = false
	score = 0
	pending_unlocks.clear()
	_credited_enemies.clear()
	_credited_waves.clear()
	lives_changed.emit(lives)
	loadout_changed.emit()


func advance(delta: float) -> void:
	if not is_alive() or (uses_core_rules() and _core_victory):
		return
	if uses_core_rules():
		_core_step += 1
		_core_contacts.clear()
	elapsed_time += delta
	invulnerability_remaining = maxf(invulnerability_remaining - delta, 0.0)
	if invulnerability_remaining < TIME_EPSILON:
		invulnerability_remaining = 0.0


func try_take_hit(sector_cleared := false, cause := &"") -> bool:
	if uses_core_rules() or lives == 0 or invulnerability_remaining > 0.0:
		return false
	lives_lost += 1
	lives -= 1
	primary_tier = maxi(protected_floor, primary_tier - 1)
	invulnerability_remaining = INVULNERABILITY_SECONDS if lives > 0 else 0.0
	if lives == 0 and not sector_cleared:
		pending_unlocks.clear()
	lives_changed.emit(lives)
	loadout_changed.emit()
	life_lost.emit(cause, lives)
	if lives == 0 and not sector_cleared:
		defeated.emit()
	return true



## A floor is an absolute sortie-local milestone, not a weapon pickup.
## Only an already recorded real clear can queue its authored grant.
func queue_protected_floor(wave_id: int, floor: int) -> void:
	if lives == 0 or floor <= 1 or floor > primary_tier_cap or not _credited_waves.has(wave_id) or _floor_credits.has(wave_id):
		return
	_floor_credits[wave_id] = true
	_queued_floor = maxi(_queued_floor, floor)


## An authored, once-only internal milestone or optional offer.
func queue_tier_credit(id: StringName, optional := false) -> bool:
	if lives == 0 or id.is_empty() or _tier_credits.has(id):
		return false
	_tier_credits[id] = true
	_queued_tier_credits.append({"id":id,"optional":optional})
	return true


## Call after normal damage/pickup processing; fatal steps discard queued grants.
func settle_protected_floor() -> Dictionary:
	var floor := _queued_floor
	_queued_floor = 1
	var queued := _queued_tier_credits.duplicate(true)
	_queued_tier_credits.clear()
	if queued.is_empty() and floor <= protected_floor:
		return {}
	var before := primary_tier
	var floor_before := protected_floor
	if lives == 0:
		return {"credits":queued,"before":before,"after":before,"floor_before":floor_before,"floor_after":protected_floor,"discarded":true}
	# Actual accepted hits and normal pickups already resolved. Only optional
	# capped pickups use the existing bonus policy; automatic credits do not.
	for credit in queued:
		if primary_tier < primary_tier_cap:
			primary_tier += 1
		elif credit.optional:
			score += WEAPON_CAP_POINTS
	protected_floor = maxi(protected_floor,floor)
	primary_tier = maxi(primary_tier,protected_floor)
	loadout_changed.emit()
	return {"credits":queued,"before":before,"after":primary_tier,"floor_before":floor_before,"floor_after":protected_floor,"discarded":false}


func try_spend_missile() -> bool:
	if not is_alive() or missile_charges == 0:
		return false
	missile_charges -= 1
	loadout_changed.emit()
	return true


func pickup_values() -> Dictionary:
	return {"primary": primary_tier, "shield": passive_shields if uses_core_rules() else shield_energy, "missiles": missile_charges, "score": score}


## False keeps an over-cap passive shield item in its ordinary falling path.
func collect_pickup(kind: Pickup) -> bool:
	if not is_alive():
		return false
	var before := pickup_values()
	if uses_core_rules() and kind == Pickup.SHIELD:
		if passive_shields >= passive_shield_cap:
			return false
		passive_shields += 1
		loadout_changed.emit()
		pickup_applied.emit(kind, before, pickup_values())
		return true
	match kind:
		Pickup.SCORE:
			score += SCORE_PICKUP_POINTS
		Pickup.WEAPON:
			if primary_tier < primary_tier_cap:
				primary_tier += 1
			else:
				score += WEAPON_CAP_POINTS
		Pickup.SHIELD:
			set_shield_energy(shield_energy + SHIELD_PICKUP_ENERGY)
			pickup_applied.emit(kind, before, pickup_values())
			return true
		Pickup.MISSILE:
			missile_charges = mini(missile_capacity, missile_charges + 1)
	loadout_changed.emit()
	pickup_applied.emit(kind, before, pickup_values())
	return true


func set_shield_energy(energy: float) -> void:
	if uses_core_rules():
		return
	var clamped := clampf(energy, 0.0, shield_capacity)
	if clamped != shield_energy:
		shield_energy = clamped
		loadout_changed.emit()


func record_enemy_kill(enemy_id: int) -> void:
	if is_alive() and not _credited_enemies.has(enemy_id):
		_credited_enemies[enemy_id] = true
		score += ENEMY_KILL_POINTS
		loadout_changed.emit()


func record_wave_clear(wave_id: int, sector_cleared := false) -> void:
	if (is_alive() or allows_terminal_victory(sector_cleared)) and not _credited_waves.has(wave_id):
		_credited_waves[wave_id] = true
		score += WAVE_CLEAR_POINTS
		loadout_changed.emit()


func record_recovery(unlock_id: StringName, display_name: String, sector_cleared := false) -> void:
	if (is_alive() or allows_terminal_victory(sector_cleared)) and not pending_unlocks.has(unlock_id):
		pending_unlocks[unlock_id] = display_name
		loadout_changed.emit()
