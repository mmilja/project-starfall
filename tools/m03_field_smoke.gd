extends SceneTree

const Field := preload("res://combat/combat_field.gd")
const Sortie := preload("res://combat/sortie.gd")
const WeaponRange := preload("res://combat/weapon_range.gd")
const Trajectory := preload("res://combat/encounters/gravity_curve.gd")
const Shield := preload("res://combat/active_shield.gd")
const STEP := 1.0 / 60.0
const SPEED := 288.0 / 0.55
var failures := 0


func _initialize() -> void:
	verify.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)


func verify() -> void:
	root.size = Vector2i(1280, 720)
	for field: Rect2 in [Field.CLASSIC, Field.WIDE]:
		change_scene_to_file("res://combat/flat_fixture.tscn" if field == Field.CLASSIC else "res://combat/wide_fixture.tscn")
		await scene_changed
		await process_frame
		var scene := current_scene as Sortie
		scene.set_physics_process(false)
		scene._ship.set_physics_process(false)
		var ship := scene._ship
		check(scene.field_rect == field and scene._waves.validation_errors.is_empty(), "Field-valid authored fixture")
		check(root.get_visible_rect().size == field.size, "Viewport frames the whole field")
		check(Field.world_to_viewport(scene, field.position).is_equal_approx(Vector2.ZERO), "World left edge maps to viewport left")
		check(Field.world_to_viewport(scene, field.end).is_equal_approx(field.size), "World right edge maps to viewport right")
		Input.action_release("steer_right")
		Input.action_release("steer_left")
		ship.prepare_sortie(field)
		ship.reset_to_center()
		ship.movement_multiplier = 1.0
		check(ship.position == Field.center(field) and is_zero_approx(ship.rotation), "Flat center and vertical muzzle")
		var travel_ticks := 33 if field == Field.CLASSIC else 42
		Input.action_press("steer_right")
		for i in travel_ticks:
			ship._physics_process(STEP)
		check(is_equal_approx(ship.position.x, field.end.x - Field.EDGE_INSET) and ship.position.y == 864 and is_zero_approx(ship.rotation), "Measured right flank")
		check(is_equal_approx(Field.world_to_viewport(scene, ship.position).x, field.size.x - Field.EDGE_INSET), "Right flank remains visible")
		Input.action_release("steer_right")
		Input.action_press("steer_left")
		var before: float = ship.position.x
		ship._physics_process(STEP)
		check(is_equal_approx(before - ship.position.x, SPEED * STEP), "Immediate reversal")
		Input.action_release("steer_left")
		ship._physics_process(STEP)
		var stop := ship.position
		ship._physics_process(STEP)
		check(ship.position == stop, "No stale pointer after keyboard")
		Input.action_press("steer_left")
		for i in travel_ticks * 2:
			ship._physics_process(STEP)
		Input.action_release("steer_left")
		check(is_equal_approx(ship.position.x, field.position.x + Field.EDGE_INSET) and ship.position.y == 864 and is_zero_approx(ship.rotation), "Measured left flank")
		ship.prepare_sortie(field)
		ship.reset_to_center()
		ship.movement_multiplier = 1.25
		Input.action_press("steer_right")
		for i in (27 if field == Field.CLASSIC else 33):
			ship._physics_process(STEP)
		Input.action_release("steer_right")
		check(is_equal_approx(ship.position.x, field.end.x - Field.EDGE_INSET), "Accelerator increases velocity, not field extent")
		ship.movement_multiplier = 1.0
		ship.clear_mouse_target()
		# Use real window coordinates including the aspect-fit letterbox.
		var target := field.end.x - Field.EDGE_INSET - 12.0
		pointer(scene, Vector2(target, 500))
		var prior: float = ship.position.x
		ship._physics_process(STEP)
		check(absf(ship.position.x - prior) <= SPEED * STEP + 0.01, "Mouse correction never teleports")
		ship._physics_process(STEP)
		check(is_equal_approx(ship.position.x, target), "Small right-edge correction")
		pointer(scene, Vector2(field.position.x - 100, 500))
		for i in travel_ticks * 2:
			ship._physics_process(STEP)
		check(is_equal_approx(ship.position.x, field.position.x + Field.EDGE_INSET), "Pointer in left margin clamps to reachable edge")
		var before_click := ship.position
		for down in [true, false]:
			var button := InputEventMouseButton.new()
			button.position = root.get_final_transform() * Field.world_to_viewport(scene, Vector2(field.position.x - 100, 500))
			button.global_position = button.position
			button.button_index = MOUSE_BUTTON_LEFT
			button.pressed = down
			root.push_input(button)
		ship._physics_process(STEP)
		check(ship.position == before_click, "Margin click does not move or teleport the ship")
		pointer(scene, Vector2(field.position.x + Field.EDGE_INSET + 12.0, 500))
		ship._physics_process(STEP)
		ship._physics_process(STEP)
		check(is_equal_approx(ship.position.x, field.position.x + Field.EDGE_INSET + 12.0), "Small left-edge correction")
		pointer(scene, Field.center(field))
		var nav := scene.find_child("Navigation", true, false)
		# Public pause/focus pathway clears an in-flight pointer target.
		var before_pause := ship.position
		if nav == null:
			for child in scene.get_children():
				if child.has_method("_pause"):
					nav = child
					break
		check(nav != null, "Find shared pause")
		if nav != null:
			nav._pause()
			check(paused, "Paused same sortie")
			nav._resume()
			ship._physics_process(STEP)
			check(not paused and ship.position == before_pause, "Resume does not follow stale pointer")
		for mirror in [false, true]:
			await actual_curve_contact(scene, mirror, false)
			await actual_curve_contact(scene, mirror, true)
		scene.retry()
		scene.set_physics_process(false)
		scene._ship.set_physics_process(false)
		var bounds := field.grow(WeaponRange.PICKUP_RADIUS)
		var bolt := Sortie.HostileBolt.new(Vector2(field.end.x - 2, 300), Vector2.RIGHT * 440.0, 5, true)
		scene._bolts.append(bolt)
		scene._advance_bolts(STEP, bounds, ship.position)
		check(scene._bolts.size() == 1, "Projectile persists across visible field edge into expiry margin")
		for tick in 20:
			scene._advance_bolts(STEP, bounds, ship.position)
		check(scene._bolts.is_empty(), "Projectile expires at field-relative margin")
		if "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
			ship._distance = ship._flight_path.half_length
			ship._update_pose()
			scene.queue_redraw()
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			check(image.save_png("user://m03-field-%s.png" % ("classic" if field == Field.CLASSIC else "wide")) == OK, "Save actual field framing")
		print("M03 field ", field, " center-to-flank ticks=", travel_ticks, " starter speed=", SPEED)
	change_scene_to_file("res://ui/title.tscn")
	await scene_changed
	await process_frame
	check(root.content_scale_size == Vector2i(720, 960) and root.get_visible_rect().size == Vector2(720,960), "Leaving Wide restores Classic menu geometry")
	current_scene.queue_free()
	await process_frame
	var until := Time.get_ticks_msec() + 400
	while Time.get_ticks_msec() < until:
		await process_frame
	print("M03 field fixture failures=", failures)
	quit(int(failures > 0))


