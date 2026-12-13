extends "relay_pod_smoke.gd"

const Sortie = preload("res://combat/sortie.gd")
const Director = preload("res://combat/wave_director.gd")
const STEP := 1.0 / 60.0


func run_checks() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	store.save_path = "user://i02-remix-test.save"
	check(store.load_profile() == OK, "Reopen remix pilot profile")
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	current_scene.find_child("CombatRun", true, false).pressed.emit()
	await scene_changed
	current_scene.find_child("Hangar", true, false).pressed.emit()
	await scene_changed
	for id in ["threadbeam", "interceptor_pod", "quick_charge_cell"]:
		var button := current_scene.find_child(id, true, false) as CheckBox
		if not button:
			check(false, "Missing banked Hangar choice " + id)
			quit(1)
			return
		button.button_pressed = true
		button.pressed.emit()
	current_scene.get_node("Content/Launch").pressed.emit()
	await scene_changed
	var scene := current_scene as Sortie
	check(scene.sector_id == "orbital_defense", "Original sector from Hangar")
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	check_cell(scene)
	await check_interceptor(scene)
	check_beam_mines(scene)
	scene.retry()
	await check_beam(scene)
	scene.retry()
	check(scene._beam_time == 0 and scene.run.missile_charges == 1 and scene.run.shield_energy == 80, "Fresh fitted retry")
	scene.queue_free()
	await process_frame
	var until := Time.get_ticks_msec() + 400
	while Time.get_ticks_msec() < until:
		await process_frame
	print("I03 fitted sortie failures: ", failures)
	quit(int(failures > 0))


func capture_equipment(label: String) -> void:
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("user://i03-" + label + ".png") == OK, "Rendered " + label)


func check_cell(scene: Sortie) -> void:
	var run := scene.run
	var shield := scene._shield
	check(run.shield_energy == 80 and scene._loadout_label.text.contains("Shield 100%"), "Full effective shield")
	shield.set_held(true)
	shield.set_held(false)
	check(shield.intercept() == shield.Mode.REFLECT, "Tap retains reflection tail")
	run.advance(0.12)
	shield.advance(0.12)
	var remaining := run.shield_energy
	run.advance(0.53)
	shield.advance(0.53)
	check(is_equal_approx(run.shield_energy, remaining), "Delay from release")
	run.advance(0.1)
	shield.advance(0.1)
	check(is_equal_approx(run.shield_energy, remaining + 2.5), "Recharge at ordinary rate")
	shield.set_held(true)
	run.advance(0.2)
	shield.advance(0.2)
	remaining = run.shield_energy
	check(shield.intercept() == shield.Mode.ABSORB and run.shield_energy == remaining - 12, "Standard absorption cost")
	shield.set_held(false)
	run.collect_pickup(run.Pickup.SHIELD)
	check(run.shield_energy == 80, "Pickup cap")
	run.advance(3)
	shield.advance(3)
	scene._show_shield_feedback()
	check(run.shield_energy == 80 and scene._fittings.get_node("Utility/Cue").visible, "Steady ready cue and passive cap")


func check_interceptor(scene: Sortie) -> void:
	var ship := scene._ship.position
	var forward := -scene._muzzle.global_transform.y.normalized()
	var bolts: Array[Sortie.HostileBolt] = []
	for polar: Vector2 in [Vector2(0, 150), Vector2(45, 70), Vector2(-45, 70), Vector2(0, 80), Vector2(0, 80), Vector2(46, 60), Vector2(-46, 60), Vector2(0, 161), Vector2(0, 40)]:
		var bolt := Sortie.HostileBolt.new(ship + forward.rotated(deg_to_rad(polar.x)) * polar.y, Vector2.ZERO, 3, polar.y != 40)
		bolts.append(bolt)
		scene._bolts.append(bolt)
	scene._launch_curve(Sortie.GravityCurve.new(false))
	var curve := scene._bolts.back() as Sortie.HostileBolt
	curve.position = ship + forward * 32
	var event := InputEventAction.new()
	event.action = "secondary_fire"
	event.pressed = true
	Input.action_press(event.action)
	scene._unhandled_input(event)
	check(scene.run.missile_charges == 1, "Input queues fixed-step interception")
	scene._physics_process(STEP)
	await capture_equipment("cone")
	for i in bolts.size():
		check(scene._bolts.has(bolts[i]) == (i not in [1, 2, 3]), "Cone edge, distance or stable tie %d" % i)
	check(not scene._bolts.has(curve) and scene._reflected.is_empty() and scene.run.score == 0, "Curved interception without credit")
	scene.run.collect_pickup(scene.run.Pickup.MISSILE)
	scene._unhandled_input(event)
	scene._physics_process(STEP)
	check(scene.run.missile_charges == 1, "Held input preserves pickup")
	Input.action_release(event.action)
	scene._physics_process(STEP)
	scene._unhandled_input(event)
	paused = true
	paused = false
	scene._physics_process(STEP)
	check(scene.run.missile_charges == 1, "Pause discards queued interception")
	scene._bolts.clear()


