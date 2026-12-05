extends SceneTree

# Run from the repository root with Godot 4.7.2.
# godot --headless --path game --fixed-fps 60 --script "$(pwd)/tools/phase_a_trials.gd"
const Arena = preload("res://prototype/arena.tscn")
const FlightPath = preload("res://prototype/flight_path.gd")
const Vanguard = preload("res://prototype/vanguard.gd")
const PracticeRange = preload("res://prototype/practice_range.gd")

const PROFILES := ["Flat", "Shallow", "Deep"]
const AIM_POSITIONS := [[290, 360, 430], [116, 360, 604], [648, 360, 72]]
const TRIALS := [
	[FlightPath.Profile.FLAT, true], [FlightPath.Profile.SHALLOW, false],
	[FlightPath.Profile.DEEP, true], [FlightPath.Profile.FLAT, false],
	[FlightPath.Profile.SHALLOW, true], [FlightPath.Profile.DEEP, false],
]

var _arena: Node2D
var _ship: Vanguard
var _range: PracticeRange
var _mouse := false
var _failures: PackedStringArray


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(720, 960)
	await _tick()
	var baseline := {}
	for trial in TRIALS:
		var profile: FlightPath.Profile = trial[0]
		var mouse: bool = trial[1]
		var results := await _run_trial(profile, mouse)
		baseline[_trial_name(profile, mouse)] = results
		print(JSON.stringify(results))

	var reverse_order := TRIALS.duplicate()
	reverse_order.reverse()
	for trial in reverse_order:
		var profile: FlightPath.Profile = trial[0]
		var mouse: bool = trial[1]
		var replay := await _run_trial(profile, mouse)
		_check(replay == baseline[_trial_name(profile, mouse)], "Reversed order changed the trial result")

	for failure in _failures:
		printerr(failure)
	if _failures.is_empty():
		print("All six conditions repeated with identical results in reverse order.")
	quit(int(not _failures.is_empty()))


func _run_trial(profile: FlightPath.Profile, mouse: bool) -> Dictionary:
	_spawn(profile, mouse)
	await _steer_to(648.0)
	_check(absf(_ship.position.x - 648.0) < 0.01, "Warm-up failed to reach the right flank")
	_spawn(profile, mouse)

	var aim := _range.beat_results[PracticeRange.Beat.AIM]
	await _aim(profile, aim)
	if _range.beat_results.size() != 2:
		_check(false, "Aim did not transition into Dodge")
		return {}

	await _steer_to(180.0)
	await _wait_until(0.75)
	await _steer_to(360.0)
	await _wait_until(2.55)
	await _steer_to(540.0)
	await _wait_until(5.0)
	await _steer_to(420.0)
	await _finish_beat(PracticeRange.Beat.DODGE)
	if _range.beat_results.size() != 3:
		_check(false, "Dodge did not transition into the combined beat")
		return {}

	var dodge := _range.beat_results[PracticeRange.Beat.DODGE]
	var combined := _range.beat_results[PracticeRange.Beat.COMBINED]
	await _aim(profile, combined)
	await _steer_to(648.0 if _ship.position.x > 360.0 else 72.0)
	await _finish_beat(PracticeRange.Beat.COMBINED)

	_check(aim.hit_count() == 3 and combined.hit_count() == 3, "An aiming target was missed")
	_check(dodge.contact_count() == 0, "The dodge-only route incurred contact")
	_check(_ship.used_mouse == mouse and _ship.used_keyboard != mouse, "Trial used the wrong steering device")
	return {
		"profile": PROFILES[profile],
		"device": "Mouse" if mouse else "Keyboard",
		"aim_hit_seconds": _hit_times(aim),
		"combined_hit_seconds": _hit_times(combined),
		"dodge_contacts": dodge.contact_count(),
		"combined_contacts": combined.contact_count(),
		"elapsed_seconds": snappedf(_range.elapsed_time, 0.01),
	}


func _spawn(profile: FlightPath.Profile, mouse: bool) -> void:
	if is_instance_valid(_arena):
		_arena.free()
	_mouse = mouse
	_arena = Arena.instantiate()
	_ship = _arena.get_node("Vanguard")
	_range = _arena.get_node("PracticeRange")
	_ship.flight_profile = profile
	root.add_child(_arena)


func _aim(profile: FlightPath.Profile, result: PracticeRange.BeatResult) -> void:
	for index in range(AIM_POSITIONS[profile].size()):
		await _steer_to(AIM_POSITIONS[profile][index])
		_fire(true)
		for step in range(60):
			await _tick()
			if result.target_times.size() > index:
				break
		_fire(false)
		_check(result.target_times.size() > index and result.target_times[index] >= 0.0,
				"%s did not hit target %d" % [_trial_name(profile, _mouse), index + 1])


func _steer_to(x: float) -> void:
	if absf(_ship.position.x - x) <= 0.01:
		return
	if _mouse:
		var event := InputEventMouseMotion.new()
		event.position = Vector2(x, 500.0)
		event.global_position = event.position
		event.relative = Vector2.RIGHT
		event.screen_relative = Vector2.RIGHT
		root.push_input(event)
		for step in range(72):
			await _tick()
			if absf(_ship.position.x - x) <= 0.01:
				return
		_check(false, "Mouse did not reach its selected position")
		return

	var direction := signf(x - _ship.position.x)
	var key := KEY_RIGHT if direction > 0.0 else KEY_LEFT
	_key(key, true)
	for step in range(72):
		await _tick()
		if direction * (x - _ship.position.x) <= 0.01:
			break
	_key(key, false)
	_check(absf(_ship.position.x - x) <= 10.0, "Keyboard did not reach the selected position")


func _wait_until(seconds: float) -> void:
	var ticks_remaining := roundi((seconds - _range._beat_elapsed) * 60.0)
	for step in range(ticks_remaining):
		await _tick()


func _finish_beat(beat: PracticeRange.Beat) -> void:
	for step in range(750):
		if _range._beat != beat:
			return
		await _tick()
	_check(false, "The drill beat did not finish")


func _fire(pressed: bool) -> void:
	if _mouse:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()
	else:
		_key(KEY_SPACE, pressed)


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _tick() -> void:
	await physics_frame
	await process_frame


func _hit_times(result: PracticeRange.BeatResult) -> Array[float]:
	var times: Array[float] = []
	for time in result.target_times:
		times.append(snappedf(time, 0.01))
	return times


func _trial_name(profile: FlightPath.Profile, mouse: bool) -> String:
	return "%s %s" % [PROFILES[profile], "mouse" if mouse else "keyboard"]


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
