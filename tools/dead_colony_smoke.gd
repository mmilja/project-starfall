extends SceneTree

const STEP := 1.0 / 60
const FIXTURE := "res://combat/dead_colony_fixture.tscn"
var failures := 0

func _initialize() -> void:
	verify.call_deferred()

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

func verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	store.profile = store.fresh_profile()
	store.profile.settings["Reduced flash"] = true
	store.profile.settings["Reduced shake"] = true
	for mouse in [false, true]:
		change_scene_to_file(FIXTURE)
		await scene_changed
		var scene := current_scene
		var ship: Node2D = scene._ship
		scene.set_physics_process(false)
		ship.set_physics_process(false)
		check(scene._waves.validation_errors.is_empty(), "Fixture validation")
		Input.action_press("primary_fire")
		var from_x := 648.0 if mouse else 72.0
		var arrival := -1.0
		var captured := false
		var overlap_lives := 0
		var held := false
		for tick in range(18000):
			var wave: int = scene._waves.wave_index
			if wave == 6 or scene.run.lives == 0:
				break
			var age: float = scene.run.elapsed_time - scene._waves._wave_started_at
			if wave == 1 and age < 6.0:
				Input.action_release("primary_fire")
			else:
				Input.action_press("primary_fire")
			var target := 570.0
			match wave:
				1:
					if age < 6:
						target = 72
					for enemy in scene._waves.live_enemies:
						if enemy.required and age > 5 and enemy.position.is_equal_approx(Vector2(438, 335)):
							held = true
				3:
					target = 360.0
				4:
					target = 402 if age > 10 else 570
				5:
					target = from_x if age < 24.0 else 570.0
			if wave == 5 and age >= 24.0 and overlap_lives == 0:
				check(absf(ship.position.x - from_x) < 1, "Overlap starts at the flank")
				overlap_lives = scene.run.lives
			steer(ship, target, mouse)
			scene._physics_process(STEP)
			if wave == 5 and age >= 24.0 and arrival < 0 and absf(ship.position.x - 570) < 5:
				arrival = age + STEP - 24.0
				print("Wave six from x=%.0f to x=%.1f: %.3fs, margin %.3fs" % [from_x, ship.position.x, arrival, 1.5 - arrival])
			if wave == 5 and age > 24.2 and not captured:
				captured = true
				var tell := false
				for enemy in scene._waves.live_enemies:
					if enemy.spawn.id == &"furnace_pass":
						tell = scene._threats.sweep_warning_active(enemy)
				check(tell and scene._waves.current_rail() != null, "Wraith and rail warning overlap")
				if "--capture" in OS.get_cmdline_user_args() and not mouse:
					await RenderingServer.frame_post_draw
					var frame := root.get_texture().get_image()
					var stripe_rows := 0
					var arrow_pixels := 0
					for y in range(400, 750):
						if frame.get_pixel(300, y).r > 0.85 and frame.get_pixel(300, y).g > 0.75:
							stripe_rows += 1
					for x in range(0, 43):
						for y in range(820, 851):
							var pixel := frame.get_pixel(x, y)
							if pixel.r > 0.8 and pixel.b > 0.85 and pixel.g < 0.72:
								arrow_pixels += 1
					check(stripe_rows >= 10 and arrow_pixels >= 60 and frame.get_pixel(570, 650).r < 0.35, "Rendered stripes, Wraith arrow and open corridor")
					check(frame.save_png("user://dead-colony-overlap.png") == OK, "Save overlap")
		print("mouse=", mouse, " cleared=", scene._waves.wave_index, " lives=", scene.run.lives, " time=", scene.run.elapsed_time)
		check(scene._waves.wave_index == 6 and held and arrival >= 0 and captured, "Complete six waves and verify carrier/escape")
		check(overlap_lives == scene.run.lives, "No damage during far-side escape")
		check(ship.used_mouse if mouse else ship.used_keyboard, "Starter steering")
		Input.action_release("primary_fire")
		Input.action_release("steer_left")
		Input.action_release("steer_right")
		scene.retry()
		check(scene._waves.wave_index == 0 and scene.run.elapsed_time == 0 and scene._waves.current_rail() == null, "Fresh retry")
		verify_warning_distances(scene)
		await verify_rail(scene)
		scene.queue_free()
		var deadline := Time.get_ticks_msec() + 350
		while Time.get_ticks_msec() < deadline:
			await process_frame
	quit(int(failures != 0))

func verify_rail(scene: Node) -> void:
	var ship: Node2D = scene._ship
	for tick in range(270):
		steer(ship, 260, true)
		scene._physics_process(STEP)
	check(scene._waves.current_rail() != null and scene.run.lives == 3, "Warning without damage")
	scene.set_physics_process(true)
	paused = true
	var frozen: float = scene.run.elapsed_time
	for frame in range(6):
		await physics_frame
	check(scene.run.elapsed_time == frozen, "Pause freezes rail clock")
	paused = false
	scene.set_physics_process(false)
	for tick in range(179):
		scene._physics_process(STEP)
	var before: int = scene.run.lives
	scene._range._add_pickup(scene.run.Pickup.WEAPON, ship.position)
	scene._physics_process(STEP)
	check(before == 3 and scene.run.lives == 2 and scene.run.primary_tier == 2, "Active rail hits before pickup collection")
	for tick in range(40):
		scene._physics_process(STEP)
	check(scene.run.lives == 2, "One life through invulnerability")
	scene.retry()
	check(scene._waves.current_rail() == null and scene.run.lives == 3, "Retry clears active rail")

func verify_warning_distances(scene: Node) -> void:
	var ship: Node2D = scene._ship
	for wave in scene.encounter.waves:
		for rail in wave.rails:
			var start_x := 72.0 if rail.escape_x > 360 else 648.0
			for frame in range(80):
				steer(ship, start_x, true)
			var ticks := 0
			while absf(ship.position.x - rail.escape_x) > 1.0 and ticks < 120:
				steer(ship, rail.escape_x, true)
				ticks += 1
			var travel := ticks * STEP
			print("%s rail x %.0f..%.0f, longest flank to x%.0f: %.3fs, margin %.3fs" % [wave.id, rail.left, rail.right, rail.escape_x, travel, rail.warning_seconds - travel])
			check(absf(ship.position.x - rail.escape_x) <= 1 and travel < rail.warning_seconds, "Rail escape before activation")
	scene.retry()
