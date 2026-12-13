extends SceneTree

const Catalog = preload("res://combat/encounters/encounter_catalog.gd")
const STEP := 1.0 / 60
const Shot = preload("res://shared/projectile_stream.gd").Shot
var failures := 0
var scene
var reduced := false

func _initialize() -> void:
	verify.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)

func advance(frames: int) -> void:
	for i in frames:
		scene._physics_process(STEP)

func restart() -> void:
	scene.retry()
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)

func fixture(name: String) -> void:
	change_scene_to_file("res://combat/%s_fixture.tscn" % name)
	await scene_changed
	scene = current_scene
	restart()
	check(scene._waves.validation_errors.is_empty(), name + " validation")

func capture(label: String) -> void:
	if "--capture" in OS.get_cmdline_user_args():
		scene.queue_redraw()
		await RenderingServer.frame_post_draw
		var path := "user://i01-%s-%s.png" % [label, "reduced" if reduced else "normal"]
		check(root.get_texture().get_image().save_png(path) == OK, path)

func invalid_field(field: StringName, value: Variant) -> void:
	var invalid = scene.encounter.duplicate_deep(Resource.DEEP_DUPLICATE_ALL)
	invalid.waves[0].spawns[0].set(field, value)
	check(not Catalog.new(invalid).errors.is_empty(), "Accepted invalid " + field)

func escort():
	for e in scene._waves.live_enemies:
		if e.spawn.id == &"escort":
			return e
	return null

func mender() -> void:
	await fixture("mender")
	invalid_field(&"escort_id", &"mender")
	invalid_field(&"escort_id", &"absent")
	invalid_field(&"repair_fraction", 0.21)
	invalid_field(&"repair_range", NAN)
	for scenario in ["exited", "wounded", "full", "clamped", "missing", "lethal", "range"]:
		restart()
		advance(45)
		var e = escort()
		match scenario:
			"wounded", "range":
				scene._waves.damage(e, 6)
			"clamped":
				scene._waves.damage(e, 1)
			"missing":
				scene._waves.damage(e, 10)
		if scenario == "wounded":
			await capture("repair")
		if scenario == "exited":
			e.route.travel_seconds = 0.9
			e.route.exits_on_completion = true
		var original_range: float = scene.encounter.waves[0].spawns[0].repair_range
		if scenario == "range":
			scene.encounter.waves[0].spawns[0].repair_range = 1
		advance(14)
		if scenario == "wounded":
			check(e.health == 4, "Early repair")
		if scenario == "lethal":
			scene._waves.damage(e, 7)
			scene._reflected.append(Shot.new(e.position + Vector2.DOWN, Vector2.UP))
		advance(30)
		scene.encounter.waves[0].spawns[0].repair_range = original_range
		match scenario:
			"exited":
				check(escort() == null and scene.run.score == 0, "Exited escort restored or credited")
				e.route.exits_on_completion = false
				e.route.travel_seconds = 0
			"wounded": check(e.health == 6, "Single bounded repair")
			"full", "clamped": check(e.health == 10, "Repair clamp")
			"range": check(e.health == 4, "Repair range")
			"missing", "lethal":
				check(escort() == null and scene.run.score == scene.run.ENEMY_KILL_POINTS, "Repair altered kill credit")

