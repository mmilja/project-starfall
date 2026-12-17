extends SceneTree

const Cannon := preload("res://shared/pulse_cannon.gd")
const Warden := preload("res://shared/warden_rank_profile.gd")
const Fixture := preload("res://combat/c08_warden_fixture.tscn")
const Sortie := preload("res://combat/sortie.gd")
const Bastion := preload("res://combat/command_bastion.gd")
const BossScene := preload("res://combat/command_bastion.tscn")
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


func weapon(module: String, profiled: bool) -> Cannon:
	var value := Cannon.new()
	value.module_id = module
	value.deep_profile_enabled = profiled
	value.warden_profile_enabled = profiled and module == Warden.MODULE
	value.flare_profile_enabled = profiled and module == "flare_cannon"
	return value


func authored_ranks() -> void:
	var cadence := [0.25, 0.235, 0.235, 0.225, 0.225, 0.225, 0.215]
	for tier in range(4, 11):
		check(is_equal_approx(Warden.INTERVALS[tier], cadence[tier - 4]), "Warden cadence tier %d" % tier)
		for index in range(1, 5):
			var volley := Warden.volley(tier, index, false)
			var delay := 0.040 if tier < 6 else 0.035
			var outer := 3.0 if tier >= 8 and index == 4 else 5.0
			check(volley.size() == 3 and is_equal_approx(volley[2].delay, delay)
				and is_equal_approx(absf(volley[2].offset), outer), "One three-shot tier %d volley, actual stagger and offset" % tier)
			for i in volley.size():
				var shot:Dictionary = volley[i]
				var speed := 920.0 if i == 2 and tier >= 9 and index == 4 else 800.0
				check(shot.payload == 3 and shot.speed == speed and shot.angle == 0.0 and absf(shot.offset) <= 5.0
					and shot.pierce == 0 and shot.split < 0.0, "No extra damage, fan, split or pierce")
	check(Warden.volley(9, 1, true)[2].delay == 0.015 and Warden.volley(10, 4, true)[2].delay == 0.015,
		"Rungs 9–10 use a 15 ms re-entry stagger")
	check(Warden.volley(3, 1, false).is_empty() and Warden.volley(11, 1, false).is_empty()
		and not Cannon.DeepProfiles.supported(Warden.MODULE), "Legacy and GF support do not opt in")


func calibration() -> void:
	for tier in range(1, 4):
		var legacy := weapon(Warden.MODULE, false)
		var profiled := weapon(Warden.MODULE, true)
		Input.action_press(Cannon.PRIMARY_FIRE)
		for i in 180:
			legacy.advance(STEP, MUZZLE, BOUNDS, Callable(), tier)
			profiled.advance(STEP, MUZZLE, BOUNDS, Callable(), tier)
			if legacy.pulses.size() != profiled.pulses.size():
				check(false, "Legacy/profile count differs at rank %d" % tier)
				break
			for index in legacy.pulses.size():
				var a := legacy.pulses[index]
				var b := profiled.pulses[index]
				check(a.position.is_equal_approx(b.position) and a.direction.is_equal_approx(b.direction)
					and b.profile_payload == 3, "Legacy trajectory and existing payload preserved at rank %d" % tier)
		Input.action_release(Cannon.PRIMARY_FIRE)


func snapshot() -> void:
	var firing := weapon(Warden.MODULE, true)
	Input.action_press(Cannon.PRIMARY_FIRE)
	firing.advance(STEP, MUZZLE, BOUNDS, Callable(), 10)
	check(firing.pulses.size() == 2 and firing._profile_pending.size() == 1, "Warden launches two; third waits")
	firing.advance(STEP, MUZZLE, BOUNDS, Callable(), 4)
	Input.action_release(Cannon.PRIMARY_FIRE)
	check(firing._profile_pending.is_empty() and firing.pulses.size() == 2, "Unlaunched third cancels at loss without immediate new volley")
	for shot in firing.pulses:
		check(shot.launch_tier == 10 and shot.profile_speed == 800 and shot.profile_payload == 3
			and shot.profile_range > 1700 and shot.profile_pierces == 0, "Live Warden pulse retains rank, speed, payload and remaining range")
	for idle in [0.199, 0.20]:
		firing.reset()
		Input.action_press(Cannon.PRIMARY_FIRE)
		firing.advance(STEP, MUZZLE, BOUNDS, Callable(), 9)
		Input.action_release(Cannon.PRIMARY_FIRE)
		# The prior volley has cooled; isolate physical re-entry from the
		# distinct no-cooldown-reset rule checked by the rank loss above.
		firing._cooldown = 0.0
		firing.advance(idle, MUZZLE, BOUNDS, Callable(), 9)
		Input.action_press(Cannon.PRIMARY_FIRE)
		firing.advance(STEP, MUZZLE, BOUNDS, Callable(), 9)
		Input.action_release(Cannon.PRIMARY_FIRE)
		check(firing._profile_pending.size() == 1, "Re-entry has one scheduled heavy shot")
		if not firing._profile_pending.is_empty():
			check(is_equal_approx(firing._profile_pending[0].delay, 0.015 if idle >= 0.20 else 0.035),
				"Re-entry differentiates actual releases shorter than and at least 200 ms")


