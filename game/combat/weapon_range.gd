extends RefCounted

const RunState = preload("res://combat/run_state.gd")
const Vanguard = preload("res://prototype/vanguard.gd")
const WaveDirector = preload("res://combat/wave_director.gd")
const Enemy = preload("res://combat/encounters/enemy_definition.gd")

const TARGET_COLOR := Color("a2b3c9")
const CARRIER_COLOR := Color("f6d489")
const RELAY_COLOR := Color("81c7ff")
const BASTION_ARMOR_COLOR := Color("b4bacc")
const BASTION_OPEN_COLOR := Color("b1fab6")
const PICKUP_SPEED := 200.0
const PICKUP_RADIUS := 14.0
const PICKUP_COLORS := [Color("97e9ba"), Color("8ee3ec"), Color("f6d489"), Color("edafff")]
const PICKUP_MARKS := ["W", "S", "M", "+"]


class FallingPickup:
	var kind: RunState.Pickup
	var position: Vector2

	func _init(type: RunState.Pickup, origin: Vector2) -> void:
		kind = type
		position = origin


var _run: RunState
var _director: WaveDirector
var _pickups: Array[FallingPickup] = []


func _init(run: RunState, director: WaveDirector) -> void:
	_run = run
	_director = director
	_director.pickup_spawned.connect(_add_pickup)


func reset() -> void:
	_pickups.clear()


func hit_target(from: Vector2, to: Vector2, damage: int) -> bool:
	for enemy in _director.live_enemies:
		if enemy.visibility < 1.0:
			continue
		var closest := Geometry2D.get_closest_point_to_segment(Vector2.ZERO,
				from - enemy.previous_position, to - enemy.position)
		if closest.length_squared() <= enemy.radius * enemy.radius:
			_director.damage(enemy, damage)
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


func _add_pickup(kind: RunState.Pickup, position: Vector2) -> void:
	_pickups.append(FallingPickup.new(kind, position))


func draw(canvas: Node2D) -> void:
	for enemy in _director.live_enemies:
		if enemy.visibility < 1.0:
			continue
		var relay := _director.protecting_relay(enemy)
		if relay != null:
			canvas.draw_line(relay.position, enemy.position, RELAY_COLOR, 2.0, true)
			var ring := maxf(enemy.radius, enemy.definition.sprite_size * 0.5)
			canvas.draw_circle(enemy.position, ring, RELAY_COLOR, false, 2.0, true)
	for enemy in _director.live_enemies:
		if enemy.visibility > 0.0:
			_draw_enemy(canvas, enemy)
	for sequence in _director.sequences:
		var escort := _director.cued_escort(sequence)
		if escort != null:
			var tip := escort.position + Vector2.DOWN * (escort.definition.sprite_size * 0.5 + 18.0)
			canvas.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-10,-13), tip + Vector2(10,-13)]), Color("ffcf81"))
	for pickup in _pickups:
		var color: Color = PICKUP_COLORS[pickup.kind]
		canvas.draw_circle(pickup.position, PICKUP_RADIUS, Color("223141"), true, -1.0, true)
		canvas.draw_circle(pickup.position, PICKUP_RADIUS, color, false, 2.0, true)
		canvas.draw_string(ThemeDB.fallback_font, pickup.position + Vector2(-12, 6),
				PICKUP_MARKS[pickup.kind], HORIZONTAL_ALIGNMENT_CENTER, 24, 17, color)


func _draw_enemy(canvas: Node2D, enemy: WaveDirector.LiveEnemy) -> void:
	var color := CARRIER_COLOR if enemy.required else TARGET_COLOR
	var edge := enemy.radius
	var bar_offset := 0.0
	if enemy.definition.sprite != null:
		var size := Vector2.ONE * enemy.definition.sprite_size
		var heading := enemy.position - enemy.previous_position
		var angle := 0.0
		if enemy.definition.behavior in [Enemy.Behavior.NEEDLE, Enemy.Behavior.WRAITH] and not heading.is_zero_approx():
			angle = Vector2.DOWN.angle_to(heading)
		canvas.draw_set_transform(enemy.position, angle)
		canvas.draw_texture_rect(enemy.definition.sprite, Rect2(-size * 0.5, size), false)
		if enemy.definition.behavior == Enemy.Behavior.NEEDLE:
			# Paired wing marks follow the attack heading, including through a dive.
			for side in [-1, 1]:
				var root := Vector2(side * size.x * 0.12, size.y * 0.09)
				canvas.draw_line(root, root + Vector2(side * size.x * 0.13, -size.y * 0.12), Color("#ffa474"), 2, true)
		canvas.draw_set_transform(Vector2.ZERO)
		edge = size.y * 0.5
		bar_offset = edge + 4.0
	else:
		canvas.draw_circle(enemy.position, enemy.radius, color, false, 2.0, true)
	if enemy.required or enemy.health < enemy.max_health or enemy.definition.sprite == null:
		var fraction := float(enemy.health) / enemy.max_health
		var left := enemy.position + Vector2(-enemy.radius * 0.5, bar_offset)
		canvas.draw_line(left, left + Vector2(enemy.radius * fraction, 0.0), color, 3.0, true)
	if enemy.required:
		canvas.draw_string(ThemeDB.fallback_font, enemy.position + Vector2(-60, -edge - 6),
				"Carrier", HORIZONTAL_ALIGNMENT_CENTER, 120, 19, color)
	if enemy.definition.behavior == Enemy.Behavior.BASTION:
		_draw_bastion_armor(canvas, enemy, edge)


func _draw_bastion_armor(canvas: Node2D, enemy: WaveDirector.LiveEnemy, edge: float) -> void:
	var open := _director.core_is_open(enemy)
	var color := BASTION_OPEN_COLOR if open else BASTION_ARMOR_COLOR
	var status := "Core open" if open else "Armored"
	canvas.draw_string(ThemeDB.fallback_font, enemy.position + Vector2(-70, -edge - 6),
			status, HORIZONTAL_ALIGNMENT_CENTER, 140, 19, color)
	if open:
		canvas.draw_circle(enemy.position, enemy.radius, color, false, 2.0, true)
	else:
		canvas.draw_arc(enemy.position, edge, deg_to_rad(20), deg_to_rad(160), 24, color, 3.0, true)