func pointer(scene: Node2D, world: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = root.get_final_transform() * Field.world_to_viewport(scene, world)
	event.global_position = event.position
	event.relative = Vector2.RIGHT
	event.screen_relative = Vector2.RIGHT
	root.push_input(event)


func actual_curve_contact(scene: Sortie, mirrored: bool, reflect: bool) -> void:
	scene.retry()
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	var curve := Trajectory.new(mirrored)
	var landing := curve.position_at(Trajectory.DURATION)
	check(landing.is_equal_approx(Vector2(216 if mirrored else 504, 849.6)), "Authored enemy landing remains unchanged")
	var ship := scene._ship
	ship._distance = ship._flight_path.distance_at_x(landing.x)
	ship._update_pose()
	scene._previous_ship_position = ship.position
	var bolt := Sortie.HostileBolt.new(curve.position_at(0), Vector2.ZERO, 5, true)
	bolt.curve = curve
	scene._bolts.append(bolt)
	for step in 90:
		if reflect and curve.position_at(minf(Trajectory.DURATION, bolt.age + STEP)).distance_to(ship.position) <= Shield.RADIUS + bolt.radius:
			scene._shield.set_held(true)
		scene._advance_bolts(STEP, scene.field_rect.grow(WeaponRange.PICKUP_RADIUS), ship.position)
		if scene._bolts.is_empty():
			break
	check(scene._bolts.is_empty(), "Authored curve resolves before or at landing")
	if reflect:
		check(scene.run.lives == 3 and scene._reflected.size() == 1, "Flat live collision can reflect actual curved shot")
	else:
		check(scene.run.lives == 2, "Flat ship at authored landing takes actual curve contact")
