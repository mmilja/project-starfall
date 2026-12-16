extends SceneTree

const Cannon := preload("res://shared/pulse_cannon.gd")
const Flare := preload("res://shared/flare_rank_profile.gd")
const Fixture := preload("res://combat/c07_flare_fixture.tscn")
const Sortie := preload("res://combat/sortie.gd")
const WaveDirector := preload("res://combat/wave_director.gd")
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


func flare(profiled: bool) -> Cannon:
	var value := Cannon.new()
	value.module_id = Flare.MODULE
	value.deep_profile_enabled = profiled
	value.flare_profile_enabled = profiled
	return value


func authored_ranks() -> void:
	var expected := {
		4: [[208, 15], [208, 15], [208, 15], [208, 15]],
		5: [[208, 17], [208, 17], [208, 17], [208, 17]],
		6: [[192, 17], [240, 17], [192, 17], [240, 17]],
		7: [[192, 17], [240, 17], [192, 17], [240, 17]],
		8: [[192, 17], [240, 17], [192, 17], [176, 12]],
		9: [[192, 17], [240, 17], [192, 17], [176, 12]],
		10: [[176, 12], [240, 19], [176, 12], [240, 19]],
	}
	var expected_cadence := [0.15, 0.15, 0.15, 0.14, 0.14, 0.14, 0.135]
	for tier in range(4, 11):
		check(is_equal_approx(Flare.INTERVALS[tier], expected_cadence[tier - 4]), "Candidate cadence matches tier %d" % tier)
		for index in range(1, 5):
			var shot := Flare.volley(tier, index, false)
			var want: Array = expected[tier][index - 1]
			check(shot.size() == 1 and shot[0].split == want[0] and is_equal_approx(rad_to_deg(shot[0].split_angle), want[1])
				and shot[0].payload == 1 and shot[0].pierce == 0 and shot[0].speed == 800.0, "Authored single-parent pattern tier %d shot %d" % [tier, index])
	check(Flare.volley(9, 2, true)[0].split == 160.0 and Flare.volley(10, 2, true)[0].split == 240.0,
		"Re-entry selects an early split only on the proposed tier-9 rung")
	check(Flare.volley(3, 1, false).is_empty() and Flare.volley(11, 1, false).is_empty()
		and not Cannon.DeepProfiles.supported(Flare.MODULE), "Adjacent out-of-scope ranks and GF fixture support remain untouched")


func calibration() -> void:
	for tier in range(1, 4):
		var original := flare(false)
		var profiled := flare(true)
		var active_count := 0
		Input.action_press(Cannon.PRIMARY_FIRE)
		for i in 180:
			original.advance(STEP, MUZZLE, BOUNDS, Callable(), tier)
			profiled.advance(STEP, MUZZLE, BOUNDS, Callable(), tier)
			if original.pulses.size() != profiled.pulses.size():
				check(false, "Legacy and opt-in rails emit identical rank %d counts" % tier)
				break
			for index in original.pulses.size():
				var a := original.pulses[index]
				var b := profiled.pulses[index]
				if not a.position.is_equal_approx(b.position) or not a.direction.is_equal_approx(b.direction) 						or not is_equal_approx(a.split_remaining, b.split_remaining):
					check(false, "Legacy and opt-in shot geometry differs at rank %d tick %d" % [tier, i])
			active_count = maxi(active_count, original.pulses.size())
		Input.action_release(Cannon.PRIMARY_FIRE)
		check(active_count > 2, "Rank %d calibration exercised both parents and children" % tier)


