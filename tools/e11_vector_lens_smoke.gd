extends "e10_focus_lens_smoke.gd"

const Vector := preload("res://shared/vector_lens_profile.gd")

func vector_scene(module: String, path: String, deep := false) -> Sortie:
	var scene := Fixture.instantiate() as Sortie
	scene.deep_weapon_pilot = deep
	check(scene.configure_utility_comparison(Vector.ID, path, module), "Real Vector loaner")
	for audio in scene.find_children("*", "AudioStreamPlayer", true, false):
		audio.stream = null
	root.add_child(scene)
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	earn(scene)
	return scene

func move_actual(scene: Sortie, side: int, mouse: bool) -> void:
	var ship := scene._ship
	ship.reset_to_center()
	if mouse:
		var motion := InputEventMouseMotion.new()
		motion.position = ship.position + Vector2(side * 220, 0)
		motion.screen_relative = Vector2(side * 220, 0)
		ship._input(motion)
	else:
		Input.action_press("steer_right" if side > 0 else "steer_left")
	ship._physics_process(STEP)
	Input.action_release("steer_left")
	Input.action_release("steer_right")
	check(is_equal_approx(ship.straight_lateral_ratio, float(side)), "Actual straight displacement follows the chosen input")
	check(is_zero_approx(ship.rotation), "No steering curvature")

func compare_motion(base: Array, moving: Array, radians: float) -> void:
	check(not base.is_empty() and base.size() == moving.size(), "Same shot count")
	for i in mini(base.size(), moving.size()):
		var first: Array = base[i]
		var second: Array = moving[i]
		check(first[0] == second[0] and is_equal_approx(first[1],second[1]) and first.slice(3) == second.slice(3),
			"Same actual firing cadence, origin, split, speed, payload and range")
		check(is_equal_approx(second[2] - first[2], radians), "Only actual launch heading changes")

func verify() -> void:
	for rank in range(1, 6):
		var expected_a := [2.0, 3.0, 4.0, 5.0, 6.0]
		var expected_b := [2.0, 3.0, -4.0, -5.0, -6.0]
		check(is_equal_approx(rad_to_deg(Vector.bias(rank, "A", 1.0)), expected_a[rank-1])
			and is_equal_approx(rad_to_deg(Vector.bias(rank, "B", -1.0)), -expected_b[rank-1])
			and Vector.bias(rank, "A", 0.0999) == 0.0, "Exact rank bias and micro-motion bound")
	check(not Vector.supports("threadbeam"), "Real ray pairing unimplemented")
	var profile: Dictionary = root.get_node("LocalProfile").profile.duplicate(true)
	for module in PAIR_MODULES:
		var scene := vector_scene(module, "A")
		var base := launch(scene, 3)
		move_actual(scene, 1, false)
		compare_motion(base, launch(scene, 3), deg_to_rad(6.0))
		move_actual(scene, -1, true)
		compare_motion(base, launch(scene, 3), deg_to_rad(-6.0))
		scene._ship.clear_mouse_target()
		scene._ship._physics_process(STEP)
		compare_motion(base, launch(scene, 3), 0.0)
		Input.action_press("steer_right")
		for _step in 100:
			scene._ship._physics_process(STEP)
		Input.action_release("steer_right")
		check(is_zero_approx(scene._cannon.motion_heading()), "Held input at actual field edge has no motion bias")
		if module == "crossline_cannon":
			move_actual(scene, 1, false)
			scene._cannon.reset()
			var preview := scene._cannon.next_motion_axis(3)
			Input.action_press("primary_fire")
			scene._cannon.advance(STEP, TEST_MUZZLE, TEST_BOUNDS, Callable(), 3)
			Input.action_release("primary_fire")
			check(is_equal_approx(preview, Vector2.UP.angle_to(scene._cannon.pulses.front().direction))
				and scene._cannon.next_side == 1, "Real Crossline next-axis cue predicts actual next side plus bias")
		if module == "flare_cannon":
			move_actual(scene, 1, false)
			scene._cannon.reset()
			Input.action_press("primary_fire")
			scene._cannon.advance(STEP, TEST_MUZZLE, TEST_BOUNDS, Callable(), 3)
			Input.action_release("primary_fire")
			move_actual(scene, -1, false)
			scene._cannon.advance(0.35, TEST_MUZZLE, TEST_BOUNDS, Callable(), 3)
			check(scene._cannon.pulses.size() == 2, "Flare only splits once")
			var sum := 0.0
			for child in scene._cannon.pulses:
				sum += Vector2.UP.angle_to(child.direction)
			check(is_equal_approx(sum / 2.0, deg_to_rad(6.0)), "Children inherit frozen lead despite later actual left movement")
		scene.queue_free()
		await process_frame
	for module in PAIR_MODULES:
		var trail := vector_scene(module, "B", true)
		var base := launch(trail, 8)
		move_actual(trail, 1, true)
		compare_motion(base, launch(trail, 8), deg_to_rad(-6.0))
		if module == "crossline_cannon":
			trail._cannon.reset()
			var preview := trail._cannon.next_motion_axis(8)
			Input.action_press("primary_fire")
			trail._cannon.advance(STEP, TEST_MUZZLE, TEST_BOUNDS, Callable(), 8)
			Input.action_release("primary_fire")
			check(is_equal_approx(preview, Vector2.UP.angle_to(trail._cannon.pulses.front().direction)),
				"Deep Crossline preview uses the same authored next-volley index and branch")
		trail._ship.notification(Node.NOTIFICATION_PAUSED)
		check(is_zero_approx(trail._cannon.motion_heading()), "Pause clears stale aim bias")
		trail.retry()
		trail._ship.set_physics_process(false)
		check(is_zero_approx(trail._cannon.motion_heading()) and trail._utility.rank == 1 and not "shield_energy" in trail.run
			and trail.run.passive_shields == 0, "Retry resets tier ledger, movement and no active shield")
		trail.queue_free()
		await process_frame
	check(root.get_node("LocalProfile").profile == profile, "No profile, equipment or role migration")
	if failures == 0:
		print("E11 Vector Lens verified: actual keyboard/mouse direction, bounded lead/trail snapshots, cue and unchanged payload")
	quit(int(failures > 0))
