extends "res://combat/e01_missile_specialization_fixture.gd"

const Dart := preload("res://shared/signal_dart_rank_profile.gd")


func _internal_comparison_gear(gear: Dictionary) -> Dictionary:
	var loaner := gear.duplicate(true)
	loaner.secondary = Dart.MODULE
	return loaner


func _specialization_module() -> String:
	return String(Dart.MODULE)


func _specialization_title() -> String:
	return "Signal Dart"


func _specialization_paths() -> PackedStringArray:
	return ["Stock", "Snap mark", "Patient mark"]


func _uses_fixed_dart() -> bool:
	return _ledger != null and _ledger.path() != Ledger.Path.STOCK and _secondary == Dart.MODULE


func _launch_missiles() -> void:
	if not _uses_fixed_dart():
		super._launch_missiles()
		return
	_pulse_fitting("Secondary")
	if _core_sfx!=null:_core_sfx.play(&"secondary",run.elapsed_time)
	else:$Launch.play()
	var muzzle := global_transform.affine_inverse() * _muzzle.global_transform
	var forward := -muzzle.y.normalized()
	var context := _ledger.launch_context()
	var capture := Dart.rank(_ledger.path(), _ledger.rank())
	capture.merge({"rank": _ledger.rank(), "path": _ledger.path(), "seed_root": context.attempt.root,
		"origin": muzzle.origin, "direction": forward})
	_missiles.append(Dart.ProfileDart.new(muzzle.origin, forward, capture))


func _advance_signal_darts(delta: float, bounds: Rect2) -> void:
	if not _uses_fixed_dart():
		super._advance_signal_darts(delta, bounds)
		return
	ProjectileStream.advance_profiled(_missiles, delta, bounds, _hit_fixed_dart)


func _hit_fixed_dart(shot: ProjectileStream.Shot, from: Vector2, to: Vector2) -> bool:
	var dart := shot as Dart.ProfileDart
	return _range.hit_target(from, to, 0, _terminal, false, true, null, dart.firing().mark_seconds)


func _draw() -> void:
	super._draw()
	if not _uses_fixed_dart() or not run.is_alive() or not is_instance_valid(_range.marked_target):
		return
	var seconds := _range.mark_until - run.elapsed_time
	if seconds <= 0.0:
		return
	var target := _range.marked_target
	var point: Vector2 = target.target_center(_range.marked_part) if _range.marked_part >= 0 else target.position
	var color := Color.WHITE if get_node("/root/LocalProfile").profile.settings.get("High contrast", false) else Color("#8ee3ec")
	draw_string(ThemeDB.fallback_font, point + Vector2(-32, 24), "%.1fs" % seconds,
		HORIZONTAL_ALIGNMENT_CENTER, 64.0, 15, color)
