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
		event.position = ship.get_parent().get_global_transform_with_canvas() * Vector2(target, ship.position.y)
		ship._input(event)
	else:
		Input.action_release("steer_left")
		Input.action_release("steer_right")
		if absf(delta) > 4.6:
			Input.action_press("steer_right" if delta > 0 else "steer_left")
	ship._physics_process(STEP)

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

func run_checks() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	store.profile = store.fresh_profile()
	if "--campaign" in OS.get_cmdline_user_args():
		await check_campaign(store)
		current_scene.queue_free()
		await process_frame
		var drain_until := Time.get_ticks_msec() + 400
		while Time.get_ticks_msec() < drain_until:
			await process_frame
		quit(int(failures > 0))
		return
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
			if "--frigate" in OS.get_cmdline_user_args():
				for destroy in [false, true]:
					await check_frigate(scene, mouse, reduced, destroy)
				check_final_step(scene)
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

func start_wave_six_terminal(scene: Node) -> Node:
	scene.retry()
	scene._waves.wave_index = 5
	scene._waves._begin_wave()
	for tick in 130:
		scene._physics_process(STEP)
		if scene._terminal != null:
			break
	return scene._terminal

func check_frigate(scene: Node, mouse: bool, reduced: bool, destroy: bool, campaign := false) -> void:
	var boss: Node
	if campaign:
		for tick in 130:
			scene._physics_process(STEP)
			if scene._terminal != null:
				break
		boss = scene._terminal
	else:
		boss = start_wave_six_terminal(scene)
	check(boss != null and scene._cannon.module_id == "pulse_cannon", "Starter boss fixture")
	var marked := {}
	var lanes := {}
	var intact_open := 0.0
	var shortened := false
	var extended := false
	var central := false
	for tick in 7200:
		if boss.phase == boss.Phase.MARKED and not marked.has(boss.exit_index):
			marked[boss.exit_index] = true
			if ("--render-remix" in OS.get_cmdline_user_args() or (not mouse and not destroy and "--capture" in OS.get_cmdline_user_args())):
				await capture_beacons(boss, reduced)
		if boss.phase == boss.Phase.OPEN:
			if boss.hp[1] > 0:
				intact_open = boss.duration
			elif boss.duration > intact_open:
				extended = true
		if boss.phase == boss.Phase.COVERED and boss.hp[1] == 0 and boss.duration < 1.5:
			shortened = true
		var part := 1 if destroy and boss.hp[1] > 0 else 0
		var target: Vector2 = boss.target_center(part)
		if boss.phase == boss.Phase.OPEN:
			# Lead the passing frigate by the starter pulse's flight time.
			target.x += (360.0 - boss.BEACONS[boss.exit_index].x) * 0.55 / boss.duration
		else:
			target = boss.BEACONS[boss.exit_index] + Vector2(56 * part, 0)
		var x := roundi(target.x)
		var key := Vector2i(x, roundi(target.y))
		if not lanes.has(key):
			lanes[key] = firing_x(scene._ship, key)
		steer(scene._ship, lanes[key], mouse)
		if marked.size() >= 2 and boss.phase == boss.Phase.OPEN:
			Input.action_press("primary_fire")
		else:
			Input.action_release("primary_fire")
		scene._physics_process(STEP)
		if not central and not scene._bolts.is_empty():
			var bolt = scene._bolts[0]
			central = is_equal_approx(bolt.position.x, 360.0) and bolt.velocity == Vector2.DOWN * scene.BOLT_SPEED and marked.size() == 1
		if boss.outcome != boss.Outcome.FIGHTING:
			break
	for action in ["primary_fire", "steer_left", "steer_right"]:
		Input.action_release(action)
	check(central and marked.size() == 2, "First central shot and both active exits")
	check(scene.run.lives > 0 and boss.core_destroyed(), "Starter clear")
	if destroy:
		check(shortened and extended and boss.survivors.is_empty(), "Lost emitter changes subsequent cycles")
		check(scene.get_node("%ResultTitle").text.contains("emitter destroyed"), "Lost-emitter victory label")
	else:
		check(boss.outcome == boss.Outcome.OFFER and boss.survivors == [1] and boss.results.get_child_count() == 2, "Exactly one offer")
		boss.confirm_salvage(1)
		boss.confirm_salvage(1)
		check(scene.run.pending_unlocks.has(&"flare_cannon") and scene.run.pending_unlocks.size() == (2 if scene.sector_id == "crimson_nebula_remix" else 1) and scene.get_node("%ResultTitle").text.contains("Flare Cannon"), "One confirmed Flare Cannon")
	print("Frigate mouse=", mouse, " reduced=", reduced, " emitter destroyed=", destroy, " final hp=", boss.final_hp)

