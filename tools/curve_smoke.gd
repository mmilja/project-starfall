extends SceneTree

const Fixture = preload("res://combat/curve_fixture.gd")
const Trajectory = preload("res://combat/encounters/gravity_curve.gd")
const STEP := 1.0 / 60.0
const FIELD := Rect2(0, 0, 720, 960)
const Stream = preload("res://shared/projectile_stream.gd")
const Catalog = preload("res://combat/encounters/encounter_catalog.gd")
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
	await verify_controllers()
	if not failed:
		print("Mirrored warnings, lane crossings, timing, pause, retry and six shield contacts and J01 controller scenarios passed.")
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


func verify_controllers() -> void:
	for kind: String in ["rail_tender", "drift_pylon"]:
		change_scene_to_file("res://combat/%s_fixture.tscn" % kind)
		await scene_changed
		var scene := current_scene
		check(scene._waves.validation_errors.is_empty(), "Invalid fixture " + kind)
		validate_authorship(scene, kind)
		for reduced: bool in [false, true]:
			var settings: Dictionary = root.get_node("LocalProfile").profile.settings
			settings["Reduced flash"] = reduced
			settings["Reduced shake"] = reduced
			root.get_node("Access").apply()
			for hit_tick: int in [0, 29, 30, 31, 89, 90, 91]:
				await exercise_controller(scene, kind, reduced, hit_tick)
		if kind == "drift_pylon":
			scene.retry()
			scene.set_physics_process(false)
			scene._ship.set_physics_process(false)
			for tick in 60:
				scene._physics_process(STEP)
			var escort = scene._waves._member(&"escort", scene.run.elapsed_time)
			escort.route = escort.route.duplicate()
			escort.route.exits_on_completion = true
			escort.route.travel_seconds = 1.5
			for tick in 30:
				scene._physics_process(STEP)
			check(scene._bolts.is_empty() and not scene._waves.activations.values()[0].committed, "Escort exit on launch")


func exercise_controller(scene: Node, kind: String, reduced: bool, hit_tick: int) -> void:
	scene.retry()
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	var waves = scene._waves
	var activation = waves.activations.values()[0]
	var guides: Array = []
	var lives: int = scene.run.lives
	var survives := hit_tick == 0 or hit_tick > 90
	var events: Array = []
	var record := func(owner, attack, committed, at): events.append([owner, attack, committed, at])
	waves.controller_resolved.connect(record)
	for tick in range(1, 182):
		if tick == hit_tick:
			var owner = waves._member(kind, scene.run.elapsed_time)
			check(owner != null, "Controller missing before hit")
			if owner != null:
				owner.health = 1
				scene._reflected.append(Stream.Shot.new(owner.position + Vector2.DOWN * (owner.radius + 1), Vector2.UP))
		scene._physics_process(STEP)
		waves.resolve_controllers()
		if tick == 45 and hit_tick == 0:
			paused = true
			scene.set_physics_process(true)
			var time: float = scene.run.elapsed_time
			await physics_frame
			await physics_frame
			check(time == scene.run.elapsed_time, "Pause advanced charge")
			scene.set_physics_process(false)
			paused = false
		if tick == hit_tick:
			check(waves._member(kind, scene.run.elapsed_time) == null, "Expected disabling hit on tick %d" % tick)
		if tick == 60 and (hit_tick == 0 or hit_tick >= 89):
			check(activation.charging, "Missing charge")
			guides = activation.guides.duplicate()
			if hit_tick == 0 and DisplayServer.get_name() != "headless":
				var points := PackedVector2Array()
				if kind == "rail_tender":
					points.append(Vector2(386, 220))
					points.append(Vector2(386, 35))
				else:
					for guide in guides:
						points.append(guide.preview()[45])
						points.append(guide.preview()[90] + Vector2(-8, 5))
				await capture_controller(scene, kind + "-charge", reduced, points)
		if tick == 90:
			check(activation.resolved and activation.committed == survives, "Boundary mismatch %s tick %d" % [kind, hit_tick])
		if kind == "drift_pylon" and tick >= 90 and tick < 180:
			check(scene._bolts.size() == (2 if survives else 0), "Assisted volley count")
			for bolt in scene._bolts:
				check(guides.has(bolt.curve) and bolt.position.distance_to(bolt.curve.preview()[tick - 90]) < 0.02, "Assisted flight differs from tell")
		if kind == "rail_tender" and tick >= 90:
			var rail = waves.current_rail()
			check((rail != null) == (survives and tick < 165), "Locked rail interval")
			check(scene.run.lives == lives - (1 if survives and tick >= 135 else 0), "Rail damage timing")
			if hit_tick == 0 and tick in [100, 136] and DisplayServer.get_name() != "headless":
				await capture_controller(scene, "rail-" + str(tick), reduced, PackedVector2Array([Vector2(322, 550)]))
	check(scene._bolts.is_empty(), "Volley must expire at landing")
	check(events.size() == 1, "One resolution per activation")
	if events.size() == 1:
		check(events[0][0] == kind and events[0][1] == activation.owner.controlled_attack_id and events[0][2] == survives and is_equal_approx(events[0][3], 1.5 if survives else hit_tick * STEP), "Source and resolution time")
	waves.controller_resolved.disconnect(record)


func validate_authorship(scene: Node, kind: String) -> void:
	for problem in ["missing target", "duplicate owner", "missing owner", "wrong type", "zero lead"]:
		var invalid = scene.encounter.duplicate_deep()
		var wave = invalid.waves[0]
		var owner = wave.spawns[0]
		match problem:
			"missing target":
				owner.controlled_attack_id = &"missing"
			"duplicate owner":
				var duplicate = owner.duplicate()
				duplicate.id = &"second_owner"
				wave.spawns.append(duplicate)
			"missing owner":
				wave.spawns.erase(owner)
			"wrong type":
				invalid.enemies[0].behavior = 10 if kind == "rail_tender" else 9
			"zero lead":
				if kind == "rail_tender":
					owner.attack_at_seconds = wave.rails[0].warning_at
				else:
					wave.curves[0].lead = 0
		check(not Catalog.new(invalid).errors.is_empty(), kind + " accepted " + problem)


func capture_controller(scene: Node2D, label: String, reduced: bool, points: PackedVector2Array) -> void:
	scene.queue_redraw()
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	check(frame.save_png("user://curve-j01-%s-%s.png" % [label, "reduced" if reduced else "normal"]) == OK, "Save J01 tell")
	for point in points:
		var color := frame.get_pixelv(Vector2i(scene.get_global_transform_with_canvas() * point))
		check(color.r > 0.8 and color.g > 0.65 and color.b < 0.85, "Missing %s tell at %s: %s" % [label, point, color])
