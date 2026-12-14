extends RefCounted

const Ledger := preload("res://combat/secondary_specialization.gd")
const Stream := preload("res://shared/projectile_stream.gd")
const MAX_DISTANCE := 1800.0
const PAYLOAD := 3


class ProfileShot extends Stream.Shot:
	var _firing: Dictionary

	func _init(origin: Vector2, heading: Vector2, input: Dictionary) -> void:
		super(origin, heading)
		_firing = input.duplicate()
		_firing.make_read_only()
		profile_speed = _firing.speed
		profile_payload = PAYLOAD
		profile_range = MAX_DISTANCE
		launch_tier = _firing.rank

	func firing() -> Dictionary:
		return _firing


## Each row still has three non-piercing, non-splitting shots, three damage
## per contact, one charge, and the stock playable-field travel bounds.
static func volley(path: Ledger.Path, rank: int) -> Array[Dictionary]:
	if path not in Ledger.Path.values() or rank < 1 or rank > Ledger.MAX_RANK:
		return []
	var angle := 6.0
	var center := 680.0
	var outer := 680.0
	if path != Ledger.Path.STOCK and rank >= 2:
		center = 720.0
	if path == Ledger.Path.A and rank >= 3:
		angle = 4.0
		if rank >= 4:
			center = 760.0
			outer = 700.0
		if rank == 5:
			angle = 3.0
			center = 800.0
	elif path == Ledger.Path.B and rank >= 3:
		angle = 9.0
		if rank >= 4:
			angle = 12.0
			outer = 720.0
		if rank == 5:
			# Documented fallback: straight current aim has no truthful
			# left/right prelaunch choice. Compare a symmetric fan only.
			angle = 14.0
	return [{"angle": -angle, "speed": outer}, {"angle": 0.0, "speed": center},
		{"angle": angle, "speed": outer}]
