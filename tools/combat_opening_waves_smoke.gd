extends SceneTree

const Sortie = preload("res://combat/sortie.gd")
const RunState = preload("res://combat/run_state.gd")
const PLASMA := &"plasma_spreader"
const ACCELERATOR := &"engine_accelerator"

var _combat: Sortie
var _failures: PackedStringArray


func _initialize() -> void:
	_verify.call_deferred()


func _verify() -> void:
	root.size = Vector2i(720, 960)
	if change_scene_to_file("res://combat/sortie.tscn") != OK:
		printerr("Orbital Defense failed to load")
		quit(1)
		return
	await scene_changed
	_combat = current_scene as Sortie
	_check(_combat._waves.validation_errors.is_empty(), "The authored encounter passes resource validation")
	if not _combat._waves.validation_errors.is_empty():
		quit(1)
		return
	await _play_opening(true)
	_restart()
	await _play_opening(false)
	_restart()
	await _verify_needle_contact()
	_verify_recovery_lifecycle()

	for failure in _failures:
		printerr(failure)
	if _failures.is_empty():
		print("Opening waves, both steering inputs, authored attacks, required carriers, and pending recovery passed.")
	quit(int(not _failures.is_empty()))


func _play_opening(mouse: bool) -> void:
	var input := "Mouse" if mouse else "Keyboard"
	await _until(1.0)
	_check(_combat._waves.live_enemies.size() == 2, input + " sees the first Needle group")
	await _until(12.0)
	_check(_combat._waves.live_enemies.size() == 4 and _combat.run.lives == 3,
			input + " sees both staggered groups and can stay clear in the center")
	await _wait_for_wave(1)
	var wave_two := _combat.run.elapsed_time
	_check(_combat.run.score == RunState.WAVE_CLEAR_POINTS, "Needle exits clear wave one without kill points")
	_check(_combat._range._pickups.any(func(pickup) -> bool: return pickup.kind == RunState.Pickup.WEAPON),
			"Wave one clear launches its scripted weapon pickup")
	if mouse:
		await _until(wave_two + 1.4)
		_check(_combat.run.primary_tier == 2, "The clear pickup reaches the ship at center")
	else:
		await _steer_to(590.0, false)
		_check(_combat.run.primary_tier == 1, "The keyboard run enters wave two with its starter tier")
	await _until(wave_two + 8.3)
	_check(_combat._bolts.any(func(bolt: Sortie.HostileBolt) -> bool: return absf(bolt.position.x - 438.0) < 10.0),
			"The Rook carrier fires a shieldable lane from its position")
	_check(_combat._bolts.any(func(bolt: Sortie.HostileBolt) -> bool: return absf(bolt.position.x - 275.0) < 10.0),
			"The Rook escort fires a separate lane")
	await _steer_to(590.0, mouse)
	await _hold_fire(1.5, mouse)
	_check(_combat.run.pending_unlocks.keys() == [PLASMA] and _combat._waves.wave_index == 1,
			input + " can defeat the Rook carrier while the remaining enemies gate the clear")
	await _wait_for_wave(2)
	var wave_three := _combat.run.elapsed_time
	await _steer_to(360.0, mouse)
	await _until(wave_three + 24.2)
	_check(_combat._waves.live_enemies.size() == 1 and _combat._waves.wave_index == 2,
			"The staggered Needles exit and the required carrier holds the wave")
	if _combat._waves.live_enemies.size() == 1:
		var carrier := _combat._waves.live_enemies[0]
		_check(carrier.required and carrier.position == Vector2(290, 310), "The Needle carrier holds a reachable endpoint")
	await _steer_to(116.0, mouse)
	await _hold_fire(1.0, mouse)
	_check(_combat._waves.wave_index == 3 and _combat._wave_label.text == "Opening waves cleared",
			input + " can defeat the Needle carrier and clear wave three")
	_check(_combat.run.pending_unlocks.keys() == [PLASMA, ACCELERATOR] and _combat.run.score == 950,
			input + " earns one pending recovery per carrier and one clear per wave")
	_check(_combat.run.lives == 3, input + " can take the tested safe route without losing a life")
	print("%s cleared the opening waves. Lives %d, score %d, recoveries %s." % [
		input, _combat.run.lives, _combat.run.score, _combat.run.pending_unlocks.values(),
	])


func _verify_needle_contact() -> void:
	await _steer_to(188.0, true)
	await _until(11.0)
	_key(KEY_SHIFT, true)
	await _until(12.55)
	_key(KEY_SHIFT, false)
	_check(_combat.run.lives == 2 and _combat._waves.wave_index == 0 and _combat._reflected.is_empty(),
			"A Needle dive makes one unshieldable hull contact")
	_restart()
	_check(_combat.run.lives == 3 and _combat.run.pending_unlocks.is_empty(), "Retry starts a new recovery ledger")


func _verify_recovery_lifecycle() -> void:
	var run := RunState.new()
	run.record_recovery(PLASMA, "Plasma Spreader")
	run.record_recovery(PLASMA, "Plasma Spreader")
	_check(run.pending_unlocks.size() == 1, "Duplicate recovery events are ignored")
	for life in range(RunState.STARTING_LIVES):
		run.try_take_hit()
		run.advance(RunState.INVULNERABILITY_SECONDS)
	_check(run.lives == 0 and run.pending_unlocks.is_empty(), "Defeat discards the pending recovery ledger")


func _steer_to(x: float, mouse: bool) -> void:
	if absf(_combat._ship.position.x - x) <= 0.02:
		return
	if mouse:
		var event := InputEventMouseMotion.new()
		event.position = Vector2(x, 500.0)
		event.global_position = event.position
		event.relative = Vector2.RIGHT
		event.screen_relative = Vector2.RIGHT
		root.push_input(event)
		for step in range(72):
			await _tick()
			if absf(_combat._ship.position.x - x) <= 0.02:
				return
	else:
		var direction := signf(x - _combat._ship.position.x)
		var code := KEY_RIGHT if direction > 0 else KEY_LEFT
		_key(code, true)
		for step in range(72):
			await _tick()
			if direction * (x - _combat._ship.position.x) <= 0.02:
				_key(code, false)
				return
		_key(code, false)
	_check(false, "Steering did not reach x = %d" % x)


func _hold_fire(seconds: float, mouse: bool) -> void:
	_fire(true, mouse)
	await _until(_combat.run.elapsed_time + seconds)
	_fire(false, mouse)


func _fire(pressed: bool, mouse: bool) -> void:
	if not mouse:
		_key(KEY_SPACE, pressed)
		return
	var event := InputEventMouseButton.new()
	event.position = Vector2(400, 500)
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _wait_for_wave(index: int) -> void:
	for step in range(2100):
		if _combat._waves.wave_index >= index or _combat.run.lives == 0:
			break
		await _tick()
	_check(_combat._waves.wave_index == index, "The encounter did not advance to wave %d" % (index + 1))


func _until(seconds: float) -> void:
	for step in range(2100):
		if _combat.run.elapsed_time + RunState.TIME_EPSILON >= seconds or _combat.run.lives == 0:
			return
		await _tick()


func _restart() -> void:
	_key(KEY_R, true)
	_key(KEY_R, false)


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tick() -> void:
	await physics_frame
	await process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
