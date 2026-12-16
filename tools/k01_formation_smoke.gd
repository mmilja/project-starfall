extends SceneTree

const Shot = preload("res://shared/projectile_stream.gd").Shot
const STEP := 1.0 / 60.0
var scene
var failures := 0

func _initialize() -> void:
	verify.call_deferred()

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)

func advance(frames: int) -> void:
	for frame in frames:
		scene._physics_process(STEP)

func restart() -> void:
	scene.retry()
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)

func fixture(id: String) -> void:
	change_scene_to_file("res://combat/%s_fixture.tscn" % id)
	await scene_changed
	scene = current_scene
	restart()
	check(scene._waves.validation_errors.is_empty(), str(scene._waves.validation_errors))

func pulse(start: Vector2, direction: Vector2) -> void:
	# A single rank-one contact probe uses current immutable launch fields.
	var shot := Shot.new(start, direction)
	shot.profile_speed = scene._cannon.SPEED
	shot.profile_payload = 1
	shot.profile_range = 1800.0
	shot.launch_tier = 1
	scene._cannon.pulses.append(shot)

func guard() -> void:
	await fixture("guarded_approach")
	advance(1)
	var unit = scene._waves.live_enemies[0]
	var normal_at_start: Vector2 = unit.plate_normal
	var mine = scene._waves.Mine.new()
	mine.origin = unit.position - normal_at_start * 50
	scene._waves.mines.append(mine)
	var start: Vector2 = unit.position + normal_at_start * 100
	var end: Vector2 = unit.position - normal_at_start * 100
	check(scene._hit_target(start, end, 1) and scene._waves.mines.has(mine) and unit.health == 6, "Plate must precede body and distant mine")
	mine.origin = unit.position + normal_at_start * 65
	check(scene._hit_target(start, end, 1) and scene._waves.mines.is_empty() and unit.health == 6, "Near mine must precede plate")
	var before_pause: float = scene.run.elapsed_time
	scene.set_physics_process(true)
	paused = true
	await physics_frame
	await physics_frame
	scene.set_physics_process(false)
	check(scene.run.elapsed_time == before_pause and unit.plate_normal == normal_at_start, "Paused guard advanced")
	paused = false
	for shift in 2:
		var normal: Vector2 = unit.plate_normal
		check(normal.x < 0 if shift == 0 else normal.x > 0, "Wrong authored pose")
		var hp: int = unit.health
		pulse(unit.position + normal * 50, -normal)
		advance(5)
		check(unit.health == hp and scene._cannon.pulses.is_empty(), "Plate failed to intercept")
		var side := Vector2(-normal.x, normal.y)
		pulse(unit.position + side * 50, -side)
		advance(5)
		check(unit.health == hp - 1, "Opposite-side shot failed")
		advance(85)
		check(unit.plate_normal == Vector2.ZERO, "Missing recovery")
		pulse(unit.position + normal * 40, -normal)
		advance(4)
		check(unit.health == hp - 2, "Recovery body protected")
		advance(27)
	await fixture("open_recovery")
	advance(1)
	check(scene._waves.live_enemies[0].plate_normal == Vector2.ZERO, "Open fixture starts guarded")

func courier() -> void:
	await fixture("courier_interception")
	for frame in [60,119]:
		restart()
		advance(frame)
		var unit = scene._waves.live_enemies[0]
		pulse(unit.position, Vector2.UP)
		advance(1)
		check(scene._waves.wave_index == 1 and not unit.spent, "Stopped call did not clear")
	await fixture("courier_call")
	for attempt in 2:
		restart()
		advance(120)
		var unit = scene._waves.live_enemies[0]
		check(unit.spent, "Missing courier call")
		scene._waves.damage(unit, 100)
		advance(29)
		check(scene._waves.wave_index == 0 and scene._waves.live_enemies.is_empty(), "Scheduled pair lost")
		advance(31)
		check(scene._waves.live_enemies.size() == 2, "Pair count")
		for escort in scene._waves.live_enemies:
			check(escort.visibility == 0 and escort.ambush != null, "Missing entry cue")
		advance(380)
		check(scene._waves.wave_index == 1, "Called wave failed to clear after exits")
	await fixture("required_courier")
	for stopped in [true, false]:
		restart()
		advance(60)
		var carrier = scene._waves.live_enemies[0]
		if not stopped:
			advance(720)
			check(scene._waves.live_enemies == [carrier] and carrier.position == Vector2(460,240), "Carrier escaped hold")
		scene._waves.damage(carrier, carrier.health)
		check(scene._range._pickups.size() == 1, "Missing reachable carrier drop")
		advance(1)
		check(scene._waves.wave_index == 1, "Carrier clear failed")

func verify() -> void:
	await guard()
	await courier()
	scene.queue_free()
	scene = null
	await process_frame
	await process_frame
	print("K01 formation smoke failures: ", failures)
	quit(1 if failures else 0)
