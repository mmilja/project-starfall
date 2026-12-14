extends RefCounted

const Ledger := preload("res://combat/secondary_specialization.gd")
const Stream := preload("res://shared/projectile_stream.gd")
const MODULE := "warden_missile_rack"
const PAYLOAD := 3
const DISTANCE_LIMIT := 1800.0
# Named comparison only; stock instantaneous guidance is not replaced.
const PATIENT_FINAL_TURN := TAU


class ProfileShot extends Stream.Shot:
	var _firing: Dictionary
	var enemy: RefCounted
	var boss: Node2D
	var part := -1
	var guidance_elapsed := 0.0

	func _init(origin: Vector2, heading: Vector2, input: Dictionary) -> void:
		super(origin, heading)
		_firing = input.duplicate()
		_firing.make_read_only()
		profile_speed = _firing.speed
		profile_payload = PAYLOAD
		profile_range = DISTANCE_LIMIT
		launch_tier = _firing.rank

	func firing() -> Dictionary:
		return _firing


static func rank(path: Ledger.Path, level: int) -> Dictionary:
	if path not in Ledger.Path.values() or level < 1 or level > Ledger.MAX_RANK:
		return {}
	var speed := 680.0
	var half_angle := 90.0
	var delay := 0.0
	var turn := INF
	if path != Ledger.Path.STOCK and level >= 2:
		speed = 680.0 + 40.0 * (level - 1)
	if path == Ledger.Path.A and level >= 3:
		half_angle = 30.0 - 5.0 * (level - 3)
	elif path == Ledger.Path.B and level >= 3:
		delay = [0.08, 0.12, 0.16][level - 3]
		if level == 5:
			turn = PATIENT_FINAL_TURN
	return {"speed": speed, "half_angle": half_angle, "guidance_delay": delay, "turn_rate": turn,
		"payload": PAYLOAD, "charge": 1}


static func accepts(dot: float, half_angle: float) -> bool:
	return dot > 0.0 and (half_angle >= 90.0 or dot + 0.000001 >= cos(deg_to_rad(half_angle)))
