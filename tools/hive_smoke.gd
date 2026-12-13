extends "crimson_nebula_smoke.gd"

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
			var target := 0 if not disrupt else (1 if previous.has(disrupt) else 2)
			await fly_regent(scene, target, reduced)
			previous[disrupt] = ticks
		check_regent_resolution(scene)
		check_links(scene)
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


func fly_regent(scene: Node, target: int, reduced: bool, fixture := true) -> void:
	for tick in 130:
		scene._physics_process(STEP)
		if scene._terminal != null:
			break
	var boss = scene._terminal
	if boss == null:
		check(false, "Hive corridor hands off to Regent")
		return
	check(boss.name == &"BroodRegent" and scene.fixture_results == fixture, "Expected Regent launch context")
	var lanes := []
	for part in 3:
		lanes.append(firing_x(scene._ship, boss.target_center(part)))
	var lives: int = scene.run.lives
	var fired := []
	boss.bolt_launched.connect(func(at, _dir): fired.append(at))
	var marks := {}
	for tick in 5400:
		if boss.beat in [boss.Beat.SHOW_FIRST, boss.Beat.SHOW_SECOND, boss.Beat.OPEN] and not marks.has(boss.beat):
			marks[boss.beat] = true
			if target == 0 and ("--capture" in OS.get_cmdline_user_args() or "--render-remix" in OS.get_cmdline_user_args()):
				await RenderingServer.frame_post_draw
				var img := root.get_texture().get_image()
				var point: Vector2 = boss.target_center(0)
				var color: Color = boss.CYAN
				if boss.beat != boss.Beat.OPEN:
					point = boss.target_center(1 + boss.beat) + Vector2.DOWN * 35
					color = boss.AMBER
				verify_color(img, Vector2i(point), color)
				check(img.save_png("user://hive-regent-%s-%s.png" % [boss.beat, "reduced" if reduced else "full"]) == OK, "Save Regent cue")
		var aim := target if boss.hp[target] > 0 else 0
		if fired.size() < 2:
			# Enter the first barrel's lane during its demonstration, then cross
			# to the center gap when the second barrel is announced.
			var dodge_x: float = boss.target_center(1).x if boss.beat == boss.Beat.SHOW_FIRST else 360.0
			steer(scene._ship, dodge_x, reduced)
			Input.action_release("primary_fire")
		else:
			steer(scene._ship, lanes[aim], reduced)
			if absf(scene._ship.position.x - lanes[aim]) < 6:
				Input.action_press("primary_fire")
			else:
				Input.action_release("primary_fire")
		scene._physics_process(STEP)
		if boss.outcome != boss.Outcome.FIGHTING:
			break
	for action in ["primary_fire", "steer_left", "steer_right"]:
		Input.action_release(action)
	check(fired.slice(0, 2) == [boss.target_center(1), boss.target_center(2)], "Demonstrated volley order")
	check(scene.run.lives == lives and boss.core_destroyed(), "Starter clears Regent without losing a life")
	if not boss.core_destroyed():
		return
	check((boss.final_hp[1] == 0) == (target == 1), "Independent outer assembly")
	if target == 2:
		check(boss.survivors.is_empty() and scene.get_node("%ResultTitle").text.contains("no boss salvage"), "Lost organ label")
	else:
		check(boss.survivors == [2] and boss.results.get_child_count() == 2, "Only organ offers salvage")
		if boss.results.get_child_count() == 2:
			boss.results.get_child(1).pressed.emit()
		boss.confirm_salvage(2)
		check(scene.run.pending_unlocks.has(&"relay_pod") and scene.run.pending_unlocks.size() == (2 if scene.sector_id == "the_hive_remix" else 1) and scene.get_node("%ResultTitle").text.contains("Relay Pod") and (scene.fixture_results or (scene._victory_saved and ("recovered" in scene.get_node("%ResultTitle").text or "already owned" in scene.get_node("%ResultTitle").text)) or (not scene._victory_saved and "pending" in scene.get_node("%ResultTitle").text)), "One confirmed recovery with truthful save status")
	print("Regent target=", target, " reduced=", reduced, " final hp=", boss.final_hp, " lives=", scene.run.lives)


func check_regent_resolution(scene: Node) -> void:
	for stream in 3:
		var boss := start_wave_six_terminal(scene)
		boss.beat = boss.Beat.OPEN
		boss.hp = [1, 4, 1]
		scene.run.lives = 1
		var streams := [scene._cannon.pulses, scene._missiles, scene._reflected]
		for part in [0, 2]:
			var start: Vector2 = boss.target_center(part) + Vector2.DOWN * (boss.target_radius(part) + 2)
			streams[(stream + part) % 3].append(scene.ProjectileStream.Shot.new(start, Vector2.UP))
		scene._launch_terminal_bolt(scene._ship.position + Vector2.UP * 5, Vector2.DOWN)
		scene._physics_process(STEP)
		check(scene.run.lives == 0 and boss.final_hp == [0, 4, 0] and boss.outcome == boss.Outcome.VICTORY, "Final organ/core snapshot and last-life victory")
	var boss := start_wave_six_terminal(scene)
	scene.run.lives = 1
	scene._launch_terminal_bolt(scene._ship.position + Vector2.UP * 5, Vector2.DOWN)
	scene._physics_process(STEP)
	check(boss.outcome == boss.Outcome.DEFEAT, "Last life with living core")


func check_links(scene: Node) -> void:
	for part in [1, 2]:
		var boss := start_wave_six_terminal(scene)
		boss.advance_pattern(1.71)
		check(scene._bolts.size() == 1, "One bolt before interruption")
		if scene._bolts.is_empty():
			return
		var first = scene._bolts[0]
		boss.damage_part(part, boss.hp[part])
		boss.advance_pattern(5.6)
		check(scene._bolts[0] == first, "Fired bolt survives interruption")
		var expected := 3 if part == 1 else 1
		check(scene._bolts.size() == expected, "Remaining and subsequent linked shots")
