extends "res://../tools/final_armada_smoke.gd"


func run_checks() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	var context := root.get_node("LaunchContext")
	var path := "user://g05-%d.save" % OS.get_process_id()
	store.save_path = path
	store.profile = store.fresh_profile()
	var rewards: Dictionary[StringName, String] = {}
	for id in ["orbital_defense", "dead_colony", "crimson_nebula", "the_hive", "event_horizon"]:
		check(not context.available("final_armada"), "Final Armada requires banked Event Horizon")
		check(store.bank_victory(id, rewards, 100) == OK, "Bank " + id)
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	current_scene.find_child("CombatRun", true, false).pressed.emit()
	await scene_changed
	current_scene.find_child("FinalArmada", true, false).pressed.emit()
	for route: int in [0, 8, 1, 2, 3, 4, 5, 6, 7]:
		var mask := int(route) % 8
		var reduced := route == 8 or mask % 2 == 1
		for setting in ["Reduced flash", "Reduced shake"]:
			store.profile.settings[setting] = reduced
		check(store.save_profile(store.profile) == OK, "Persist test settings")
		root.get_node("Access").apply()
		current_scene.find_child("LaunchSortie", true, false).pressed.emit()
		await scene_changed
		var scene := current_scene
		check(scene.sector_id == "final_armada" and not scene.fixture_results, "Public final sector")
		scene.set_physics_process(false)
		scene._ship.set_physics_process(false)
		await flight(scene, reduced, false)
		while scene._terminal == null:
			scene._physics_process(STEP)
		var boss = scene._terminal
		var lanes := []
		for part in 4:
			lanes.append(firing_x(scene._ship, boss.target_center(part)))
		var before: Dictionary = store.profile.duplicate(true)
		if route == 0:
			store.save_path = path + "/missing"
		var seen := {}
		var emissions := [0, 0, 0]
		var live_lanes := {}
		boss.bolt_launched.connect(func(origin, _direction):
			check(boss.hp[boss.cycle + 1] > 0, "Disabled assembly suppresses straight fire")
			live_lanes[origin.x] = true
			emissions[boss.cycle] += 1)
		boss.curve_launched.connect(func(_curve):
			check(boss.hp[3] > 0, "Disabled assembly suppresses curved fire")
			emissions[2] += 1)
		for tick in 6500:
			var part := 0
			for i in range(1, 4):
				if mask & (1 << (i - 1)) and boss.hp[i] > 0:
					part = i
					break
			var aim := float(lanes[part])
			if part == 0 and boss.elapsed < boss.OPEN:
				aim = 360.0
			steer(scene._ship, aim, reduced)
			if absf(scene._ship.position.x - aim) < 6 and (part > 0 or (seen.size() == 3 and boss.exposed(0))):
				Input.action_press("primary_fire")
			else:
				Input.action_release("primary_fire")
			if boss.elapsed >= boss.OPEN:
				seen[boss.cycle] = true
			if mask == 0 and "--capture" in OS.get_cmdline_user_args():
				if boss.elapsed > 0.5 and boss.elapsed < 0.5 + STEP:
					await save_frame(scene, "command-%d" % boss.cycle, reduced)
				if boss.elapsed >= boss.OPEN and boss.elapsed < boss.OPEN + STEP:
					await save_frame(scene, "open-%d" % boss.cycle, reduced)
			scene._physics_process(STEP)
			if boss.core_destroyed():
				break
		Input.action_release("primary_fire")
		check(boss.core_destroyed() and seen.size() == 3, "Starter clears all openings mask %d" % mask)
		for i in 3:
			check((boss.hp[i + 1] == 0) == bool(mask & (1 << i)), "Target isolation mask %d assembly %d" % [mask, i])
		if route == 0:
			check(live_lanes.size() == 3 and emissions.min() > 0 and emissions[1] >= 2, "Three live attack patterns")
			check("Pending" in scene._final_score.text and "Glacier Stencil" in scene._final_score.text and "Campaign complete" not in scene.get_node("%ResultTitle").text, "Pending reward shown before ending")
			check(store.profile == before and not store.campaign_complete() and scene.get_node("%SaveRetry").visible, "Failed ending remains pending")
			store.save_path = path
			check(store.load_profile() == OK and store.profile == before, "Disk remains unchanged")
			scene.get_node("%SaveRetry").pressed.emit()
		scene._show_victory()
		check(store.profile.sector_records.final_armada.best_score >= scene.run.score, "Final personal best")
		check(store.load_profile() == OK and store.campaign_complete() and store.profile.owned_styles.count("glacier_stencil") == 1, "One persisted ending reward")
		check("Campaign complete" in scene.get_node("%ResultTitle").text, "Ending shown after commit")
		if mask == 7:
			scene.get_node("%DefeatReturnButton").pressed.emit()
		else:
			scene.get_node("%SectorSelect").pressed.emit()
		await scene_changed
	var hangar := current_scene
	var index: int = store.STYLES.find("glacier_stencil")
	hangar.get_node("Content/Appearance/Styles").item_selected.emit(index)
	hangar.get_node("Content/Appearance/Equip").pressed.emit()
	for id: String in store.catalog.sectors:
		if not store.catalog.is_campaign(id):
			continue
		change_scene_to_file(context.SELECTOR)
		await scene_changed
		for hidden in [store.Catalog.CRIMSON_REMIX, store.Catalog.HIVE_REMIX]:
			check(current_scene.find_child(String(hidden.display_name).to_pascal_case(), true, false) == null, "Internal remix absent from selector")
		if context.sector_id != id:
			current_scene.find_child(id.to_pascal_case(), true, false).pressed.emit()
		check("Completed" in current_scene.find_child("Briefing", true, false).text, "Cleared briefing " + id)
		current_scene.find_child("LaunchSortie", true, false).pressed.emit()
		await scene_changed
		check(current_scene.sector_id == id and current_scene._fittings._style == "glacier_stencil", "Glacier replay " + id)
		if id == "final_armada" and "--capture" in OS.get_cmdline_user_args():
			await save_frame(current_scene, "glacier", false)
	var replay := current_scene
	replay.set_physics_process(false)
	replay._waves.wave_index = 3
	replay.run.elapsed_time = replay._waves._wave_started_at + 3
	replay._physics_process(STEP)
	var final_boss = replay._terminal
	final_boss.elapsed = final_boss.OPEN
	final_boss.hp[0] = 1
	replay.run.lives = 1
	var start: Vector2 = final_boss.target_center(0) + Vector2.DOWN * (final_boss.target_radius(0) + 2)
	replay._cannon.pulses.append(replay.ProjectileStream.Shot.new(start, Vector2.UP))
	replay._launch_terminal_bolt(replay._ship.position + Vector2.UP * 5, Vector2.DOWN)
	replay._physics_process(STEP)
	check(replay.run.lives == 0 and final_boss.outcome == final_boss.Outcome.VICTORY, "Core wins last-life collision")
	replay.queue_free()
	await process_frame
	await create_timer(0.5).timeout
	quit(int(failures > 0))
