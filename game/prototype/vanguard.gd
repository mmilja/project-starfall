extends Node2D

const FlightPath = preload("res://prototype/flight_path.gd")
const CENTER_TO_FLANK_SECONDS := 0.55
const CONTACT_RADIUS := 12.0
const STEER_LEFT := &"steer_left"
const STEER_RIGHT := &"steer_right"

@export var flight_profile: FlightPath.Profile = FlightPath.Profile.SHALLOW

var _flight_path: FlightPath
var _distance := 0.0
var _speed: float
var _mouse_target := 0.0


func _ready() -> void:
	_flight_path = FlightPath.new(flight_profile)
	_speed = _flight_path.half_length / CENTER_TO_FLANK_SECONDS
	_update_pose()


func reset_to_center() -> void:
	_distance = 0.0
	_mouse_target = 0.0
	_update_pose()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(STEER_LEFT) or event.is_action_pressed(STEER_RIGHT):
		_mouse_target = _distance
	elif event is InputEventMouseMotion and event.screen_relative.x != 0.0:
		if not _steering_keys_held():
			# The viewport supplies logical coordinates after window scaling and centering.
			_mouse_target = _flight_path.distance_at_x(event.position.x)


func _physics_process(delta: float) -> void:
	var keyboard_active := _steering_keys_held()
	var target := _mouse_target
	if keyboard_active:
		var direction := Input.get_axis(STEER_LEFT, STEER_RIGHT)
		target = _distance if direction == 0.0 else direction * _flight_path.half_length

	var next_distance := move_toward(_distance, target, _speed * delta)
	if keyboard_active:
		_mouse_target = next_distance
	if next_distance != _distance:
		_distance = next_distance
		_update_pose()


func _steering_keys_held() -> bool:
	return Input.is_action_pressed(STEER_LEFT) or Input.is_action_pressed(STEER_RIGHT)


func _update_pose() -> void:
	position = _flight_path.position_at_distance(_distance)
	rotation = Vector2.UP.angle_to(_flight_path.upward_normal_at_x(position.x))
