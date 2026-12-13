extends "combat_opening_waves_smoke.gd"

# Require the runner's marker in the actual user directory before touching any fixture.
func _verify() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or not FileAccess.file_exists("user://h03-synthetic"):
		quit(2)
		return
	var legacy := args[0] == "v1"
	var expected := {
		"version": 2,
		"equipment": {"primary": "pulse_cannon", "secondary": "warden_missile_rack", "utility": "standard_shield"},
		"owned_modules": ["pulse_cannon", "missile_burst", "standard_shield", "warden_missile_rack"],
		"settings": {"Reduced shake": true, "Music": 37, "secondary_fire": {"key": KEY_J, "mouse": MOUSE_BUTTON_MIDDLE}},
		"sector_records": {"orbital_defense": {"best_score": 87001}},
		"owned_styles": ["orbital_standard", "ceramic_patrol"], "equipped_style": "orbital_standard",
	}
	if not legacy:
		expected.sector_records["dead_colony"] = {"best_score": 3}
		expected.owned_styles.append("foundry_fleet")
		expected.equipped_style = "foundry_fleet"
	if args[1] == "seed":
		var prior := expected.duplicate(true)
		if legacy:
			prior.version = 1
			prior.completed_sectors = ["orbital_defense"]
			prior.completed_run_best_score = 87001
			for key in ["sector_records", "equipped_style", "owned_styles"]:
				prior.erase(key)
		var seed := FileAccess.open("user://previous-install.fixture", FileAccess.WRITE)
		var written := seed.store_var(prior)
		seed.close()
		quit(int(not written))
		return
	expected.merge({"version": 3, "completed_objectives": [], "remix_records": {}, "appearance_choices": {}, "preset_slots": [null, null, null]}, true)
	var store := root.get_node("LocalProfile")
	var context := root.get_node("LaunchContext")
	if args[1] == "reopen":
		var score := FileAccess.open("user://h03-score", FileAccess.READ)
		if score == null:
			quit(1)
			return
		expected.sector_records["dead_colony"] = {"best_score": score.get_32()}
		expected.owned_modules.append_array(["rail_capacitor", "induction_coil"])
	_check(store.profile == expected, "Expected %s, loaded %s" % [expected, store.profile])
	_check(context.available("dead_colony") and context.available("crimson_nebula") == expected.sector_records.has("dead_colony"), "Sector unlocks")
	if args[1] != "fly" or not _failures.is_empty():
		for failure in _failures:
			printerr(failure)
		quit(int(not _failures.is_empty()))
		return
	root.size = Vector2i(720, 960)
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	current_scene.find_child("CombatRun", true, false).pressed.emit()
	await scene_changed
	current_scene.find_child("DeadColony", true, false).pressed.emit()
	current_scene.find_child("LaunchSortie", true, false).pressed.emit()
	await scene_changed
	_combat = current_scene as Sortie
	_check(_combat._visual_gear == expected.equipment and _combat._launch_style == expected.equipped_style, "Installed fittings at launch")
	_fly_colony(false)
	if _combat._terminal == null or _combat._terminal.outcome != _combat._terminal.Outcome.OFFER:
		_check(false, "Expected Sentinel salvage offer")
	else:
		(_combat._terminal.results.get_child(1) as Button).pressed.emit()
		_check(_combat._victory_saved and _combat.run.score > 3, "Banked new Dead Colony best")
		var score := FileAccess.open("user://h03-score", FileAccess.WRITE)
		score.store_32(_combat.run.score)
		score.close()
	for failure in _failures:
		printerr(failure)
	await _finish_progression()
