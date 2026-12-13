extends SceneTree

const Sortie = preload("res://combat/sortie.gd")
const RunState = preload("res://combat/run_state.gd")
const WEAPON := RunState.Pickup.WEAPON
const MISSILE := RunState.Pickup.MISSILE
const SHIELD := RunState.Pickup.SHIELD

var _combat: Sortie
var _failures: PackedStringArray


func _initialize() -> void:
	_verify.call_deferred()


func _verify() -> void:
	_verify_resources_and_scoring()
	root.size = Vector2i(720, 960)
	if change_scene_to_file("res://combat/fixture.tscn") != OK:
		printerr("Combat scene did not load")
		quit(1)
		return
	await scene_changed
	_combat = current_scene as Sortie

	_key(KEY_X, true)
	_middle(true)
	_check(_combat.run.missile_charges == 1 and _combat._missiles.size() == 3,
			"Holding both secondary bindings launches only one three-missile burst")
	if _combat._missiles.size() == 3:
		var forward := Vector2.UP.rotated(_combat._ship.rotation)
		for index in range(3):
			var angle := rad_to_deg(forward.angle_to(_combat._missiles[index].direction))
			_check(absf(angle - (index - 1) * 6.0) < 0.01, "Missiles fan around the ship's facing")
	_key(KEY_X, false)
	_key(KEY_X, true)
	_check(_combat.run.missile_charges == 1, "One held binding prevents a duplicate burst")
	_key(KEY_X, false)
	_middle(false)
	_middle(true)
	_middle(false)
	_check(_combat.run.missile_charges == 0 and _combat._missiles.size() == 6,
			"A fresh middle click launches a second burst")
	_key(KEY_X, true)
	_key(KEY_X, false)
	_check(_combat.run.missile_charges == 0 and _combat._missiles.size() == 6, "Zero charges cannot launch missiles")

	await _until(1.0)
	_check(_combat.run.score == RunState.ENEMY_KILL_POINTS, "Two bursts on one drone score the kill once")
	_pointer(130.0)
	await _until(1.95)
	_check(_combat.run.primary_tier == 2, "First scheduled weapon pickup raises the tier")
	await _check_volley(2)
	await _until(3.2)
	_check(_combat.run.primary_tier == 3, "Second scheduled weapon pickup reaches tier three")
	await _check_volley(3)
	await _until(4.5)
	_check(_combat.run.primary_tier == 3 and _combat.run.score == 150, "Third weapon pickup awards the cap bonus once")

	_pointer(590.0)
	await _until(5.5)
	_key(KEY_SPACE, true)
	await _until(6.35)
	_key(KEY_SPACE, false)
	_check(_combat.run.missile_charges == 1, "Scheduled missile pickup restores one spent charge")
	_check(_combat.run.score == 500, "Destroying the second drone adds one kill and one clear award")

	_combat.run.shield_energy = 80.0
	_pointer(360.0)
	await _until(6.98)
	_check(_combat.run.shield_energy == 100.0, "Scheduled shield pickup restores energy up to its cap")
	await _until(7.16)
	_check(_combat.run.lives == 2 and _combat.run.primary_tier == 2, "A real hit removes one life and one tier")
	await _until(8.16)
	_check(_combat.run.lives == 2 and _combat.run.primary_tier == 2, "Invulnerable overlap preserves lives and tier")

	_key(KEY_X, true)
	_key(KEY_R, true)
	_key(KEY_R, false)
	await _until(0.1)
	_check(_combat.run.primary_tier == 1 and _combat.run.missile_charges == 2
			and _combat.run.shield_energy == 100.0 and _combat.run.score == 0, "Retry resets all temporary resources and score")
	_check(_combat._missiles.is_empty() and _combat._range._pickups.is_empty(),
			"Retry clears shots, held secondary input, and the pickup schedule")
	_key(KEY_X, false)
	_key(KEY_X, true)
	_key(KEY_X, false)
	await _until(1.0)
	_check(_combat.run.score == RunState.ENEMY_KILL_POINTS, "Retry restores targets and resets the kill ledger")
	await _until(7.0)
	_check(_combat._defeat_menu.visible and _combat._final_score.text.get_slice("\n", 0) == "Score 100" and "Life lost: " in _combat._final_score.text, "Defeat shows exact current-run score and resolved loss reason")

	for failure in _failures:
		printerr(failure)
	if _failures.is_empty():
		print("Primary tiers, both missile bindings, scheduled pickups, single-credit scoring, and retry passed.")
	quit(int(not _failures.is_empty()))


func _verify_resources_and_scoring() -> void:
	var state := RunState.new()
	state.try_take_hit()
	_check(state.primary_tier == 1, "Tier loss stops at tier one")
	state.collect_pickup(MISSILE)
	_check(state.missile_charges == 2, "Missile pickup cannot exceed the charge cap")
	state.shield_energy = 10.0
	state.collect_pickup(SHIELD)
	_check(state.shield_energy == 45.0, "Shield pickup restores the configured amount")
	state.record_enemy_kill(7)
	state.record_enemy_kill(7)
	state.record_wave_clear(7)
	state.record_wave_clear(7)
	_check(state.score == 350, "A kill and clear use separate ledgers and each scores once")


func _check_volley(tier: int) -> void:
	_key(KEY_SPACE, true)
	await _tick()
	_key(KEY_SPACE, false)
	var shots := _combat._cannon.pulses
	_check(shots.size() == tier, "Pulse tier %d launches %d shots" % [tier, tier])
	if shots.size() == tier:
		var forward := Vector2.UP.rotated(_combat._ship.rotation)
		for shot in shots:
			_check(shot.direction.distance_to(forward) < 0.01, "Pulse volley follows the current muzzle normal")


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


func _middle(pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = Vector2(360, 500)
	event.button_index = MOUSE_BUTTON_MIDDLE
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _until(seconds: float) -> void:
	for step in range(440):
		if _combat.run.elapsed_time + RunState.TIME_EPSILON >= seconds or _combat.run.lives == 0:
			return
		await _tick()


func _tick() -> void:
	await physics_frame
	await process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
