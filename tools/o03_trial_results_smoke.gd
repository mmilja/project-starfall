extends "o02_trials_smoke.gd"

const Fittings := preload("res://art/vanguard/fittings.gd")


func verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	store.save_path = "user://o03-trials-%d.save" % OS.get_process_id()
	var seed: Dictionary = store.fresh_profile()
	seed.settings = {"Music": 0, "Effects": 0, "Warning Signals": 0}
	seed.sector_records["orbital_defense"] = {"best_score": 321}
	check(store.save_profile(seed) == OK and store.load_profile() == OK and not store.profile.has("trial_records"), "Pre-O03 version three remains readable")
	seed = store.profile.duplicate(true)
	root.get_node("Access").apply()
	check(not store.has_livery(seed, "trial_first") and not store.has_livery(seed, "trial_triad"), "Milestones begin locked")
	await open(Trials.HOLD, Trials.LOANER, "Classic")
	var path: String = store.save_path
	store.save_path += "/missing"
	await clear_formation(false, false)
	var result: Dictionary = scene.trial_results()
	check(result.won and scene.get_node("%SaveRetry").visible and not scene._trial_saved and store.profile == seed and "Pending livery" in scene._final_score.text, "Failed actual trial write leaves record and cosmetic pending")
	check(not scene._retry_button.visible and not scene.get_node("%DefeatReturnButton").visible, "Pending result prevents replacement")
	store.save_path = path
	scene.get_node("%SaveRetry").pressed.emit()
	check(scene._trial_saved and store.trial_best(Trials.HOLD, "Classic", Trials.LOANER) == result.score and store.has_livery(store.profile, "trial_first") and "Unlocked livery" in scene._final_score.text, "Retry Save publishes actual best and first cosmetic atomically")
	await result_capture("first")
	var snapshot: Dictionary = scene.trial_snapshot()
	scene._retry_button.pressed.emit()
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	check(scene.trial_snapshot() == snapshot and scene.trial_results().is_empty() and scene.run.score == 0, "Actual Results Retry same setup")
	await open(Trials.HOLD, Trials.OWNED, "Classic")
	await clear_formation(false, true)
	check(store.trial_best(Trials.HOLD, "Classic", Trials.OWNED) >= 0 and store.trial_best(Trials.HOLD, "Wide", Trials.OWNED) == -1, "Independent gear category and field best")
	var original: int = store.trial_best(Trials.HOLD, "Classic", Trials.LOANER)
	check(store.bank_trial(Trials.HOLD, "Classic", Trials.LOANER, 0) == OK and store.trial_best(Trials.HOLD, "Classic", Trials.LOANER) == original, "Lower replay keeps best")
	await open(Trials.THREAD, Trials.LOANER, "Wide")
	await clear_formation(true, false)
	check(not store.has_livery(store.profile, "trial_triad") and store.trial_best(Trials.THREAD, "Wide", Trials.LOANER) >= 0, "Second distinct trial not third milestone")
	await open(Trials.RETURN, Trials.OWNED, "Classic")
	await return_curve(true)
	check(store.has_livery(store.profile, "trial_triad") and store.profile.sector_records == seed.sector_records and store.profile.owned_modules == seed.owned_modules, "Three actual distinct victories grant trial-triad only; campaign/ownership unchanged")
	await result_capture("triad")
	scene.get_node("%DefeatReturnButton").pressed.emit()
	await scene_changed
	var panel := current_scene
	check("Vector Lens (locked)" in panel.get_node("Content/Comparison").text and store.profile.equipment == seed.equipment, "Actual Hangar comparison shortcut inspects without equipping loaner")
	panel.get_node("Content/View").toggled.emit(true)
	for i in Fittings.OPTIONS.livery.size():
		if panel.preview_choices.get("livery", "") == "trial_triad":
			break
		panel.selectors.livery.pressed.emit()
	check(not panel.get_node("Content/Appearance/Equip").disabled, "Banked trial cosmetic can Apply")
	panel.get_node("Content/Appearance/Equip").pressed.emit()
	check(store.load_profile() == OK and store.profile.appearance_choices.livery == "trial_triad" and store.has_livery(store.profile, "trial_first") and store.has_livery(store.profile, "trial_triad"), "Cold reopen only banked trial cosmetics")
	var model := preload("res://art/vanguard/fittings.tscn").instantiate()
	root.add_child(model)
	for style in Fittings.STYLES:
		for id in store.TRIAL_LIVERIES:
			model.fit(style, store.STARTERS, 1, {"livery": id})
			check(model.get_node("Livery").texture.resource_path.ends_with("/" + id + ".svg"), "Actual livery texture all styles")
	model.free()
	var invalid: Dictionary = store.profile.duplicate(true)
	invalid.trial_records[Trials.COMPARISON] = {"Classic": {"Loaner": 5}}
	check(store.save_profile(invalid) == ERR_INVALID_DATA and store.bank_trial(Trials.COMPARISON, "Classic", Trials.LOANER, 5) == ERR_INVALID_DATA, "Prototype comparison cannot enter production records")
	var before: Dictionary = store.profile.duplicate(true)
	await open(Trials.COMPARISON, Trials.LOANER, "Classic", Trials.CURRENT)
	await survival(false)
	check(scene.trial_results().crossing == "Reached the gap" and scene.trial_results().contacts == 0 and "not banked" in scene._final_score.text, "Internal safe crossing metrics")
	await result_capture("comparison-current")
	await switch_rule(Trials.ONE_HIT)
	await survival(true, true)
	check(scene.trial_results().crossing == "Moved late and used shield" and scene.trial_results().saves == 1 and scene.trial_results().reflects == 1, "Actual late move/reflect classified")
	await result_capture("comparison-one-hit")
	await switch_rule(Trials.NONE)
	for tick in 3700:
		if scene.trial_finished() or scene.run.lives == 0:
			break
		var age: float = scene.run.elapsed_time
		step(150 if age < 26 else (216 if age < 32.0 else 570), false, true)
	check(scene.trial_results().crossing == "Took hit without crossing" and scene.trial_results().contacts >= 1 and scene.trial_results().saves == 0, "Actual hit across missed gap classified")
	await result_capture("comparison-none")
	check(store.profile == before and store.load_profile() == OK and store.profile == before, "Comparison creates no durable rule or result")
	if current_scene:
		current_scene.queue_free()
	await process_frame
	print("O03 trial Results and atomic record failures=", failures)
	quit(int(failures > 0))


func switch_rule(rule: String) -> void:
	var previous: Dictionary = scene.trial_snapshot()
	previous.rule = rule
	scene._trial_rule_picker.select(Trials.SHIELD_RULES.find(rule))
	scene._trial_rule_apply.pressed.emit()
	await scene_changed
	scene = current_scene
	await quiet()
	emitted = []
	saves = []
	scene.trial_curve_emitted.connect(func(at, path): emitted.append([snappedf(at,.0001), path]))
	scene.shield_contact_resolved.connect(func(kind, _at): saves.append(kind))
	check(scene.trial_snapshot() == previous and scene.run.elapsed_time == 0 and scene.run.lives == 3, "Rule switch changes only rule, not fixed setup")


func result_capture(cue: String) -> void:
	if "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		scene.queue_redraw()
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("user://o03-" + cue + ".png") == OK, "Actual Results capture")
