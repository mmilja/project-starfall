extends "res://combat/e01_missile_specialization_fixture.gd"

const Interceptor := preload("res://shared/interceptor_rank_profile.gd")
var _paid_intercept: Dictionary = {}


func _internal_comparison_gear(gear: Dictionary) -> Dictionary:
	var loaner := gear.duplicate(true)
	loaner.secondary = Interceptor.MODULE
	return loaner


func _specialization_module() -> String:
	return String(Interceptor.MODULE)


func _specialization_title() -> String:
	return "Interceptor Pod"


func _specialization_paths() -> PackedStringArray:
	return ["Stock", "Reach zone", "Wide cone"]


func _restart_attempt(reproduced: Dictionary) -> void:
	if %SaveRetry.visible:
		return
	_paid_intercept = {}
	super._restart_attempt(reproduced)


func paid_intercept() -> Dictionary:
	return _paid_intercept


func _intercept(origin: Vector2, forward: Vector2) -> void:
	if _ledger == null or _ledger.path() == Ledger.Path.STOCK or _secondary != Interceptor.MODULE:
		super._intercept(origin, forward)
		return
	# Existing input queued this action; Sortie already paid the one real
	# charge on this fixed step. Its receipt remains separate from the HUD.
	var snapshot := Interceptor.rank(_ledger.path(), _ledger.rank())
	var removed := _resolve_intercept(origin, forward, snapshot.range, snapshot.half_angle, _eligible_paid_bolt)
	removed.make_read_only()
	var context := _ledger.launch_context()
	snapshot.merge({"path": _ledger.path(), "rank": _ledger.rank(), "seed_root": context.attempt.root,
		"at": run.elapsed_time, "origin": origin, "forward": forward, "bolt_serials": removed})
	snapshot.make_read_only()
	_paid_intercept = snapshot


func _eligible_paid_bolt(bolt: HostileBolt) -> bool:
	if bolt.curve == null:
		return true
	# This comparison is never mounted in a real Trial or objective route.
	# Also refuse the specific reflection goal's curve if such a rule is
	# attached to the internal fixture for a compatibility comparison.
	if _trial_snapshot.get("id") == Trials.RETURN:
		return false
	var curve := bolt.curve
	return not (_objective.get("event") == &"curve_reflected"
		and _waves.wave_index < encounter.waves.size() and encounter.waves[_waves.wave_index].id == _objective.get("wave")
		and curve.controller_id == _objective.get("source") and curve.attack_id == _objective.get("attack")
		and curve.emitter_id == _objective.get("emitter") and curve.bolt_index == _objective.get("bolt"))
