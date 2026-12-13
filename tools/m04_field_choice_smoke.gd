extends "access_smoke.gd"

const Layouts := preload("res://combat/encounters/wide_layouts.gd")
const Fields := preload("res://combat/combat_field.gd")
const EncounterCatalog := preload("res://combat/encounters/encounter_catalog.gd")

func verify() -> void:
	root.size = Vector2i(540, 720)
	var store := root.get_node("LocalProfile")
	var ctx := root.get_node("LaunchContext")
	var access := root.get_node("Access")
	store.save_path = "user://m04-preference.save"
	var profile: Dictionary = store.fresh_profile()
	profile.sector_records["orbital_defense"] = {"best_score": 4321}
	profile.sector_records["dead_colony"] = {"best_score": 1234}
	profile.settings["primary_fire"] = {"key": KEY_ENTER}
	check(store.save_profile(profile) == OK, "Save older-style Classic records and remap")
	access.apply()
	for id in store.catalog.sectors:
		var source = store.catalog.sectors[id].encounter
		var copy = Layouts.authored(id, source)
		var tested := EncounterCatalog.new(copy, Fields.WIDE)
		check(tested.errors.is_empty(), "Candidate references " + id + ": " + str(tested.errors))
		check(copy.id == source.id and copy.waves.size() == source.waves.size(), "Stable route and wave identities")
		for index in source.routes.size():
			check(copy.routes[index].id == source.routes[index].id and copy.routes[index].travel_seconds == source.routes[index].travel_seconds, "Stable route clocks")
	change_scene_to_file(ctx.TITLE)
	await scene_changed
	await process_frame
	activate("Settings", true)
	await process_frame
	activate("Playfield", true)
	await process_frame
	var choice := current_scene.find_child("PlayfieldChoice", true, false) as OptionButton
	check(choice != null and choice.selected == 0, "Default field chooser")
	choice.select(1)
	choice.item_selected.emit(1)
	check(store.profile.settings.get("Playfield") == "Wide", "Options Wide default")
	activate("Back", true)
	await process_frame
	activate("Combat run", true)
	await scene_changed
	await process_frame
	if Layouts.available("orbital_defense"):
		check(ctx.field_for("orbital_defense") == "Wide", "Verified rollout applies preference")
	else:
		check(ctx.field_for("orbital_defense") == "Classic", "Unverified route falls back")
	check(ctx.field_for("unverified_route") == "Classic" and not Layouts.available("unverified_route"), "Unverified layout never inherits Wide")
	activate("Dead Colony", true)
	await process_frame
	check(ctx.field_for("dead_colony") == "Wide" and "Personal best   —" in current_scene.options.get_node("Briefing").text, "No invented Wide best")
	activate("Switch to Classic", true)
	await process_frame
	check("Personal best   1234" in current_scene.options.get_node("Briefing").text, "Classic best migration")
	activate("Switch to Wide", false)
	await process_frame
	activate("Hangar", false)
	await scene_changed
	await process_frame
	activate("Back to sector select", false)
	await scene_changed
	await process_frame
	check(ctx.field_for("dead_colony") == "Wide", "Hangar preserves field")
	activate("Launch sortie", true)
	await scene_changed
	await process_frame
	var scene := current_scene
	check(scene.field_name() == "Wide", "Actual Wide launch")
	key(KEY_ESCAPE)
	await process_frame
	var elapsed: float = scene.run.elapsed_time
	check(paused, "Paused sortie")
	activate("Settings", false)
	await process_frame
	activate("Playfield", false)
	await process_frame
	choice = current_scene.find_child("PlayfieldChoice", true, false) as OptionButton
	choice.select(0)
	choice.item_selected.emit(0)
	check(store.profile.settings.get("Playfield") == "Classic" and scene.field_name() == "Wide" and scene.run.elapsed_time == elapsed, "Next-launch preference, no live resize")
	activate("Back", false)
	await process_frame
	activate("Resume", false)
	await process_frame
	await process_frame
	for keyboard in [true, false]:
		var confirm := KEY_ENTER
		key_event(confirm, true)
		for remaining in [2, 1, 0]:
			while scene.run.invulnerability_remaining > 0.0:
				await physics_frame
			check(scene.run.try_take_hit() and scene.run.lives == remaining, "Accepted damage")
		await process_frame
		check(scene._defeat_menu.visible and scene.get_node("%RetryButton").has_focus(), "Focused defeat Retry")
		key_event(confirm, true, true)
		key_event(confirm, false)
		await process_frame
		check(scene._defeat_menu.visible, "Held remapped confirm / fire cannot retry")
		if keyboard:
			key(confirm)
		else:
			mouse(scene.get_node("%RetryButton").get_global_rect().get_center())
		await process_frame
		check(scene.run.lives == 3 and not scene._defeat_menu.visible and scene.field_name() == "Wide" and scene._cannon.pulses.is_empty(), "Fresh Retry restores exact field and no leaked fire")
		scene._cannon.require_fresh_fire()
	key(KEY_ESCAPE)
	await process_frame
	activate("Leave sortie for sector select", false)
	await scene_changed
	await process_frame
	check(ctx.field_for("dead_colony") == "Classic", "Next launch applies paused preference")
	check(store.load_profile() == OK and store.route_best("dead_colony", "Classic") == 1234 and store.route_best("dead_colony", "Wide") == -1, "No records from defeat")
	print("M04 Options, Classic migration, next-launch preference and fresh Retry")
	quit(int(failures > 0))
