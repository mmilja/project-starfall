extends Node2D

signal trial_finished

const FlightPath = preload("res://prototype/flight_path.gd")
const Vanguard = preload("res://prototype/vanguard.gd")

enum Beat { AIM, DODGE, COMBINED, COMPLETE }

const BEAT_NAMES := ["Aim", "Dodge", "Aim while dodging"]
const TIME_EPSILON := 0.000001
const PRIMARY_FIRE := &"primary_fire"
const PULSE_INTERVAL := 1.0 / 8.0
const PULSE_SPEED := 800.0
const PULSE_LENGTH := 12.0
const PULSE_COLOR := Color("8ee3ec")
const HITBOX_COLOR := Color("e8e682")

const TARGET_CENTERS: Array[Vector2] = [Vector2(290, 310), Vector2(360, 310), Vector2(430, 310)]
const TARGET_RADIUS := 20.0
const TARGET_WINDOW := 4.0
const TARGET_COLOR := Color("718095")
const HIT_COLOR := Color("97e9ba")

const LANE_CENTERS: Array[float] = [180.0, 360.0, 540.0]
const LANE_START_Y := 200.0
const LANE_WIDTH := 64.0
const LANE_INTERVAL := 2.4
const WARNING_DURATION := 0.6
const BOLTS_PER_LANE := 4
const BOLT_SPEED := 440.0
const BOLT_RADIUS := 5.0
const BOLT_COLOR := Color("ff926b")

const NEEDLE_WARNING_START := 1.2
const NEEDLE_LAUNCH := NEEDLE_WARNING_START + WARNING_DURATION
const NEEDLE_DURATION := 2.6
const NEEDLE_END := NEEDLE_LAUNCH + NEEDLE_DURATION
const NEEDLE_START_POSITION := Vector2(80, 260)
const NEEDLE_MIDPOINT := Vector2(360, 875)
const NEEDLE_END_POSITION := Vector2(640, 260)
const NEEDLE_CONTROL := NEEDLE_MIDPOINT * 2.0 - (NEEDLE_START_POSITION + NEEDLE_END_POSITION) * 0.5
const NEEDLE_RADIUS := 16.0
const NEEDLE_FLASH_DURATION := 0.12
const NEEDLE_COLOR := Color("f9a0c1")


class Pulse:
	var position: Vector2
	var direction: Vector2

	func _init(origin: Vector2, heading: Vector2) -> void:
		position = origin
		direction = heading


class LaneBolt:
	var position: Vector2
	var lane: int

	func _init(origin: Vector2, lane_index: int) -> void:
		position = origin
		lane = lane_index


class BeatResult:
	# Target entries store seconds to the first hit, or -1 on timeout.
	var target_times := PackedFloat32Array()
	var lane_contacts := PackedInt32Array()
	var needle_contact := false

	func hit_count() -> int:
		var count := 0
		for time in target_times:
			if time >= 0.0:
				count += 1
		return count

	func contact_count() -> int:
		var count := int(needle_contact)
		for contacts in lane_contacts:
			count += contacts
		return count


# Entries follow Beat order and remain available after each transition.
var beat_results: Array[BeatResult] = []
var elapsed_time := 0.0
var show_hitboxes := false:
	set(value):
		show_hitboxes = value
		queue_redraw()

@onready var _ship: Vanguard = %Vanguard
@onready var _muzzle: Marker2D = %Vanguard/Muzzle
@onready var _status: Label = $DrillStatus

var _beat := Beat.AIM
var _beat_elapsed := 0.0
var _result: BeatResult
var _pulses: Array[Pulse] = []
var _bolts: Array[LaneBolt] = []
var _previous_ship_position: Vector2
var _pulse_cooldown := 0.0
var _wait_for_fire_release := false
var _target_started_at := 0.0
var _target_hit := false
var _next_lane := 0
var _needle_guide := PackedVector2Array()
var _needle_active := false
var _needle_from: Vector2
var _needle_to: Vector2
var _needle_flash_until := 0.0


func _ready() -> void:
	for index in range(33):
		var time := NEEDLE_LAUNCH + NEEDLE_DURATION * index / 32.0
		_needle_guide.append(_needle_position_at(time))
	_begin_beat(Beat.AIM)


func restart(profile: FlightPath.Profile) -> void:
	elapsed_time = 0.0
	beat_results.clear()
	_ship.prepare_trial(profile)
	require_fresh_fire()
	_begin_beat(Beat.AIM)


func require_fresh_fire() -> void:
	_wait_for_fire_release = Input.is_action_pressed(PRIMARY_FIRE)


