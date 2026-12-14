extends RefCounted

const Ledger := preload("res://combat/secondary_specialization.gd")
const Stream := preload("res://shared/projectile_stream.gd")
const MODULE := "signal_dart"
const DISTANCE_LIMIT := 1800.0
const A := [[680.0,2.0], [740.0,2.0], [820.0,1.8], [900.0,1.7], [960.0,1.6]]
const B := [[680.0,2.0], [740.0,2.0], [700.0,2.3], [680.0,2.5], [660.0,2.8]]


class ProfileDart extends Stream.Shot:
	var _firing: Dictionary

	func _init(origin: Vector2, heading: Vector2, snapshot: Dictionary) -> void:
		super(origin, heading)
		_firing = snapshot.duplicate()
		_firing.make_read_only()
		profile_speed = _firing.speed
		profile_payload = 0
		profile_range = DISTANCE_LIMIT
		launch_tier = _firing.rank

	func firing() -> Dictionary:
		return _firing


static func rank(path: Ledger.Path, level: int) -> Dictionary:
	if path not in Ledger.Path.values() or level < 1 or level > Ledger.MAX_RANK:
		return {}
	var row: Array = A[0] if path == Ledger.Path.STOCK else (A if path == Ledger.Path.A else B)[level - 1]
	return {"speed": row[0], "mark_seconds": row[1], "on_launch_damage": 0, "max_bonus": 3, "charge": 1}
