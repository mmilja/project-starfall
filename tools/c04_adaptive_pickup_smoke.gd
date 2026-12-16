extends SceneTree

const Sortie = preload("res://combat/sortie.gd")
const RunState = preload("res://combat/run_state.gd")
const WaveDirector = preload("res://combat/wave_director.gd")
var _combat: Sortie
var _failures: PackedStringArray

func _initialize() -> void:
	_verify.call_deferred()

const Fixture := preload("res://combat/c04_adaptive_pickup_fixture.tscn")
const Drop := preload("res://combat/adaptive_recovery.gd")
const STEP := 1.0 / 60.0
const LEAD := &"orbital.scout.lead"
const TAIL := &"orbital.scout.tail"


func _verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	store.profile = store.fresh_profile()
	var banked: Dictionary = store.profile.duplicate(true)
	var scene := Fixture.instantiate() as Sortie
	for player in scene.find_children("*", "AudioStreamPlayer", true, false):
		player.stream = null
	change_scene_to_node(scene)
	await scene_changed
	_combat = scene
	_check(scene._adaptive_pickup != null and not "lives" in scene.run and scene.run.primary_tier_cap == 10, "C04 guarded actual Orbital pilot")
	if scene._adaptive_pickup == null:
		quit(1)
		return

	for mouse in [false, true]:
		scene.retry()
		await _until(0.7)
		await _steer_to(286.0, mouse)
		await _hold_fire(0.35, mouse)
		for _frame in 60:
			if not offers(LEAD).is_empty():
				break
			await _tick()
		_check(_enemy(&"first_left") == null and offers(LEAD).size() == 1, "Actual primary kill of nominated scout (%s)" % ("mouse" if mouse else "keyboard"))
		if offers(LEAD).is_empty():
			continue
		var offer: Dictionary = offers(LEAD)[0]
		_check(offer.proof == &"kill" and offer.outcome == Drop.Outcome.OFFERED and scene.run.primary_tier == 3, "Kill offers a falling item, no instant grant")
		await _steer_to(offer.position.x, mouse)
		for _frame in 100:
			if not scene._range.has_adaptive_offer():
				break
			await _tick()
		_check(scene.run.primary_tier == 4 and removed(LEAD, &"collected"), "Reach real pickup with chosen steering input")

	scene.set_physics_process(false)
	scene.retry()
	scene._ship.set_physics_process(false)
	set_ship_x(72.0)
	step(50)
	kill(&"first_left")
	step(1)
	_check(offers(LEAD).size() == 1 and scene._range.has_adaptive_offer(), "Actual marked kill creates one replayable seeded offer")
	step(135)
	_check(not scene._range.has_adaptive_offer() and scene.run.primary_tier == 3 and removed(LEAD, &"missed"), "Physical miss expires off-field without aid")
	# Let the other real scouts depart; only the declared fallback can roll.
	for _frame in 1850:
		if scene._waves.wave_index > 0:
			break
		step(1)
	_check(scene._waves.wave_index == 1 and offers(TAIL).size() == 1, "Actual scout departures clear and trigger exactly one fallback")
	if not offers(TAIL).is_empty():
		_check(offers(TAIL)[0].proof == &"clear" and offers(TAIL)[0].offer_wave == 1 and scene._range._pickups.size() == 1, "Boundary fallback survives into new wave and suppresses unconditional Legacy weapon pickup")

	scene.retry()
	scene._ship.set_physics_process(false)
	set_ship_x(72.0)
	step(700)
	kill(&"first_left")
	kill(&"second_right")
	step(1)
	_check(offers(LEAD).size() == 1 and offers(TAIL).size() == 1 and offers(TAIL)[0].outcome == Drop.Outcome.PENDING, "Stable token order and one pending upgrade across two genuine kill proofs")
	kill(&"first_right")
	kill(&"second_left")
	step(1)
	_check(scene._waves.wave_index == 1 and offers(TAIL).size() == 1 and removed(LEAD, &"wave_clear") and not scene._range.has_adaptive_offer(), "Clears don't hold for pickup; suppressed kill cannot reroll on fallback")

	scene.retry()
	scene._ship.set_physics_process(false)
	step(50)
	scene._launch_terminal_bolt(scene._ship.position, Vector2.DOWN)
	kill(&"first_left")
	step(1)
	_check(offers(LEAD).size() == 1 and offers(LEAD)[0].effective_rank == 2 and scene.run.primary_tier == 2, "Same-step loot roll uses rank after actual accepted hit")
	var pending: Variant = scene._range._pickups.front() if scene._range.has_adaptive_offer() else null
	_check(pending != null, "Real post-hit offer remains available")
	if pending != null:
		step(34)
		scene.run.primary_tier = 1
		pending.position = scene._ship.position
		scene._launch_terminal_bolt(scene._ship.position, Vector2.DOWN)
		step(1)
		_check(not scene.run.is_alive() and scene.run.primary_tier == 1 and removed(LEAD, &"fatal") and not scene._range.has_adaptive_offer(), "Fatal physical bolt beats overlapping adaptive item and discards it")
	scene.retry()
	scene._ship.set_physics_process(false)
	step(50)
	scene.run.primary_tier = 1
	scene._launch_terminal_bolt(scene._ship.position, Vector2.DOWN)
	kill(&"first_left")
	step(1)
	_check(offers(LEAD).size() == 1 and offers(LEAD)[0].outcome == Drop.Outcome.DEAD and not scene._range.has_adaptive_offer(), "Fatal same-step kill discards queued roll")
	scene.retry()
	scene._ship.set_physics_process(false)
	set_ship_x(72.0)
	for _frame in 1850:
		if scene._waves.wave_index > 0:
			break
		step(1)
	# Expire the opening fallback by missing it physically, then take two
	# separate accepted bolt hits before the nominated Rook Lane kills.
	step(135)
	scene._launch_terminal_bolt(scene._ship.position, Vector2.DOWN)
	step(1)
	step(34)
	scene._launch_terminal_bolt(scene._ship.position, Vector2.DOWN)
	step(1)
	_check(scene.run.primary_tier == 1 and scene.run.is_alive(), "Spaced actual damage reaches critical T1")
	step(275)
	kill(&"rook_escort")
	kill(&"center_diver")
	step(1)
	var escort := offers(&"orbital.rook.escort")
	var diver := offers(&"orbital.rook.diver")
	_check(escort.size() == 1 and diver.size() == 1 and escort[0].outcome == Drop.Outcome.MISSED and diver[0].outcome == Drop.Outcome.MISSED and diver[0].dry_after == 1 and escort[0].dry_after == 2, "Two actual eligible misses while below target")
	kill(&"rook_carrier")
	step(1)
	_check(scene._waves.wave_index == 2 and scene.run.pending_unlocks.has(&"plasma_spreader"), "Actual independent carrier recovery survives adaptive roll binding")
	step(110)
	kill(&"cross_right")
	step(1)
	var pity := offers(&"orbital.dives.right")
	_check(pity.size() == 1 and pity[0].forced and scene._range.has_adaptive_offer() and scene.run.primary_tier == 1, "Next actual nominated kill offers T1 pity pickup")
	if pity.size() == 1:
		set_ship_x(pity[0].position.x)
		step(90)
		_check(scene.run.primary_tier == 2 and removed(&"orbital.dives.right", &"collected"), "Pity aids only after actual collection")

	scene.retry()
	_check(scene._adaptive_pickup.trace.is_empty() and not scene._range.has_adaptive_offer() and scene.run.primary_tier == 3, "Internal fixed sample Retry resets all state")
	_check(store.profile == banked, "Pilot makes no save changes")
	for failure in _failures:
		printerr(failure)
	if _failures.is_empty():
		print("C04 adaptive pickup pilot: actual Orbital kill/clear/collection, expiry and fatal order passed")
	await _finish_progression()


