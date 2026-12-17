extends SceneTree

const Sortie := preload("res://combat/sortie.gd")
const Profile := preload("res://shared/threadbeam_rank_profile.gd")
const Director := preload("res://combat/wave_director.gd")
const Terminal := preload("res://combat/command_bastion.tscn")
const Fixture := preload("res://combat/c09_threadbeam_fixture.tscn")
const STEP := 1.0 / 60.0
const MUZZLE := Transform2D(0.0, Vector2(360, 800))
const BOUNDS := Rect2(0, 0, 720, 960)
var failures := 0
var serial := 1


func _initialize() -> void:
	verify.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr(message)


func actor(scene: Sortie, center: Vector2, radius := 10.0) -> Director.LiveEnemy:
	var definition := EnemyDefinition.new()
	definition.health = 1000
	definition.radius = radius
	var spawn := SpawnEvent.new()
	spawn.id = StringName("threadbeam-target:%d" % serial)
	var course := FlightRoute.new()
	course.points = PackedVector2Array([center])
	var target := Director.LiveEnemy.new(serial, spawn, definition, course, false, 0.0)
	serial += 1
	scene._waves.live_enemies.append(target)
	return target


func sample(scene: Sortie, tier: int, frames: int) -> void:
	scene.run.primary_tier = tier
	for _i in frames:
		scene._advance_beam(STEP, MUZZLE, BOUNDS)


func reset_targets(scene: Sortie) -> void:
	scene._waves.live_enemies.clear()
	scene._waves.mines.clear()
	scene._reset_beam()


func legacy_and_advanced(scene: Sortie) -> void:
	var expected := [
		[0.55,0,45,1.0], [0.50,0,40,1.0], [0.50,8,40,1.0], [0.45,8,40,1.0],
		[0.45,8,40,1.10], [0.40,8,37,1.10], [0.40,16,37,1.15],
	]
	for tier in range(1, 11):
		reset_targets(scene)
		var nearer := actor(scene, MUZZLE.origin + Vector2.UP * 100)
		var farther := actor(scene, MUZZLE.origin + Vector2.UP * 150)
		if tier <= 3:
			sample(scene, tier, 36)
			var exact := 0.0
			for i in range(1, 37):
				exact += STEP * tier * lerpf(4.0, 14.0, mini(i, 36) * STEP / 0.60)
			check(is_equal_approx(scene._beam_time, 0.60) and 1000 - nearer.health == floori(exact) and farther.health == 1000,
				"Legacy rank %d retains original nearest hit and exact ramp" % tier)
			var hp := nearer.health
			sample(scene, tier, 60)
			check(hp - nearer.health == 14 * tier, "Legacy sustained output unchanged at rank %d" % tier)
			continue
		var row := Profile.rank(tier)
		var want: Array = expected[tier - 4]
		check(row.ramp == want[0] and row.reach_delta == want[1] and row.aim_cos == cos(deg_to_rad(want[2]))
			and row.hold_bonus == want[3], "Exact authored Threadbeam row %d" % tier)
		sample(scene, tier, 40)
		check(is_equal_approx(scene._beam_time, row.ramp) and nearer.health < 1000 and farther.health == 1000,
			"Actual rank %d timing and nearest-enemy damage" % tier)
		var hp := nearer.health
		sample(scene, tier, 120)
		check(absf(float(hp - nearer.health) - 84.0 * float(row.hold_bonus)) <= 1.0,
			"Rank %d bounded sustained damage" % tier)
		var changed := actor(scene, MUZZLE.origin + Vector2.UP * 80)
		sample(scene, tier, 1)
		check(scene._beam_enemy == changed and is_equal_approx(scene._beam_time, STEP) and changed.health == 1000
			and scene._beam_damage < 0.25, "Actual target change clears residual and does not inherit mature output")
	sample(scene, 10, 40)
	sample(scene, 9, 1)
	check(is_equal_approx(scene._beam_time, STEP), "Changing expanded rung starts its own lock")
	Input.action_release("primary_fire")
	sample(scene, 9, 1)
	check(not scene._beam_visible and scene._beam_time == 0.0 and scene._beam_damage == 0.0, "Release clears lock")
	Input.action_press("primary_fire")


func same_target_tracking_slip(scene:Sortie)->void:
	var on_axis:=MUZZLE.origin + Vector2.UP * 150
	for tier in [8,9,10]:
		reset_targets(scene)
		var target:=actor(scene,on_axis)
		sample(scene,tier,40)
		var mature:=scene._beam_time
		var hp:=target.health
		target.position+=Vector2.RIGHT*45
		sample(scene,tier,2)
		check(target.health==hp and scene._beam_damage==0.0,"Missing the ray never damages a tracked enemy")
		target.position=on_axis
		sample(scene,tier,1)
		check(is_equal_approx(scene._beam_time,mature*0.70+STEP if tier>=9 else STEP),"Only tiers 9 and 10 keep a partial lock through two missing ticks")
		target.position+=Vector2.RIGHT*45
		sample(scene,tier,4)
		target.position=on_axis
		sample(scene,tier,1)
		check(is_equal_approx(scene._beam_time,STEP),"Long tracking gap loses the exact lock at every Normal tier")
		Input.action_release("primary_fire")
		sample(scene,tier,1)
		check(scene._beam_time==0.0 and scene._beam_enemy==null,"Physical release cannot preserve a tracked lock")
		Input.action_press("primary_fire")


