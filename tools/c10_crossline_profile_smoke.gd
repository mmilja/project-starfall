extends SceneTree

const Cannon := preload("res://shared/pulse_cannon.gd")
const Crossline := preload("res://shared/crossline_rank_profile.gd")
const Fixture := preload("res://combat/c10_crossline_fixture.tscn")
const Sortie := preload("res://combat/sortie.gd")
const Director := preload("res://combat/wave_director.gd")
const STEP := 1.0 / 60.0
const MUZZLE := Transform2D(0.0, Vector2(360, 800))
const BOUNDS := Rect2(0, 0, 720, 960)
var failures := 0


func _initialize() -> void:
	verify.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr(message)


func weapon(profiled: bool) -> Cannon:
	var value := Cannon.new()
	value.module_id = Crossline.MODULE
	value.deep_profile_enabled = profiled
	value.crossline_profile_enabled = profiled
	return value


func authored() -> void:
	var cadence := [0.125,0.125,0.125,0.118,0.118,0.118,0.110]
	var angles := [
		[17,17,17,17,17,17,17,17], [17,17,17,17,17,17,10,10],
		[17,17,12,12,17,17,12,12], [17,17,12,12,17,17,12,12],
		[17,17,12,7,17,17,12,7], [17,17,12,7,17,17,12,7],
		[17,17,12,12,17,17,12,12],
	]
	for tier in range(4, 11):
		check(is_equal_approx(Crossline.INTERVALS[tier], cadence[tier - 4]), "Cadence tier %d" % tier)
		for index in range(1, 9):
			for side: int in [-1, 1]:
				var shot := Crossline.volley(tier, index, false, side)
				check(shot.size() == 1 and is_equal_approx(rad_to_deg(shot[0].angle), side * angles[tier - 4][index - 1])
					and shot[0].offset == 6 * side and shot[0].payload == 1 and shot[0].split < 0 and shot[0].pierce == 0,
					"Rank %d emits only its scheduled side, %d" % [tier, index])
	check(is_equal_approx(rad_to_deg(Crossline.volley(9, 4, true, 1)[0].angle), 8.0)
		and is_equal_approx(rad_to_deg(Crossline.volley(10, 4, true, 1)[0].angle), 12.0),
		"Tier-nine re-entry overrides only the imminent angle, tier ten keeps its strict pairs")
	check(not Cannon.DeepProfiles.supported(Crossline.MODULE), "Existing GF support list cannot activate Crossline")


func parity() -> void:
	for tier in range(1, 4):
		var legacy := weapon(false)
		var profiled := weapon(true)
		Input.action_press("primary_fire")
		for _i in 180:
			legacy.advance(STEP, MUZZLE, BOUNDS, Callable(), tier)
			profiled.advance(STEP, MUZZLE, BOUNDS, Callable(), tier)
			if not (legacy.pulses.size() == profiled.pulses.size() and legacy.next_side == profiled.next_side):
				check(false, "Legacy cadence/side diverged at rank %d" % tier)
				break
			for i in legacy.pulses.size():
				check(legacy.pulses[i].position.is_equal_approx(profiled.pulses[i].position)
					and legacy.pulses[i].direction.is_equal_approx(profiled.pulses[i].direction),
					"Legacy projectile trajectory unchanged at rank %d" % tier)
		Input.action_release("primary_fire")


func actor(scene: Sortie, center: Vector2, serial: int) -> Director.LiveEnemy:
	var definition := EnemyDefinition.new()
	definition.health = 100
	definition.radius = 11
	var spawn := SpawnEvent.new()
	spawn.id = StringName("crossline-target:%d" % serial)
	var course := FlightRoute.new()
	course.points = PackedVector2Array([center])
	var target := Director.LiveEnemy.new(serial, spawn, definition, course, false, 0.0)
	scene._waves.live_enemies.append(target)
	return target


