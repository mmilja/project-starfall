extends SceneTree

const STEP := 1.0 / 60
const FIXTURE := "res://combat/dead_colony_fixture.tscn"
const ShotStream = preload("res://shared/projectile_stream.gd")
const Catalog = preload("res://combat/encounters/encounter_catalog.gd")
const Sentinel = preload("res://combat/foundry_sentinel.gd")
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
		event.position = ship.get_parent().get_global_transform_with_canvas() * Vector2(target, ship.position.y)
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
	store.profile.settings["Music"] = 8
	store.profile.settings["Effects"] = 16
	root.get_node("Access").apply()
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
		await verify_sentinel(scene, mouse)
		Input.action_release("primary_fire")
		Input.action_release("steer_left")
		Input.action_release("steer_right")
		scene.retry()
		check(scene._waves.wave_index == 0 and scene.run.elapsed_time == 0 and scene._waves.current_rail() == null, "Fresh retry")
		verify_terminal_edges(scene, mouse)
		scene.retry()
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

func firing_x(ship: Node2D, target: Vector2) -> float:
	var best := INF
	var path = ship._flight_path
	var aim: float = path.position_at_distance(0.0).x
	var left := ceili(path.position_at_distance(-path.half_length).x)
	var right := floori(path.position_at_distance(path.half_length).x)
	for x in range(left, right + 1):
		var origin: Vector2 = path.position_at_distance(path.distance_at_x(x))
		var forward: Vector2 = path.upward_normal_at_x(x)
		var miss := absf(forward.cross(target - origin))
		if miss < best:
			best = miss
			aim = x
	return aim

func verify_sentinel(scene: Node, mouse: bool) -> void:
	var boss: Sentinel
	var reached := {}
	var open_order: Array[int] = []
	var shots := [0]
	var aims := {}
	var lose_coil := mouse
	var cleared_score: int = scene.run.score
	for tick in 6000:
		boss = scene._terminal
		Input.action_release("primary_fire")
		if boss == null:
			scene._physics_process(STEP)
			continue
		if aims.is_empty():
			if "--capture" in OS.get_cmdline_user_args() and not mouse:
				await RenderingServer.frame_post_draw
				check(root.get_texture().get_image().save_png("user://sentinel-warning.png") == OK, "Save Sentinel warning")
			check(boss.get_node("RailWarning").playing, "Rail warning plays on spawn")
			check(boss.bay == 0, "First announcement is center")
			boss.bolt_launched.connect(func(_p, _v): shots[0] += 1)
			for part in [Sentinel.Part.CONTROLLER, Sentinel.Part.COIL]:
				aims[part] = firing_x(scene._ship, boss.target_center(part))
			for bay in 3:
				aims[3 + bay] = firing_x(scene._ship, Vector2(Sentinel.BAYS[bay], 365))
		if boss.outcome != Sentinel.Outcome.FIGHTING or scene.run.lives == 0:
			break
		var subsystem := Sentinel.Part.COIL if lose_coil else Sentinel.Part.CONTROLLER
		var aim: float = aims[3 + boss.bay]
		if boss.hp[subsystem] > 0:
			aim = aims[subsystem]
		elif boss.phase == Sentinel.Phase.OPEN:
			if not open_order.has(boss.bay):
				open_order.append(boss.bay)
			check(boss.exposed(Sentinel.Part.CORE), "Opened after pulse")
			if absf(scene._ship.position.x - aim) < 7:
				reached[boss.bay] = true
		elif boss.phase != Sentinel.Phase.BOLTS:
			aim = 640.0
		if absf(scene._ship.position.x - aim) < 7 and (boss.hp[subsystem] > 0 or (boss.phase == Sentinel.Phase.OPEN and reached.size() == 3)):
			Input.action_press("primary_fire")
		steer(scene._ship, aim, mouse)
		scene._physics_process(STEP)
	check(boss != null and reached.size() == 3 and open_order == [0, 1, 2], "Both inputs aim at three exposed bays")
	if boss == null:
		return
	print("Sentinel mouse=", mouse, " bays=", reached.keys(), " hp=", boss.hp, " lives=", scene.run.lives, " bolts=", shots[0], " score delta=", scene.run.score - cleared_score)
	check(boss.hp[0] == 0 and scene._waves.wave_index == 7 and scene.run.score - cleared_score == scene.run.WAVE_CLEAR_POINTS, "Terminal clear scored once")
	if lose_coil:
		check(shots[0] == 0, "Destroyed coil suppresses volleys")
		check(boss.hp[2] == 0 and boss.survivors.is_empty() and not scene.run.pending_unlocks.has(&"induction_coil"), "Coil destroyed and unavailable")
	else:
		check(boss.survivors.is_read_only() and boss.survivors == [Sentinel.Part.COIL], "Stable surviving coil")
		boss.confirm_salvage(Sentinel.Part.COIL)
		boss.confirm_salvage(Sentinel.Part.COIL)
		check(scene.run.pending_unlocks.get(&"induction_coil") == "Induction Coil", "Confirmed induction_coil")
	check(scene._defeat_menu.visible and scene._victory_saved, "Common Results")

