extends "res://combat/e01_missile_specialization_fixture.gd"

const RailProfiles := preload("res://shared/rail_capacitor_profile.gd")
const RAIL_PATHS := [RailProfiles.STOCK, RailProfiles.PRECISION, RailProfiles.TIMING]
var _pending_rail: RailShot
var _rail_fire_at := 0.0

func _specialization_module() -> String:
	return "rail_capacitor"

func _specialization_title() -> String:
	return "Rail Capacitor"

func _specialization_paths() -> PackedStringArray:
	return ["Stock", "Rapid line", "Deliberate alignment"]

func _restart_attempt(reproduced: Dictionary) -> void:
	if %SaveRetry.visible:
		return
	_pending_rail = null
	_rail_fire_at = 0.0
	super._restart_attempt(reproduced)

func _unhandled_input(event: InputEvent) -> void:
	if _pending_rail != null and event.is_action_pressed(control_action(SECONDARY_FIRE), true):
		_require_secondary_release = true
		_secondary_held = true
		return
	super._unhandled_input(event)

func _launch_missiles() -> void:
	if _ledger == null or _secondary != _specialization_module():
		super._launch_missiles()
		return
	# Ordinary base input has spent one charge, even for a delayed launch.
	var muzzle := global_transform.affine_inverse() * _muzzle.global_transform
	var info := RailProfiles.profile(RAIL_PATHS[_ledger.path()], _ledger.rank()).duplicate()
	info["seed_root"] = _ledger.launch_context().attempt.root
	info["payload"] = MISSILE_DAMAGE
	info["charge_cost"] = 1
	info["origin"] = muzzle.origin
	info["heading"] = -muzzle.y.normalized()
	info["accepted_at"] = run.elapsed_time
	var shot := RailShot.new(info.origin, info.heading, info)
	_pulse_fitting("Secondary")
	if info.lead > 0.0:
		_pending_rail = shot
		_rail_fire_at = run.elapsed_time + info.lead
	else:
		if _ledger.path() == Ledger.Path.STOCK:
			_append_secondary_shot(shot)
		else:
			_missiles.append(shot)
		if _core_sfx!=null:_core_sfx.play(&"secondary",run.elapsed_time)
		else:$Launch.play()

func _advance_contact_shots(travel: float, bounds: Rect2, delta := 0.0) -> void:
	if _pending_rail != null and run.is_alive() and run.elapsed_time >= _rail_fire_at:
		var step_seconds := travel / MISSILE_SPEED
		_pending_rail.first_step_fraction = clampf((run.elapsed_time - _rail_fire_at) / step_seconds, 0.0, 1.0) if step_seconds > 0.0 else 0.0
		_missiles.append(_pending_rail)
		_pending_rail = null
		if _core_sfx!=null:_core_sfx.play(&"secondary",run.elapsed_time)
		else:$Launch.play()
	super._advance_contact_shots(travel, bounds, delta)

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not run.is_alive() or (_terminal != null and _terminal.outcome != Terminal.Outcome.FIGHTING):
		_pending_rail = null

func pending_line() -> PackedVector2Array:
	if _pending_rail == null or not run.is_alive() or get_tree().paused:
		return PackedVector2Array()
	var shot := _pending_rail
	return PackedVector2Array([shot.position,
		shot.position + shot.direction * RailProfiles.edge_distance(shot.position, shot.direction, field_rect)])

func _draw() -> void:
	super._draw()
	var line := pending_line()
	if line.size() != 2:
		return
	draw_dashed_line(line[0], line[1], Color.BLACK, 5.0, 20.0)
	draw_dashed_line(line[0], line[1], Color("d2f3ff"), 2.0, 20.0)
	draw_circle(line[0], 5.0, Color("d2f3ff"), false, 2.0)