func _begin_beat(beat: Beat) -> void:
	_beat = beat
	_beat_elapsed = 0.0
	_pulses.clear()
	_bolts.clear()
	_pulse_cooldown = 0.0
	_target_started_at = 0.0
	_target_hit = false
	_next_lane = 0
	_needle_active = false
	_needle_flash_until = 0.0

	if _beat != Beat.COMPLETE:
		_result = BeatResult.new()
		_result.lane_contacts.resize(LANE_CENTERS.size())
		beat_results.append(_result)
		_ship.reset_to_center()
		_previous_ship_position = to_local(_ship.global_position)
	_update_status()
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _beat == Beat.COMPLETE:
		return

	elapsed_time += delta
	_beat_elapsed += delta
	var bounds := get_viewport_rect().grow(PULSE_LENGTH)
	var ship_position := to_local(_ship.global_position)
	_advance_needle(delta, ship_position)
	_update_primary_fire(delta)
	_advance_pulses(delta, bounds)
	_advance_target_window()
	_advance_lane_bolts(delta, bounds, ship_position)
	_launch_ready_lane()
	_previous_ship_position = ship_position

	if _beat_finished():
		_begin_beat((_beat + 1) as Beat)
		if _beat == Beat.COMPLETE:
			trial_finished.emit()
	else:
		_update_status()
		queue_redraw()


func _update_primary_fire(delta: float) -> void:
	var fire_held := Input.is_action_pressed(PRIMARY_FIRE)
	if not fire_held:
		_wait_for_fire_release = false
	if fire_held and not _wait_for_fire_release:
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
		if _pulse_hit(pulse.position, next_position) or not bounds.has_point(next_position):
			_pulses.remove_at(index)
		else:
			pulse.position = next_position


func _pulse_hit(from: Vector2, to: Vector2) -> bool:
	if _needle_active and _touches_circle(from - _needle_from, to - _needle_to, Vector2.ZERO, NEEDLE_RADIUS):
		_needle_flash_until = _beat_elapsed + NEEDLE_FLASH_DURATION
		return true

	var index := _result.target_times.size()
	if _has_targets() and index < TARGET_CENTERS.size():
		if _touches_circle(from, to, TARGET_CENTERS[index], TARGET_RADIUS):
			_target_hit = true
			return true
	return false


func _advance_target_window() -> void:
	if not _has_targets() or _result.target_times.size() == TARGET_CENTERS.size():
		return
	if _target_hit or _reached(_target_started_at + TARGET_WINDOW):
		var time := minf(_beat_elapsed - _target_started_at, TARGET_WINDOW)
		_result.target_times.append(time if _target_hit else -1.0)
		_target_started_at = _beat_elapsed
		_target_hit = false


func _launch_ready_lane() -> void:
	if not _has_lanes() or _next_lane == LANE_CENTERS.size():
		return
	if not _reached(_next_lane * LANE_INTERVAL + WARNING_DURATION):
		return

	var edge := LANE_WIDTH * 0.5 - BOLT_RADIUS
	for index in range(BOLTS_PER_LANE):
		var offset := lerpf(-edge, edge, float(index) / (BOLTS_PER_LANE - 1))
		var origin := Vector2(LANE_CENTERS[_next_lane] + offset, LANE_START_Y)
		_bolts.append(LaneBolt.new(origin, _next_lane))
	_next_lane += 1


func _advance_lane_bolts(delta: float, bounds: Rect2, ship_position: Vector2) -> void:
	var contact_radius := Vanguard.CONTACT_RADIUS + BOLT_RADIUS
	for index in range(_bolts.size() - 1, -1, -1):
		var bolt := _bolts[index]
		var next_position := bolt.position + Vector2.DOWN * (BOLT_SPEED * delta)
		# Sweep relative to the moving ship so contact also registers between physics ticks.
		if _touches_circle(bolt.position - _previous_ship_position, next_position - ship_position,
				Vector2.ZERO, contact_radius):
			_result.lane_contacts[bolt.lane] += 1
			_bolts.remove_at(index)
		elif not bounds.has_point(next_position):
			_bolts.remove_at(index)
		else:
			bolt.position = next_position


func _advance_needle(delta: float, ship_position: Vector2) -> void:
	var previous_time := _beat_elapsed - delta
	_needle_active = _beat == Beat.COMBINED and _reached(NEEDLE_LAUNCH) and previous_time < NEEDLE_END - TIME_EPSILON
	if not _needle_active:
		return

	_needle_from = _needle_position_at(previous_time)
	_needle_to = _needle_position_at(_beat_elapsed)
	var contact_radius := Vanguard.CONTACT_RADIUS + NEEDLE_RADIUS
	if not _result.needle_contact and _touches_circle(_needle_from - _previous_ship_position,
			_needle_to - ship_position, Vector2.ZERO, contact_radius):
		_result.needle_contact = true


