extends "n04_anchor_shot_smoke.gd"

var reduced := false
var tested_pause := false
var active_field := "Classic"


func verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	var ctx := root.get_node("LaunchContext")
	store.save_path = "user://n05-public-belt-%d.save" % OS.get_process_id()
	var seed: Dictionary = store.fresh_profile()
	seed.sector_records["orbital_defense"] = {"best_score": 321}
	check(store.save_profile(seed) == OK, "Isolated prior original clear")
	ctx.sector_id = Sectors.DEAD_COLONY.id
	change_scene_to_file(ctx.SELECTOR)
	await scene_changed
	check(not ctx.available(Sectors.BELT.id) and current_scene.find_child("DerelictBelt", true, false) == null, "Before banked Dead Colony: no public Belt entry")
	check("bank a Dead Colony victory" in current_scene.find_child("Briefing", true, false).text, "Locked prerequisite hint")
	var original_scene := current_scene
	ctx.launch(Sectors.BELT.id)
	await process_frame
	check(current_scene == original_scene, "Direct locked launch rejected")
	var empty: Dictionary[StringName, String] = {}
	check(store.bank_victory(Sectors.DEAD_COLONY.id, empty, 456) == OK, "Bank previous original clear")
	var first := true
	for field in ["Classic", "Wide"]:
		active_field = field
		for mouse in [false, true]:
			for preserve in [false, true]:
				reduced = preserve
				var settings: Dictionary = store.profile.duplicate(true)
				settings.settings = {"Music": 0, "Effects": 0, "Warning Signals": 0, "High contrast": reduced,
					"Reduced flash": reduced, "Reduced shake": reduced, "Gameplay Effects": "Low" if reduced else "Standard",
					"Warning outlines": reduced, "Background Motion": false}
				check(store.save_profile(settings) == OK, "Save current accessibility comparison")
				root.get_node("Access").apply()
				await public_launch(field)
				await fly(mouse)
				await public_boss(mouse, preserve, first)
				first = false
				check(store.load_profile() == OK and store.has_livery(store.profile, store.BELT_LIVERY), "Cold reopen banked first clear")
				check(store.profile.sector_records.orbital_defense.best_score == 321 and store.profile.sector_records.dead_colony.best_score == 456 and not store.profile.sector_records.has("crimson_nebula"), "Optional mission does not advance campaign")
				if preserve and not mouse:
					var gear: Dictionary = scene._visual_gear.duplicate()
					var opposite := "Wide" if field == "Classic" else "Classic"
					check(ctx.choose_field(Sectors.BELT.id, opposite), "Change next launch field")
					scene._retry_button.pressed.emit()
					scene.set_physics_process(false)
					scene._ship.set_physics_process(false)
					check(scene.field_name() == field and scene._visual_gear == gear and scene.run.score == 0 and scene._waves.wave_index == 0, "Actual Retry retains current field and immutable gear")
		check(store.route_best(Sectors.BELT.id, field) >= 0, "Banked field record")
	check(store.profile.owned_modules.count("anchor_shot") == 1 and store.route_best(Sectors.BELT.id, "Classic") >= 0 and store.route_best(Sectors.BELT.id, "Wide") >= 0, "Both fields, shared single recovery")
	for field in ["Classic", "Wide"]:
		active_field = field
		await earlier_with_gear(field)
	if current_scene:
		current_scene.queue_free()
	await process_frame
	print("N05 public Belt and fitted replay failures=", failures)
	quit(int(failures > 0))


func public_launch(field: String) -> void:
	var ctx := root.get_node("LaunchContext")
	ctx.sector_id = Sectors.DEAD_COLONY.id
	change_scene_to_file(ctx.SELECTOR)
	await scene_changed
	var select := current_scene.find_child("DerelictBelt", true, false) as Button
	check(select != null and ctx.available(Sectors.BELT.id), "Banked clear exposes optional mission")
	select.pressed.emit()
	check(ctx.sector_id == Sectors.BELT.id and "Anchor Shot" in current_scene.find_child("Briefing", true, false).text and "Belt Salvager" in current_scene.find_child("Briefing", true, false).text, "Dedicated mission briefing and rewards")
	if ctx.field_for(Sectors.BELT.id) != field:
		current_scene.find_child("SwitchTo" + field, true, false).pressed.emit()
	check(ctx.field_for(Sectors.BELT.id) == field, "Actual public field switch")
	if reduced:
		await public_capture("briefing")
	current_scene.find_child("LaunchSortie", true, false).pressed.emit()
	await scene_changed
	scene = current_scene
	await quiet_public_scene()
	check(scene.sector_id == Sectors.BELT.id and scene.field_name() == field and scene.encounter.waves.size() == 5 and not scene.fixture_results and scene._waves.validation_errors.is_empty(), "Actual public authored route")
	check(scene._visual_gear == root.get_node("LocalProfile").STARTERS and scene.get_node("%RouteName").text == "Derelict Belt" and scene.get_node("Backdrop/Planet").texture.resource_path.ends_with("/derelict_belt/belt.svg"), "Starter gear, real route HUD, correct backdrop")
	tested_pause = false


func quiet_public_scene() -> void:
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	# Audio is muted by saved preference; release unused playback resources
	# before fast fixed-step manual flights repeatedly swap scenes.
	for child in scene.get_children():
		if child is AudioStreamPlayer:
			child.stop()
	# Let the audio mixer release the already-started public music stream.
	await process_frame
	OS.delay_msec(60)
	await process_frame
	for child in scene.get_children():
		if child is AudioStreamPlayer:
			child.stream = null
	await process_frame


