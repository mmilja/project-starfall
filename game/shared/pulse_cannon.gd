extends RefCounted

const PRIMARY_FIRE := &"primary_fire"
const INTERVAL := 1.0 / 8.0
const SPEED := 800.0
const TRAIL_LENGTH := 12.0
const COLOR := Color("8ee3ec")


class Pulse:
	var position: Vector2
	var direction: Vector2

	func _init(origin: Vector2, heading: Vector2) -> void:
		position = origin
		direction = heading


var pulses: Array[Pulse] = []
var _cooldown := 0.0
var _wait_for_fire_release := false


func reset() -> void:
	pulses.clear()
	_cooldown = 0.0


func require_fresh_fire() -> void:
	_wait_for_fire_release = Input.is_action_pressed(PRIMARY_FIRE)


func advance(delta: float, muzzle: Transform2D, bounds: Rect2, hit_test := Callable()) -> void:
	_update_fire_input(delta, muzzle)
	for index in range(pulses.size() - 1, -1, -1):
		var pulse := pulses[index]
		var next_position := pulse.position + pulse.direction * (SPEED * delta)
		if (hit_test.is_valid() and hit_test.call(pulse.position, next_position)) or not bounds.has_point(next_position):
			pulses.remove_at(index)
		else:
			pulse.position = next_position


func _update_fire_input(delta: float, muzzle: Transform2D) -> void:
	var fire_held := Input.is_action_pressed(PRIMARY_FIRE)
	if not fire_held:
		_wait_for_fire_release = false
	if fire_held and not _wait_for_fire_release:
		if _cooldown <= 0.0:
			pulses.append(Pulse.new(muzzle.origin, -muzzle.y.normalized()))
			_cooldown += INTERVAL
		_cooldown -= delta
	else:
		_cooldown = maxf(_cooldown - delta, 0.0)


func draw(canvas: Node2D) -> void:
	for pulse in pulses:
		canvas.draw_line(pulse.position - pulse.direction * TRAIL_LENGTH, pulse.position, COLOR, 3.0, true)