func capture_beacons(boss: Node, reduced: bool) -> void:
	boss.queue_redraw()
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	var scale := Vector2(frame.get_size()) / Vector2(720, 960)
	for index in 2:
		var center: Vector2 = [Vector2(242, 300), Vector2(478, 300)][index]
		var ring := frame.get_pixelv(Vector2i((center + Vector2.UP * 24) * scale))
		var arrow := frame.get_pixelv(Vector2i(center * scale))
		check(ring.r > 0.8 and ring.g > 0.7, "Both beacon rings visible")
		check((arrow.r > 0.8 and arrow.g > 0.7) == (index == boss.exit_index), "Only active exit has arrow")
	check(frame.save_png("user://frigate-%d-%s.png" % [boss.exit_index, "reduced" if reduced else "full"]) == OK, "Save marked exit")

func check_final_step(scene: Node) -> void:
	for stream in 3:
		var boss := start_wave_six_terminal(scene)
		boss.phase = boss.Phase.OPEN
		boss.hp = [1, 1]
		scene.run.lives = 1
		var streams := [scene._cannon.pulses, scene._missiles, scene._reflected]
		for part in 2:
			var start: Vector2 = boss.target_center(part) + Vector2.DOWN * (boss.target_radius(part) + 2)
			streams[(stream + part) % 3].append(scene.ProjectileStream.Shot.new(start, Vector2.UP))
		scene._launch_terminal_bolt(scene._ship.position + Vector2.UP * 5, Vector2.DOWN)
		scene._physics_process(STEP)
		check(scene.run.lives == 0 and boss.final_hp == [0, 0] and boss.outcome == boss.Outcome.VICTORY, "Same-step deaths and last-life victory across streams")

