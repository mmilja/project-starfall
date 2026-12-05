extends RefCounted

const ProjectileStream = preload("res://shared/projectile_stream.gd")
const PRIMARY_FIRE := &"primary_fire"
const INTERVAL := 1.0 / 8.0
const SPEED := 800.0
const VOLLEY_SPACING := 10.0
const TRAIL_LENGTH := 12.0
const COLOR := Color("8ee3ec")

var pulses: Array[ProjectileStream.Shot] = []
var _cooldown := 0.0
var _wait_for_fire_release := false


func reset() -> void:
	pulses.clear()
	_cooldown = 0.0


func require_fresh_fire() -> void:
	_wait_for_fire_release = Input.is_action_pressed(PRIMARY_FIRE)


func advance(delta: float, muzzle: Transform2D, bounds: Rect2, hit_test := Callable(), tier := 1) -> void:
	_update_fire_input(delta, muzzle, tier)
	ProjectileStream.advance(pulses, SPEED * delta, bounds, hit_test)


func _update_fire_input(delta: float, muzzle: Transform2D, tier: int) -> void:
	var fire_held := Input.is_action_pressed(PRIMARY_FIRE)
	if not fire_held:
		_wait_for_fire_release = false
	if fire_held and not _wait_for_fire_release:
		if _cooldown <= 0.0:
			for index in range(tier):
				var offset := (index - (tier - 1) * 0.5) * VOLLEY_SPACING
				var origin := muzzle * Vector2(offset, 0.0)
				pulses.append(ProjectileStream.Shot.new(origin, -muzzle.y.normalized()))
			_cooldown += INTERVAL
		_cooldown -= delta
	else:
		_cooldown = maxf(_cooldown - delta, 0.0)


func draw(canvas: Node2D) -> void:
	for pulse in pulses:
		canvas.draw_line(pulse.position - pulse.direction * TRAIL_LENGTH, pulse.position, COLOR, 3.0, true)
