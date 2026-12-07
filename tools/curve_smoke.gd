extends SceneTree

const Fixture = preload("res://combat/curve_fixture.gd")
const Trajectory = preload("res://combat/encounters/gravity_curve.gd")
const STEP := 1.0 / 60.0
const FIELD := Rect2(0, 0, 720, 960)
var failed := false


func check(ok: bool, message: String) -> void:
	if not ok:
		printerr(message)
		failed = true


func _initialize() -> void:
	verify.call_deferred()


func verify() -> void:
	root.size = Vector2i(720, 960)
	change_scene_to_file("res://combat/curve_fixture.tscn")
	await scene_changed
	var fixture := current_scene as Fixture
	fixture.set_physics_process(false)
	fixture.retry()
	var left := Trajectory.new(false)
	var right := Trajectory.new(true)
	var preview := left.preview()
	check(preview.size() == 91 and preview[-1].is_equal_approx(Vector2(504, 849.6)), "Expected right landing lane")
	check(right.preview()[-1].is_equal_approx(Vector2(216, 849.6)), "Expected left landing lane")
	var mirrored_preview := right.preview()
	for reverse in [false, true]:
		var trajectory := right if reverse else left
		var guide := trajectory.preview()
		while fixture._bolts.is_empty():
			fixture._physics_process(STEP)
			if fixture.run.elapsed_time > 5:
				check(false, "Missing scheduled launch")
				quit(1)
				return
		for i in range(90):
			if fixture._bolts.is_empty():
				check(false, "Bolt expired before landing")
				quit(1)
				return
			var point := fixture._bolts[0].position
			check(FIELD.has_point(point) and point.distance_to(guide[i]) < 0.02, "Recorded crossing differs from warning at %d" % i)
			check(absf(preview[i].x + mirrored_preview[i].x - 720) < 0.01, "Mirror mismatch")
			fixture._physics_process(STEP)
		check(fixture._bolts.is_empty(), "Trajectory expires on landing at 1.5 seconds")
	fixture.retry()
	fixture.set_physics_process(true)
	paused = true
	var before := fixture.run.elapsed_time
	await physics_frame
	await physics_frame
	check(fixture.run.elapsed_time == before, "Pause advanced fixture")
	paused = false
	fixture.set_physics_process(false)
	check(fixture.launch_at == fixture.WARNING and not fixture.upcoming.mirrored, "Retry did not reset warning")
	for age: float in [0.3, 0.9, 1.3]:
		for fraction: float in [0.01, 0.99]:
			fixture.retry()
			var bolt := Fixture.HostileBolt.new(left.position_at(age), Vector2.ZERO, fixture.BOLT_RADIUS, true)
			bolt.age = age
			bolt.curve = left
			fixture._bolts.append(bolt)
			var end := left.position_at(age + STEP)
			var heading := bolt.position.direction_to(end)
			var ship := bolt.position.lerp(end, fraction) + heading * (fixture.ActiveShield.RADIUS + bolt.radius)
			fixture._previous_ship_position = ship
			fixture._shield.set_held(true)
			fixture._advance_bolts(STEP, FIELD, ship)
			check(fixture._reflected.size() == 1 and fixture._bolts.is_empty(), "Missed swept shield contact")
			if not fixture._reflected.is_empty():
				var shot := fixture._reflected[0]
				var time := age + fraction * STEP
				check(shot.position.distance_to(left.position_at(time)) < 0.015, "Wrong contact position")
				check(shot.direction.distance_to(-left.direction_at(time)) < 0.00002, "Wrong return tangent")
				if absf(age - 0.9) < 0.001:
					for tick in range(65):
						fixture._physics_process(STEP)
					check(fixture.run.score == fixture.RunState.ENEMY_KILL_POINTS, "Curved return should score one ordinary drone kill")
	if DisplayServer.get_name() != "headless":
		await verify_render(fixture)
	if not failed:
		print("Mirrored warnings, lane crossings, timing, pause, retry and six shield contacts passed.")
	quit(int(failed))


func verify_render(fixture: Fixture) -> void:
	fixture.retry()
	fixture.set_physics_process(false)
	var settings: Dictionary = root.get_node("LocalProfile").profile.settings
	for reduced in [false, true]:
		settings["Reduced flash"] = reduced
		settings["Reduced shake"] = reduced
		for reverse in [false, true]:
			fixture.upcoming = Trajectory.new(reverse)
			fixture.queue_redraw()
			await RenderingServer.frame_post_draw
			var frame := root.get_texture().get_image()
			var filename := "user://curve-%s-%s.png" % ["left" if reverse else "right", "reduced" if reduced else "normal"]
			check(frame.save_png(filename) == OK, "Save curve preview")
			var guide := fixture.upcoming.preview()
			for point: Vector2 in [guide[45], guide[90] + Vector2(8, -5), guide[90] + Vector2(-8, 5)]:
				var pixel := Vector2i(fixture.get_global_transform_with_canvas() * point)
				var color := frame.get_pixelv(pixel)
				check(color.r > 0.8 and color.g > 0.66 and color.b < 0.79,
						"Missing rendered guide at %s (reduced=%s, pixel=%s)" % [point, reduced, color])
