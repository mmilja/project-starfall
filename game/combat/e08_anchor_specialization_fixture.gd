extends "res://combat/e01_missile_specialization_fixture.gd"

const AnchorProfiles := preload("res://shared/anchor_shot_profile.gd")
const ANCHOR_PATHS := [AnchorProfiles.STOCK, AnchorProfiles.REACTION, AnchorProfiles.PLANNING]

func _specialization_module() -> String:
	return "anchor_shot"

func _specialization_title() -> String:
	return "Anchor Shot"

func _specialization_paths() -> PackedStringArray:
	return ["Stock", "Close reaction line", "Planned interception"]

func _unhandled_input(event: InputEvent) -> void:
	if _ledger != null and not _secondary_held and event.is_action_pressed(control_action(SECONDARY_FIRE)) and not get_tree().paused:
		var row := AnchorProfiles.profile(ANCHOR_PATHS[_ledger.path()], _ledger.rank())
		var muzzle := global_transform.affine_inverse() * _muzzle.global_transform
		if AnchorProfiles.placement(muzzle.origin, -muzzle.y.normalized(), row, field_rect, AnchorLine.STROKE_RADIUS).is_empty():
			_secondary_held = true
			_require_secondary_release = true
			return
	super._unhandled_input(event)

func _launch_missiles() -> void:
	if _ledger == null or _secondary != _specialization_module():
		super._launch_missiles()
		return
	var muzzle := global_transform.affine_inverse() * _muzzle.global_transform
	var forward := -muzzle.y.normalized()
	var row := AnchorProfiles.profile(ANCHOR_PATHS[_ledger.path()], _ledger.rank())
	var endpoints := AnchorProfiles.placement(muzzle.origin, forward, row, field_rect, AnchorLine.STROKE_RADIUS)
	if endpoints.is_empty():
		return
	# Ordinary base input pays one charge. The immutable line is the only output.
	var captured := row.duplicate()
	captured["endpoint_a"] = endpoints[0]
	captured["endpoint_b"] = endpoints[1]
	captured["origin"] = muzzle.origin
	captured["heading"] = forward
	captured["field"] = field_rect
	captured["seed_root"] = _ledger.launch_context().attempt.root
	captured["payload"] = AnchorLine.DAMAGE
	captured["charge_cost"] = 1
	captured["accepted_at"] = run.elapsed_time
	_pulse_fitting("Secondary")
	if _core_sfx!=null:_core_sfx.play(&"secondary",run.elapsed_time)
	else:$Launch.play()
	_anchors.append(AnchorLine.new(muzzle.origin, forward, run.elapsed_time, captured, endpoints))
