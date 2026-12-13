extends "access_smoke.gd"


func verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	var ctx := root.get_node("LaunchContext")
	store.save_path = "user://l02-handoff.save"
	store.profile = store.fresh_profile()
	var access := root.get_node("Access")
	store.profile.settings.primary_fire = {"key": KEY_V}
	access.apply()
	for trial in 4:
		var replay := trial == 2
		var finale := trial == 3
		if not replay:
			store.profile.sector_records.clear()
		if finale:
			for id in store.catalog.sectors:
				if not store.catalog.is_remix(id) and id != "final_armada":
					store.profile.sector_records[id] = {"best_score": 1}
		ctx.sector_id = "final_armada" if finale else "orbital_defense"
		change_scene_to_file(ctx.SELECTOR)
		await scene_changed
		await process_frame
		key(KEY_ENTER)
		await scene_changed
		var scene := current_scene
		scene.set_physics_process(false)
		scene._ship.set_physics_process(false)
		key_event(KEY_V, true)
		check(Input.is_action_pressed("primary_fire"), "Remapped starter fire")
		key_event(KEY_V, false)
		# Keep the flight tests separate. Advance to the authored boss for each save boundary.
		scene._waves.live_enemies.clear()
		scene._waves.wave_index = scene.encounter.waves.size() - 1
		scene._waves._begin_wave()
		scene.run.advance(scene.TERMINAL_WARNING_SECONDS)
		scene._physics_process(1.0 / 60)
		var boss = scene._terminal
		if boss == null:
			check(false, "Missing authored boss")
			quit(1)
			return
		for i in boss.hp.size():
			if i != 1 or trial != 1:
				boss.hp[i] = 0
		var path: String = store.save_path
		if trial == 1:
			store.save_path += "/missing"
		key_event(KEY_ENTER, true)
		scene._physics_process(1.0 / 60)
		key_event(KEY_ENTER, true, true)
		key_event(KEY_ENTER, false)
		if trial == 1:
			check(boss.outcome == boss.Outcome.OFFER, "Held confirm leaves salvage open")
			key(KEY_ENTER)
			check(scene.get_node("%SaveRetry").has_focus() and not scene.get_node("%NextSector").visible, "Pending first clear focuses Retry Save")
			store.save_path = path
			key(KEY_ENTER)
		check(scene._victory_saved, "Banked victory")
		if replay or finale:
			check(scene.get_node("%RetryButton").has_focus(), "Replay and ending keep Retry focus")
			check(scene.get_node("%NextSector").visible == replay, "Only nonfinal routes have a next sector")
			continue
		var next := scene.get_node("%NextSector") as Button
		check(next.has_focus() and next.text == "Continue to Dead Colony", "Banked first clear focuses named next sector")
		check(scene.get_node("%DefeatReturnButton").visible and scene.get_node("%RetryButton").visible, "Hangar and Retry available")
		key(KEY_ENTER)
		await scene_changed
		await process_frame
		key_event(KEY_ENTER, true, true)
		key_event(KEY_ENTER, false)
		check(ctx.sector_id == "dead_colony" and current_scene.selector, "Continue stops on next briefing")
		current_scene.options.get_node("Hangar").pressed.emit()
		await scene_changed
		current_scene.get_node("Content/Back").pressed.emit()
		await scene_changed
		check(ctx.sector_id == "dead_colony" and current_scene.options.get_node("LaunchSortie").has_focus(), "Hangar Back restores next briefing")
	current_scene.queue_free()
	await process_frame
	var drain_until := Time.get_ticks_msec() + 400
	while Time.get_ticks_msec() < drain_until:
		await process_frame
	print("L02 campaign handoff failures=", failures)
	quit(int(failures > 0))