func check_beam_mines(scene: Sortie) -> void:
	var waves := scene._waves
	while waves.live_enemies.is_empty():
		scene._physics_process(STEP)
	var target := waves.live_enemies[0]
	var muzzle := scene._muzzle.global_transform
	var forward := -muzzle.y.normalized()
	target.route = target.route.duplicate()
	target.route.points = PackedVector2Array([muzzle.origin + forward * 130])
	target.health = 100
	var mine := Director.Mine.new()
	mine.spawn = target.spawn
	mine.origin = muzzle.origin + forward * 190
	mine.active_at = scene.run.elapsed_time + STEP * 20
	mine.ends_at = mine.active_at + 1
	waves.mines.append(mine)
	var score := scene.run.score
	Input.action_press("primary_fire")
	for tick in 19:
		scene._physics_process(STEP)
	check(target.health < 100 and mine in waves.mines and scene._beam_enemy == target, "Nearer enemy shields arming mine")
	var hp := target.health
	mine.origin = muzzle.origin + forward * 60
	scene._physics_process(STEP)
	check(mine not in waves.mines and target.health == hp and scene.run.score == score, "Nearer mine defused without score on final eligible step")
	check(scene._beam_time == 0 and scene._beam_damage == 0 and scene._beam_enemy == null, "Defuse clears prior lock and damage remainder")
	scene._physics_process(STEP)
	check(is_equal_approx(scene._beam_time, STEP), "Target reacquired from cold")
	mine.origin += Vector2.RIGHT * 200
	mine.active_at = scene.run.elapsed_time + STEP
	waves.mines.append(mine)
	scene._physics_process(STEP)
	check(mine.active, "Unhit mine arms at boundary")
	mine.origin -= Vector2.RIGHT * 200
	var lives := scene.run.lives
	for tick in 20:
		scene._physics_process(STEP)
	check(mine in waves.mines and mine.active and scene.run.lives == lives - 1, "Armed heavy lane survives fire and causes contact damage")
	check(target.health < hp and scene._beam_enemy == target, "Beam reaches target behind armed lane")
	Input.action_release("primary_fire")


func check_beam(scene: Sortie) -> void:
	var waves := scene._waves
	while waves.live_enemies.is_empty():
		scene._physics_process(STEP)
	var first := waves.live_enemies[0]
	var second := Director.LiveEnemy.new(9001, first.spawn, first.definition, first.route, false, 0.0)
	waves.live_enemies.append(second)
	first.health = 100
	second.health = 100
	var muzzle := scene._muzzle.global_transform
	var forward := -muzzle.y.normalized()
	var bounds := scene.get_viewport_rect()
	Input.action_press("primary_fire")
	for tick in 36:
		scene._ship.position.x += 0.5
		muzzle = scene._muzzle.global_transform
		first.position = muzzle.origin + forward * 96
		second.position = muzzle.origin + forward * 144
		scene._advance_beam(STEP, muzzle, bounds)
	check(is_equal_approx(scene._beam_time, 0.6) and first.health == 95 and second.health == 100, "Moving lock reaches cap on nearest target")
	var capped_health := first.health
	for tick in 60:
		scene._advance_beam(STEP, muzzle, bounds)
	check(capped_health - first.health == 14, "Capped tier-one damage per second")
	scene.queue_redraw()
	await capture_equipment("ramped")
	for tick in 8:
		first.position = muzzle.origin + (forward * 96 if tick % 2 else Vector2.LEFT * 140)
		scene._advance_beam(STEP, muzzle, bounds)
		check(is_equal_approx(scene._beam_time, STEP), "Switch resets ramp")
	scene.run.collect_pickup(scene.run.Pickup.WEAPON)
	scene._shield.set_held(true)
	scene._advance_beam(STEP, muzzle, bounds)
	check(scene.run.primary_tier == 2 and is_equal_approx(scene._beam_time, 2 * STEP), "Tier and shield preserve continuous lock")
	var hp := first.health
	scene.queue_redraw()
	for frame in 3:
		await process_frame
	check(first.health == hp and is_equal_approx(scene._beam_time, STEP * 2), "Rendering cannot advance damage")
	await capture_equipment("equipped")
	paused = true
	check(scene._beam_time == 0, "Pause clears ramp")
	paused = false
	first.position = Vector2.ZERO
	second.position = Vector2.ZERO
	scene._advance_beam(STEP, muzzle, bounds)
	check(not scene._beam_visible and scene._beam_time == 0, "Held fire after pause does not resume beam")
	Input.action_release("primary_fire")
	scene._advance_beam(STEP, muzzle, bounds)
	Input.action_press("primary_fire")
	scene._advance_beam(STEP, muzzle, bounds)
	check(scene._beam_visible and scene._beam_time == 0, "Fresh press with broken contact")
	scene._terminal = preload("res://combat/iron_warden.tscn").instantiate()
	var boss = scene._terminal
	boss.beat = boss.Beat.OPEN
	for part: int in [boss.Part.PLASMA, boss.Part.CORE]:
		muzzle = Transform2D(0, boss.target_center(part) + Vector2.DOWN * 180)
		scene._advance_beam(STEP, muzzle, bounds)
		check(scene._beam_part == part and is_equal_approx(scene._beam_time, STEP), "New boss region starts cold")
		scene._advance_beam(STEP, muzzle, bounds)
	Input.action_release("primary_fire")
	scene._advance_beam(STEP, muzzle, bounds)
	check(not scene._beam_visible and scene._beam_time == 0, "Release")
	boss.free()
	scene._terminal = null
	var before_score := scene.run.score
	first.health = 1
	first.position = muzzle.origin + Vector2.UP * 60
	Input.action_press("primary_fire")
	for tick in 20:
		scene._advance_beam(STEP, muzzle, bounds)
	check(first not in waves.live_enemies and scene.run.score == before_score + scene.run.ENEMY_KILL_POINTS, "Ordinary kill credit")
	second.position = muzzle.origin + Vector2.UP * 60
	Input.action_press("primary_fire")
	first.position = muzzle.origin + Vector2.UP * 60
	scene._advance_beam(STEP, muzzle, bounds)
	scene.run.lives = 1
	scene.run.try_take_hit()
	check(scene._beam_time == 0 and not scene._beam_visible, "Defeat")
	Input.action_release("primary_fire")
