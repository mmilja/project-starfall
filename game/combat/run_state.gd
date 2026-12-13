extends RefCounted

signal lives_changed(remaining_lives: int)
signal loadout_changed
signal defeated
signal life_lost(cause: StringName, remaining_lives: int)
signal pickup_applied(kind: int, before: Dictionary, after: Dictionary)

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


func reset() -> void:
	lives_lost = 0
	lives = STARTING_LIVES
	elapsed_time = 0.0
	invulnerability_remaining = 0.0
	primary_tier = 1
	protected_floor = 1
	_queued_floor = 1
	_floor_credits.clear()
	_tier_credits.clear()
	_queued_tier_credits.clear()
	missile_charges = missile_capacity
	shield_energy = shield_capacity
	score = 0
	pending_unlocks.clear()
	_credited_enemies.clear()
	_credited_waves.clear()
	lives_changed.emit(lives)
	loadout_changed.emit()


func advance(delta: float) -> void:
	if lives == 0:
		return
	elapsed_time += delta
	invulnerability_remaining = maxf(invulnerability_remaining - delta, 0.0)
	if invulnerability_remaining < TIME_EPSILON:
		invulnerability_remaining = 0.0


func try_take_hit(sector_cleared := false, cause := &"") -> bool:
	if lives == 0 or invulnerability_remaining > 0.0:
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
	if lives == 0 or missile_charges == 0:
		return false
	missile_charges -= 1
	loadout_changed.emit()
	return true


func pickup_values() -> Dictionary:
	return {"primary": primary_tier, "shield": shield_energy, "missiles": missile_charges, "score": score}


func collect_pickup(kind: Pickup) -> void:
	if lives == 0:
		return
	var before := pickup_values()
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
			return
		Pickup.MISSILE:
			missile_charges = mini(missile_capacity, missile_charges + 1)
	loadout_changed.emit()
	pickup_applied.emit(kind, before, pickup_values())


func set_shield_energy(energy: float) -> void:
	var clamped := clampf(energy, 0.0, shield_capacity)
	if clamped != shield_energy:
		shield_energy = clamped
		loadout_changed.emit()


func record_enemy_kill(enemy_id: int) -> void:
	if lives > 0 and not _credited_enemies.has(enemy_id):
		_credited_enemies[enemy_id] = true
		score += ENEMY_KILL_POINTS
		loadout_changed.emit()


func record_wave_clear(wave_id: int, sector_cleared := false) -> void:
	if (lives > 0 or sector_cleared) and not _credited_waves.has(wave_id):
		_credited_waves[wave_id] = true
		score += WAVE_CLEAR_POINTS
		loadout_changed.emit()


func record_recovery(unlock_id: StringName, display_name: String, sector_cleared := false) -> void:
	if (lives > 0 or sector_cleared) and not pending_unlocks.has(unlock_id):
		pending_unlocks[unlock_id] = display_name
		loadout_changed.emit()