func _needle_position_at(time: float) -> Vector2:
	var progress := clampf((time - NEEDLE_LAUNCH) / NEEDLE_DURATION, 0.0, 1.0)
	var incoming := NEEDLE_START_POSITION.lerp(NEEDLE_CONTROL, progress)
	var outgoing := NEEDLE_CONTROL.lerp(NEEDLE_END_POSITION, progress)
	return incoming.lerp(outgoing, progress)


func _touches_circle(from: Vector2, to: Vector2, center: Vector2, radius: float) -> bool:
	var closest := Geometry2D.get_closest_point_to_segment(center, from, to)
	return closest.distance_squared_to(center) <= radius * radius


func _has_targets() -> bool:
	return _beat == Beat.AIM or _beat == Beat.COMBINED


func _has_lanes() -> bool:
	return _beat == Beat.DODGE or _beat == Beat.COMBINED


func _reached(time: float) -> bool:
	return _beat_elapsed + TIME_EPSILON >= time


func _beat_finished() -> bool:
	var targets_resolved := not _has_targets() or _result.target_times.size() == TARGET_CENTERS.size()
	var lanes_resolved := not _has_lanes() or (_next_lane == LANE_CENTERS.size() and _bolts.is_empty())
	var needle_resolved := _beat != Beat.COMBINED or _reached(NEEDLE_END)
	return targets_resolved and lanes_resolved and needle_resolved


func _update_status() -> void:
	if _beat == Beat.COMPLETE:
		_status.text = "Drill complete"
		return

	var lines := PackedStringArray([BEAT_NAMES[_beat]])
	if _has_targets():
		lines.append("Targets %d / %d" % [_result.hit_count(), TARGET_CENTERS.size()])
	if _has_lanes():
		lines.append("Contacts %d" % _result.contact_count())
	_status.text = "\n".join(lines)


func _draw() -> void:
	if _has_lanes() and _next_lane < LANE_CENTERS.size() and _reached(_next_lane * LANE_INTERVAL):
		var lane := Rect2(LANE_CENTERS[_next_lane] - LANE_WIDTH * 0.5, LANE_START_Y,
				LANE_WIDTH, get_viewport_rect().size.y - LANE_START_Y)
		draw_rect(lane, Color(BOLT_COLOR, 0.16))
		draw_rect(lane.grow(-1.0), BOLT_COLOR, false, 2.0)
	if _beat == Beat.COMBINED and _reached(NEEDLE_WARNING_START) and not _reached(NEEDLE_LAUNCH):
		draw_polyline(_needle_guide, Color(NEEDLE_COLOR, 0.65), 3.0, true)
	if _has_targets():
		_draw_targets()

	for pulse in _pulses:
		draw_line(pulse.position - pulse.direction * PULSE_LENGTH, pulse.position, PULSE_COLOR, 3.0, true)
	for bolt in _bolts:
		draw_circle(bolt.position, BOLT_RADIUS, BOLT_COLOR, true, -1.0, true)
	if _needle_active:
		var color := Color.WHITE if _beat_elapsed < _needle_flash_until else NEEDLE_COLOR
		draw_circle(_needle_to, NEEDLE_RADIUS, color, false, 2.0, true)
		draw_colored_polygon(PackedVector2Array([
			_needle_to + Vector2(0, -9), _needle_to + Vector2(10, -3),
			_needle_to + Vector2(0, 12), _needle_to + Vector2(-10, -3),
		]), color)
	if show_hitboxes:
		_draw_hitboxes()


func _draw_hitboxes() -> void:
	draw_circle(to_local(_ship.global_position), Vanguard.CONTACT_RADIUS, HITBOX_COLOR, false, 1.5, true)
	var target := _result.target_times.size()
	if _has_targets() and target < TARGET_CENTERS.size():
		draw_circle(TARGET_CENTERS[target], TARGET_RADIUS, HITBOX_COLOR, false, 1.5, true)
	for pulse in _pulses:
		draw_circle(pulse.position, 2.0, HITBOX_COLOR, true, -1.0, true)
	for bolt in _bolts:
		draw_circle(bolt.position, BOLT_RADIUS, HITBOX_COLOR, false, 1.5, true)
	if _needle_active:
		draw_circle(_needle_to, NEEDLE_RADIUS, HITBOX_COLOR, false, 1.5, true)


func _draw_targets() -> void:
	var current := _result.target_times.size()
	for index in range(TARGET_CENTERS.size()):
		var center := TARGET_CENTERS[index]
		var active := index == current
		draw_arc(center, TARGET_RADIUS, 0.0, TAU, 48, PULSE_COLOR if active else TARGET_COLOR,
				3.0 if active else 1.0, true)
		if active:
			draw_circle(center, 4.0, PULSE_COLOR, true, -1.0, true)
		elif index < current and _result.target_times[index] >= 0.0:
			draw_circle(center, 5.0, HIT_COLOR, true, -1.0, true)
