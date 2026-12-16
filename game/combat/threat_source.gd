extends RefCounted

enum Kind { ENEMY_MUZZLE, TERMINAL_HARDPOINT, WORLD_FIXTURE, MINE, PRACTICE_EMITTER, VOLATILE_DEATH, PROJECTILE_SPLIT, POD_MUZZLE }

var kind: Kind
var authored_id: StringName
var instance_serial: int
var launch_anchor: Vector2
var committed_at: float

func _init(type: Kind, id: StringName, serial: int, anchor: Vector2, time: float) -> void:
	kind = type
	authored_id = id
	instance_serial = serial
	launch_anchor = anchor
	committed_at = time

func is_valid() -> bool:
	return not authored_id.is_empty() and instance_serial >= 0 and launch_anchor.is_finite() and is_finite(committed_at) and committed_at >= 0.0

func at_muzzle(anchor: Vector2):
	# A fresh value prevents later shots from changing this one's metadata.
	return get_script().new(kind, authored_id, instance_serial, anchor, committed_at)
