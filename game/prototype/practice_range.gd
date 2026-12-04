extends Node2D

const Vanguard = preload("res://prototype/vanguard.gd")
const PRIMARY_FIRE := &"primary_fire"
const PULSE_INTERVAL := 1.0 / 8.0
const PULSE_SPEED := 800.0
const PULSE_LENGTH := 12.0
const PULSE_COLOR := Color("8ee3ec")

const TARGET_CENTERS: Array[Vector2] = [Vector2(290, 310), Vector2(360, 310), Vector2(430, 310)]
const TARGET_RADIUS := 20.0
const TARGET_COLOR := Color("adbdcc")
const HIT_COLOR := Color("97e9ba")

const FIXTURE_ORIGIN := Vector2(360, 200)
const FIXTURE_INTERVAL := 2.4
const BOLT_SPEED := 440.0
const BOLT_RADIUS := 5.0
const BOLT_COLOR := Color("ff926b")


class Pulse:
	var position: Vector2
	var direction: Vector2

	func _init(origin: Vector2, heading: Vector2) -> void:
		position = origin
		direction = heading


@onready var _ship: Vanguard = %Vanguard
@onready var _muzzle: Marker2D = %Vanguard/Muzzle
@onready var _contact_count: Label = $ContactCount

var _pulses: Array[Pulse] = []
var _hit_targets: Array[bool] = []
var _bolts: Array[Vector2] = []
var _previous_ship_position: Vector2
var _pulse_cooldown := 0.0
var _fixture_cooldown := 0.0
var _contacts := 0


func _ready() -> void:
	_hit_targets.resize(TARGET_CENTERS.size())
	_previous_ship_position = to_local(_ship.global_position)


func _physics_process(delta: float) -> void:
	var bounds := get_viewport_rect().grow(PULSE_LENGTH)
	_update_primary_fire(delta)
	_advance_pulses(delta, bounds)
	_advance_contact_fixture(delta, bounds)
	queue_redraw()


func _update_primary_fire(delta: float) -> void:
	if Input.is_action_pressed(PRIMARY_FIRE):
		if _pulse_cooldown <= 0.0:
			var muzzle := global_transform.affine_inverse() * _muzzle.global_transform
			_pulses.append(Pulse.new(muzzle.origin, -muzzle.y.normalized()))
			_pulse_cooldown += PULSE_INTERVAL
		_pulse_cooldown -= delta
	else:
		_pulse_cooldown = maxf(_pulse_cooldown - delta, 0.0)


func _advance_pulses(delta: float, bounds: Rect2) -> void:
	for index in range(_pulses.size() - 1, -1, -1):
		var pulse := _pulses[index]
		var next_position := pulse.position + pulse.direction * (PULSE_SPEED * delta)
		if _hit_target(pulse.position, next_position) or not bounds.has_point(next_position):
			_pulses.remove_at(index)
		else:
			pulse.position = next_position


func _hit_target(from: Vector2, to: Vector2) -> bool:
	for index in range(TARGET_CENTERS.size()):
		if _touches_circle(from, to, TARGET_CENTERS[index], TARGET_RADIUS):
			_hit_targets[index] = true
			return true
	return false


func _advance_contact_fixture(delta: float, bounds: Rect2) -> void:
	_fixture_cooldown -= delta
	if _fixture_cooldown <= 0.0:
		_bolts.append(FIXTURE_ORIGIN)
		_fixture_cooldown += FIXTURE_INTERVAL

	var ship_position := to_local(_ship.global_position)
	var contact_radius := Vanguard.CONTACT_RADIUS + BOLT_RADIUS
	for index in range(_bolts.size() - 1, -1, -1):
		var bolt := _bolts[index]
		var next_position := bolt + Vector2.DOWN * (BOLT_SPEED * delta)
		# Sweep relative to the moving ship so contact also registers between physics ticks.
		if _touches_circle(bolt - _previous_ship_position, next_position - ship_position,
				Vector2.ZERO, contact_radius):
			_contacts += 1
			_contact_count.text = "Contacts %d" % _contacts
			_bolts.remove_at(index)
		elif not bounds.has_point(next_position):
			_bolts.remove_at(index)
		else:
			_bolts[index] = next_position
	_previous_ship_position = ship_position


func _touches_circle(from: Vector2, to: Vector2, center: Vector2, radius: float) -> bool:
	var closest := Geometry2D.get_closest_point_to_segment(center, from, to)
	return closest.distance_squared_to(center) <= radius * radius


func _draw() -> void:
	for index in range(TARGET_CENTERS.size()):
		var center := TARGET_CENTERS[index]
		var hit := _hit_targets[index]
		var color := HIT_COLOR if hit else TARGET_COLOR
		draw_arc(center, TARGET_RADIUS, 0.0, TAU, 48, color, 2.0, true)
		draw_circle(center, 7.0 if hit else 3.0, color, true, -1.0, true)

	for pulse in _pulses:
		draw_line(pulse.position - pulse.direction * PULSE_LENGTH, pulse.position, PULSE_COLOR, 3.0, true)

	for bolt in _bolts:
		draw_circle(bolt, BOLT_RADIUS, BOLT_COLOR, true, -1.0, true)
