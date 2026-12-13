extends SceneTree

const Encounter = preload("res://combat/encounters/combat_encounter.gd")
const WaveDirector = preload("res://combat/wave_director.gd")
const Sortie = preload("res://combat/sortie.gd")
const RunState = preload("res://combat/run_state.gd")
const FIXTURE = preload("res://combat/encounters/fixture.tres")

var _failures: PackedStringArray
var _combat: Sortie


func _initialize() -> void:
	_verify.call_deferred()


func _verify() -> void:
	_verify_fixture()
	_verify_resource_edit()
	_verify_invalid_references()
	await _play_combat_fixture()
	for failure in _failures:
		printerr(failure)
	if _failures.is_empty():
		print("Wave spawns, ordinary exits, required carrier, single clears, editable resources, and live combat passed.")
	quit(int(not _failures.is_empty()))


func _verify_fixture() -> void:
	var director := WaveDirector.new(FIXTURE)
	if not director.validation_errors.is_empty():
		_failures.append("The shipped encounter failed validation: %s" % director.validation_errors)
		return
	var kills: Array[int] = []
	var clears: Array[int] = []
	var pickups: Array[Vector2] = []
	director.enemy_defeated.connect(func(serial: int) -> void: kills.append(serial))
	director.wave_cleared.connect(func(index: int) -> void: clears.append(index))
	director.pickup_spawned.connect(func(_kind: RunState.Pickup, at: Vector2) -> void: pickups.append(at))
	director.reset()
	director.advance(0.0)
	var first_enemies := director.live_enemies.duplicate()
	_check(first_enemies.size() == 2, "Both initial spawn events are due at time zero")
	if first_enemies.size() != 2:
		return
	director.damage(first_enemies[0], 3)
	director.damage(first_enemies[0], 3)
	director.resolve_clear()
	_check(kills == [0] and clears.is_empty(), "An ordinary kill scores once and leaves the other enemy active")
	director.damage(first_enemies[1], 3)
	director.resolve_clear()
	director.resolve_clear()
	_check(clears == [0] and director.wave_index == 1, "A resolved wave advances exactly once")

	director.advance(0.1)
	_check(director.visible_clear_hint().is_empty(), "Future carrier must not be revealed")
	_check(director.live_enemies.size() == 1 and not director.live_enemies[0].required, "The flyby spawns first in wave two")
	director.advance(0.4)
	_check(director.live_enemies.size() == 2, "The carrier joins on its own schedule")
	director.advance(1.71)
	director.resolve_clear()
	_check(kills == [0, 1] and clears == [0] and director.live_enemies.size() == 1,
			"An ordinary exit earns no kill and leaves the required carrier active")
	if director.live_enemies.size() != 1:
		return
	var carrier := director.live_enemies[0]
	_check(director.visible_clear_hint().get("kind") == &"carrier" and director.visible_clear_hint().get("position") == carrier.position, "Visible required last carrier only")
	_check(carrier.required and carrier.position == Vector2(290, 310), "The carrier holds its authored endpoint")
	director.damage(carrier, 3)
	director.damage(carrier, 3)
	director.resolve_clear()
	director.resolve_clear()
	_check(director.visible_clear_hint().is_empty(), "Resolved hint dismissed")
	_check(kills == [0, 1, 3] and clears == [0, 1] and director.wave_index == 2,
			"Destroying the carrier clears wave two exactly once")
	_check(pickups == [Vector2(130, 570), Vector2(290, 310)], "The schedule and carrier each emit one pickup")


