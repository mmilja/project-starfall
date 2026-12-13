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
var _toggle_mode := false
var _toggle_active := false
var _primary_down := false


func reset() -> void:
	pulses.clear()
	next_side = -1
	_cooldown = 0.0


func set_fire_mode(mode: String) -> void:
	_toggle_mode = mode == "Toggle"
	require_fresh_fire()


func toggle_mode_enabled() -> bool:
	return _toggle_mode


# Settings rebuild logical action state; the physically held button may
# not have been released. Consult both before accepting a new edge.
func _bound_primary_held() -> bool:
	if Input.is_action_pressed(PRIMARY_FIRE):
		return true
	for event in InputMap.action_get_events(PRIMARY_FIRE):
		if event is InputEventKey:
			if event.physical_keycode != 0 and Input.is_physical_key_pressed(event.physical_keycode):
				return true
			if event.physical_keycode == 0 and event.keycode != 0 and Input.is_key_pressed(event.keycode):
				return true
		elif event is InputEventMouseButton and Input.is_mouse_button_pressed(event.button_index):
			return true
	return false


func require_fresh_fire() -> void:
	_wait_for_fire_release = _bound_primary_held()
	_primary_down = _wait_for_fire_release
	_toggle_active = false


# Only an unhandled real press toggles. Release/echo never toggle; overlapping
# bindings are one gesture. Quick down/up between physics ticks still counts.
func observe_primary_input(event: InputEvent) -> void:
	if event.is_action_released(PRIMARY_FIRE):
		if not _bound_primary_held():
			_primary_down = false
			_wait_for_fire_release = false
		return
	if _toggle_mode and event.is_action_pressed(PRIMARY_FIRE) and not event.is_echo():
		if not _wait_for_fire_release and not _primary_down:
			_toggle_active = not _toggle_active
		_primary_down = true


func fire_held() -> bool:
	var held := Input.is_action_pressed(PRIMARY_FIRE)
	if (_wait_for_fire_release or _toggle_mode) and not _bound_primary_held():
		_wait_for_fire_release = false
		_primary_down = false
	if _toggle_mode:
		return _toggle_active and not _wait_for_fire_release
	return held and not _wait_for_fire_release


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