func verify_terminal_edges(scene: Node, destroy_coil: bool) -> void:
	var data = scene.encounter.duplicate_deep()
	var terminal = data.waves.back().terminal_encounter
	data.waves.back().terminal_encounter = null
	check(not Catalog.new(data).errors.is_empty(), "Reject missing terminal")
	data.waves[0].terminal_encounter = terminal
	check(not Catalog.new(data).errors.is_empty(), "Reject early terminal")
	data.waves.back().terminal_encounter = terminal
	check(not Catalog.new(data).errors.is_empty(), "Reject duplicate terminal")
	scene._waves.wave_index = 6
	scene._waves._begin_wave()
	while scene._terminal == null:
		scene._physics_process(STEP)
	var boss: Sentinel = scene._terminal
	var ship: Node2D = scene._ship
	var phase_log: Array[int] = []
	var volley := [0]
	boss.bolt_launched.connect(func(_p, _v): volley[0] += 1)
	var pulse_end := 0.0
	var open_time := 0.0
	var start: float = scene.run.elapsed_time
	for tick in 220:
		scene._physics_process(STEP)
		if phase_log.is_empty() or phase_log.back() != boss.phase:
			phase_log.append(boss.phase)
			if boss.phase == Sentinel.Phase.BOLTS:
				check(boss.get_node("CoilBolt").playing, "Coil bolt cue")
			if boss.phase == Sentinel.Phase.OPEN:
				check(boss.get_node("CoreOpen").playing, "Core opening cue")
			if boss.phase == Sentinel.Phase.BOLTS:
				pulse_end = scene.run.elapsed_time - start
			if boss.phase == Sentinel.Phase.OPEN:
				open_time = scene.run.elapsed_time - start
				break
		check(not boss.exposed(0), "Core closed during warning, pulse and volley")
	check(phase_log == [0, 1, 2, 3] and open_time > pulse_end and volley[0] == 2 and boss.contacts == 1, "One pulse, two bolts, then exposed center")
	print("Pulse cleared at %.3fs, core opened at %.3fs, bolts=%d" % [pulse_end, open_time, volley[0]])
	scene._bolts.clear()
	var contacts_before := boss.contacts
	boss.hp[1] = 0
	boss.phase = Sentinel.Phase.PULSE
	boss.contacted = false
	boss.elapsed = 0
	scene._physics_process(STEP)
	check(boss.contacts == contacts_before, "Center ship safe after controller destruction")
	boss.hp[1] = 6
	boss.elapsed = 0
	boss.bolts_fired = 0
	boss.phase = Sentinel.Phase.BOLTS
	var reflected := false
	var shield_tapped := false
	for tick in 220:
		if not shield_tapped and not scene._bolts.is_empty() and scene._bolts[0].position.distance_to(ship.position) < 57:
			Input.action_press("active_shield")
			shield_tapped = true
		else:
			Input.action_release("active_shield")
		scene._physics_process(STEP)
		reflected = reflected or not scene._reflected.is_empty()
		if boss.hp[Sentinel.Part.COIL] < 6:
			break
	check(reflected and boss.hp[Sentinel.Part.COIL] == 3, "Reflected authored bolt hits its emitting coil")
	Input.action_release("active_shield")
	scene._bolts.clear()
	scene._reflected.clear()
	boss.phase = Sentinel.Phase.OPEN
	boss.elapsed = 0
	var core := boss.target_center(0)
	# Point a rack missile toward the exposed core through the normal launcher.
	scene._secondary = "warden_missile_rack"
	scene._launch_missiles()
	var rack = scene._missiles.back()
	check(rack.part == 0, "Rack locks exposed center core")
	boss.bay = 1
	scene._steer_rack_missiles()
	check(rack.direction.is_equal_approx(rack.position.direction_to(boss.target_center(0))), "Rack tracks moving part")
	boss.bay = 0
	scene._missiles.clear()
	# Force two eligible parts onto the same segment, with the coil encountered first.
	var axis := boss.COIL.direction_to(core)
	check(boss.hit_target(boss.COIL - axis * 30, core + axis * 25, 1) and boss.hp[2] == 2 and boss.hp[0] == 24, "Nearest eligible part wins over core index")
	boss.hp[0] = 1
	scene._secondary = "missile_burst"
	scene._missiles.append(ShotStream.Shot.new(core + Vector2.DOWN * 23, Vector2.UP))
	if destroy_coil:
		scene._reflected.append(ShotStream.Shot.new(boss.COIL + Vector2.DOWN * 19, Vector2.UP))
	else:
		scene.run.lives = 1
		scene.run.invulnerability_remaining = 0
		scene._launch_terminal_bolt(ship.position, Vector2.DOWN)
	scene._physics_process(STEP)
	if destroy_coil:
		check(boss.hp[2] == 0 and boss.survivors.is_empty() and scene._victory_saved, "Core missile and final-step returned fire destroy coil")
	else:
		check(scene.run.lives == 0 and boss.survivors == [2] and boss.outcome == Sentinel.Outcome.OFFER, "Last-life bolt and core tie awards victory")
		var signals := [0]
		boss.salvage_confirmed.connect(func(): signals[0] += 1)
		boss.confirm_salvage(2)
		boss.confirm_salvage(2)
		check(signals[0] == 1 and scene._victory_saved, "Confirmation fires once")
