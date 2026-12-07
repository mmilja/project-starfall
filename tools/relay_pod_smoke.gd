extends SceneTree

var failures := 0


func _initialize() -> void:
	run_checks.call_deferred()


func check(ok: bool, description: String) -> void:
	if not ok:
		printerr(description)
		failures += 1


func capture(label: String) -> void:
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("user://f04-" + label + ".png") == OK, label)


func run_checks() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	var context := root.get_node("LaunchContext")
	var path := "user://f04-%d.save" % OS.get_process_id()
	store.save_path = path
	store.profile = store.fresh_profile()
	var rewards: Dictionary[StringName, String] = {}
	check(not context.available("the_hive"), "Fresh Hive lock")
	for id in ["orbital_defense", "dead_colony"]:
		check(store.bank_victory(id, rewards, 100) == OK and not context.available("the_hive"), "Hive requires Crimson")
	check(store.bank_victory("crimson_nebula", rewards, 200) == OK, "Bank Crimson")
	store.profile = store.fresh_profile()
	check(store.load_profile() == OK and context.available("the_hive") and "heatbloom_titanium" not in store.profile.owned_styles, "Existing Crimson opens Hive")
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	current_scene.find_child("CombatRun", true, false).pressed.emit()
	await scene_changed
	current_scene.find_child("TheHive", true, false).pressed.emit()
	for intact in [false, true]:
		current_scene.find_child("LaunchSortie", true, false).pressed.emit()
		await scene_changed
		var scene := current_scene
		check(scene.sector_id == "the_hive" and not scene.fixture_results, "Campaign launch")
		scene.set_physics_process(false)
		scene._waves.wave_index = 5
		scene.run.elapsed_time = scene._waves._wave_started_at + 3
		scene._physics_process(0.016)
		var boss = scene._terminal
		boss.damage_part(0, 99)
		if not intact:
			boss.damage_part(2, 99)
		store.save_path = path + "/missing"
		scene._physics_process(0.016)
		if intact:
			boss.confirm_salvage(2)
		check(scene.get_node("%SaveRetry").visible and "relay_pod" not in store.profile.owned_modules, "Failed save retains pending salvage")
		check(("heatbloom_titanium" in store.profile.owned_styles) == intact, "Style banked only on success")
		store.save_path = path
		scene.get_node("%SaveRetry").pressed.emit()
		scene._show_victory()
		check(store.load_profile() == OK and store.profile.owned_styles.count("heatbloom_titanium") == 1, "One persisted style")
		check(store.profile.owned_modules.count("relay_pod") == int(intact), "Salvage follows organ")
		scene.get_node("%SectorSelect").pressed.emit()
		await scene_changed
	# A third, uninterrupted run also keeps both awards idempotent.
	check(store.bank_victory("the_hive", rewards, 10) == OK and store.load_profile() == OK, "Successful repeat bank")
	var old: Dictionary = store.profile.duplicate(true)
	old.owned_styles.erase("heatbloom_titanium")
	check(store.save_profile(old) == OK and store.load_profile() == OK and "heatbloom_titanium" in store.profile.owned_styles, "Banked Hive backfill")
	current_scene.find_child("Hangar", true, false).pressed.emit()
	await scene_changed
	var hangar := current_scene
	var choice := hangar.find_child("relay_pod", true, false) as CheckBox
	choice.button_pressed = true
	choice.pressed.emit()
	hangar.get_node("Content/View").button_pressed = true
	var styles: ItemList = hangar.get_node("Content/Appearance/Styles")
	var index: int = store.STYLES.find("heatbloom_titanium")
	styles.select(index)
	styles.item_selected.emit(index)
	hangar.get_node("Content/Appearance/Equip").pressed.emit()
	await capture("fitted")
	for id in ["the_hive", "orbital_defense"]:
		context.launch(id)
		await scene_changed
		var scene := current_scene
		scene.set_physics_process(false)
		scene._ship.set_physics_process(false)
		check(scene._secondary == "relay_pod" and scene._launch_style == "heatbloom_titanium", "Equipped replay in " + id)
		var press := InputEventAction.new()
		press.action = &"secondary_fire"
		press.pressed = true
		scene._unhandled_input(press)
		scene._unhandled_input(press)
		check(scene._pods.size() == 1 and scene.run.missile_charges == 1, "One charge on deploy")
		var pod = scene._pods[0]
		var at: Vector2 = pod.position
		var heading: Vector2 = pod.direction
		scene._ship.position.x += 70
		scene._ship.rotation += 0.4
		scene._physics_process(0.25)
		scene.queue_redraw()
		await capture("arming-" + id)
		var left: float = pod.remaining
		paused = true
		scene.set_physics_process(true)
		await physics_frame
		await physics_frame
		check(pod.remaining == left and scene._missiles.is_empty(), "Pause freezes arming")
		scene.set_physics_process(false)
		paused = false
		scene._advance_pods(left - 0.001)
		check(scene._missiles.is_empty(), "No early pulse")
		scene._advance_pods(0.002)
		scene._advance_pods(1)
		check(scene._pods.is_empty() and scene._missiles.size() == 3 and scene.run.missile_charges == 1, "One delayed volley")
		for shot in scene._missiles:
			check(shot.position == at and absf(shot.direction.angle_to(heading)) < 0.06, "Captured launch transform")
		if id == "the_hive":
			scene._waves.wave_index = 5
			scene.run.elapsed_time = scene._waves._wave_started_at + 3
			scene._physics_process(0.016)
			var boss = scene._terminal
			boss.beat = boss.Beat.OPEN
			var start: Vector2 = boss.target_center(1)
			var direction := start.direction_to(boss.target_center(0))
			scene._missiles.clear()
			scene._missiles.append(scene.ProjectileStream.Shot.new(start - direction * 45, direction))
			scene._advance_contact_shots(300, Rect2(0, 0, 720, 960))
			check(scene._missiles.is_empty() and boss.hp[1] < 4 and boss.hp[0] == 18 and boss.hp[2] == 5, "First contact preserves core and organ")
		scene._launch_missiles()
		scene.retry()
		check(scene._pods.is_empty() and scene._missiles.is_empty() and scene.run.missile_charges == 2, "Retry clears pending and fired pods")
	current_scene.queue_free()
	await process_frame
	var drain_until := Time.get_ticks_msec() + 450
	while Time.get_ticks_msec() < drain_until:
		await process_frame
	quit(int(failures > 0))
