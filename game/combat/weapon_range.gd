extends RefCounted

const RunState = preload("res://combat/run_state.gd")
const Vanguard = preload("res://prototype/vanguard.gd")

const TARGET_CENTERS: Array[Vector2] = [Vector2(360, 340), Vector2(440, 340)]
const TARGET_RADIUS := 18.0
const TARGET_HEALTH := 3
const TARGET_COLOR := Color("a2b3c9")
const PICKUP_SCHEDULE := [
	[0.5, RunState.Pickup.WEAPON, Vector2(130, 570)],
	[1.8, RunState.Pickup.WEAPON, Vector2(130, 570)],
	[3.1, RunState.Pickup.WEAPON, Vector2(130, 570)],
	[4.5, RunState.Pickup.MISSILE, Vector2(590, 570)],
	[5.5, RunState.Pickup.SHIELD, Vector2(360, 570)],
]
const PICKUP_SPEED := 200.0
const PICKUP_RADIUS := 14.0
const PICKUP_COLORS := [Color("97e9ba"), Color("8ee3ec"), Color("f6d489")]
const PICKUP_MARKS := ["W", "S", "M"]


class FallingPickup:
	var kind: RunState.Pickup
	var position: Vector2

	func _init(type: RunState.Pickup, origin: Vector2) -> void:
		kind = type
		position = origin


var _run: RunState
var _health := PackedInt32Array()
var _pickups: Array[FallingPickup] = []
var _next_pickup := 0


func _init(run: RunState) -> void:
	_run = run
	_health.resize(TARGET_CENTERS.size())


func reset() -> void:
	_health.fill(TARGET_HEALTH)
	_pickups.clear()
	_next_pickup = 0


func hit_target(from: Vector2, to: Vector2, damage: int) -> bool:
	for index in range(TARGET_CENTERS.size()):
		if _health[index] == 0:
			continue
		var center := TARGET_CENTERS[index]
		var closest := Geometry2D.get_closest_point_to_segment(center, from, to)
		if closest.distance_squared_to(center) <= TARGET_RADIUS * TARGET_RADIUS:
			_health[index] = maxi(0, _health[index] - damage)
			if _health[index] == 0:
				_run.record_enemy_kill(index)
				if _health.count(0) == _health.size():
					_run.record_wave_clear(0)
			return true
	return false


func advance_pickups(delta: float, bounds: Rect2, ship_from: Vector2, ship_to: Vector2) -> void:
	var collect_radius := Vanguard.CONTACT_RADIUS + PICKUP_RADIUS
	for index in range(_pickups.size() - 1, -1, -1):
		var pickup := _pickups[index]
		var next_position := pickup.position + Vector2.DOWN * (PICKUP_SPEED * delta)
		var closest := Geometry2D.get_closest_point_to_segment(Vector2.ZERO,
				pickup.position - ship_from, next_position - ship_to)
		if closest.length_squared() <= collect_radius * collect_radius:
			_run.collect_pickup(pickup.kind)
			_pickups.remove_at(index)
		elif not bounds.has_point(next_position):
			_pickups.remove_at(index)
		else:
			pickup.position = next_position

	while _next_pickup < PICKUP_SCHEDULE.size():
		var entry: Array = PICKUP_SCHEDULE[_next_pickup]
		if _run.elapsed_time + RunState.TIME_EPSILON < entry[0]:
			break
		_pickups.append(FallingPickup.new(entry[1], entry[2]))
		_next_pickup += 1


func draw(canvas: Node2D) -> void:
	for index in range(TARGET_CENTERS.size()):
		if _health[index] == 0:
			continue
		var center := TARGET_CENTERS[index]
		canvas.draw_circle(center, TARGET_RADIUS, TARGET_COLOR, false, 2.0, true)
		for pip in range(_health[index]):
			var offset := (pip - (TARGET_HEALTH - 1) * 0.5) * 8.0
			canvas.draw_circle(center + Vector2(offset, 0), 2.5, TARGET_COLOR, true, -1.0, true)
	for pickup in _pickups:
		var color: Color = PICKUP_COLORS[pickup.kind]
		canvas.draw_circle(pickup.position, PICKUP_RADIUS, Color("223141"), true, -1.0, true)
		canvas.draw_circle(pickup.position, PICKUP_RADIUS, color, false, 2.0, true)
		canvas.draw_string(ThemeDB.fallback_font, pickup.position + Vector2(-12, 6),
				PICKUP_MARKS[pickup.kind], HORIZONTAL_ALIGNMENT_CENTER, 24, 17, color)