func mine_layer() -> void:
	await fixture("mine_layer")
	invalid_field(&"mine_fuse", 0.0)
	invalid_field(&"mine_width", INF)
	invalid_field(&"mine_duration", -0.1)
	advance(135)
	check(scene._waves.mines.size() == 1 and scene._waves.mines[0].active, "Active mine before retry")
	restart()
	check(scene._waves.mines.is_empty(), "Mine survived retry")
	for scenario in ["contact", "defuse", "escape"]:
		restart()
		advance(48)
		if scenario == "contact":
			await capture("placement")
		advance(42)
		var waves = scene._waves
		check(waves.mines.size() == 1, "Deployed mine")
		var mine = waves.mines[0]
		if scenario == "contact":
			await capture("fuse")
		check(waves.visible_clear_hint().is_empty(), "Enemy and mine are both blockers")
		waves.damage(waves.live_enemies[0], 100)
		check(waves.visible_clear_hint().get("kind") == &"arming_mine", "Last arming mine hint")
		var lives: int = scene.run.lives
		if scenario == "escape":
			Input.action_press(scene._ship.STEER_RIGHT)
			for tick in 40:
				scene._ship._physics_process(STEP)
				advance(1)
			Input.action_release(scene._ship.STEER_RIGHT)
		else:
			advance(40)
		advance(1)
		check(scene.run.lives == lives and waves.wave_index == 0 and not mine.active, "Fuse damage or premature clear")
		if scenario == "defuse":
			scene._reflected.append(Shot.new(mine.origin + Vector2.DOWN, Vector2.UP))
		advance(1)
		if scenario == "defuse":
			check(waves.mines.is_empty() and waves.wave_index == 1, "Last step defuse")
			check(scene.run.score == scene.run.ENEMY_KILL_POINTS + scene.run.WAVE_CLEAR_POINTS, "Defuse awarded score")
		else:
			check(waves.visible_clear_hint().get("kind") == &"active_mine", "Active mine hint is wait/avoid")
			check(mine.active and (scene.run.lives == lives-1 if scenario == "contact" else scene.run.lives == lives), "Live lane contact or escape")
			if scenario == "contact":
				await capture("active")
			advance(22)
			check(waves.mines.is_empty() and waves.wave_index == 1, "Expired mine blocks wave")

func broadside() -> void:
	await fixture("broadside")
	invalid_field(&"broadside_lanes", PackedVector2Array([Vector2(-48, 24), Vector2(-50, 28)]))
	invalid_field(&"broadside_lanes", PackedVector2Array([Vector2(-48, -1), Vector2(48, 28)]))
	advance(60)
	Input.action_press(scene._ship.STEER_LEFT)
	for tick in 35:
		scene._ship._physics_process(STEP)
		advance(1)
	Input.action_release(scene._ship.STEER_LEFT)
	check(scene._ship.position.x < 312 - 24 and not scene._waves.live_enemies[0].lane_locked, "Starter recovery travel")
	for side in [0, 1]:
		for mode in ["hit", "reflect", "absorb"]:
			restart()
			advance(48 + 144 * side)
			var enemy = scene._waves.live_enemies[0]
			var x: float = 312 if side == 0 else 408
			check(enemy.lane_locked and enemy.lane_origin.x == x, "Broadside cue order")
			if mode == "hit":
				await capture("barrel-left" if side == 0 else "barrel-right")
			advance(12)
			check(not enemy.lane_locked and scene._bolts.size() == 2, "Broadside release and recovery")
			scene._ship.position = Vector2(x, 360)
			var lives: int = scene.run.lives
			if mode == "absorb":
				Input.action_press(&"active_shield")
			advance(11)
			if mode == "reflect":
				Input.action_press(&"active_shield")
			advance(8)
			Input.action_release(&"active_shield")
			check(scene._bolts.is_empty(), "Broadside contact")
			check(scene.run.lives == (lives-1 if mode == "hit" else lives), "Broadside " + mode)
			check(scene._reflected.size() == (2 if mode == "reflect" else 0), "Broadside shield result")

func verify() -> void:
	root.size = Vector2i(720, 960)
	for setting in [false, true]:
		reduced = setting
		var settings: Dictionary = root.get_node("LocalProfile").profile.settings
		settings["Reduced flash"] = reduced
		settings["Reduced shake"] = reduced
		root.get_node("Access").apply()
		await mender()
		await mine_layer()
		await broadside()
	scene = null
	unload_current_scene()
	await process_frame
	print("I01 fixture failures: ", failures)
	quit(1 if failures else 0)