func geometry_and_mines(scene: Sortie) -> void:
	reset_targets(scene)
	var target := actor(scene, MUZZLE.origin + Vector2.UP * 731.0)
	sample(scene, 5, 1)
	check(scene._beam_enemy == null, "720 px candidate does not reach farther hurtbox")
	sample(scene, 6, 1)
	check(scene._beam_enemy == target, "Actual +8 px ray reaches first hurtbox edge")
	target.position = MUZZLE.origin + Vector2.UP * 741.0
	sample(scene, 9, 1)
	check(scene._beam_enemy == null, "Intermediate reach remains finite")
	sample(scene, 10, 1)
	check(scene._beam_enemy == target, "Actual +16 px ray reaches farther hurtbox edge")
	reset_targets(scene)
	target = actor(scene, MUZZLE.origin + Vector2.UP.rotated(deg_to_rad(42.0)) * 12.0, 9.0)
	sample(scene, 4, 1)
	check(scene._beam_enemy == target, "Rank-four grazing tolerance preserves exact contact")
	sample(scene, 5, 1)
	check(scene._beam_enemy == null, "Rank-five excludes steep 42-degree graze")
	target.position = MUZZLE.origin + Vector2.UP.rotated(deg_to_rad(39.0)) * 12.0
	sample(scene, 8, 1)
	check(scene._beam_enemy == target, "40-degree tolerance still requires exact contact")
	sample(scene, 9, 1)
	check(scene._beam_enemy == null, "Rank-nine excludes 39-degree graze")
	target.position = MUZZLE.origin + Vector2.UP.rotated(deg_to_rad(10.0)) * 400.0
	sample(scene, 10, 1)
	check(scene._beam_enemy == null, "Grazing tolerance does not provide aim assist")

	reset_targets(scene)
	target = actor(scene, MUZZLE.origin + Vector2.UP * 150)
	var mine := Director.Mine.new()
	mine.origin = MUZZLE.origin + Vector2.UP * 190
	mine.spawn = target.spawn
	scene._waves.mines.append(mine)
	sample(scene, 10, 40)
	check(mine in scene._waves.mines and scene._beam_enemy == target and target.health < 1000,
		"Nearer eligible target protects farther arming mine")
	mine.origin = MUZZLE.origin + Vector2.UP * 60
	var hp := target.health
	var prior := scene.run.score
	sample(scene, 10, 1)
	check(mine not in scene._waves.mines and target.health == hp and scene.run.score == prior and scene._beam_time == 0.0
		and scene._beam_damage == 0.0, "Nearer arming mine consumes ray, resets lock and gives no score")
	mine.active = true
	scene._waves.mines.append(mine)
	sample(scene, 10, 1)
	check(mine in scene._waves.mines and scene._beam_enemy == target and is_equal_approx(scene._beam_time, STEP),
		"Active mine is neither defused nor allowed to intercept the ray")


func bosses(scene: Sortie) -> void:
	reset_targets(scene)
	var a := Terminal.instantiate()
	var b := Terminal.instantiate()
	a.elapsed = 3.2
	b.elapsed = 3.2
	a.hp[0] = 500
	b.hp[0] = 500
	scene._terminal = a
	sample(scene, 10, 40)
	scene._terminal = b
	sample(scene, 10, 1)
	check(a.hp[0] < 500 and b.hp[0] == 500 and scene._beam_part == 0 and is_equal_approx(scene._beam_time, STEP),
		"Distinct Command Bastion objects with the same exposed part index never share lock")
	scene._terminal = null
	a.free()
	b.free()


func verify() -> void:
	var scene := Fixture.instantiate() as Sortie
	root.add_child(scene)
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	var store := root.get_node("LocalProfile")
	var profile_before: Dictionary = store.profile.duplicate(true)
	check(scene.run.uses_core_rules() and scene._threadbeam_profile_enabled and scene.run.primary_tier_cap == 10,
		"New behavior activates only in dedicated internal Core loaner")
	Input.action_press("primary_fire")
	legacy_and_advanced(scene)
	same_target_tracking_slip(scene)
	geometry_and_mines(scene)
	bosses(scene)
	Input.action_release("primary_fire")
	scene.retry()
	check(scene.run.primary_tier == 3 and scene._beam_time == 0.0 and scene._beam_damage == 0.0
		and store.profile == profile_before, "Retry clears lock without profile writes")
	scene.fixture_results = false
	scene.retry()
	check(not scene._threadbeam_profile_enabled and scene.run.primary_tier_cap == 10, "No unowned loaner opt-in; owned starter retains ten tiers")
	for player: AudioStreamPlayer in scene.find_children("*", "AudioStreamPlayer", true, false):
		player.stop()
	scene.queue_free()
	await process_frame
	if failures == 0:
		print("C09 Threadbeam verified: Legacy parity, bounded sustained lock, exact geometry and nearer arming mine")
	quit(0 if failures == 0 else 1)