func check_campaign(store: Node) -> void:
	check_flare_geometry()
	var context := root.get_node("LaunchContext")
	store.save_path = "user://e04-%d.save" % OS.get_process_id()
	var rewards: Dictionary[StringName, String] = {}
	check(not context.available("crimson_nebula"), "Fresh Crimson lock")
	check(store.bank_victory("orbital_defense", rewards, 100) == OK and not context.available("crimson_nebula"), "Orbital alone keeps Crimson locked")
	check(store.bank_victory("dead_colony", rewards, 200) == OK, "Bank predecessor")
	for destroy in [true, false]:
		store.profile = store.fresh_profile()
		check(store.load_profile() == OK and context.available("crimson_nebula"), "Existing Colony record unlocks Crimson")
		change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
		await scene_changed
		current_scene.find_child("CombatRun", true, false).pressed.emit()
		await scene_changed
		if context.sector_id != "crimson_nebula":
			current_scene.find_child("CrimsonNebula", true, false).pressed.emit()
		var briefing: String = current_scene.options.get_node("Briefing").text
		check("Break the Veil Frigate emitter for a longer core opening," in briefing and "or keep it intact to recover Flare Cannon." in briefing, "Briefing states both emitter choices")
		current_scene.find_child("LaunchSortie", true, false).pressed.emit()
		await scene_changed
		var scene := current_scene
		check(scene.sector_id == "crimson_nebula" and not scene.fixture_results and scene._visual_gear == store.STARTERS, "Public starter sortie")
		scene.set_physics_process(false)
		scene._ship.set_physics_process(false)
		await fly(scene, destroy, false, false)
		var path: String = store.save_path
		if destroy:
			store.save_path = path + "/missing"
		await check_frigate(scene, destroy, false, destroy, true)
		if destroy:
			check(scene.get_node("%SaveRetry").visible and "carbon_circuit" not in store.profile.owned_styles, "Failed banking preserves pending rewards")
			store.save_path = path
			scene.get_node("%SaveRetry").pressed.emit()
			check("Carbon Circuit" in scene._final_score.text, "First award on Results")
		if not destroy:
			check("Carbon Circuit" not in scene._final_score.text, "Repeat clear omits previously awarded style")
		check(store.load_profile() == OK and store.profile.owned_styles.count("carbon_circuit") == 1, "Single persisted style")
		check(("flare_cannon" in store.profile.owned_modules) == (not destroy), "Salvage follows emitter")
		check(store.profile.sector_records.size() == 3, "All three records retained")
		check(context.available("the_hive"), "Either emitter choice unlocks The Hive")
	current_scene.get_node("%SectorSelect").pressed.emit()
	await scene_changed
	current_scene.find_child("OrbitalDefense", true, false).pressed.emit()
	current_scene.find_child("Hangar", true, false).pressed.emit()
	await scene_changed
	current_scene.get_node("Content/View").button_pressed = true
	var styles: ItemList = current_scene.get_node("Content/Appearance/Styles")
	var carbon: int = store.STYLES.find("carbon_circuit")
	styles.select(carbon)
	styles.item_selected.emit(carbon)
	current_scene.get_node("Content/Appearance/Equip").pressed.emit()
	current_scene.get_node("Content/View").button_pressed = false
	var choice := current_scene.find_child("flare_cannon", true, false) as CheckBox
	choice.button_pressed = true
	choice.pressed.emit()
	check(current_scene.pattern.visible, "Fitted flare pattern preview")
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("user://e04-preview.png") == OK, "Capture flare preview")
	current_scene.get_node("Content/Launch").pressed.emit()
	await scene_changed
	var earlier := current_scene
	earlier.set_physics_process(false)
	Input.action_press("primary_fire")
	for tick in 25:
		earlier._physics_process(STEP)
	Input.action_release("primary_fire")
	check(earlier.sector_id == "orbital_defense" and earlier._cannon.module_id == "flare_cannon" and earlier._launch_style == "carbon_circuit", "Replay earlier sector")
	var children := 0
	for shot in earlier._cannon.pulses:
		if shot.split_remaining < 0:
			children += 1
	check(children == 2, "First volley split in earlier sector")
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("user://e04-replay.png") == OK, "Capture flare replay")

func check_flare_geometry() -> void:
	var cannon := preload("res://shared/pulse_cannon.gd").new()
	cannon.module_id = "flare_cannon"
	var boss := preload("res://combat/veil_frigate.gd").new()
	boss.phase = boss.Phase.OPEN
	var bounds := Rect2(-1000, -1000, 3000, 3000)
	for tier in [1, 2, 3, 2, 1]:
		for part in 2:
			cannon.reset()
			boss.hp = [24, 6]
			var target: Vector2 = boss.target_center(part)
			var direction := Vector2.UP.rotated(cannon.FLARE_ANGLE)
			var fork := target - direction * 240
			var muzzle := Transform2D(0, fork + Vector2.DOWN * cannon.FLARE_DISTANCE)
			Input.action_press("primary_fire")
			cannon.advance(0.01, muzzle, bounds, boss.hit_target, tier)
			Input.action_release("primary_fire")
			check(cannon.pulses.size() == 1 and is_equal_approx(cannon._cooldown + 0.01, cannon.FLARE_INTERVALS[tier - 1]), "Central bolt and tier cadence")
			cannon.advance((cannon.FLARE_DISTANCE - 9) / cannon.SPEED, muzzle, bounds, boss.hit_target, tier)
			check(cannon.pulses.size() == 1 and cannon.pulses[0].position.is_equal_approx(fork + Vector2.DOWN), "One pixel before fork")
			cannon.advance(11 / cannon.SPEED, muzzle, bounds, boss.hit_target, tier)
			check(cannon.pulses.size() == 2 and cannon.pulses[1].position.is_equal_approx(fork + direction * 10), "Exact split with overshoot")
			cannon.advance(250 / cannon.SPEED, muzzle, bounds, boss.hit_target, tier)
			check(cannon.pulses.size() == 1 and boss.hp == ([23, 6] if part == 0 else [24, 5]), "Only intended boss region hit")
			cannon.advance(300 / cannon.SPEED, muzzle, bounds, boss.hit_target, tier)
			check(cannon.pulses.size() == 1, "No recursive split")
	boss.free()