func _verify_resource_edit() -> void:
	var edit := FIXTURE.duplicate_deep(Resource.DEEP_DUPLICATE_ALL) as Encounter
	edit.enemies[0].health = 4
	edit.routes[0].points = PackedVector2Array([Vector2(350, 350)])
	edit.routes[2].travel_seconds = 0.25
	edit.waves[0].spawns[0].at_seconds = 0.35
	edit.waves[1].spawns[1].at_seconds = 1.7
	edit.waves[1].spawns.reverse()
	var path := "user://wave-resource-smoke-%d.tres" % OS.get_process_id()
	if ResourceSaver.save(edit, path) != OK:
		_failures.append("Could not save an edited encounter fixture")
		return
	var loaded := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as Encounter
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var director := WaveDirector.new(loaded)
	if not director.validation_errors.is_empty():
		_failures.append("The edited encounter failed validation: %s" % director.validation_errors)
		return
	director.reset()
	director.advance(0.0)
	_check(director.live_enemies.size() == 1, "The edited spawn time delays the center drone")
	if director.live_enemies.size() != 1:
		return
	director.damage(director.live_enemies[0], 4)
	director.resolve_clear()
	_check(director.wave_index == 0, "A pending spawn prevents a clear on an empty field")
	director.advance(0.35)
	_check(director.live_enemies.size() == 1, "The delayed drone spawns at its edited time")
	if director.live_enemies.size() != 1:
		return
	var moved := director.live_enemies[0]
	_check(moved.health == 4 and moved.position == Vector2(350, 350), "Reloaded enemy health and route edits affect the runtime")
	director.damage(moved, 4)
	director.resolve_clear()
	director.advance(0.46)
	_check(director.live_enemies.size() == 1 and not director.live_enemies[0].required,
			"Spawn events follow their authored times even when reordered in the resource")
	director.advance(0.71)
	director.resolve_clear()
	_check(director.live_enemies.is_empty() and director.wave_index == 1,
			"The shorter route exits early and the delayed carrier still blocks the clear")
	director.advance(2.06)
	_check(director.live_enemies.size() == 1 and director.live_enemies[0].required, "The delayed carrier arrives when authored")


func _verify_invalid_references() -> void:
	var edit := FIXTURE.duplicate_deep(Resource.DEEP_DUPLICATE_ALL) as Encounter
	edit.enemies[1].id = edit.enemies[0].id
	edit.routes[1].id = edit.routes[0].id
	edit.rewards[2].id = edit.rewards[0].id
	edit.clear_conditions[1].required_carriers.append(&"missing_carrier")
	edit.waves[0].spawns[1].id = edit.waves[0].spawns[0].id
	edit.waves[0].spawns[0].enemy_id = &"missing_enemy"
	edit.waves[0].spawns[0].route_id = &"missing_route"
	edit.waves[0].spawns[0].reward_id = &"missing_reward"
	edit.waves[0].clear_id = &"missing_clear"
	edit.waves[1].spawns[1].route_id = &"flyby"
	var director := WaveDirector.new(edit)
	var errors := "\n".join(director.validation_errors)
	for expected in ["Enemy ID 'drone' is duplicated", "Route ID 'center' is duplicated",
			"Reward ID 'weapon' is duplicated", "Spawn in 'drone_pair' ID 'center_drone' is duplicated",
			"unknown enemy 'missing_enemy'", "unknown route 'missing_route'", "unknown reward 'missing_reward'",
			"unknown clear condition 'missing_clear'", "unknown carrier 'missing_carrier'", "cannot use an exiting route"]:
		_check(errors.contains(expected), "Validation missed: " + expected)
	director.reset()
	director.advance(100.0)
	director.resolve_clear()
	_check(director.live_enemies.is_empty() and director.wave_index == 0, "An invalid encounter cannot start")


func _play_combat_fixture() -> void:
	root.size = Vector2i(720, 960)
	if change_scene_to_file("res://combat/fixture.tscn") != OK:
		_failures.append("The combat scene failed to load")
		return
	await scene_changed
	_combat = current_scene as Sortie
	_check(_combat._wave_label.text == "Wave 1 / 2", "Combat shows the opening wave")
	_key(KEY_SPACE, true)
	await _advance(63)
	_key(KEY_SPACE, false)
	_pointer(590.0)
	await _advance(33)
	_key(KEY_SPACE, true)
	await _advance(60)
	_key(KEY_SPACE, false)
	_check(_combat._wave_label.text == "Wave 2 / 2" and _combat.run.score == 450,
			"Player fire clears the first wave and scores two kills and one clear")
	await _advance(120)
	_check(_combat._waves.live_enemies.size() == 1 and _combat._wave_label.text == "Wave 2 / 2",
			"The flyby exits while the carrier keeps the combat wave open")
	_pointer(116.0)
	await _advance(63)
	_key(KEY_SPACE, true)
	await _advance(75)
	_key(KEY_SPACE, false)
	_check(_combat._wave_label.text == "Fixture cleared" and _combat.run.score == 800,
			"Player fire can destroy the required carrier and advance the final clear")
	_check(_combat._range._pickups.any(func(pickup) -> bool: return is_equal_approx(pickup.position.x, 290.0)),
			"The carrier drop reaches the combat pickup stream")
	_key(KEY_R, true)
	_key(KEY_R, false)
	await _advance(2)
	_check(_combat._wave_label.text == "Wave 1 / 2" and _combat.run.score == 0,
			"Retry resets the wave director and its awards")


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


func _advance(count: int) -> void:
	for step in range(count):
		await physics_frame
		await process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