func snapshot_and_release() -> void:
	var firing := flare(true)
	Input.action_press(Cannon.PRIMARY_FIRE)
	firing.advance(STEP, MUZZLE, BOUNDS, Callable(), 5)
	Input.action_release(Cannon.PRIMARY_FIRE)
	check(firing.pulses.size() == 1 and firing.pulses[0].launch_tier == 5, "Actual rank-5 parent launches with immutable tier")
	for i in 16:
		firing.advance(STEP, MUZZLE, BOUNDS, Callable(), 8)
	check(firing.pulses.size() == 2, "Already-launched parent splits once after a rank change")
	for child in firing.pulses:
		check(child.launch_tier == 5 and child.profile_speed == 800.0 and child.profile_payload == 1
			and child.profile_range > 1500 and child.profile_range < 1600 and child.profile_pierces == 0
			and child.split_remaining < 0 and is_equal_approx(absf(rad_to_deg(Vector2.UP.angle_to(child.direction))), 17.0),
			"Both children inherit launch angle/speed/payload/remaining range without another split")
	for i in 150:
		firing.advance(STEP, MUZZLE, BOUNDS, Callable(), 3)
	check(firing.pulses.is_empty(), "Children expire within bounded field/range")

	for idle in [0.199, 0.20]:
		firing.reset()
		Input.action_press(Cannon.PRIMARY_FIRE)
		firing.advance(STEP, MUZZLE, BOUNDS, Callable(), 9)
		Input.action_release(Cannon.PRIMARY_FIRE)
		firing.advance(idle, MUZZLE, BOUNDS, Callable(), 9)
		Input.action_press(Cannon.PRIMARY_FIRE)
		firing.advance(STEP, MUZZLE, BOUNDS, Callable(), 9)
		Input.action_release(Cannon.PRIMARY_FIRE)
		var new_parent := firing.pulses.back() as Cannon.ProjectileStream.Shot
		var distance := new_parent.split_remaining + Cannon.SPEED * STEP
		check(is_equal_approx(distance, 160.0 if idle >= 0.20 else 240.0), "Re-entry threshold is an actual 200 ms release; no shortened gesture")
	firing.reset()
	firing.set_fire_mode("Toggle")
	var press := InputEventAction.new()
	press.action = Cannon.PRIMARY_FIRE
	press.pressed = true
	firing.observe_primary_input(press)
	firing.advance(STEP, MUZZLE, BOUNDS, Callable(), 9)
	var release := InputEventAction.new()
	release.action = Cannon.PRIMARY_FIRE
	firing.observe_primary_input(release)
	Input.action_press(Cannon.PRIMARY_FIRE)
	firing.observe_primary_input(press)
	firing.advance(0.25, MUZZLE, BOUNDS, Callable(), 9)
	check(firing._profile_idle == 0.0, "Held Toggle-off gesture cannot satisfy real release")
	Input.action_release(Cannon.PRIMARY_FIRE)
	firing.observe_primary_input(release)
	firing.set_fire_mode("Hold")
	firing.reset()
	var peak := 0
	var events := [0]
	firing.fired.connect(func(): events[0] += 1)
	Input.action_press(Cannon.PRIMARY_FIRE)
	for i in 300:
		firing.advance(STEP, MUZZLE, BOUNDS, Callable(), 10)
		peak = maxi(peak, firing.pulses.size())
	Input.action_release(Cannon.PRIMARY_FIRE)
	check(events[0] >= 36 and events[0] <= 38 and peak <= 24, "Rung 10 five-second authored cadence and bounded live projectile count")


func actual_fixture() -> void:
	var scene := Fixture.instantiate() as Sortie
	root.add_child(scene)
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	var store := root.get_node("LocalProfile")
	var profile_before: Dictionary = store.profile.duplicate(true)
	check(scene.run.uses_core_rules() and scene.run.primary_tier == 3 and scene.run.primary_tier_cap == 10
		and scene._cannon.module_id == Flare.MODULE and scene._cannon.flare_profile_enabled,
		"Only dedicated Core loaner fixture selects proposed source ladder")
	var actor := EnemyDefinition.new()
	actor.health = 2
	var spawn := SpawnEvent.new()
	spawn.id = &"flare-contact"
	var course := FlightRoute.new()
	course.points = PackedVector2Array([Vector2(360, 700), Vector2(360, 700)])
	var enemy := WaveDirector.LiveEnemy.new(888, spawn, actor, course, false, 0.0)
	scene._waves.live_enemies.append(enemy)
	Input.action_press(Cannon.PRIMARY_FIRE)
	scene._cannon.advance(STEP, MUZZLE, BOUNDS, Callable(), 10, scene._range.hit_profiled.bind(null))
	Input.action_release(Cannon.PRIMARY_FIRE)
	for i in 20:
		scene._cannon.advance(STEP, MUZZLE, BOUNDS, Callable(), 4, scene._range.hit_profiled.bind(null))
	check(enemy.health == 1 and scene._cannon.pulses.is_empty(), "Actual pre-fork collision delivers one payload and consumes parent before children")
	# Use the actual target dispatcher again for a flank that the parent
	# cannot hit but the positive split child can.
	actor.radius = 8.0
	scene._waves.live_enemies.erase(enemy)
	var flank_origin := Vector2(360, 800 - 176) + Vector2.UP.rotated(deg_to_rad(12.0)) * 150.0
	course.points = PackedVector2Array([flank_origin, flank_origin])
	var flank := WaveDirector.LiveEnemy.new(889, spawn, actor, course, false, 0.0)
	scene._waves.live_enemies.append(flank)
	Input.action_press(Cannon.PRIMARY_FIRE)
	scene._cannon.advance(STEP, MUZZLE, BOUNDS, Callable(), 10, scene._range.hit_profiled.bind(null))
	Input.action_release(Cannon.PRIMARY_FIRE)
	for i in 45:
		scene._cannon.advance(STEP, MUZZLE, BOUNDS, Callable(), 3, scene._range.hit_profiled.bind(null))
	check(flank.health == 1, "Actual off-center target receives the rank-10 child payload after loss to rank 3")
	scene.retry()
	check(scene.run.primary_tier == 3 and scene._cannon._profile_index == 0 and scene._cannon.pulses.is_empty()
		and store.profile == profile_before, "Retry restores initial snapshot without profile writes")
	scene.fixture_results = false
	scene.retry()
	check(not scene._cannon.flare_profile_enabled and scene.run.primary_tier_cap == 10, "The same scene cannot claim a loaner without the guard; owned starter still has ten tiers")
	for player: AudioStreamPlayer in scene.find_children("*", "AudioStreamPlayer", true, false):
		player.stop()
	scene.queue_free()


func verify() -> void:
	authored_ranks()
	calibration()
	snapshot_and_release()
	actual_fixture()
	await process_frame
	if failures == 0:
		print("C07 Flare verified: legacy parity, seven explicit rungs, launch snapshots, release, actual hit and guard")
	quit(0 if failures == 0 else 1)
