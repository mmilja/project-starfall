extends SceneTree

const DRILL := "res://prototype/arena.tscn"
const COMBAT := "res://combat/sortie.tscn"
const FIXTURE := "res://combat/fixture.tscn"
const RunState = preload("res://combat/run_state.gd")
const Sortie = preload("res://combat/sortie.gd")
const CENTER := Vector2(360, 864)
const TICK_SECONDS := 1.0 / 60.0

var _failures: PackedStringArray


func _initialize() -> void:
	_verify.call_deferred()


func _verify() -> void:
	_verify_damage_window()
	root.size = Vector2i(720, 960)
	if change_scene_to_file(DRILL) != OK:
		_fail("The movement drill failed to load")
		return
	await scene_changed
	_tap(KEY_ESCAPE)
	var menu_button := current_scene.get_node("DrillControls").get_node("%CombatButton") as Button
	_check(paused and menu_button.is_visible_in_tree(), "The pause menu offers combat")
	menu_button.pressed.emit()
	await _advance(4)
	var combat := current_scene as Sortie
	if combat == null:
		_fail("Combat did not open from the movement drill")
		return
	_check(not paused and combat.run.lives == 3, "Combat starts unpaused with three lives")
	_check(combat._ship.position == CENTER and is_zero_approx(combat._ship.rotation), "Combat starts centered and aiming up")
	_check(combat.scene_file_path == COMBAT and not combat.fixture_hazards and combat.encounter.waves.size() == 3,
			"The Combat run menu opens the three authored waves")
	if change_scene_to_file(FIXTURE) != OK:
		_fail("The damage fixture failed to load")
		return
	await scene_changed
	combat = current_scene as Sortie

	var life_changes: Array[int] = []
	var defeats: Array[bool] = []
	combat.run.lives_changed.connect(func(lives: int) -> void: life_changes.append(lives))
	combat.run.defeated.connect(func() -> void: defeats.append(true))
	for step in range(150):
		await _tick()
		if combat.run.lives < 3:
			break
	_check(life_changes == [2] and combat._invulnerability_label.visible, "A simultaneous bolt pair costs one life and shows protection")
	_check(is_equal_approx(combat.run.invulnerability_remaining, 1.5), "The hit begins a full 1.5-second protection window")
	await _advance(60)
	_check(life_changes == [2], "The next bolt pair overlaps during protection without taking a life")
	await _advance(60)
	_check(life_changes == [2, 1], "A later bolt pair takes one life after protection expires")
	await _advance(120)
	_check(life_changes == [2, 1, 0] and defeats.size() == 1, "Zero lives ends the run exactly once")
	_check(combat._defeat_menu.visible and not combat._return_button.visible, "Zero lives shows defeat and Retry")

	var stopped_at := combat.run.elapsed_time
	var stopped_position := combat._ship.position
	var stopped_bolts := combat._bolts.map(func(bolt: Sortie.HostileBolt) -> Vector2: return bolt.position)
	_key(KEY_RIGHT, true)
	_key(KEY_SPACE, true)
	await _advance(30)
	var current_bolts := combat._bolts.map(func(bolt: Sortie.HostileBolt) -> Vector2: return bolt.position)
	_check(combat.run.elapsed_time == stopped_at and current_bolts == stopped_bolts, "Defeat freezes the clock and hostile shots")
	_check(combat._ship.position == stopped_position and defeats.size() == 1, "Defeat freezes steering and cannot trigger again")

	combat._retry_button.pressed.emit()
	_check(combat.run.lives == 3 and combat.run.elapsed_time == 0.0, "Retry resets lives and the clock")
	_check(combat.run.invulnerability_remaining == 0.0 and combat._bolts.is_empty(), "Retry clears protection and hostile shots")
	_check(combat._cannon.pulses.is_empty() and not combat._defeat_menu.visible, "Retry clears player shots and closes defeat")
	await _advance(5)
	_check(combat._ship.position == CENTER and combat._cannon.pulses.is_empty(), "Controls held across retry do not leak into the new run")
	_key(KEY_RIGHT, false)
	_key(KEY_SPACE, false)
	await _tick()
	_key(KEY_RIGHT, true)
	_key(KEY_SPACE, true)
	await _advance(33)
	_key(KEY_RIGHT, false)
	_key(KEY_SPACE, false)
	_check(combat._ship.position.distance_to(Vector2(648, 806.4)) < 0.01, "Retry restores steering on the Shallow path")
	_check(not combat._cannon.pulses.is_empty(), "Retry restores the starter pulse cannon")
	await _advance(180)
	_check(combat.run.lives == 3 and defeats.size() == 1, "Moving clear of the lane avoids damage after retry")
	_mouse_target(80.0)
	await _advance(5)
	_check(combat._ship.position.x < 648.0, "The mouse can steer during combat")
	_tap(KEY_R)
	await _advance(5)
	_check(combat._ship.position == CENTER, "R clears the previous mouse destination")

	combat._return_button.pressed.emit()
	await _advance(4)
	_check(current_scene != null and current_scene.scene_file_path == DRILL, "Combat returns to the movement drill")
	for failure in _failures:
		printerr(failure)
	if _failures.is_empty():
		print("Combat menu, simultaneous contacts, invulnerability expiry, defeat, retry, and return passed.")
	quit(int(not _failures.is_empty()))


func _verify_damage_window() -> void:
	var state := RunState.new()
	_check(state.try_take_hit() and state.lives == 2, "One fresh hit costs exactly one life")
	for index in range(89):
		state.advance(TICK_SECONDS)
	_check(not state.try_take_hit() and state.lives == 2, "The 89th tick is still protected")
	state.advance(TICK_SECONDS)
	_check(state.try_take_hit() and state.lives == 1, "Protection expires at the 90th tick")


func _tap(code: Key) -> void:
	_key(code, true)
	_key(code, false)


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _advance(count: int) -> void:
	for step in range(count):
		await _tick()


func _mouse_target(x: float) -> void:
	var event := InputEventMouseMotion.new()
	event.position = Vector2(x, 500.0)
	event.global_position = event.position
	event.relative = Vector2.LEFT
	event.screen_relative = Vector2.LEFT
	root.push_input(event)


func _tick() -> void:
	await physics_frame
	await process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _fail(message: String) -> void:
	printerr(message)
	quit(1)
