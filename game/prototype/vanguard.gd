extends Node2D

const FlightPath = preload("res://prototype/flight_path.gd")
const CENTER_TO_FLANK_SECONDS := 0.55

@export var flight_profile: FlightPath.Profile = FlightPath.Profile.SHALLOW

var _flight_path: FlightPath
var _distance := 0.0
var _speed: float


func _ready() -> void:
	_flight_path = FlightPath.new(flight_profile)
	_speed = _flight_path.half_length / CENTER_TO_FLANK_SECONDS
	_update_pose()


func _physics_process(delta: float) -> void:
	var direction := Input.get_axis("steer_left", "steer_right")
	if direction == 0.0:
		return
	var limit := _flight_path.half_length
	_distance = clampf(_distance + direction * _speed * delta, -limit, limit)
	_update_pose()


func _update_pose() -> void:
	position = _flight_path.position_at_distance(_distance)
	rotation = Vector2.UP.angle_to(_flight_path.upward_normal_at_x(position.x))