func verify() -> void:
	authored()
	parity()
	var scene := Fixture.instantiate() as Sortie
	root.add_child(scene)
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	var store := root.get_node("LocalProfile")
	var profile_before: Dictionary = store.profile.duplicate(true)
	var cannon := scene._cannon
	var cue := scene._fittings.get_node("Primary/Cue") as Sprite2D
	scene._fittings.set_reduced_effects(true)
	check(cannon.crossline_profile_enabled and scene.run.uses_core_rules() and scene.run.primary_tier_cap == 10
		and cannon.next_side == -1 and cue.visible and not cue.flip_h, "Internal fixture's visible cue starts left")
	var trace: Array[Vector2i] = []
	var fired := func():
		var shot := cannon.pulses.back() as Cannon.ProjectileStream.Shot
		trace.append(Vector2i(-1 if shot.direction.x < 0.0 else 1, 1 if cue.flip_h else -1))
		check(cannon.next_side == (1 if cue.flip_h else -1) and cue.visible, "Actual fittings signal indicates upcoming side")
	cannon.fired.connect(fired)
	Input.action_press("primary_fire")
	cannon.advance(STEP, MUZZLE, BOUNDS, Callable(), 10)
	var old := cannon.pulses[0]
	cannon.advance(STEP, MUZZLE, BOUNDS, Callable(), 8)
	check(trace.size() == 1 and old.launch_tier == 10 and old.direction.x < 0.0 and cannon.next_side == 1,
		"Rank change never rewrites live lane or flips cue before an actual next shot")
	var peak := 0
	for _i in 300:
		cannon.advance(STEP, MUZZLE, BOUNDS, Callable(), 10)
		peak = maxi(peak, cannon.pulses.size())
	Input.action_release("primary_fire")
	check(trace.size() in [45, 46, 47] and peak <= 14, "One authored lane per cycle; five-second budget remains bounded")
	for i in trace.size():
		var expected := -1 if i % 2 == 0 else 1
		check(trace[i] == Vector2i(expected, -expected), "Actual emission alternates and visible cue leads it one side")
	cannon.fired.disconnect(fired)

	for idle in [0.199, 0.2]:
		cannon.reset()
		Input.action_press("primary_fire")
		cannon.advance(STEP, MUZZLE, BOUNDS, Callable(), 9)
		Input.action_release("primary_fire")
		cannon._cooldown = 0.0
		cannon.advance(idle, MUZZLE, BOUNDS, Callable(), 9)
		Input.action_press("primary_fire")
		cannon.advance(STEP, MUZZLE, BOUNDS, Callable(), 9)
		Input.action_release("primary_fire")
		var last := cannon.pulses.back() as Cannon.ProjectileStream.Shot
		check(is_equal_approx(rad_to_deg(Vector2.UP.angle_to(last.direction)), 8.0 if idle >= 0.20 else 17.0)
			and cannon.next_side == -1, "Real 200 ms re-entry changes angle, not indicated side")

	cannon.reset()
	var left := actor(scene, Vector2(262, 500), 881)
	var right := actor(scene, Vector2(458, 500), 882)
	var center := actor(scene, Vector2(360, 500), 883)
	Input.action_press("primary_fire")
	for i in 90:
		cannon.advance(STEP, MUZZLE, BOUNDS, Callable(), 10, scene._range.hit_profiled.bind(null))
	Input.action_release("primary_fire")
	check(left.health < 100 and right.health < 100 and center.health == 100,
		"Actual offset bodies on both scheduled lanes take hits; the recessed center does not")
	scene.retry()
	check(scene.run.primary_tier == 3 and cannon.next_side == -1 and not cue.flip_h and cannon.pulses.is_empty()
		and store.profile == profile_before, "Retry restores left cue and clears transient projectiles without profile write")
	scene.fixture_results = false
	scene.retry()
	check(scene.run.primary_tier_cap == 10 and not cannon.crossline_profile_enabled, "Unowned comparison loaner guard remains closed; ordinary cap ten")
	for player: AudioStreamPlayer in scene.find_children("*", "AudioStreamPlayer", true, false):
		player.stop()
	scene.queue_free()
	await process_frame
	if failures == 0:
		print("C10 Crossline verified: Legacy parity, explicit lanes, truthful next-side cue and actual flank hits")
	quit(0 if failures == 0 else 1)
