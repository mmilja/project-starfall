extends "res://../tools/crimson_nebula_smoke.gd"

func run_checks() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	store.profile = store.fresh_profile()
	for reduced in [false, true]:
		for setting in ["Reduced flash", "Reduced shake"]:
			store.profile.settings[setting] = reduced
		root.get_node("Access").apply()
		change_scene_to_file("res://combat/hive_fixture.tscn")
		await scene_changed
		var scene := current_scene
		check(scene._waves.validation_errors.is_empty(), str(scene._waves.validation_errors))
		var previous := {}
		for disrupt in [true, false, true, false]:
			scene.retry()
			scene.set_physics_process(false)
			scene._ship.set_physics_process(false)
			check(scene.run.elapsed_time == 0 and scene._bolts.is_empty(), "Fresh retry")
			var ticks := await pilot(scene, disrupt, reduced, not previous.has(disrupt))
			if previous.has(disrupt):
				check(ticks == previous[disrupt], "Retry reproduces all five clear ticks")
			previous[disrupt] = ticks
		scene.queue_free()
		await process_frame
		var until := Time.get_ticks_msec() + 400
		while Time.get_ticks_msec() < until:
			await process_frame
	quit(int(failures > 0))

func pilot(scene: Node, disrupt: bool, reduced: bool, capture: bool) -> Array:
	var waves = scene._waves
	var aims := {}
	var collected := {}
	var captures := {}
	var fired: Array = []
	var record := func(id, _at, _time): fired.append(id)
	waves.linked_fired.connect(record)
	var clears := []
	var exposed := false
	var arrival := -1.0
	var escape_lives := 0
	for tick in 12000:
		var wave: int = waves.wave_index
		if wave == 5 or scene.run.lives == 0:
			break
		var age: float = scene.run.elapsed_time - waves._wave_started_at
		var aim := 360.0
		var fire := tick > 0
		if wave == 4 and age >= 3.2 and age < 3.3:
			var signal_ship = waves._member(&"corridor_signal", scene.run.elapsed_time)
			exposed = signal_ship != null and waves.protecting_relay(signal_ship) == null
		var target = null
		for enemy in waves.live_enemies:
			if waves.protecting_relay(enemy) != null:
				continue
			if target == null or enemy.definition.id == &"signal":
				target = enemy
		if target != null:
			var pos: Vector2 = target.position
			if not aims.has(pos):
				aims[pos] = firing_x(scene._ship, pos)
			aim = aims[pos]
		if not disrupt and ((wave == 0 and age < 4) or (wave == 1 and age < 5.6)):
			aim = 360
			fire = false
		if wave == 2 and age < 3 and scene._range._pickups.is_empty():
			aim = 150
			fire = false
		if wave == 3 and age < 5.1:
			aim = 360
			fire = false
		if wave == 4 and age < 3.3:
			aim = 360 if age < 1 else 235
			fire = false
			if age < 1:
				escape_lives = scene.run.lives
			elif arrival < 0 and absf(scene._ship.position.x - 235) < 5:
				arrival = age
				check(scene.run.lives == escape_lives and age < 2.7, "Escape before Bastion fire")
		if not scene._range._pickups.is_empty():
			aim = scene._range._pickups[0].position.x
		if fire:
			Input.action_press("primary_fire")
		else:
			Input.action_release("primary_fire")
		steer(scene._ship, aim, reduced)
		var items: Array = scene._range._pickups.duplicate()
		scene._physics_process(STEP)
		if wave != waves.wave_index:
			clears.append(tick + 1)
		for item in items:
			if not scene._range._pickups.has(item) and item.position.distance_to(scene._ship.position) < 31:
				collected[item.kind] = true
		if not disrupt and wave in [1, 4] and not captures.has(wave):
			var due := 4.1 if wave == 1 else 1.1
			if age >= due:
				captures[wave] = true
				var seq = waves.sequences[1 if wave == 1 else 0]
				var shooter = waves.cued_escort(seq)
				check(shooter != null and shooter.spawn.id == (&"right_first" if wave == 1 else &"corridor_first"), "Announced shooter")
				if wave == 4:
					check(waves.protecting_relay(waves._member(&"corridor_signal", scene.run.elapsed_time)) != null, "Relay protects coordinator")
				if capture and "--capture" in OS.get_cmdline_user_args():
					scene.queue_redraw()
					await RenderingServer.frame_post_draw
					var img := root.get_texture().get_image()
					check(img.get_size() == Vector2i(720, 960), "Gameplay resolution")
					verify_color(img, shooter.position + Vector2(0, 35), Color("ffcf81"))
					if wave == 4:
						verify_color(img, Vector2(231, 468), Color("81c7ff"))
					check(img.save_png("user://hive-%s-%s.png" % [wave + 1, "reduced" if reduced else "full"]) == OK, "Capture Hive")
	check(waves.wave_index == 5 and scene.run.lives > 0, "Five live clears, ended on %d" % waves.wave_index)
	check(collected.has(0) and collected.has(1), "Collect weapon and shield")
	check(exposed, "Protection expires before next sequence")
	check(arrival > 0, "Reach escape lane")
	if disrupt:
		check(not fired.has(&"outer_first"), "Starter breaks first coordinator before discharge")
	else:
		check(scene.run.lives == 3, "Dodge without damage")
		check(fired.slice(0, 2) == [&"outer_first", &"outer_second"], "Dodge complete opening sequence")
	print("Hive disrupt=", disrupt, " reduced=", reduced, " clears=", waves.wave_index, " lives=", scene.run.lives, " pickups=", collected.keys(), " heavy margin=", 2.7 - arrival)
	waves.linked_fired.disconnect(record)
	for action in ["steer_left", "steer_right", "primary_fire"]:
		Input.action_release(action)
	return clears

func verify_color(img: Image, point: Vector2i, expected: Color) -> void:
	var pixel := img.get_pixelv(point)
	check(Vector3(pixel.r, pixel.g, pixel.b).distance_to(Vector3(expected.r, expected.g, expected.b)) < 0.2, "Rendered cue at %s" % point)
