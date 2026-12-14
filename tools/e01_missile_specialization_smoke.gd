extends SceneTree

const STEP := 1.0 / 60.0
const Fixture := preload("res://combat/e01_missile_specialization_fixture.tscn")
const Case := preload("res://combat/e01_missile_specialization_fixture.gd")
const Ledger := preload("res://combat/secondary_specialization.gd")
const State := preload("res://combat/run_state.gd")
const Burst := preload("res://shared/missile_burst_profile.gd")
const Director := preload("res://combat/wave_director.gd")
var failures := 0
var scene: Case


func _initialize() -> void:
	verify.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr(message)


func command_action(pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = &"secondary_fire"
	event.pressed = pressed
	if pressed:
		Input.action_press(event.action)
	else:
		Input.action_release(event.action)
	scene._unhandled_input(event)


func prepare(path: Ledger.Path) -> void:
	Input.action_release("secondary_fire")
	scene.comparison_path = path
	scene.retry()
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	check(scene._ledger != null and scene._ledger.rank() == 1 and scene._ledger.path() == path
		and scene.run.missile_capacity == 2 and scene.run.missile_charges == 2 and scene.run.primary_tier == 3,
		"Fresh C05-derived comparison with separate specialization and ordinary charges")


func proof(index: int, expected_wave: StringName, source := &"") -> void:
	scene._waves.wave_index = index
	scene._waves._begin_wave()
	for _i in 850:
		scene.run.advance(STEP)
		scene._waves.advance(scene.run.elapsed_time)
		scene._waves.resolve_controllers()
		scene._waves.resolve_belt()
		scene._waves.resolve_specials()
		scene._waves.resolve_groups()
		for enemy in scene._waves.live_enemies.duplicate():
			if source.is_empty() or enemy.spawn.id == source:
				scene._waves.damage(enemy, 200)
		if source.is_empty():
			scene._waves.resolve_clear()
		if not scene._ledger.settle(scene.run.is_alive()).is_empty():
			check(scene.encounter.waves[index].id == expected_wave, "Milestone uses actual authored Orbital wave identity")
			return
	check(false, "Actual milestone did not resolve: %s %s" % [expected_wave, source])


func earn_all() -> void:
	proof(1, &"rook_lanes")
	proof(2, &"staggered_dives", &"cross_right")
	proof(6, &"center_flanks")
	proof(8, &"offset_passes", &"shield_rook")
	check(scene._ledger.rank() == 5, "Actual two wave-clear and two priority proofs reach 5")
	scene._waves.live_enemies.clear()
	scene._waves.mines.clear()


func ledger_cases() -> void:
	var ledger := Ledger.new()
	var attempt := {"root": "example", "launch": {"gear": {"secondary": "missile_burst"}}}
	check(ledger.configure(Ledger.Path.A, Case.MARKS, attempt), "Four rule definitions accepted")
	var snapshot := ledger.launch_context()
	check(snapshot.is_read_only() and snapshot.attempt.is_read_only() and snapshot.attempt.launch.gear.is_read_only(),
		"Actual specialization context is recursively immutable")
	check(not ledger.observe(&"rook_lanes", &"priority", &"cross_right"), "Wrong phase/source earns nothing")
	check(ledger.observe(&"rook_lanes", &"clear") and not ledger.observe(&"rook_lanes", &"clear"), "Passed clear queues once")
	check(ledger.rank() == 1 and ledger.settle(true) == [&"rook_lanes_clear"] and ledger.rank() == 2,
		"Valid rank only changes after settlement")
	check(not ledger.observe(&"rook_lanes", &"clear"), "Repeated authored event offers no grind")
	check(ledger.observe(&"center_flanks", &"clear") and ledger.settle(false).is_empty() and ledger.rank() == 2,
		"Fatal settlement discards queued specialization")
	var expected_a := [[6,680,680],[6,680,720],[4,680,720],[4,700,760],[3,700,800]]
	var expected_b := [[6,680,680],[6,680,720],[9,680,720],[12,720,720],[14,720,720]]
	for path: Ledger.Path in [Ledger.Path.STOCK, Ledger.Path.A, Ledger.Path.B]:
		for rank in range(1, 6):
			var profile := Burst.volley(path, rank)
			var want: Array = ([6,680,680] if path == Ledger.Path.STOCK else (expected_a if path == Ledger.Path.A else expected_b)[rank - 1])
			check(profile.size() == 3 and profile[0] == {"angle": -float(want[0]), "speed": float(want[1])}
				and profile[1] == {"angle": 0.0, "speed": float(want[2])}
				and profile[2] == {"angle": float(want[0]), "speed": float(want[1])},
				"Stock/A/B exact authored three-shot rows")


func seed_and_inputs() -> void:
	prepare(Ledger.Path.A)
	var before := scene.secondary_context()
	command_action(true)
	check(scene.run.missile_charges == 1 and scene._missiles.size() == 3, "One actual press spends one charge, not one charge per missile")
	var first := scene._missiles[0] as Burst.ProfileShot
	check(first != null and first.firing().is_read_only() and first.firing().rank == 1
		and first.firing().seed_root == before.attempt.root and first.firing().volley == 1,
		"First live missile owns immutable role, rank and real C05 seed root")
	command_action(true)
	check(scene.run.missile_charges == 1 and scene._missiles.size() == 3, "Held gesture cannot repeat")
	scene.notification(Node.NOTIFICATION_PAUSED)
	command_action(true)
	check(scene.run.missile_charges == 1, "Held input cannot spend on return from pause")
	command_action(false)
	proof(1, &"rook_lanes")
	scene.comparison_path = Ledger.Path.B
	check(scene._ledger.path() == Ledger.Path.A and scene.run.primary_tier == 3 and scene.run.missile_charges == 1
		and first.firing().rank == 1 and first.profile_speed == 680.0,
		"Milestone and pending path selector cannot rewrite an in-flight missile or refill a charge/primary")
	var position := first.position
	scene._physics_process(STEP)
	check(is_equal_approx(position.distance_to(first.position), 680.0 * STEP),
		"Actual in-flight trajectory still travels at its captured rank-one speed")
	command_action(true)
	check(scene.run.missile_charges == 0 and scene._missiles.size() == 6 and scene._missiles[4].profile_speed == 720.0,
		"Second fresh press uses new rank and exact last charge")
	command_action(false)
	command_action(true)
	check(scene._missiles.size() == 6 and scene.run.missile_charges == 0, "Depleted launcher has no extra object or credit")
	command_action(false)
	check(not scene.reproduce_secondary_attempt(before), "Different latched path is required for exact equipment-context reproduction")
	scene.comparison_path = Ledger.Path.A
	check(scene.reproduce_secondary_attempt(before) and scene.secondary_context() == before and scene._ledger.rank() == 1,
		"Authorized exact internal reproduction starts a new same-path/same-seed rank-one ledger")
	command_action(true)
	scene.retry()
	command_action(true)
	check(scene.run.missile_charges == 2 and scene._missiles.is_empty()
		and scene.secondary_context().attempt.root != before.attempt.root, "Ordinary Retry gets fresh seed and rejects a held input")
	command_action(false)
	command_action(true)
	check(scene.run.missile_charges == 1, "Fresh input after Retry works")
	command_action(false)


func actor(center: Vector2, serial: int) -> Director.LiveEnemy:
	var definition := EnemyDefinition.new()
	definition.health = 100
	definition.radius = 13
	var spawn := SpawnEvent.new()
	spawn.id = StringName("burst-target:%d" % serial)
	var route := FlightRoute.new()
	route.points = PackedVector2Array([center])
	var target := Director.LiveEnemy.new(serial, spawn, definition, route, false, 0.0)
	scene._waves.live_enemies.append(target)
	return target


func contact_independence() -> void:
	prepare(Ledger.Path.A)
	proof(1, &"rook_lanes")
	scene._launch_heavy(scene.to_local(scene._ship.global_position))
	scene._physics_process(STEP)
	check(scene.run.is_alive() and scene.run.primary_tier == 2 and scene._ledger.rank() == 2
		and scene.run.missile_charges == 2 and scene.run.passive_shields == 0,
		"Actual unshielded heavy hit loses primary rank only, never consumes/grants secondary rank, charge or shield")


func firing_roles() -> void:
	for path: Ledger.Path in [Ledger.Path.STOCK, Ledger.Path.A, Ledger.Path.B]:
		prepare(path)
		earn_all()
		var muzzle := scene.global_transform.affine_inverse() * scene._muzzle.global_transform
		var forward := -muzzle.y.normalized()
		var center := actor(muzzle.origin + forward * 200, 190)
		var left := actor(muzzle.origin + forward.rotated(deg_to_rad(-14.0)) * 220, 191)
		var right := actor(muzzle.origin + forward.rotated(deg_to_rad(14.0)) * 220, 192)
		# A secondary contact must not consume the primary-only Signal Dart
		# mark or add its bonus to the test missile fan.
		scene._range.resolve_contact(center, -1, 0, false, true)
		command_action(true)
		command_action(false)
		var shots := scene._missiles.size()
		for _i in 30:
			if path == Ledger.Path.STOCK:
				scene.ProjectileStream.advance(scene._missiles, 680.0 * STEP, scene.field_rect, scene._hit_target.bind(3))
			else:
				scene.ProjectileStream.advance_profiled(scene._missiles, STEP, scene.field_rect, scene._hit_profiled_burst)
		check(shots == 3 and scene.run.missile_charges == 1 and scene._range.marked_target == center,
			"Real fan uses one charge, three shots, and does not consume mark")
		check((center.health == 91 and left.health == 100 and right.health == 100) if path == Ledger.Path.A else
			((center.health == 97 and left.health == 97 and right.health == 97) if path == Ledger.Path.B else
			(center.health == 97 and left.health == 100 and right.health == 100)),
			"Actual compact center and wide flank result is distinct from unchanged stock promotion")


func verify() -> void:
	ledger_cases()
	scene = Fixture.instantiate() as Case
	var store := root.get_node("LocalProfile")
	var profile_before: Dictionary = store.profile.duplicate(true)
	root.add_child(scene)
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	seed_and_inputs()
	contact_independence()
	firing_roles()
	scene.fixture_results = false
	scene.retry()
	check(scene._ledger == null and not scene._uses_profiled_missile_burst() and store.profile == profile_before,
		"No public specialization or durable equipment/rank/profile change")
	for player: AudioStreamPlayer in scene.find_children("*", "AudioStreamPlayer", true, false):
		player.stop()
		player.stream = null
	scene.queue_free()
	await process_frame
	if failures == 0:
		print("E01 Missile Burst verified: authored milestones, independent path and seed, actual charge and coverage")
	quit(0 if failures == 0 else 1)
