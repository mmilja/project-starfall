extends SceneTree

const Sortie = preload("res://combat/sortie.gd")
const RunState = preload("res://combat/run_state.gd")
const Shield = preload("res://combat/active_shield.gd")

var _combat: Sortie
var _failures: PackedStringArray


func _initialize() -> void:
	_verify.call_deferred()


func _verify() -> void:
	_verify_energy_and_timing()
	root.size = Vector2i(720, 960)
	if change_scene_to_file("res://combat/fixture.tscn") != OK:
		printerr("Combat scene did not load")
		quit(1)
		return
	await scene_changed
	_combat = current_scene as Sortie
	await _verify_reflection()
	await _verify_absorption_and_recharge()
	await _verify_shield_pickup()
	await _verify_heavy_hit_and_retry()

	for failure in _failures:
		printerr(failure)
	if _failures.is_empty():
		print("Shield timing, both bindings, absorption, reflected kill credit, heavy bypass, and retry passed.")
	quit(int(not _failures.is_empty()))


func _verify_energy_and_timing() -> void:
	var run := RunState.new()
	var shield := Shield.new(run)
	run.set_shield_energy(60.0)
	shield.set_held(true)
	_step_shield(run, shield, 0.03)
	shield.set_held(false)
	_step_shield(run, shield, 0.089)
	_check(shield.mode() == Shield.Mode.REFLECT, "A quick tap reflects through 119 ms")
	_step_shield(run, shield, 0.001)
	_check(shield.mode() == Shield.Mode.OFF and is_equal_approx(run.shield_energy, 54.0),
			"Tap reflection lasts exactly 120 ms and drains energy for the opening")
	_step_shield(run, shield, 0.909)
	_check(is_equal_approx(run.shield_energy, 54.0), "Recharge has not started before one second from release")
	_step_shield(run, shield, 0.201)
	_check(is_equal_approx(run.shield_energy, 59.0), "Released shield recovers 25 energy per second after the delay")

	run.reset()
	shield.reset(false)
	shield.set_held(true)
	_step_shield(run, shield, 1.99)
	_check(shield.mode() == Shield.Mode.ABSORB and is_equal_approx(run.shield_energy, 0.5),
			"A full shield is still active just before two seconds")
	_step_shield(run, shield, 0.01)
	_check(shield.mode() == Shield.Mode.OFF and shield.needs_release() and run.shield_energy == 0.0,
			"Two seconds of holding depletes a full shield and requires release")
	_step_shield(run, shield, 2.0)
	_check(run.shield_energy == 0.0, "A held depleted shield cannot recharge")
	run.collect_pickup(RunState.Pickup.SHIELD)
	_check(shield.mode() == Shield.Mode.OFF and run.shield_energy == 35.0, "A pickup cannot reactivate a held depleted shield")
	shield.set_held(false)
	shield.set_held(true)
	_check(shield.mode() == Shield.Mode.REFLECT, "A released and replenished shield can activate again")
	_step_shield(run, shield, 0.12)
	var before_absorb := run.shield_energy
	_check(shield.intercept() == Shield.Mode.ABSORB and is_equal_approx(run.shield_energy, before_absorb - 12.0),
			"Holding past the opening absorbs and pays the additional impact cost")


func _verify_reflection() -> void:
	_pointer(365)
	await _until(1.98)
	_key(KEY_SHIFT, true)
	_right(true)
	_key(KEY_SHIFT, false)
	_check(_combat._shield.mode() == Shield.Mode.REFLECT, "The shield opens with Shift and accepts overlapping bindings")
	_right(false)
	await _until(2.07)
	_check(_combat._reflected.size() == 2 and _combat.run.lives == 3, "A timed tap reflects both incoming bolts before they touch the hull")
	var x_positions: Array[int] = []
	for shot in _combat._reflected:
		x_positions.append(roundi(shot.position.x))
		_check(shot.direction == Vector2.UP, "A reflected bolt reverses its incoming heading")
	x_positions.sort()
	_check(x_positions == [351, 369], "Reflected bolts retain their own flight lines")
	_pointer(150.0)
	await _until(3.25)
	_check(_combat.run.score == RunState.ENEMY_KILL_POINTS and _combat.run.lives == 3,
			"Both reflected bolts can reach the drone, and its kill scores once")


func _verify_absorption_and_recharge() -> void:
	_restart()
	await _until(1.8)
	_right(true)
	await _until(2.0)
	_key(KEY_SHIFT, true)
	_right(false)
	_check(_combat._shield.mode() == Shield.Mode.ABSORB, "Changing held bindings does not reopen the reflection window")
	await _until(2.18)
	var released_at := _combat.run.elapsed_time
	var energy := _combat.run.shield_energy
	var expected := 100.0 - (released_at - 1.8) * 50.0 - 24.0
	_check(_combat.run.lives == 3 and _combat._reflected.is_empty() and absf(energy - expected) < 0.01,
			"Held shield absorbs both bolts and pays for both impacts")
	_key(KEY_SHIFT, false)
	_pointer(150.0)
	await _until(released_at + 1.0)
	_check(absf(_combat.run.shield_energy - energy) < 0.01, "Release waits a full second to recharge")
	await _until(released_at + 1.4)
	_check(absf(_combat.run.shield_energy - (energy + 10.0)) < 0.01, "Live shield meter recharges after the delay")


func _verify_shield_pickup() -> void:
	_restart()
	_pointer(180.0)
	await _until(6.42)
	_pointer(360.0)
	await _until(6.79)
	_combat.run.set_shield_energy(40.0)
	var activated_at := _combat.run.elapsed_time
	_right(true)
	await _until(6.95)
	var expected := 75.0 - (_combat.run.elapsed_time - activated_at) * 50.0
	_check(absf(_combat.run.shield_energy - expected) < 0.01, "The live shield pickup replenishes the active meter")
	_right(false)


func _verify_heavy_hit_and_retry() -> void:
	_restart()
	_pointer(540.0)
	await _until(3.61)
	_check(_combat._bolts.any(func(bolt: Sortie.HostileBolt) -> bool: return not bolt.shieldable),
			"The fixture launches its distinct heavy bolt")
	_key(KEY_SHIFT, true)
	await _until(3.71)
	_check(_combat._shield.mode() == Shield.Mode.REFLECT and _combat.run.lives == 2
			and _combat._reflected.is_empty(), "A heavy bolt bypasses even the reflection opening")
	_restart()
	await _until(0.08)
	_check(_combat._shield.mode() == Shield.Mode.OFF and _combat.run.shield_energy == 100.0
			and not _combat._heavy_launched, "Retry resets energy, attacks, and any held shield input")
	_key(KEY_SHIFT, false)
	_key(KEY_SHIFT, true)
	_check(_combat._shield.mode() == Shield.Mode.REFLECT, "Fresh input activates the shield after retry")
	_key(KEY_SHIFT, false)


func _step_shield(run: RunState, shield: Shield, delta: float) -> void:
	run.advance(delta)
	shield.advance(delta)


func _restart() -> void:
	_key(KEY_R, true)
	_key(KEY_R, false)


func _pointer(x: float) -> void:
	var event := InputEventMouseMotion.new()
	event.position = Vector2(x, 500.0)
	event.global_position = event.position
	event.relative = Vector2.RIGHT
	event.screen_relative = Vector2.RIGHT
	root.push_input(event)


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _right(pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = Vector2(360, 500)
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _until(seconds: float) -> void:
	for step in range(440):
		if _combat.run.elapsed_time + RunState.TIME_EPSILON >= seconds or _combat.run.lives == 0:
			return
		await physics_frame
		await process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
