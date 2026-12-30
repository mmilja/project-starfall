extends "res://combat/sortie.gd"

const Ledger := preload("res://combat/secondary_specialization.gd")
const Burst := preload("res://shared/missile_burst_profile.gd")
const MARKS: Array[Dictionary] = [
	{"id": &"rook_lanes_clear", "wave": &"rook_lanes", "kind": &"clear"},
	{"id": &"focus_cross_right", "wave": &"staggered_dives", "kind": &"priority", "source": &"cross_right"},
	{"id": &"center_flanks_clear", "wave": &"center_flanks", "kind": &"clear"},
	{"id": &"resolve_offset_rook", "wave": &"offset_passes", "kind": &"priority", "source": &"shield_rook"},
]

@export var comparison_path := Ledger.Path.STOCK
var _ledger: Ledger
var _burst_sequence := 0
var _require_secondary_release := false


func _ready() -> void:
	super._ready()
	if not _waves.validation_errors.is_empty():
		return
	_waves.wave_cleared.connect(func(index: int):
		if _ledger != null:
			_ledger.observe(encounter.waves[index].id, &"clear"))
	_waves.authored_enemy_defeated.connect(func(index: int, id: StringName, _position: Vector2):
		if _ledger != null:
			_ledger.observe(encounter.waves[index].id, &"priority", id))


func _restart_attempt(reproduced: Dictionary) -> void:
	if %SaveRetry.visible:
		return
	var held_before := _physical_secondary_held() or _secondary_held
	_ledger = null
	_burst_sequence = 0
	super._restart_attempt(reproduced)
	_require_secondary_release = held_before or _physical_secondary_held()
	if not fixture_results or _secondary != _specialization_module() or not _launch_snapshot.is_empty() or not _trial_snapshot.is_empty():
		return
	var candidate := Ledger.new()
	var fit := selected_core_fit()
	var selected := comparison_path if fit.is_empty() else CoreFit.secondary_enum(fit.secondary_path)
	var marks: Array[Dictionary] = MARKS
	if not fit.is_empty() and fit.route == CoreFit.COLONY:
		var proof := CoreFit.colony_proofs(colony_qualification_manifest())
		if not proof.get("ok", false): return
		marks = proof.secondary
	if not fit.is_empty() and fit.route == CoreFit.CRIMSON:
		var proof := CoreFit.crimson_proofs(crimson_qualification_manifest())
		if not proof.get("ok", false): return
		marks = proof.secondary
	if not fit.is_empty() and fit.route == CoreFit.HIVE:
		var proof := CoreFit.hive_proofs(hive_qualification_manifest())
		if not proof.get("ok", false): return
		marks = proof.secondary
	if not fit.is_empty() and fit.route == CoreFit.HORIZON:
		var proof := CoreFit.horizon_proofs(horizon_qualification_manifest())
		if not proof.get("ok", false): return
		marks = proof.secondary
	if not fit.is_empty() and fit.route == CoreFit.ARMADA:
		var proof := CoreFit.armada_proofs(armada_qualification_manifest())
		if not proof.get("ok", false): return
		marks = proof.secondary
	if candidate.configure(selected, marks, internal_attempt_seed()):
		_ledger = candidate
		_show_loadout()


func secondary_context() -> Dictionary:
	return {} if _ledger == null else _ledger.launch_context()


func reproduce_secondary_attempt(context: Dictionary) -> bool:
	if _ledger == null or context.get("version") != Ledger.VERSION or context.get("path") != comparison_path:
		return false
	var record: Variant = context.get("attempt")
	return record is Dictionary and reproduce_internal_attempt(record)


func _physics_process(delta: float) -> void:
	if _ledger != null and not _physical_secondary_held():
		_require_secondary_release = false
	super._physics_process(delta)
	if _ledger != null and not _ledger.settle(run.is_alive()).is_empty():
		_show_loadout()


func _notification(what: int) -> void:
	super._notification(what)
	if what == NOTIFICATION_PAUSED and _ledger != null:
		_require_secondary_release = _secondary_held or _physical_secondary_held()


func _physical_secondary_held() -> bool:
	var action := control_action(SECONDARY_FIRE)
	if Input.is_action_pressed(action):
		return true
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			if event.physical_keycode != 0 and Input.is_physical_key_pressed(event.physical_keycode):
				return true
			if event.physical_keycode == 0 and event.keycode != 0 and Input.is_key_pressed(event.keycode):
				return true
		elif event is InputEventMouseButton and Input.is_mouse_button_pressed(event.button_index):
			return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	var action := control_action(SECONDARY_FIRE)
	if _ledger != null and event.is_action(action):
		if event.is_action_released(action) and not _physical_secondary_held():
			_require_secondary_release = false
		elif event.is_action_pressed(action, true) and (event.is_echo() or _require_secondary_release or get_tree().paused):
			return
	super._unhandled_input(event)


func _uses_profiled_missile_burst() -> bool:
	return _ledger != null and _ledger.path() != Ledger.Path.STOCK and _secondary == "missile_burst"


func _launch_missiles() -> void:
	if not _uses_profiled_missile_burst():
		super._launch_missiles()
		return
	# Existing input has already spent the ordinary charge exactly once.
	_pulse_fitting("Secondary")
	if _core_sfx!=null:_core_sfx.play(&"secondary",run.elapsed_time)
	else:$Launch.play()
	var muzzle := global_transform.affine_inverse() * _muzzle.global_transform
	var forward := -muzzle.y.normalized()
	var context := _ledger.launch_context()
	_burst_sequence += 1
	for row in Burst.volley(_ledger.path(), _ledger.rank()):
		var snapshot := {"rank": _ledger.rank(), "path": _ledger.path(), "seed_root": context.attempt.root,
			"angle": row.angle, "speed": row.speed, "payload": Burst.PAYLOAD, "volley": _burst_sequence, "volley_charge_cost": 1}
		_missiles.append(Burst.ProfileShot.new(muzzle.origin, forward.rotated(deg_to_rad(row.angle)), snapshot))


func _specialization_module() -> String:
	return "missile_burst"


func _specialization_title() -> String:
	return "Missile Burst"


func _specialization_paths() -> PackedStringArray:
	return ["Stock", "Precision fan", "Coverage fan"]


func _show_loadout() -> void:
	super._show_loadout()
	if _ledger != null:
		var detail := "%s specialization %d / %d · %s" % [
			_specialization_title(), _ledger.rank(), Ledger.MAX_RANK, _specialization_paths()[_ledger.path()]]
		_loadout_label.tooltip_text = detail
		if private_core_ui():
			_loadout_label.text += "\n%s %d/%d · %s" % [
				_specialization_title(), _ledger.rank(), Ledger.MAX_RANK, _specialization_paths()[_ledger.path()]]
		else:
			_loadout_label.text += "\n" + detail
