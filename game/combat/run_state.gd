extends RefCounted

signal lives_changed(remaining_lives: int)
signal defeated

const STARTING_LIVES := 3
const INVULNERABILITY_SECONDS := 1.5
const TIME_EPSILON := 0.000001

var lives := STARTING_LIVES
var elapsed_time := 0.0
var invulnerability_remaining := 0.0


func reset() -> void:
	lives = STARTING_LIVES
	elapsed_time = 0.0
	invulnerability_remaining = 0.0
	lives_changed.emit(lives)


func advance(delta: float) -> void:
	if lives == 0:
		return
	elapsed_time += delta
	invulnerability_remaining = maxf(invulnerability_remaining - delta, 0.0)
	if invulnerability_remaining < TIME_EPSILON:
		invulnerability_remaining = 0.0


func try_take_hit() -> bool:
	if lives == 0 or invulnerability_remaining > 0.0:
		return false
	lives -= 1
	invulnerability_remaining = INVULNERABILITY_SECONDS if lives > 0 else 0.0
	lives_changed.emit(lives)
	if lives == 0:
		defeated.emit()
	return true
