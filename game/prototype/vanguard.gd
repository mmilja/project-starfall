extends Node2D

const FlightPath = preload("res://prototype/flight_path.gd")
const CENTER_TO_FLANK_SECONDS := 0.55
const CONTACT_RADIUS := 12.0
const STEER_LEFT := &"steer_left"
const STEER_RIGHT := &"steer_right"

@export var flight_profile: FlightPath.Profile = FlightPath.Profile.SHALLOW

var movement_multiplier := 1.0
var used_keyboard := false
var used_mouse := false

var _flight_path: FlightPath
var _distance := 0.0
var _speed: float
var _mouse_target := 0.0
var _wait_for_keyboard_release := false


func _ready() -> void:
	_set_flight_profile(flight_profile)
	_update_pose()


func prepare_trial(profile: FlightPath.Profile) -> void:
	_set_flight_profile(profile)
	used_keyboard = false
	used_mouse = false
	_wait_for_keyboard_release = _steering_keys_held()


func _set_flight_profile(profile: FlightPath.Profile) -> void:
	flight_profile = profile
	_flight_path = FlightPath.new(flight_profile)
	_speed = _flight_path.half_length / CENTER_TO_FLANK_SECONDS


func reset_to_center() -> void:
	_distance = 0.0
	clear_mouse_target()
	_update_pose()


func clear_mouse_target() -> void:
	_mouse_target = _distance


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(STEER_LEFT) or event.is_action_pressed(STEER_RIGHT):
		clear_mouse_target()
	elif event is InputEventMouseMotion and event.screen_relative.x != 0.0:
		if not _steering_keys_held():
			# The viewport supplies logical coordinates after window scaling and centering.
			_mouse_target = _flight_path.distance_at_x(event.position.x)


func _physics_process(delta: float) -> void:
	var keyboard_active := _steering_keys_held()
	if _wait_for_keyboard_release:
		if keyboard_active:
			return
		_wait_for_keyboard_release = false

	var target := _mouse_target
	if keyboard_active:
		var direction := Input.get_axis(STEER_LEFT, STEER_RIGHT)
		target = _distance if direction == 0.0 else direction * _flight_path.half_length

	var next_distance := move_toward(_distance, target, _speed * movement_multiplier * delta)
	if keyboard_active:
		_mouse_target = next_distance
	if next_distance != _distance:
		_distance = next_distance
		if keyboard_active:
			used_keyboard = true
		else:
			used_mouse = true
		_update_pose()


func _steering_keys_held() -> bool:
	return Input.is_action_pressed(STEER_LEFT) or Input.is_action_pressed(STEER_RIGHT)


func _update_pose() -> void:
	position = _flight_path.position_at_distance(_distance)
	rotation = Vector2.UP.angle_to(_flight_path.upward_normal_at_x(position.x))
