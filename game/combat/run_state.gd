extends RefCounted

signal lives_changed(remaining_lives: int)
signal loadout_changed
signal defeated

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


func try_take_hit(sector_cleared := false) -> bool:
	if lives == 0 or invulnerability_remaining > 0.0:
		return false
	lives_lost += 1
	lives -= 1
	primary_tier = maxi(1, primary_tier - 1)
	invulnerability_remaining = INVULNERABILITY_SECONDS if lives > 0 else 0.0
	if lives == 0 and not sector_cleared:
		pending_unlocks.clear()
	lives_changed.emit(lives)
	loadout_changed.emit()
	if lives == 0 and not sector_cleared:
		defeated.emit()
	return true


func try_spend_missile() -> bool:
	if lives == 0 or missile_charges == 0:
		return false
	missile_charges -= 1
	loadout_changed.emit()
	return true


func collect_pickup(kind: Pickup) -> void:
	if lives == 0:
		return
	match kind:
		Pickup.SCORE:
			score += SCORE_PICKUP_POINTS
		Pickup.WEAPON:
			if primary_tier < MAX_PRIMARY_TIER:
				primary_tier += 1
			else:
				score += WEAPON_CAP_POINTS
		Pickup.SHIELD:
			set_shield_energy(shield_energy + SHIELD_PICKUP_ENERGY)
			return
		Pickup.MISSILE:
			missile_charges = mini(missile_capacity, missile_charges + 1)
	loadout_changed.emit()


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
