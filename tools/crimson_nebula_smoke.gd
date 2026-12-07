extends SceneTree

const STEP := 1.0 / 60
const FIXTURE := "res://combat/crimson_nebula_fixture.tscn"
var failures := 0

func _initialize() -> void:
	run_checks.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)

func steer(ship: Node2D, target: float, mouse: bool) -> void:
	var delta := target - ship.position.x
	if mouse:
		var event := InputEventMouseMotion.new()
		event.screen_relative = Vector2(1, 0)
		event.position = Vector2(target, ship.position.y)
		ship._input(event)
	else:
		Input.action_release("steer_left")
		Input.action_release("steer_right")
		if absf(delta) > 4.6:
			Input.action_press("steer_right" if delta > 0 else "steer_left")
	ship._physics_process(STEP)

func firing_x(ship: Node2D, target: Vector2) -> float:
	var best := INF
	var aim := 360.0
	for x in range(72, 649):
		var path = ship._flight_path
		var origin: Vector2 = path.position_at_distance(path.distance_at_x(x))
		var forward: Vector2 = path.upward_normal_at_x(x)
		var miss := absf(forward.cross(target - origin))
		if miss < best:
			best = miss
			aim = x
	return aim

func run_checks() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	store.profile = store.fresh_profile()
	for reduced in [false, true]:
		store.profile.settings["Reduced flash"] = reduced
		store.profile.settings["Reduced shake"] = reduced
		root.get_node("Access").apply()
		change_scene_to_file(FIXTURE)
		await scene_changed
		var scene := current_scene
		scene.set_physics_process(false)
		scene._ship.set_physics_process(false)
		check(scene._waves.validation_errors.is_empty(), "Invalid authored encounter")
		for mouse in [false, true]:
			verify_flanks(scene, mouse)
			scene.retry()
			var first: Array = await fly(scene, mouse, reduced, not mouse)
			scene.retry()
			check(scene._waves.live_enemies.is_empty() and scene.run.elapsed_time == 0, "Retry state")
			var second: Array = await fly(scene, mouse, reduced, false)
			check(first == second, "Retry changed clear ticks")
		scene.queue_free()
		await process_frame
		await create_timer(0.5).timeout
	quit(int(failures > 0))

func verify_flanks(scene: Node, mouse: bool) -> void:
	for index in scene.encounter.waves.size():
		var wave = scene.encounter.waves[index]
		for event in wave.ambushes:
			var spawn_time := 0.0
			for spawn in wave.spawns:
				if spawn.id == event.spawn_id:
					spawn_time = spawn.at_seconds
			for flank in [72.0, 648.0]:
				scene.retry()
				scene._waves.wave_index = index
				scene._waves._begin_wave()
				for tick in 80:
					steer(scene._ship, flank, mouse)
				for tick in roundi(spawn_time / STEP):
					scene._physics_process(STEP)
				var lives: int = scene.run.lives
				var ticks := 0
				for tick in roundi((event.first_attack + 0.5) / STEP):
					steer(scene._ship, 360.0, mouse)
					scene._physics_process(STEP)
					if ticks == 0 and absf(scene._ship.position.x - 360) < 5:
						ticks = tick + 1
				check(ticks > 0 and ticks * STEP < event.reveal_start and lives == scene.run.lives, "Recover from flank for " + str(event.spawn_id))
				Input.action_release("steer_left")
				Input.action_release("steer_right")

