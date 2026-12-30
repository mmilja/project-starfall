extends "res://combat/e01_missile_specialization_fixture.gd"

const Sortie := preload("res://combat/sortie.gd")
const Stream := preload("res://shared/projectile_stream.gd")
const Relay := preload("res://shared/relay_pod_rank_profile.gd")


class FixedPod extends Sortie.RelayPod:
	var _firing: Dictionary

	func _init(origin: Vector2, heading: Vector2, input: Dictionary) -> void:
		super(origin, heading)
		_firing = input.duplicate()
		_firing.make_read_only()
		remaining = _firing.delay

	func firing() -> Dictionary:
		return _firing

	func cue_fraction() -> float:
		return clampf(1.0 - remaining / float(_firing.delay), 0.0, 1.0)


class FixedMissile extends Stream.Shot:
	var _firing: Dictionary

	func _init(origin: Vector2, heading: Vector2, pod: Dictionary, angle: float) -> void:
		super(origin, heading)
		_firing = pod.duplicate()
		_firing["angle"] = angle
		_firing.make_read_only()
		# Travel, damage and collisions continue down Sortie's existing
		# Relay secondary path, with no Rail pierce or primary mark bonus.
		launch_tier = _firing.rank

	func firing() -> Dictionary:
		return _firing


func _internal_comparison_gear(gear: Dictionary) -> Dictionary:
	var loaner := gear.duplicate(true)
	loaner.secondary = Relay.MODULE
	return loaner


func _specialization_module() -> String:
	return String(Relay.MODULE)


func _specialization_title() -> String:
	return "Relay Pod"


func _specialization_paths() -> PackedStringArray:
	return ["Stock", "Quick deployment", "Set and cover"]


func _uses_fixed_pod() -> bool:
	return _ledger != null and _ledger.path() != Ledger.Path.STOCK and _secondary == Relay.MODULE


func _launch_missiles() -> void:
	if not _uses_fixed_pod():
		super._launch_missiles()
		return
	_pulse_fitting("Secondary")
	if _core_sfx!=null:_core_sfx.play(&"secondary",run.elapsed_time)
	else:$Launch.play()
	var muzzle := global_transform.affine_inverse() * _muzzle.global_transform
	var forward := -muzzle.y.normalized()
	var context := _ledger.launch_context()
	var snapshot := Relay.rank(_ledger.path(), _ledger.rank())
	var position := muzzle.origin + forward * float(snapshot.anchor)
	snapshot.merge({"rank": _ledger.rank(), "path": _ledger.path(), "seed_root": context.attempt.root,
		"muzzle_origin": muzzle.origin, "anchor_position": position, "direction": forward})
	_pods.append(FixedPod.new(position, forward, snapshot))


func _advance_pods(delta: float) -> void:
	if not _uses_fixed_pod():
		super._advance_pods(delta)
		return
	for i in range(_pods.size() - 1, -1, -1):
		var pod := _pods[i] as FixedPod
		pod.remaining -= delta
		if pod.remaining <= 0.0:
			var capture := pod.firing()
			for angle: float in [-capture.spread, 0.0, capture.spread]:
				_missiles.append(FixedMissile.new(pod.position, pod.direction.rotated(angle), capture, angle))
			_pods.remove_at(i)
