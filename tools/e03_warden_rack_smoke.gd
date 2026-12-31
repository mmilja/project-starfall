extends SceneTree

const STEP := 1.0 / 60.0
const Fixture := preload("res://combat/e03_rack_specialization_fixture.tscn")
const Case := preload("res://combat/e03_rack_specialization_fixture.gd")
const Ledger := preload("res://combat/secondary_specialization.gd")
const Rack := preload("res://shared/warden_rack_rank_profile.gd")
const Stream := preload("res://shared/projectile_stream.gd")
const Director := preload("res://combat/wave_director.gd")
const Terminal := preload("res://combat/command_bastion.tscn")
const State := preload("res://combat/run_state.gd")
const SecondaryArt := preload("res://art/vanguard/friendly_secondary_art.gd")
var failures := 0
var scene: Case


func _initialize() -> void:
	verify.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr(message)


func action(pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = &"secondary_fire"
	event.pressed = pressed
	if pressed:
		Input.action_press(event.action)
	else:
		Input.action_release(event.action)
	scene._unhandled_input(event)


func prepare(path: Ledger.Path, rank: int) -> void:
	Input.action_release("secondary_fire")
	scene.comparison_path = path
	scene.retry()
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	for i in rank - 1:
		var mark: Dictionary = scene.MARKS[i]
		scene._ledger.observe(mark.wave, mark.kind, mark.get("source", &""))
		scene._ledger.settle(true)
	check(scene._ledger.rank() == rank and scene._ledger.path() == path and scene.run.primary_tier == 3
		and scene.run.missile_capacity == 1 and scene.run.missile_charges == 1
		and scene.secondary_context().attempt.launch.gear.secondary == Rack.MODULE,
		"Rack loaner is captured before seed context; one ordinary charge and independent rank")


func actor(bearing: float, distance: float, serial: int, radius := 18.0, visibility := 1.0) -> Director.LiveEnemy:
	var definition := EnemyDefinition.new()
	definition.health = 100
	definition.radius = radius
	var origin := scene.to_local(scene._muzzle.global_position)
	var center := origin + Vector2.UP.rotated(deg_to_rad(bearing)) * distance
	var spawn := SpawnEvent.new()
	spawn.id = StringName("rack-target:%d" % serial)
	var route := FlightRoute.new()
	route.points = PackedVector2Array([center])
	var target := Director.LiveEnemy.new(serial, spawn, definition, route, false, 0.0)
	target.visibility = visibility
	scene._waves.live_enemies.append(target)
	return target


func rank_tables() -> void:
	var speed := [680,720,760,800,840]
	var angle := [90,90,30,25,20]
	var delay := [0.0,0.0,0.08,0.12,0.16]
	for i in range(5):
		var a := Rack.rank(Ledger.Path.A, i + 1)
		var b := Rack.rank(Ledger.Path.B, i + 1)
		check(a.speed == speed[i] and a.half_angle == angle[i] and a.guidance_delay == 0.0 and is_inf(a.turn_rate)
			and b.speed == speed[i] and b.half_angle == 90.0 and b.guidance_delay == delay[i]
			and (is_equal_approx(b.turn_rate, TAU) if i == 4 else is_inf(b.turn_rate))
			and a.payload == 3 and b.payload == 3 and a.charge == 1 and b.charge == 1, "Exact Rack table %d" % (i + 1))


func rank_one_parity() -> void:
	var stock: Array[Vector2] = []
	for path: Ledger.Path in [Ledger.Path.STOCK, Ledger.Path.A, Ledger.Path.B]:
		prepare(path, 1)
		actor(30, 550, 93)
		action(true)
		action(false)
		for i in 25:
			if path == Ledger.Path.STOCK:
				scene._steer_rack_missiles()
				Stream.advance(scene._missiles, 680.0 * STEP, scene.field_rect, scene._hit_target.bind(3))
			else:
				scene._advance_profiled_warden_rack(STEP, scene.field_rect)
			var missile := scene._missiles[0]
			if path == Ledger.Path.STOCK:
				stock.append(missile.position)
			else:
				check(missile.position.is_equal_approx(stock[i]),
					"Rank 1 of both branches exactly matches real Stock guidance and movement")


func candidate_selection() -> void:
	for path: Ledger.Path in [Ledger.Path.A, Ledger.Path.B]:
		prepare(path, 3)
		actor(2, 300, 11, 12, 0.5)
		var wide := actor(41, 360, 12)
		action(true)
		action(true)
		check(scene.run.missile_charges == 0 and scene._missiles.size() == 1, "One press and held repeat cannot create a second Rack shot")
		var missile := scene._missiles[0] as Rack.ProfileShot
		check(missile.firing().is_read_only() and missile.firing().rank == 3 and missile.firing().speed == 760.0,
			"Launch snapshot owns rank/travel and has one projectile")
		check(missile.enemy == (wide if path == Ledger.Path.B else null),
			"Visible wide target selected only by patient B; hidden closer-aligned target is never selected")
		action(false)
		action(true)
		check(scene._missiles.size() == 1 and scene.run.missile_charges == 0, "Empty rack has no free replacement")
		action(false)


func phase_and_identity() -> void:
	prepare(Ledger.Path.B, 5)
	var original := actor(55, 500, 33)
	action(true)
	action(false)
	var missile := scene._missiles[0] as Rack.ProfileShot
	var before := missile.position
	var initial_marker := SecondaryArt.rack_guidance_segment(missile.position,missile.direction,SecondaryArt.rack_waiting(missile))
	check(SecondaryArt.rack_waiting(missile) and initial_marker.size()==2 and absf(initial_marker[0].distance_to(initial_marker[1])-2.8)<.001,
		"Actual paid Rack launch retains the small steady half-bar for its real delay, independent of decorative effects")
	scene._advance_profiled_warden_rack(0.15, scene.field_rect)
	check(missile.position.is_equal_approx(before + Vector2.UP * 126.0) and missile.direction == Vector2.UP,
		"Patient rank 5 travels its initial 150 ms straight at snapshot speed")
	check(SecondaryArt.rack_waiting(missile),"Actual 150 ms straight phase still exposes the waiting marker")
	scene._advance_profiled_warden_rack(0.02, scene.field_rect)
	var guided_marker := SecondaryArt.rack_guidance_segment(missile.position,missile.direction,SecondaryArt.rack_waiting(missile))
	check(not SecondaryArt.rack_waiting(missile) and guided_marker.size()==2 and absf(guided_marker[0].distance_to(guided_marker[1])-5.6)<.001,
		"Actual guided remainder switches to full-width state marker without changing travel or firing")
	check(is_equal_approx(Vector2.UP.angle_to(missile.direction), TAU * 0.01),
		"Delay-crossing step splits straight/turned travel; only the guided remainder may turn")
	var saved_dir := missile.direction
	scene._waves.live_enemies.erase(original)
	actor(-10, 500, 33)
	scene._advance_profiled_warden_rack(STEP, scene.field_rect)
	check(missile.enemy == original and missile.direction == saved_dir and missile.firing().enemy_serial == 33,
		"Loss of originally selected instance retains heading and does not reacquire even a reused serial")

	prepare(Ledger.Path.A, 1)
	actor(5, 550, 55)
	action(true)
	action(false)
	missile = scene._missiles[0]
	scene._ledger.observe(&"rook_lanes", &"clear")
	scene._ledger.settle(true)
	before = missile.position
	scene._advance_profiled_warden_rack(STEP, scene.field_rect)
	check(scene._ledger.rank() == 2 and missile.launch_tier == 1 and missile.profile_speed == 680.0
		and is_equal_approx(missile.position.distance_to(before), 680.0 * STEP),
		"Live stock-calibrated launch keeps speed/rank after actual next-rank ledger change")


func shot_at_obstruction(path: Ledger.Path) -> Vector2i:
	prepare(path, 3)
	var far := actor(25, 490, 44, 13)
	var obstruction := actor(35, 100, 45, 23)
	action(true)
	action(false)
	for _i in 90:
		if path == Ledger.Path.STOCK:
			scene._steer_rack_missiles()
			Stream.advance(scene._missiles, 680.0 * STEP, scene.field_rect, scene._hit_target.bind(3))
		else:
			scene._advance_profiled_warden_rack(STEP, scene.field_rect)
	return Vector2i(100 - obstruction.health, 100 - far.health)


func boss_and_retry() -> void:
	prepare(Ledger.Path.A, 4)
	var context := scene.secondary_context()
	var boss := Terminal.instantiate()
	boss.elapsed = 3.2
	scene._terminal = boss
	action(true)
	action(false)
	var missile := scene._missiles[0] as Rack.ProfileShot
	check(missile.boss == boss and missile.part == 0 and missile.firing().part == 0,
		"Actual exposed Command Bastion core selected instead of a different part")
	for _i in 50:
		scene._advance_profiled_warden_rack(STEP, scene.field_rect)
	check(boss.hp == [21, 3, 3, 3] and scene.run.missile_charges == 0 and scene.run.score == 0,
		"One real center contact does three damage without extra hits, refill or score")
	scene._terminal = null
	boss.free()
	check(scene.reproduce_secondary_attempt(context) and scene.secondary_context() == context
		and scene._ledger.rank() == 1, "Exact C05 seed and Rack path reproduce the same starting context")
	action(true)
	scene.retry()
	action(true)
	check(scene.run.missile_charges == 1 and scene._missiles.is_empty()
		and scene.secondary_context().attempt.root != context.attempt.root, "Ordinary Retry is fresh and requires release of held input")
	action(false)


func delay_crossing_contacts() -> void:
	for offset in [0.0, -2.0, 2.0]:
		prepare(Ledger.Path.B, 5)
		var locked:=actor(55,500,83)
		action(true);action(false)
		var missile:=scene._missiles[0] as Rack.ProfileShot
		for i in 9:scene._advance_profiled_warden_rack(STEP,scene.field_rect)
		check(missile.enemy==locked and is_equal_approx(missile.guidance_elapsed,0.15) and scene.run.missile_charges==0,"Paid B5 enters true delay crossing at tick 10")
		var origin:=missile.position
		var crossing:=actor(0,200,84,13.0)
		crossing.previous_position=origin+Vector2(14.5+offset,-4.0)
		crossing.position=origin+Vector2(11.5+offset,-4.0)
		scene._advance_profiled_warden_rack(STEP,scene.field_rect)
		print("E03 moving delay crossing offset=",offset," hp=",crossing.health," shots=",scene._missiles.size())
		check(crossing.health==(97 if offset==-2.0 else 100) and scene._missiles.size()==(0 if offset==-2.0 else 1),"Time-clipped moving actor sweep offset %s"%offset)


func verify() -> void:
	rank_tables()
	scene = Fixture.instantiate() as Case
	var store := root.get_node("LocalProfile")
	var profile_before: Dictionary = store.profile.duplicate(true)
	root.add_child(scene)
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	rank_one_parity()
	candidate_selection()
	phase_and_identity()
	delay_crossing_contacts()
	var stock := shot_at_obstruction(Ledger.Path.STOCK)
	var patient := shot_at_obstruction(Ledger.Path.B)
	check(stock == Vector2i(3, 0) and patient == Vector2i(0, 3),
		"Actual stock hits nearer obstruction; delayed patient shot takes a different viable path to its existing target")
	boss_and_retry()
	scene.fixture_results = false
	scene.retry()
	check(scene._ledger == null and not scene._uses_profiled_warden_rack() and store.profile == profile_before,
		"Rack experiment never changes public or durable equipment")
	for player: AudioStreamPlayer in scene.find_children("*", "AudioStreamPlayer", true, false):
		player.stop()
		player.stream = null
	scene.queue_free()
	await process_frame
	if failures == 0:
		print("E03 Warden Rack verified: one charge, real delayed tracking, locked target identity and independent seed")
	quit(0 if failures == 0 else 1)
