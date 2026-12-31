extends SceneTree

const Route := preload("res://profile/campaign_route_contract.gd")
const Terminal := preload("res://combat/terminal_encounter.gd")
const Warden := preload("res://combat/warden_encounter.tscn")
const Store := preload("res://profile/local_profile.gd")
const Sortie := preload("res://combat/sortie.gd")
const PATH := "user://c16-probe/c18.save"
const BLOCKED := "user://c16-probe/unwritable/c18.save"
var failures := 0

func _initialize() -> void:
	verify.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr(label)

func quiet(scene: Sortie) -> void:
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	for audio in scene.find_children("*", "AudioStreamPlayer", true, false):
		audio.stop()
	await process_frame
	OS.delay_msec(60)
	await process_frame
	for audio in scene.find_children("*", "AudioStreamPlayer", true, false):
		audio.stream = null

func warden(scene: Sortie, fatal := false, lost_part := "") -> Terminal:
	var boss := Warden.instantiate() as Terminal
	boss.ship = scene._ship
	boss.run = scene.run
	for audio in boss.find_children("*", "AudioStreamPlayer", true, false):
		audio.stream = null
	scene.add_child(boss)
	boss.set_physics_process(false)
	scene._terminal = boss
	boss.salvage_confirmed.connect(scene._show_victory)
	for part in boss.salvage_ids():
		if lost_part == String(boss.salvage_ids()[part]):
			boss.damage_part(part, boss.hp[part])
	boss.damage_part(0, boss.hp[0])
	if fatal:
		scene.run.primary_tier = 1
		scene._launch_terminal_bolt(scene._ship.position, Vector2.DOWN)
	scene._physics_process(1.0 / 60.0)
	return boss

