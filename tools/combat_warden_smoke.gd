extends SceneTree

const Boss = preload("res://combat/iron_warden.gd")
const Encounter = preload("res://combat/iron_warden.tscn")
const Path = preload("res://prototype/flight_path.gd")
const DT := 1.0 / 60.0
var errors := 0


func _initialize() -> void:
	call_deferred("_run")


func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		errors += 1


func _run() -> void:
	for profile in Path.Profile.values():
		for survivor in [Boss.Part.PLASMA, Boss.Part.MISSILE, Boss.Part.SHIELD]:
			var boss: Boss = Encounter.instantiate()
			root.add_child(boss)
			boss.ship.prepare_trial(profile)
			for target in [Boss.Part.PLASMA, Boss.Part.MISSILE, Boss.Part.SHIELD, Boss.Part.CORE]:
				if target == survivor:
					continue
				fire_at(boss, profile, target)
			check(boss.hp[survivor] == Boss.MAX_HP[survivor], "Survivor took incidental damage")
			boss.free()
	verify_phase_rules()
	verify_routes()
	print("Iron Warden: 9 starter clears across all profiles and survivors; route errors included in total: ", errors)
	quit(int(errors > 0))


func fire_at(boss: Boss, profile: int, target: int) -> void:
	var path := Path.new(profile)
	var best := INF
	var aim := 360
	for x in range(72, 649):
		var origin := path.position_at_distance(path.distance_at_x(x))
		var heading := path.upward_normal_at_x(x)
		var miss := absf(heading.cross(Boss.CENTERS[target] - origin))
		# Keep shots clear of every other live target, even outside this opening.
		var clear := true
		for other in Boss.NAMES.size():
			if other != target and boss.hp[other] > 0:
				clear = clear and absf(heading.cross(Boss.CENTERS[other] - origin)) > Boss.RADII[other]
		if clear and miss < best:
			best = miss
			aim = x
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(aim, 800)
	motion.screen_relative = Vector2.RIGHT
	boss.ship._input(motion)
	for frame in 75:
		boss.ship._physics_process(DT)
		boss._physics_process(DT)
	Input.action_press(&"primary_fire")
	for frame in 3600:
		boss._physics_process(DT)
		if boss.hp[target] == 0:
			break
	Input.action_release(&"primary_fire")
	check(boss.hp[target] == 0, "Profile %d could not hit %s (aim %d)" % [profile, Boss.NAMES[target], aim])
	for frame in 90:
		boss._physics_process(DT)


func verify_routes() -> void:
	var boss: Boss = Encounter.instantiate()
	root.add_child(boss)
	Input.action_press(&"steer_left")
	for frame in 75:
		boss.ship._physics_process(DT)
	Input.action_release(&"steer_left")
	for frame in 600:
		if boss.beat == Boss.Beat.PLASMA_WARNING:
			Input.action_press(&"steer_right")
		if boss.beat == Boss.Beat.MISSILE_WARNING:
			Input.action_release(&"steer_right")
			Input.action_press(&"steer_left")
		boss.ship._physics_process(DT)
		boss._physics_process(DT)
		if boss.beat == Boss.Beat.PROTECT:
			break
	check(boss.contacts == 0 and boss.beat == Boss.Beat.PROTECT, "Warning route failed")
	Input.action_release(&"steer_left")
	Input.action_release(&"steer_right")
	boss.free()


func verify_phase_rules() -> void:
	var boss: Boss = Encounter.instantiate()
	root.add_child(boss)
	boss.beat = Boss.Beat.REST_ONE
	boss.hp[Boss.Part.CORE] = 10
	check(not boss.accelerated() and boss.duration() == 1.4, "Half health shortened rest early")
	boss.hp[Boss.Part.CORE] = 9
	check(boss.accelerated() and boss.duration() == 0.65, "Core threshold failed")
	boss.beat = Boss.Beat.PROTECT
	check(boss.exposed(Boss.Part.SHIELD) and not boss.exposed(Boss.Part.PLASMA), "Protection failed")
	boss.hp[Boss.Part.SHIELD] = 0
	check(boss.exposed(Boss.Part.PLASMA), "Destroyed generator still protects plasma")
	boss.beat = Boss.Beat.OPEN
	check(is_equal_approx(boss.duration(), 1.65), "Core exposure failed to lengthen")
	boss.beat = Boss.Beat.SWEEP
	check(boss.in_hazard(boss.sweep_x()), "Sweep missing at its center")
	boss.beat = Boss.Beat.VOLLEY
	for pulse in 3:
		boss.elapsed = pulse * 0.22 + 0.05
		check(boss.in_hazard(boss.missile_lane), "Volley pulse missing")
		boss.elapsed += 0.12
		check(not boss.in_hazard(boss.missile_lane), "Volley gap missing")
	boss.free()