func fly(scene: Node, mouse: bool, reduced: bool, capture: bool) -> Array:
	var clears := []
	var markers := {}
	var samples := {}
	var aim_cache := {}
	var collected := {}
	var flank_lives := 0
	var observed_sweep := false
	var observed_protection := false
	var arrival := -1.0
	var flank := 648.0 if mouse else 72.0
	var waves = scene._waves
	var run = scene.run
	for tick in 10000:
		var wave: int = waves.wave_index
		if wave == 5 or run.lives == 0:
			break
		var age: float = run.elapsed_time - waves._wave_started_at
		var target := 360.0
		var fire := age > 6.0
		for enemy in waves.live_enemies:
			if enemy.spawn.id == &"crosswind_wraith" and age >= 5.55 and age < 6:
				observed_sweep = enemy.visibility == 1 and enemy.position.x > enemy.route.points[0].x and enemy.last_threat_at >= enemy.next_attack_at
			if enemy.spawn.id == &"escort_rook" and waves.protecting_relay(enemy) != null:
				observed_protection = true
			if enemy.ambush != null and enemy.visibility == 0 and not markers.has(enemy.spawn.id):
				markers[enemy.spawn.id] = true
				if capture and "--capture" in OS.get_cmdline_user_args():
					await save_marker(scene, enemy, reduced)
			if fire and enemy.visibility == 1 and enemy.position == enemy.route.points[-1]:
				if not aim_cache.has(enemy.position):
					aim_cache[enemy.position] = firing_x(scene._ship, enemy.position)
				target = aim_cache[enemy.position]
				break
		if wave == 3 and age >= 2 and age < 8:
			fire = false
			target = flank if age < 3.5 else 360.0
			if is_equal_approx(age, 3.5):
				flank_lives = run.lives
				check(absf(scene._ship.position.x - flank) < 1, "Start escape at flank")
			if age > 3.5 and arrival < 0 and absf(scene._ship.position.x - 360) < 5:
				arrival = age - 3.5
				check(run.lives == flank_lives and arrival < 2, "Escape before Wraith contact")
		if wave == 4 and age < 9:
			fire = false
			target = 360
		if fire:
			Input.action_press("primary_fire")
		else:
			Input.action_release("primary_fire")
		steer(scene._ship, target, mouse)
		var pickups: Array = scene._range._pickups.duplicate()
		scene._physics_process(STEP)
		if capture and "--capture" in OS.get_cmdline_user_args():
			if not samples.has("fire") and not scene._bolts.is_empty():
				var bolt = scene._bolts[0]
				if bolt.position.y > 450 and bolt.position.y < 650:
					await sample_foreground(scene, bolt.position, Color("ff926b"), "fire", reduced)
					samples["fire"] = true
			if not samples.has("pickup") and not scene._range._pickups.is_empty():
				var item = scene._range._pickups[0]
				await sample_foreground(scene, item.position + Vector2(14, 0), Color("97e9ba"), "pickup", reduced)
				samples["pickup"] = true
		for pickup in pickups:
			if not scene._range._pickups.has(pickup) and pickup.position.distance_to(scene._ship.position) < 31:
				collected[pickup.kind] = true
		if wave == 3 and is_equal_approx(age, 8.0):
			check(run.lives == flank_lives, "No damage through entire sweep")
		if waves.wave_index != wave:
			clears.append(tick + 1)
	if capture and "--capture" in OS.get_cmdline_user_args():
		check(samples.size() == 2, "Capture gameplay foreground")
	check(clears.size() == 5 and markers.size() == 7, "Five clears and seven authored exit markers")
	check(collected.size() == 3, "Reach weapon, shield and missile pickups")
	check(observed_sweep and observed_protection and arrival > 0 and run.lives > 0, "Survive flank escape and five waves")
	check(scene._ship.used_mouse if mouse else scene._ship.used_keyboard, "Use selected steering")
	print("Crimson mouse=", mouse, " reduced=", reduced, " clear ticks=", clears, " lives=", run.lives, " flank=", flank, " escape seconds=", arrival, " pickups=", collected.keys())
	for action in ["steer_left", "steer_right", "primary_fire"]:
		Input.action_release(action)
	return clears

func save_marker(scene: Node, enemy, reduced: bool) -> void:
	scene.queue_redraw()
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	var x := 35 if enemy.ambush.side == 0 else 685
	var p := Vector2i(Vector2(x, enemy.position.y) * Vector2(frame.get_size()) / Vector2(720, 960))
	var color := frame.get_pixelv(p)
	check(color.r > 0.85 and color.g > 0.7 and color.b < 0.65, "Rendered exit " + str(enemy.spawn.id))
	check(frame.save_png("user://crimson-%s-%s.png" % [enemy.spawn.id, "reduced" if reduced else "full"]) == OK, "Save exit")

func sample_foreground(scene: Node, position: Vector2, expected: Color, label: String, reduced: bool) -> void:
	scene.queue_redraw()
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	var point := Vector2i(position * Vector2(frame.get_size()) / Vector2(720, 960))
	var found := false
	for dx in range(-2, 3):
		for dy in range(-2, 3):
			var c := frame.get_pixelv(point + Vector2i(dx, dy))
			if Vector3(c.r, c.g, c.b).distance_to(Vector3(expected.r, expected.g, expected.b)) < 0.18:
				found = true
	check(found, "Rendered " + label)
	check(frame.save_png("user://crimson-%s-%s.png" % [label, "reduced" if reduced else "full"]) == OK, "Save foreground")
