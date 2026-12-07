extends "res://../tools/crimson_nebula_smoke.gd"

func run_checks() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	store.profile = store.fresh_profile()
	for mouse in [false, true]:
		for setting in ["Reduced flash", "Reduced shake"]:
			store.profile.settings[setting] = mouse
		root.get_node("Access").apply()
		change_scene_to_file("res://combat/event_horizon_fixture.tscn")
		await scene_changed
		var scene := current_scene
		scene.set_physics_process(false)
		scene._ship.set_physics_process(false)
		check(scene._waves.validation_errors.is_empty(), "Encounter validates")
		await flight(scene, mouse)
		var boss := start_wave_six_terminal(scene)
		boss.elapsed = boss.OPEN_AT
		boss.hp = [1, 1]
		for part in 2:
			var stream: Array = scene._reflected if part else scene._cannon.pulses
			stream.append(scene.ProjectileStream.Shot.new(boss.target_center(part) + Vector2.DOWN * (boss.target_radius(part) + 2), Vector2.UP))
		scene._physics_process(STEP)
		check(boss.final_hp == [0, 0] and boss.survivors.is_empty(), "Final-step regulator and core")
		scene.queue_free()
		await process_frame
	var until := Time.get_ticks_msec() + 400
	while Time.get_ticks_msec() < until:
		await process_frame
	quit(int(failures > 0))


func flight(scene: Node, mouse: bool) -> void:
	var waves = scene._waves
	var flank := 648.0 if mouse else 72.0
	var margin := -1.0
	var lives := 0
	var collected := {}
	var captures := {}
	var guides := {}
	var crossings := {}
	var lens_shots := []
	var boss_shots := []
	var boss_aim := 360.0
	var lens_aim := firing_x(scene._ship, Vector2(216, 520))
	var ready_to_fire := false
	for tick in 9000:
		var wave: int = waves.wave_index
		var age: float = scene.run.elapsed_time - waves._wave_started_at
		var aim := 360.0
		var fire := false
		var boss = scene._terminal
		var cue = waves.warning_curve
		var label := ""
		if wave == 3:
			if mouse and age < 4:
				aim = lens_aim
				fire = absf(scene._ship.position.x - aim) < 5
			elif age > 8:
				aim = flank
		if wave == 4:
			if lives == 0:
				lives = scene.run.lives
				check(absf(scene._ship.position.x - flank) < 5, "Begin Bridge at intended flank")
			if margin < 0 and absf(scene._ship.position.x - aim) < 5:
				margin = waves.current_rail().active_at() - age
			if cue != null and age > 1.15:
				label = "bridge-preview"
			elif waves.current_rail() != null and waves.rail_active(waves.current_rail()) and not scene._bolts.is_empty():
				label = "bridge-overlap"
		if boss != null:
			if boss.outcome != boss.Outcome.FIGHTING:
				break
			cue = boss.preview
			if not ready_to_fire:
				boss_aim = firing_x(scene._ship, boss.target_center(1))
				boss.curve_launched.connect(func(curve): boss_shots.append(curve.mirrored))
				ready_to_fire = true
			if mouse and boss.hp[1] > 0 and boss.cycle >= 2:
				aim = boss_aim
				fire = absf(scene._ship.position.x - aim) < 5
			else:
				fire = boss.cycle >= (4 if mouse else 2)
			if cue != null:
				label = "custodian-preview"
			elif boss.exposed(0):
				label = "core-open"
		if cue != null and not guides.has(cue):
			guides[cue] = cue.preview()
		if wave == 3 and cue != null:
			label = "lens-preview"
		if label != "" and not captures.has(label):
			captures[label] = true
			if "--capture" in OS.get_cmdline_user_args():
				scene.queue_redraw()
				await RenderingServer.frame_post_draw
				var im := root.get_texture().get_image()
				check(im.get_size() == Vector2i(720, 960), "Combat resolution")
				if cue != null:
					check_ink(im, Vector2i(cue.preview()[45]), Color("#ffe3a0"))
					check_ink(im, Vector2i(cue.preview()[-1] + Vector2(-8, 5)), Color("#ffe3a0"))
				if wave == 4:
					check_ink(im, Vector2i(333, 812), Color("#a2fff0"))
					if label == "bridge-overlap":
						check_ink(im, Vector2i(scene._bolts[0].position), scene.BOLT_COLOR)
				if label == "core-open":
					check_ink(im, Vector2i(boss.target_center(0)), Color("#afffeb"))
				check(im.save_png("user://horizon-%s-%s.png" % [label, "reduced" if mouse else "full"]) == OK, "Save " + label)
		if fire:
			Input.action_press("primary_fire")
		else:
			Input.action_release("primary_fire")
		steer(scene._ship, aim, mouse)
		var items: Array = scene._range._pickups.duplicate()
		scene._physics_process(STEP)
		for item in items:
			if not scene._range._pickups.has(item) and item.position.distance_to(scene._ship.position) < 31:
				collected[item.kind] = true
		for bolt in scene._bolts:
			if bolt.curve == null:
				continue
			var sample := roundi(bolt.age / STEP)
			if sample in [30, 60, 89]:
				check(guides.has(bolt.curve) and bolt.position.distance_to(guides[bolt.curve][sample]) < 0.02, "Preview and live crossing")
				crossings[wave] = true
			if wave == 3 and sample == 1:
				lens_shots.append(bolt.curve.mirrored)
		if wave == 4 and waves.wave_index == 5:
			check(scene.run.lives == lives and margin > 0, "Survived marked gap")
		if scene.run.lives == 0:
			break
	for action in ["primary_fire", "steer_left", "steer_right"]:
		Input.action_release(action)
	var boss = scene._terminal
	check(boss != null and waves.wave_index == 6, "Natural six-wave clear")
	if boss == null:
		return
	check(boss_shots.slice(0, 2) == [false, true], "Boss alternates after teaching cycle")
	if mouse:
		check(boss_shots.size() == 3 and boss.survivors.is_empty() and boss.final_hp == [0, 0], "Destroyed regulator simplifies later cycles")
	else:
		check(boss.survivors == [1] and boss.results.get_child_count() == 2, "Single surviving regulator offer")
		boss.confirm_salvage(1)
		boss.confirm_salvage(1)
		check(scene.run.pending_unlocks == {&"flux_regulator": "Flux Regulator"}, "One stable reward")
	check(lens_shots == ([true] if mouse else [false, true]), "Return fire cancels flank emitter: %s" % str(lens_shots))
	check(crossings.size() == 6 and captures.size() == 5, "All waves exercised")
	check(collected.has(0) and collected.has(1), "Both pickups accessible")
	print("G02 mouse=", mouse, " lives=", scene.run.lives, " escape margin=", margin, " pickups=", collected, " captured HP=", boss.final_hp)

func check_ink(im: Image, point: Vector2i, color: Color) -> void:
	for y in range(-2, 3):
		for x in range(-2, 3):
			var ink := im.get_pixelv(point + Vector2i(x, y))
			if Vector3(ink.r, ink.g, ink.b).distance_to(Vector3(color.r, color.g, color.b)) < 0.16:
				return
	check(false, "Missing rendered cue at %s" % point)
