extends "o03_trial_results_smoke.gd"


func verify() -> void:
	root.size = Vector2i(540, 720)
	var store := root.get_node("LocalProfile")
	var ctx := root.get_node("LaunchContext")
	store.save_path = "user://o04-public-%d.save" % OS.get_process_id()
	var profile: Dictionary = store.fresh_profile()
	profile.sector_records["orbital_defense"] = {"best_score": 321}
	profile.owned_styles.append("ceramic_patrol")
	profile.settings = {"Music": 0, "Effects": 0, "Warning Signals": 0}
	check(store.save_profile(profile) == OK, "Isolated prior campaign record")
	root.get_node("Access").apply()
	change_scene_to_file(ctx.TITLE)
	await scene_changed
	var select := current_scene.find_child("LoadoutTrials", true, false) as Button
	check(select != null, "Title offers public Loadout Trials")
	select.pressed.emit()
	await scene_changed
	check(current_scene.name == "TrialSelect" and current_scene.find_child("ShieldComparisonInternal", true, false) == null, "Comparison remains internal")
	for field in ["Classic", "Wide"]:
		var updated: Dictionary = store.profile.duplicate(true)
		updated.settings["UI scale"] = 175 if field == "Wide" else 100
		updated.settings["High contrast"] = field == "Wide"
		updated.settings["Gameplay Effects"] = "Low" if field == "Wide" else "Standard"
		updated.settings["Reduced flash"] = field == "Wide"
		check(store.save_profile(updated) == OK, "Save current accessibility comparison")
		root.get_node("Access").apply()
		for id in Trials.PUBLIC_IDS:
			for category in [Trials.LOANER, Trials.OWNED]:
				await select_trial(id, field, category)
				if id == Trials.RETURN:
					await return_curve(field == "Wide")
				else:
					await clear_formation(id == Trials.THREAD, field == "Wide")
				check(scene.trial_results().won and store.trial_best(id, field, category) >= 0 and scene.get_node("%SectorSelect").text == "Loadout Trials", "Public trial bank and return")
				if id == Trials.RETURN and field == "Wide" and category == Trials.OWNED:
					await ui_capture("results")
				await quiet()
				scene.get_node("%SectorSelect").pressed.emit()
				await scene_changed
				check(current_scene.name == "TrialSelect", "Actual Results returns to trials")
		for id in Trials.PUBLIC_IDS:
			check(store.trial_best(id, field, Trials.LOANER) >= 0 and store.trial_best(id, field, Trials.OWNED) >= 0, "Independent selected field/category bests")
	check(store.load_profile() == OK and store.profile.trial_records.size() == 3 and store.has_livery(store.profile, "trial_triad"), "Cold open all three trial ledgers and recognition")
	check(store.profile.sector_records == profile.sector_records and store.profile.owned_modules == profile.owned_modules and store.profile.equipment == profile.equipment, "No campaign records or loaner ownership mutated")
	current_scene.find_child("CompareInHangar", true, false).pressed.emit()
	await scene_changed
	var panel := current_scene
	check("Vector Lens (locked)" in panel.get_node("Content/Comparison").text and "owned build" in panel.get_node("Content/Launch").text, "Real trial comparison shortcut and owned launch")
	await ui_capture("hangar")
	panel.get_node("Content/Launch").pressed.emit()
	await scene_changed
	scene = current_scene
	await quiet()
	check(scene.trial_snapshot().category == Trials.OWNED and scene._visual_gear == store.resolved_equipment(store.profile), "Launch owned through actual Hangar entry")
	saves = []
	scene.shield_contact_resolved.connect(func(kind, _at): saves.append(kind))
	await return_curve(false)
	await quiet()
	scene.get_node("%SectorSelect").pressed.emit()
	await scene_changed
	current_scene.find_child("BackToTitle", true, false).pressed.emit()
	await scene_changed
	current_scene.find_child("CombatRun", true, false).pressed.emit()
	await scene_changed
	check(current_scene.find_child("LoadoutTrials", true, false) != null, "Sector Select also offers trials")
	current_scene.find_child("LaunchSortie", true, false).pressed.emit()
	await scene_changed
	scene = current_scene
	await quiet()
	check(scene.trial_snapshot().is_empty() and scene._visual_gear == store.STARTERS and scene._shield.trial_rule == Trials.CURRENT and scene.run.lives == 3, "Normal campaign replay uses owned gear and usual shield")
	for tick in 180:
		step(280, true, false)
	Input.action_release("primary_fire")
	check(scene.run.elapsed_time > 2.9 and scene.run.lives == 3, "Actual earlier campaign flight")
	await quiet()
	current_scene.queue_free()
	await process_frame
	print("O04 public trials and campaign failures=", failures)
	quit(int(failures > 0))


func select_trial(id: String, field: String, category: String) -> void:
	var ctx := root.get_node("LaunchContext")
	if ctx.trial_id != id:
		current_scene.find_child(Trials.TRIALS[id].name.to_pascal_case(), true, false).pressed.emit()
	if ctx.trial_field(id) != field:
		current_scene.find_child("SwitchTo" + field, true, false).pressed.emit()
	var briefing: Label = current_scene.find_child("TrialBriefing", true, false)
	check(briefing != null and "Loaner" in briefing.text and "Owned" in briefing.text and Trials.TRIALS[id].goal in briefing.text and field in briefing.text, "Actual briefing both builds and goal")
	if field == "Wide" and category == Trials.LOANER:
		await process_frame
		current_scene._menu_scroll.scroll_vertical = 0
		await ui_capture("briefing-" + {Trials.HOLD: "hold", Trials.THREAD: "thread", Trials.RETURN: "return"}[id])
	var button := current_scene.find_child("LaunchLoaner" if category == Trials.LOANER else "LaunchOwned", true, false) as Button
	check(button != null, "Actual public launch button")
	button.pressed.emit()
	await scene_changed
	scene = current_scene
	await quiet()
	emitted = []
	saves = []
	scene.shield_contact_resolved.connect(func(kind, _at): saves.append(kind))
	check(scene.trial_snapshot().id == id and scene.trial_snapshot().category == category and scene.field_name() == field and scene._waves.validation_errors.is_empty(), "Public trial snapshot")


func ui_capture(cue: String) -> void:
	if "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("user://o04-" + cue + ".png") == OK, "Actual UI capture")