func center_boss(scene: Sortie, module: String, tier: int, profiled: bool) -> Dictionary:
	var boss := BossScene.instantiate() as Bastion
	var cannon := weapon(module, profiled)
	var first_open := -1
	var killed_at := -1
	var opened := 0
	var seen := [0]
	boss.bolt_launched.connect(func(_origin, _direction): seen[0] += 1)
	boss.curve_launched.connect(func(_curve): seen[0] += 1)
	for tick in 2400:
		var pre := boss.exposed(0)
		boss.advance_pattern(STEP)
		var open := boss.exposed(0)
		if open and not pre:
			opened += 1
			if first_open < 0:
				first_open = tick
		if open:
			Input.action_press(Cannon.PRIMARY_FIRE)
		else:
			Input.action_release(Cannon.PRIMARY_FIRE)
		cannon.advance(STEP, MUZZLE, BOUNDS, scene._range.hit_target.bind(cannon.damage, boss, true), tier,
			scene._range.hit_profiled.bind(boss))
		if boss.core_destroyed():
			killed_at = tick
			break
	Input.action_release(Cannon.PRIMARY_FIRE)
	var retained := boss.hp.slice(1, 4) == [3, 3, 3]
	boss.free()
	return {"ticks": killed_at, "from_open": killed_at - first_open, "openings": opened, "attacks": seen[0], "parts_retained": retained}


func offset_target(scene: Sortie, module: String) -> int:
	var cannon := weapon(module, true)
	var actor := EnemyDefinition.new()
	actor.health = 8
	actor.radius = 9.0
	var spawn := SpawnEvent.new()
	spawn.id = &"warden-flank-check"
	var course := FlightRoute.new()
	course.points = PackedVector2Array([Vector2(420, 580)])
	var enemy := WaveDirector.LiveEnemy.new(888, spawn, actor, course, false, 0.0)
	scene._waves.live_enemies.append(enemy)
	Input.action_press(Cannon.PRIMARY_FIRE)
	for i in 90:
		cannon.advance(STEP, MUZZLE, BOUNDS, Callable(), 10, scene._range.hit_profiled.bind(null))
	Input.action_release(Cannon.PRIMARY_FIRE)
	scene._waves.live_enemies.erase(enemy)
	return actor.health - enemy.health


func verify() -> void:
	authored_ranks()
	calibration()
	snapshot()
	var scene := Fixture.instantiate() as Sortie
	root.add_child(scene)
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	var store := root.get_node("LocalProfile")
	var profile_before: Dictionary = store.profile.duplicate(true)
	check(scene.run.uses_core_rules() and scene.run.primary_tier == 3 and scene.run.primary_tier_cap == 10
		and scene._cannon.warden_profile_enabled, "Dedicated guarded Warden loaner, no public unlock needed")
	var control := center_boss(scene, Warden.MODULE, 3, false)
	var low := center_boss(scene, Warden.MODULE, 4, true)
	var high := center_boss(scene, Warden.MODULE, 10, true)
	var pulse := center_boss(scene, "pulse_cannon", 8, true)
	var spreader := center_boss(scene, "plasma_spreader", 8, true)
	for trace in [control, low, high, pulse, spreader]:
		check(trace.ticks >= 0 and trace.openings > 0 and trace.attacks > 0 and trace.parts_retained, "Actual Bastion core comparison completes without hitting parts")
	check(high.openings == control.openings and high.from_open >= control.from_open * 0.8,
		"Top Warden candidate must not materially accelerate its existing first opening")
	check(offset_target(scene, Warden.MODULE) == 0 and offset_target(scene, "plasma_spreader") > 0,
		"Heavy center lead does not erase the actual offset role of Spreader")
	print("C08 center-only Bastion ticks at 60Hz: Legacy Warden3=", control, " Warden4=", low, " Warden10=", high,
		" Pulse8=", pulse, " Spreader8=", spreader)
	if high.openings < 2:
		print("C08 BALANCE HOLD: unchanged center encounter still ends in opening one; retain as internal evidence only.")
	scene.retry()
	check(scene.run.primary_tier == 3 and scene._cannon._profile_index == 0 and store.profile == profile_before,
		"Retry restores no durable power or loaner selection")
	scene.fixture_results = false
	scene.retry()
	check(scene.run.primary_tier_cap == 10 and not scene._cannon.warden_profile_enabled, "No unowned loaner opt-in; owned starter retains ten tiers")
	for player: AudioStreamPlayer in scene.find_children("*", "AudioStreamPlayer", true, false):
		player.stop()
	scene.queue_free()
	await process_frame
	if failures == 0:
		print("C08 Warden profiles verified; actual center and offset comparison recorded")
	quit(0 if failures == 0 else 1)
