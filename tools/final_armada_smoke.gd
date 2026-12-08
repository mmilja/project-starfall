extends "crimson_nebula_smoke.gd"

func run_checks() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	store.profile = store.fresh_profile()
	for mouse in [false, true]:
		for setting in ["Reduced flash", "Reduced shake"]:
			store.profile.settings[setting] = mouse
		root.get_node("Access").apply()
		change_scene_to_file("res://combat/final_armada_fixture.tscn")
		await scene_changed
		var scene := current_scene
		scene.set_physics_process(false)
		scene._ship.set_physics_process(false)
		check(scene._waves.validation_errors.is_empty(), str(scene._waves.validation_errors))
		var first := await flight(scene, mouse, true)
		scene.retry()
		check(scene.run.elapsed_time == 0 and scene._range._pickups.is_empty() and scene._bolts.is_empty() and scene.run.missile_charges == 2, "Retry resets combat")
		check(first == await flight(scene, mouse, false), "Retry reproduces spawn, clear and pickup ticks")
		scene.queue_free()
		await process_frame
	await create_timer(0.5).timeout
	quit(int(failures > 0))


func flight(scene: Node, mouse: bool, capture: bool) -> Array:
	var waves = scene._waves
	var right_route := mouse or "--mixed" in OS.get_cmdline_user_args()
	var flank := 648.0 if right_route else 72.0
	for i in 180:
		steer(scene._ship, flank, mouse)
	var first_seen := {}
	var clears := []
	var order := []
	var shots := []
	var linked := func(id, _pos, _time): order.append(id)
	var launched := func(curve): shots.append(curve.mirrored)
	waves.linked_fired.connect(linked)
	waves.curve_launched.connect(launched)
	var margins := {}
	var labels := {}
	var entries := {}
	var pickup_tick := -1
	var restored := false
	for tick in 3600:
		var wave: int = waves.wave_index
		if wave == 3:
			break
		var age: float = scene.run.elapsed_time - waves._wave_started_at
		if not entries.has(wave):
			entries[wave] = scene._ship.position.x
		var aim := 360.0
		var fire := false
		var label := ""
		if wave == 0:
			aim = 280 if age < 5.15 else flank
			var rook = waves._member(&"signal_rook", scene.run.elapsed_time)
			if rook != null and rook.ambush != null and rook.visibility > 0 and rook.visibility < 1:
				label = "picket"
		elif wave == 1:
			aim = 155 if right_route else 570
			if waves.cued_escort(waves.sequences[0]) != null:
				label = "order"
			if age >= 4.5 and not waves.live_enemies.is_empty():
				var target = waves.live_enemies.back() if right_route else waves.live_enemies.front()
				aim = firing_x(scene._ship, target.position)
				fire = absf(scene._ship.position.x - aim) < 6
		else:
			if age >= 4.4 and age < 5.25:
				aim = 504
			if age > 7.8 and age < 9.0:
				aim = firing_x(scene._ship, Vector2(216, 520))
				fire = absf(scene._ship.position.x - aim) < 6
			if waves.current_rail() != null and age > 1:
				label = "rail"
			if waves.warning_curve != null:
				check(waves.current_rail() == null, "Curved preview follows rail")
				label = "gravity-east" if waves.warning_curve.mirrored else "gravity-west"
		if not label.is_empty() and not labels.has(label):
			labels[label] = true
			if capture and "--capture" in OS.get_cmdline_user_args():
				await save_frame(scene, label, mouse)
		if tick == 0:
			var launch := InputEventAction.new()
			launch.action = &"secondary_fire"
			launch.pressed = true
			scene._unhandled_input(launch)
		if fire:
			Input.action_press("primary_fire")
		else:
			Input.action_release("primary_fire")
		steer(scene._ship, aim, mouse)
		if not margins.has(wave) and absf(aim - scene._ship.position.x) < 6:
			margins[wave] = [3.5, 2.5, 3.4][wave] - age - STEP
		if wave == 2 and age > 5.25 and not margins.has("curve") and absf(scene._ship.position.x - 360) < 6:
			margins["curve"] = 6.25 - age - STEP
		var items: Array = scene._range._pickups.duplicate()
		var charges: int = scene.run.missile_charges
		scene._physics_process(STEP)
		for item in items:
			if not scene._range._pickups.has(item) and scene._ship.position.distance_to(item.position) < 31:
				pickup_tick = tick + 1
				restored = charges == 1 and scene.run.missile_charges == 2
		for enemy in waves.live_enemies:
			if not first_seen.has(enemy.spawn.id):
				first_seen[enemy.spawn.id] = tick + 1
		if waves.wave_index != wave:
			clears.append(tick + 1)
	waves.linked_fired.disconnect(linked)
	waves.curve_launched.disconnect(launched)
	for action in ["steer_left", "steer_right", "primary_fire", "secondary_fire"]:
		Input.action_release(action)
	check(waves.wave_index == 3 and "Command Bastion inbound" in scene._wave_label.text, "Flagship handoff")
	check(order.slice(0, 2) == [&"outer_first", &"outer_second"], "Announced escort order")
	check(shots == [false, true], "Both gravity discharges in order: %s" % str(shots))
	print("lives=", scene.run.lives, " restored=", restored, " labels=", labels)
	check(scene.run.lives == 3 and restored and labels.size() == 5, "Contact-free clears, restored charge and five cues")
	check(margins.size() == 4 and margins.values().min() > 0, "Reach safe lanes before discharge")
	if capture and "--capture" in OS.get_cmdline_user_args():
		await save_frame(scene, "flagship", mouse)
	print("Armada mouse=", mouse, " clears=", clears, " pickup=", pickup_tick, " spawns=", first_seen, " margins=", margins, " entries=", entries)
	return [clears, first_seen, pickup_tick]


func save_frame(scene: Node, label: String, reduced: bool) -> void:
	scene.queue_redraw()
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	check(im.get_size() == Vector2i(720, 960), "Gameplay scale")
	check(im.save_png("user://armada-%s-%s.png" % [label, "reduced" if reduced else "full"]) == OK, label)
