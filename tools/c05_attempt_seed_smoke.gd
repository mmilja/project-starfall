extends "c04_adaptive_pickup_smoke.gd"

const SeedFixture := preload("res://combat/c05_attempt_seed_fixture.tscn")
const Seed := preload("res://combat/core_attempt_seed.gd")

func _verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	store.profile = store.fresh_profile()
	var banked: Dictionary = store.profile.duplicate(true)
	var scene := SeedFixture.instantiate() as Sortie
	for player in scene.find_children("*", "AudioStreamPlayer", true, false):
		player.stream = null
	change_scene_to_node(scene)
	await scene_changed
	_combat = scene
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	var first := scene.internal_attempt_seed()
	_check(not first.is_empty() and first.is_read_only() and first.enemy != first.loot, "New launch has independent immutable streams")
	if first.is_empty():
		quit(1)
		return
	var fixed := Seed.derive("00112233445566778899aabbccddeeff")
	_check(fixed.enemy == 780239834955929968 and fixed.loot == 343502305209432939, "Versioned stream derivation")
	_check(first.launch.is_read_only() and first.launch.gear.is_read_only() and first.launch.field == scene.field_rect, "Launch identity freezes route, gear, field and candidate rules")
	Input.action_press(scene.PulseCannon.PRIMARY_FIRE)
	paused = true
	paused = false
	_check(scene.internal_attempt_seed() == first and not scene._cannon.fire_held(), "Pause/resume preserves seed and rejects held primary fire")
	Input.action_release(scene.PulseCannon.PRIMARY_FIRE)
	var original_waves: Array = scene.encounter.waves.duplicate()
	var first_roll := sample_first(scene)
	scene.run.primary_tier = 1
	scene._launch_terminal_bolt(scene._ship.position, Vector2.DOWN)
	step(1)
	_check(not scene.run.is_alive() and scene._defeat_menu.visible, "Actual fatal contact opens Results")
	var fire := scene.PulseCannon.PRIMARY_FIRE
	Input.action_press(fire)
	Input.action_press(scene.SECONDARY_FIRE)
	scene.get_node("%RetryButton").pressed.emit()
	scene._ship.set_physics_process(false)
	var second := scene.internal_attempt_seed()
	_check(second.root != first.root and second.loot != first.loot and second.enemy != first.enemy, "Defeat retry gets new independent seeds")
	_check(scene.run.primary_tier == 3 and scene.run.elapsed_time == 0.0 and scene.run.pending_unlocks.is_empty() and scene._adaptive_pickup.trace.is_empty() and scene._bolts.is_empty() and not scene._range.has_adaptive_offer(), "Retry clears transient attempt state")
	_check(not scene._cannon.fire_held() and scene._secondary_held, "Held primary and secondary need fresh input")
	Input.action_release(fire)
	Input.action_release(scene.SECONDARY_FIRE)
	step(1)
	_check(not scene._secondary_held and scene.encounter.waves == original_waves, "Release rearms secondary; authored waves did not change")
	var second_roll := sample_first(scene)
	_check(second_roll == Drop.sample_uint32(second.loot, LEAD), "Fresh loot seed consumed by actual enemy kill")
	scene.retry()
	var third := scene.internal_attempt_seed()
	scene.retry()
	var fourth := scene.internal_attempt_seed()
	_check(third.root != fourth.root, "Consecutive same-tick ordinary retries allocate different seeds")
	var forged := first.duplicate()
	forged.enemy += 1
	_check(not scene.reproduce_internal_attempt(forged) and scene.internal_attempt_seed() == fourth, "Reject damaged replay snapshot without restart")
	var changed_profile: Dictionary = store.profile.duplicate(true)
	changed_profile.equipped_style = "ceramic_patrol"
	store.profile = changed_profile
	_check(scene.reproduce_internal_attempt(first) and scene.internal_attempt_seed() == first and scene._launch_style == banked.equipped_style, "Exact internal replay retains original fitting across profile changes")
	_check(sample_first(scene) == first_roll and first_roll == Drop.sample_uint32(first.loot, LEAD), "Matched actual kill reproduces keyed roll")
	var pending := scene.get_node("%SaveRetry") as Button
	pending.show()
	var elapsed := scene.run.elapsed_time
	scene.retry()
	_check(scene.internal_attempt_seed() == first and scene.run.elapsed_time == elapsed and not scene.reproduce_internal_attempt(second), "Pending save blocks both restart paths without changing the attempt")
	pending.hide()
	store.profile = banked
	var fresh := SeedFixture.instantiate() as Sortie
	change_scene_to_node(fresh)
	await scene_changed
	_check(fresh.internal_attempt_seed().root != first.root and fresh.internal_attempt_seed().launch == first.launch, "Explicit launch starts a new matching attempt")
	var legacy := Fixture.instantiate() as Sortie
	change_scene_to_node(legacy)
	await scene_changed
	_check(legacy.internal_attempt_seed().is_empty() and not legacy.reproduce_internal_attempt(first), "Existing fixed pilot does not opt into attempt seeding")
	for failure in _failures:
		printerr(failure)
	if _failures.is_empty():
		print("C05 attempt seed: real defeat Retry, fixed-wave independent loot, and internal reproduction passed")
	await _finish_progression()

func sample_first(scene: Sortie) -> int:
	scene._ship.set_physics_process(false)
	set_ship_x(72.0)
	step(50)
	kill(&"first_left")
	step(1)
	var trace := offers(LEAD)
	_check(trace.size() == 1, "Nominated real source resolves once after every start")
	return trace[0].sample if trace.size() == 1 else -1
