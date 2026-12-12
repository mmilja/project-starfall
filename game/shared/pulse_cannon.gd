extends RefCounted

signal fired

const ProjectileStream = preload("res://shared/projectile_stream.gd")
const PRIMARY_FIRE := &"primary_fire"
const INTERVAL := 1.0 / 8.0
const FLARE_DISTANCE := 224.0
const FLARE_ANGLE := PI / 12
const FLARE_INTERVALS := [0.25, 0.20, 0.15]
const SPEED := 800.0
const VOLLEY_SPACING := 10.0
const TRAIL_LENGTH := 12.0
const COLOR := Color("8ee3ec")

var module_id := "pulse_cannon"
var damage: int:
	get:
		return 3 if module_id == "warden_plasma_cannon" else 1

var pulses: Array[ProjectileStream.Shot] = []
var next_side := -1
var _cooldown := 0.0
var _wait_for_fire_release := false


func reset() -> void:
	pulses.clear()
	next_side = -1
	_cooldown = 0.0


func require_fresh_fire() -> void:
	_wait_for_fire_release = Input.is_action_pressed(PRIMARY_FIRE)


func fire_held() -> bool:
	if not Input.is_action_pressed(PRIMARY_FIRE):
		_wait_for_fire_release = false
		return false
	return not _wait_for_fire_release


func advance(delta: float, muzzle: Transform2D, bounds: Rect2, hit_test := Callable(), tier := 1) -> void:
	_update_fire_input(delta, muzzle, tier)
	var speed := SPEED * 0.6 if module_id == "plasma_spreader" else SPEED
	ProjectileStream.advance(pulses, speed * delta, bounds, hit_test)


func _update_fire_input(delta: float, muzzle: Transform2D, tier: int) -> void:
	if fire_held():
		if _cooldown <= 0.0:
			var spread := module_id == "plasma_spreader"
			var count := tier + 2 if spread else tier
			if module_id in ["crossline_cannon", "flare_cannon"]:
				count = 1
			for index in range(count):
				var lane := index - (count - 1) * 0.5
				var offset := lane * VOLLEY_SPACING
				if module_id == "warden_plasma_cannon":
					offset *= 0.5
				var origin := muzzle * Vector2(offset, 0.0)
				var direction := -muzzle.y.normalized()
				if module_id == "crossline_cannon":
					origin = muzzle * Vector2(next_side * 6, 0)
					direction = direction.rotated(next_side * deg_to_rad(6.0 + 3.0 * tier))
					next_side *= -1
				if spread:
					direction = direction.rotated(deg_to_rad(lane * 12.0))
				var shot := ProjectileStream.Shot.new(origin, direction)
				if module_id == "flare_cannon":
					shot.split_remaining = FLARE_DISTANCE
					shot.split_angle = FLARE_ANGLE
				pulses.append(shot)
			fired.emit()
			if module_id == "flare_cannon":
				_cooldown += FLARE_INTERVALS[tier - 1]
			else:
				_cooldown += INTERVAL if module_id in ["pulse_cannon", "crossline_cannon"] else INTERVAL * 2.0
		_cooldown -= delta
	else:
		_cooldown = maxf(_cooldown - delta, 0.0)


func draw(canvas: Node2D) -> void:
	for pulse in pulses:
		canvas.draw_line(pulse.position - pulse.direction * TRAIL_LENGTH, pulse.position, COLOR, 3.0, true)