func verify() -> void:
	var expected_chain := ["orbital_defense", "dead_colony", "crimson_nebula", "the_hive", "event_horizon", "final_armada"]
	check(Route.CHAIN == expected_chain, "Exact six-sector progression order")
	for i in expected_chain.size():
		check(Route.next_original(expected_chain[i]) == (expected_chain[i + 1] if i + 1 < expected_chain.size() else ""), "Exact next original at " + expected_chain[i])
	check(Route.next_original("orbital_defense_remix").is_empty() and Route.next_original("unknown").is_empty(), "Retired and unknown routes have no next original")
	var live := root.get_node("LocalProfile")
	var untouched: Dictionary = live.profile.duplicate(true)
	var store := Store.new()
	DirAccess.make_dir_recursive_absolute("user://c16-probe")
	for file in [PATH, PATH + ".bak"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	store.save_path = PATH
	check(store.load_profile() == OK, "Isolated fresh profile")
	var source_ids := {"orbital_defense": ["plasma_spreader", "engine_accelerator", "reflection_lens", "warden_plasma_cannon", "warden_missile_rack", "warden_shield_core"],
		"dead_colony": ["rail_capacitor", "induction_coil"], "crimson_nebula": ["flare_cannon"], "the_hive": ["relay_pod"],
		"event_horizon": ["flux_regulator"], "final_armada": []}
	for route in source_ids:
		var options := Route.opportunities(store.catalog.sectors[route])
		var actual := options.keys()
		actual.sort()
		source_ids[route].sort()
		check(actual == source_ids[route], "Exact authored source/terminal IDs for " + route + ": " + str(actual))
	check(Route.available(store, "orbital_defense") and not Route.available(store, "dead_colony") and not Route.available(store, "orbital_defense_remix"), "Starter only; retired side routes never launch")
	Route.open_briefing(self, store, "orbital_defense")
	await scene_changed
	var briefing := current_scene
	var targets: OptionButton = briefing.options.get_node("RecoveryTarget")
	var selected := -1
	for i in targets.item_count:
		if targets.get_item_metadata(i) == "warden_plasma_cannon":
			selected = i
	check(selected > 0, "Warden source actually available in briefing")
	targets.select(selected)
	targets.item_selected.emit(selected)
	check(briefing.options.get_node("RecoveryCondition").text.contains("intact"), "Binding-aware precise condition not auto-equip")
	briefing.options.get_node("LaunchCoreFixture").pressed.emit()
	await scene_changed
	var scene := current_scene as Sortie
	await quiet(scene)
	check(scene.run.uses_core_rules() and scene.run.primary_tier == 3 and scene.run.passive_shields == 0
		and scene._core_campaign_target == "warden_plasma_cannon", "Actual fixture launches stock and captures chosen target")
	var fatal := warden(scene, true)
	check(fatal.outcome == Terminal.Outcome.DEFEAT and not Route.available(store, "dead_colony"), "Actual fatal defeat cannot unlock next route")
	scene.get_node("%RetryButton").pressed.emit()
	scene._ship.set_physics_process(false)
	check(scene.run.is_alive() and scene.run.primary_tier == 3 and scene._core_campaign_target == "warden_plasma_cannon", "Actual Retry resets power, preserves nomination")
	check(Route.target_fact("plasma_spreader", {"kind": "carrier"}, {"rewards": []}, fatal, []).contains("missed"), "Missing carrier reported as missed")
	store.save_path = BLOCKED
	var boss := warden(scene, false, "warden_plasma_cannon")
	check(boss.outcome == Terminal.Outcome.OFFER, "Other actual Warden salvage survives")
	boss.confirm_salvage(boss.survivors[0])
	var reward := String(boss.confirmed_id)
	check(scene.get_node("%SaveRetry").visible and not scene.get_node("%NextSector").visible and not scene._core_compare_button.visible
		and not Route.available(store, "dead_colony") and scene.get_node("%FinalScore").text.contains("part destroyed"), "Failed write blocks Continue and reports precisely destroyed target")
	store.save_path = PATH
	scene.get_node("%SaveRetry").pressed.emit()
	check(scene._victory_saved and Route.available(store, "dead_colony") and not Route.available(store, "orbital_defense_remix")
		and not Route.available(store, "derelict_belt") and store.route_best("orbital_defense") == -1
		and scene.get_node("%NextSector").has_focus(), "Unscored actual clear unlocks + focuses Continue; retired side paths remain unavailable")
	check(store.profile.equipment == store.STARTERS and reward in store.profile.owned_modules, "Bank ownership without auto-equipping")
	var present := {"rewards": [reward]}
	check(Route.target_fact(reward, {"kind": "salvage"}, present, boss, [reward]).contains("already owned"), "Owned stable ID reported truthfully")
	scene._core_compare_button.pressed.emit()
	await scene_changed
	var hangar := current_scene
	check(hangar.get_node("Content/Comparison").text.contains(reward.capitalize()) and not hangar.get_node("Content/Launch").visible, "Actual read-only Hangar comparison opens the recovered gear")
	hangar.get_node("Content/Back").pressed.emit()
	await scene_changed
	briefing = current_scene
	briefing.options.get_node("LaunchCoreFixture").pressed.emit()
	await scene_changed
	scene = current_scene as Sortie
	await quiet(scene)
	boss = warden(scene, false)
	boss.confirm_salvage(boss.survivors[0])
	scene.get_node("%NextSector").pressed.emit()
	await scene_changed
	briefing = current_scene
	check(briefing._core_campaign_route == "dead_colony" and not briefing.options.get_node("LaunchCoreFixture").disabled,
		"Continue opens next real briefing, never starts automatically")
	var cold := Store.new()
	cold.save_path = PATH
	check(cold.load_profile() == OK and Route.available(cold, "dead_colony") and cold.route_best("orbital_defense") == -1
		and cold.profile.equipment == cold.STARTERS, "Cold reopen keeps route progress, no fabricated Legacy score")
	cold.free()
	check(live.profile == untouched, "Legacy live profile untouched")
	current_scene.queue_free()
	await process_frame
	store.free()
	if failures == 0:
		print("C18 campaign handoff verified: authored targets, actual pilot briefing/defeat/Retry/Retry Save, compare and next briefing")
	quit(int(failures > 0))
