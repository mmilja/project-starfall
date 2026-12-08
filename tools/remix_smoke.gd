extends "hive_smoke.gd"

const ORIGINALS := ["crimson_nebula", "the_hive"]

func run_checks() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	var context := root.get_node("LaunchContext")
	store.save_path = "user://i02-remix-test.save"
	if "--reopen-remix" in OS.get_cmdline_user_args():
		check(store.load_profile() == OK, "Cold reopen")
		for source in ORIGINALS:
			check(store.profile.sector_records[source].best_score == 123456 and store.profile.remix_records[source + "_remix"].best_score > 0, "Cold records " + source)
		for id in ["threadbeam", "interceptor_pod", "quick_charge_cell"]:
			check(store.profile.owned_modules.count(id) == 1, "Cold I03 recovery " + id)
		check("flare_cannon" in store.profile.owned_modules and "relay_pod" in store.profile.owned_modules, "Cold salvage")
		quit(int(failures > 0))
		return
	var order := ORIGINALS.duplicate()
	if "--reverse" in OS.get_cmdline_user_args():
		order.reverse()
	var legacy: Dictionary = store.fresh_profile()
	legacy.version = 2
	for key in ["appearance_choices", "preset_slots", "remix_records"]:
		legacy.erase(key)
	for completed in [false, true]:
		if completed:
			for id in store.catalog.sectors:
				if not store.catalog.is_remix(id):
					legacy.sector_records[id] = {"best_score": 123456}
			legacy.owned_styles.append_array(["ceramic_patrol", "heatbloom_titanium"])
			legacy.equipped_style = "ceramic_patrol"
		var file := FileAccess.open(store.save_path, FileAccess.WRITE)
		file.store_var(legacy)
		file.close()
		check(store.load_profile() == OK, "Read H profile")
		for key in legacy:
			if key != "version":
				check(store.profile[key] == legacy[key], "Preserved H field " + key)
		check(store.profile.remix_records == {} and store.profile.appearance_choices == {} and store.profile.preset_slots == [null, null, null], "Phase I defaults")
		for source in ORIGINALS:
			check(context.available(source + "_remix") == completed, "Banked prerequisite " + source)
	check(store.save_profile(store.profile) == OK, "Publish migrated profile")
	var damaged := FileAccess.open(store.save_path, FileAccess.WRITE)
	damaged.store_8(42)
	damaged.close()
	check(store.load_profile() == OK and store.profile.sector_records == legacy.sector_records, "Recover H backup")
	for source in order:
		var id: String = source + "_remix"
		for mouse in [false, true]:
			context.launch_remix(id)
			await scene_changed
			var scene := current_scene
			scene.set_physics_process(false)
			scene._ship.set_physics_process(false)
			check(scene.sector_id == id and scene._waves.validation_errors.is_empty(), "Internal launch " + id)
			var old: Dictionary = store.profile.duplicate(true)
			var path: String = store.save_path
			if not mouse:
				store.save_path += "/missing"
			await fly_route(scene, mouse)
			var recovery := "threadbeam" if source == "crimson_nebula" else "interceptor_pod"
			check(scene.run.pending_unlocks.has(recovery) and store.profile == old, "Marked carrier pending until victory")
			if scene._waves.wave_index != 3:
				for enemy in scene._waves.live_enemies:
					print("Remaining ", enemy.spawn.id, " position=", enemy.position, " health=", enemy.health, " ship=", scene._ship.position)
				check(false, "Could not reach boss")
				quit(1)
				return
			if source == ORIGINALS[0]:
				await check_frigate(scene, mouse, false, false, true)
			else:
				await fly_regent(scene, 0, mouse, false)
			if not mouse:
				check(store.profile == old and scene.get_node("%SaveRetry").visible, "Unbanked result on failed write")
				store.save_path = path
				scene.get_node("%SaveRetry").pressed.emit()
			check(scene._victory_saved and store.load_profile() == OK, "Reopen banked victory")
			check(store.profile.sector_records == legacy.sector_records and store.profile.remix_records[id].best_score == maxi(scene.run.score, old.remix_records.get(id, {}).get("best_score", 0)), "Independent best")
			check(store.profile.owned_modules.count(recovery) == 1, "Carrier banked once")
			check(store.profile.owned_modules.count("quick_charge_cell") == int(source == order.back()), "Both remix clears bank the cell once")
			for other in old.remix_records:
				if other != id:
					check(store.profile.remix_records[other] == old.remix_records[other], "Other remix best")
			if mouse:
				scene.get_node("%RetryButton").pressed.emit()
				check(scene.sector_id == id and scene.run.elapsed_time == 0, "Same route Retry")
			else:
				scene.get_node("%DefeatReturnButton").pressed.emit()
				await scene_changed
				current_scene.get_node("Content/Launch").pressed.emit()
				await scene_changed
				check(current_scene.sector_id == id, "Internal Hangar relaunch")
	current_scene.queue_free()
	await process_frame
	var until := Time.get_ticks_msec() + 400
	while Time.get_ticks_msec() < until:
		await process_frame
	quit(int(failures > 0))

func fly_route(scene: Node, mouse: bool) -> void:
	var lanes := {}
	var observed := {}
	for tick in 10800:
		var waves = scene._waves
		var index: int = waves.wave_index
		if not observed.has(str(index)):
			observed[str(index)] = true
			print("Entry ", index, " ship=", scene._ship.position)
		if index == 3 or scene.run.lives == 0:
			break
		var age: float = scene.run.elapsed_time - waves._wave_started_at
		var aim := 360.0
		var fire := false
		for enemy in waves.live_enemies:
			if enemy.visibility < 1.0 or enemy.route.exits_on_completion:
				continue
			if not lanes.has(enemy.position):
				lanes[enemy.position] = firing_x(scene._ship, enemy.position)
			aim = lanes[enemy.position]
			fire = true
			break
		if not waves.mines.is_empty():
			observed[index] = true
		if scene.sector_id == "the_hive_remix" and age < 3.0:
			aim = 200
			fire = false
		steer(scene._ship, aim, mouse)
		if fire and absf(scene._ship.position.x - aim) < 8:
			Input.action_press("primary_fire")
		else:
			Input.action_release("primary_fire")
		scene._physics_process(STEP)
		if waves.wave_index != index:
			print(scene.sector_id, " mouse=", mouse, " wave=", index, " clear_tick=", tick+1, " lives=", scene.run.lives)
			check(waves.mines.is_empty(), "Outstanding mine resolved at transition")
		if "--render-remix" in OS.get_cmdline_user_args() and tick == 90:
			await RenderingServer.frame_post_draw
			var frame := root.get_texture().get_image()
			check(frame != null and frame.save_png("user://%s-%s.png" % [scene.sector_id, mouse]) == OK, "Rendered remix frame")
	Input.action_release("primary_fire")
	if scene.sector_id == "the_hive_remix":
		check(observed.has(0) and observed.has(1), "Witness isolated mine and holding carrier mine")