func step(count: int) -> void:
	for _index in range(count):
		_combat._physics_process(STEP)


func set_ship_x(x: float) -> void:
	_combat._ship.position.x = x
	_combat._previous_ship_position = _combat._ship.position


func kill(id: StringName) -> void:
	var enemy := _enemy(id)
	_check(enemy != null, "Authored live actor present: %s" % id)
	if enemy != null:
		_combat._waves.damage(enemy, 100)


func offers(id: StringName) -> Array:
	return _combat._adaptive_pickup.trace.filter(func(row: Dictionary) -> bool: return row.id == id and row.has("outcome"))


func removed(id: StringName, reason: StringName) -> bool:
	return _combat._adaptive_pickup.trace.any(func(row: Dictionary) -> bool: return row.id == id and row.get("removed") == reason)


func _until(seconds: float) -> void:
	for _frame in 2100:
		if _combat.run.elapsed_time + RunState.TIME_EPSILON >= seconds or not _combat.run.is_alive():
			return
		await _tick()


func _enemy(id: StringName) -> WaveDirector.LiveEnemy:
	for enemy in _combat._waves.live_enemies:
		if enemy.spawn.id == id:
			return enemy
	return null


func _steer_to(x: float, mouse: bool) -> void:
	if absf(_combat._ship.position.x - x) <= 0.02:
		return
	if mouse:
		var event := InputEventMouseMotion.new()
		event.position = root.get_final_transform() * (_combat.get_global_transform_with_canvas() * Vector2(x, 500.0))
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


func _finish_progression() -> void:
	current_scene.queue_free()
	# Allow active sortie voices to drain before the engine releases audio resources.
	var deadline := Time.get_ticks_msec() + 350
	while Time.get_ticks_msec() < deadline:
		await process_frame
	quit(int(not _failures.is_empty()))