func capture(label: String) -> void:
	if label.begins_with("jammer"):
		var rook = scene._waves.belt_member(&"teaching_rook")
		check(rook != null and rook.spawn.jammed_intent and rook.next_attack_at - scene.run.elapsed_time <= 0.6 and rook.next_attack_at > scene.run.elapsed_time, "Actual taught Rook reaches physical warning lead")
		if not tested_pause:
			tested_pause = true
			var nav := scene.get_node("Navigation")
			var clock_before: float = scene.run.elapsed_time
			nav.opener.pressed.emit()
			check(paused, "Actual pause overlay")
			scene.set_physics_process(true)
			for tick in 5:
				await physics_frame
			scene.set_physics_process(false)
			check(scene.run.elapsed_time == clock_before and scene._waves.belt_member(&"teaching_rook").spawn.jammed_intent, "Pause freezes authored warning and tag")
			nav.options.get_node("Resume").pressed.emit()
			check(not paused, "Actual Resume input")
	if label.begins_with("jammer") or label.begins_with("overlap"):
		var cue := label.split("-")[0]
		await public_capture(cue if reduced else cue + "-standard")


func public_boss(mouse: bool, preserve: bool, fail_first: bool) -> void:
	var store := root.get_node("LocalProfile")
	var before: Dictionary = store.profile.duplicate(true)
	var path: String = store.save_path
	var saw_warning := false
	var start: float = scene.run.elapsed_time
	if fail_first:
		store.save_path += "/missing"
	for tick in 4800:
		if scene.run.lives == 0 or scene._victory_saved or scene.get_node("%SaveRetry").visible:
			break
		var rig := scene._terminal as Rig
		if rig != null and rig.outcome == Terminal.Outcome.OFFER:
			check(preserve and rig.survivors == [Rig.Part.WINCH], "Real salvage offer in public mission")
			rig.results.get_child(1).pressed.emit()
			break
		var aim := 180.0 if preserve else 484.0
		var fire := not preserve
		if rig != null:
			match rig.phase:
				Rig.Phase.WARNING:
					if preserve:
						aim = rig.sweep.escape_x
						fire = false
						if not saw_warning and rig.elapsed > 0.4:
							saw_warning = true
							if not mouse:
								await public_capture("boss-warning")
				Rig.Phase.SWEEP:
					aim = rig.sweep.escape_x
					fire = false
				Rig.Phase.OPEN:
					aim = 360 if preserve or rig.hp[Rig.Part.WINCH] == 0 else 484
					fire = true
		control(aim, fire, mouse)
	for action in ["primary_fire", "steer_left", "steer_right"]:
		Input.action_release(action)
	var boss := scene._terminal as Rig
	check(boss != null and boss.outcome == Terminal.Outcome.VICTORY and scene.run.lives == 3 and (boss.final_hp[1] > 0) == preserve, "Full public starter mission both salvage outcomes")
	if fail_first:
		check(not scene._victory_saved and scene.get_node("%SaveRetry").visible and store.profile == before and not store.has_livery(store.profile, store.BELT_LIVERY), "Failed first optional win does not publish best or livery")
		store.save_path = path
		scene.get_node("%SaveRetry").pressed.emit()
	check(scene._victory_saved and not scene.get_node("%NextSector").visible and store.has_livery(store.profile, store.BELT_LIVERY), "Actual Results banked livery and own best, no next sector")
	check(store.profile.owned_modules.has("anchor_shot") == (before.owned_modules.has("anchor_shot") or preserve), "Only preserved winch unlocks Anchor Shot")
	if not preserve:
		check("Winch destroyed" in scene._final_score.text, "Truthful no-salvage explanation")
	if preserve and not mouse:
		await public_capture("results")
	print("N05 public ", active_field, " mouse=",mouse," preserve=",preserve," boss_s=",scene.run.elapsed_time-start," lives=",scene.run.lives," score=",scene.run.score)


func earlier_with_gear(field: String) -> void:
	var ctx := root.get_node("LaunchContext")
	var store := root.get_node("LocalProfile")
	ctx.sector_id = Sectors.ORBITAL.id
	check(ctx.choose_field(Sectors.ORBITAL.id, field), "Earlier verified field")
	change_scene_to_file(ctx.SELECTOR)
	await scene_changed
	current_scene.find_child("Hangar", true, false).pressed.emit()
	await scene_changed
	var panel := current_scene
	var module := panel.find_child("anchor_shot", true, false) as CheckBox
	check(module != null, "Banked Anchor Shot available in actual Hangar")
	if store.profile.equipment.secondary != "anchor_shot":
		module.button_pressed = true
		module.pressed.emit()
	panel.get_node("Content/View").toggled.emit(true)
	for i in Fittings.OPTIONS.livery.size():
		if panel.preview_choices.get("livery", "") == store.BELT_LIVERY:
			break
		panel.selectors.livery.pressed.emit()
	if not panel.get_node("Content/Appearance/Equip").disabled:
		panel.get_node("Content/Appearance/Equip").pressed.emit()
	panel.get_node("Content/Launch").pressed.emit()
	await scene_changed
	scene = current_scene
	await quiet_public_scene()
	check(scene.sector_id == Sectors.ORBITAL.id and scene.field_name() == field and scene._launch_choices.get("livery") == store.BELT_LIVERY, "Actual fitted earlier-sector launch with banked livery")
	await crossing()


func public_capture(cue: String) -> void:
	if "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		if is_instance_valid(scene):
			scene.queue_redraw()
		await RenderingServer.frame_post_draw
		var name := "n05-%s-%s.png" % [cue, active_field.to_lower()]
		check(root.get_texture().get_image().save_png("user://" + name) == OK, "Actual public capture " + name)


func anchor_capture(cue: String) -> void:
	await public_capture("anchor-" + cue)
