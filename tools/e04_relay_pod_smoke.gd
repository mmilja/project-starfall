extends SceneTree

const STEP := 1.0 / 60.0
const Fixture := preload("res://combat/e04_relay_specialization_fixture.tscn")
const Case := preload("res://combat/e04_relay_specialization_fixture.gd")
const Ledger := preload("res://combat/secondary_specialization.gd")
const Relay := preload("res://shared/relay_pod_rank_profile.gd")
const Director := preload("res://combat/wave_director.gd")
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


func prepare(path: Ledger.Path, level: int) -> void:
	Input.action_release("secondary_fire")
	scene.comparison_path = path
	scene.retry()
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	for i in level - 1:
		var mark: Dictionary = scene.MARKS[i]
		scene._ledger.observe(mark.wave, mark.kind, mark.get("source", &""))
		scene._ledger.settle(true)
	check(scene._ledger.rank() == level and scene.run.primary_tier == 3 and scene.run.missile_capacity == 2
		and scene.run.missile_charges == 2 and scene.secondary_context().attempt.launch.gear.secondary == Relay.MODULE,
		"Relay loaner selected before the immutable seeded context, normal two charges and independent rank")


func table_rows() -> void:
	var a := [[44,0.55,0.055],[44,0.50,0.055],[34,0.42,0.055],[28,0.36,0.055],[22,0.30,0.045]]
	var b := [[44,0.55,0.055],[44,0.50,0.055],[60,0.60,0.085],[72,0.65,0.105],[84,0.70,0.130]]
	for path: Ledger.Path in [Ledger.Path.STOCK, Ledger.Path.A, Ledger.Path.B]:
		for i in range(5):
			var expected: Array = a[0] if path == Ledger.Path.STOCK else (a if path == Ledger.Path.A else b)[i]
			var row := Relay.rank(path, i + 1)
			check(row.anchor == expected[0] and row.delay == expected[1] and row.spread == expected[2]
				and row.count == 3 and row.payload == 3 and row.speed == 680.0 and row.charge == 1, "Exact Relay row %d" % (i + 1))


func timed_release() -> int:
	for tick in range(1, 120):
		scene._advance_pods(STEP)
		if not scene._missiles.is_empty():
			return tick
	return -1


func rank_one_matches_stock() -> void:
	var stock: Dictionary
	for path: Ledger.Path in [Ledger.Path.STOCK, Ledger.Path.A, Ledger.Path.B]:
		prepare(path, 1)
		action(true)
		action(false)
		var pod = scene._pods[0]
		var first: Vector2 = pod.position
		var clock := timed_release()
		var directions := scene._missiles.map(func(missile): return missile.direction)
		var record := {"anchor": first, "first_frame": clock, "directions": directions}
		if path == Ledger.Path.STOCK:
			stock = record
		else:
			check(stock == record, "Actual rank-one pod placement, world direction and release frame exactly match Legacy stock")
		check(scene._missiles.size() == 3 and scene.run.missile_charges == 1, "One real charge yields one delayed three-missile pattern")


func capture_and_pause() -> void:
	prepare(Ledger.Path.B, 4)
	var context := scene.secondary_context()
	action(true)
	action(true)
	var pod := scene._pods[0] as Case.FixedPod
	var immutable := pod.firing()
	var first: Vector2 = pod.position
	check(scene._pods.size() == 1 and scene.run.missile_charges == 1 and scene._missiles.is_empty()
		and immutable.is_read_only() and immutable.anchor == 72.0 and immutable.delay == 0.65
		and immutable.seed_root == context.attempt.root and pod.cue_fraction() == 0.0,
		"Actual deploy stamps one immutable anchor/fuse from the matched seed")
	check(is_equal_approx(SecondaryArt.pod_charge_end(pod.cue_fraction()),-PI/2),
		"Actual newly paid Relay Pod starts with an empty countdown arc")
	scene._advance_pods(0.325)
	check(is_equal_approx(pod.cue_fraction(), 0.5), "Visible countdown uses the actual B4 fuse")
	check(is_equal_approx(SecondaryArt.pod_charge_end(pod.cue_fraction()),PI/2),
		"Actual half-charge produces exactly half the steady countdown arc, independent of decorative effects")
	scene.set_physics_process(true)
	paused = true
	await physics_frame
	await physics_frame
	scene.set_physics_process(false)
	paused = false
	check(is_equal_approx(pod.remaining, 0.325), "Real paused SceneTree does not tick a deployed pod")
	check(is_equal_approx(SecondaryArt.pod_charge_end(pod.cue_fraction()),PI/2),"Paused real pod retains the same visible progress")
	action(true)
	check(scene._pods.size() == 1 and scene.run.missile_charges == 1, "Held gesture on resume cannot deploy a second pod")
	action(false)

	var last: Dictionary = scene.MARKS[3]
	scene._ledger.observe(last.wave, last.kind, last.source)
	scene._ledger.settle(true)
	scene._ship.position.x += 120
	scene.run.primary_tier = 2
	scene._advance_pods(0.324)
	check(scene._missiles.is_empty() and pod.position == first and scene._ledger.rank() == 5,
		"Moving ship and later rank change cannot move anchor or trigger earlier")
	scene._advance_pods(0.002)
	scene._advance_pods(1.0)
	check(scene._pods.is_empty() and scene._missiles.size() == 3 and scene.run.missile_charges == 1,
		"Exactly one pattern from this pod even after later time advances")
	for index in 3:
		var shot := scene._missiles[index] as Case.FixedMissile
		var snapshot := shot.firing()
		check(snapshot.rank == 4 and snapshot.path == Ledger.Path.B and snapshot.seed_root == context.attempt.root
			and snapshot.speed == 680.0 and snapshot.payload == 3 and shot.position == first
			and is_equal_approx(Vector2.UP.angle_to(shot.direction), float(index - 1) * 0.105),
			"Actual missiles snapshotted B4 capture rather than new rank or steering")
	check(scene.reproduce_secondary_attempt(context) and scene.secondary_context() == context
		and scene._ledger.rank() == 1 and scene._pods.is_empty() and scene._missiles.is_empty(),
		"Exact seeded context creates an empty fresh rank-one activation ledger")
	action(true)
	scene.retry()
	action(true)
	check(scene.secondary_context().attempt.root != context.attempt.root and scene._pods.is_empty()
		and scene.run.missile_charges == 2, "Ordinary Retry fresh seed and no held deployment")
	action(false)


func actor(position: Vector2, serial: int, radius: float) -> Director.LiveEnemy:
	var definition := EnemyDefinition.new()
	definition.health = 100
	definition.radius = radius
	var spawn := SpawnEvent.new()
	spawn.id = StringName("relay-target:%d" % serial)
	var route := FlightRoute.new()
	route.points = PackedVector2Array([position])
	var target := Director.LiveEnemy.new(serial, spawn, definition, route, false, 0.0)
	scene._waves.live_enemies.append(target)
	return target


func pattern_roles() -> void:
	for path: Ledger.Path in [Ledger.Path.STOCK, Ledger.Path.A, Ledger.Path.B]:
		prepare(path, 5)
		var muzzle := scene.to_local(scene._muzzle.global_position)
		var center := actor(muzzle + Vector2.UP * 310, 131, 14)
		var left := actor(muzzle + Vector2(-30, -310), 132, 11)
		var right := actor(muzzle + Vector2(30, -310), 133, 11)
		action(true)
		action(false)
		var frame := timed_release()
		var delay: float = Relay.rank(path, 5).delay
		check(frame > 0 and frame * STEP >= delay - 0.000001 and frame * STEP <= delay + STEP + 0.000001,
			"Actual stock and candidate release occurs within one physics tick of its timed capture")
		for _i in 35:
			scene._advance_contact_shots(680.0 * STEP, scene.field_rect)
		var actual := Vector3i(100 - center.health, 100 - left.health, 100 - right.health)
		var expected := Vector3i(9, 0, 0) if path == Ledger.Path.A else (Vector3i(3, 3, 3) if path == Ledger.Path.B else Vector3i(3, 0, 0))
		check(actual == expected and scene.run.missile_charges == 1 and scene.run.score == 0,
			"Actual Relay damage proves distinct compact vs far-spread role under same charge (%s)" % actual)


func verify() -> void:
	table_rows()
	scene = Fixture.instantiate() as Case
	var store := root.get_node("LocalProfile")
	var profile_before: Dictionary = store.profile.duplicate(true)
	root.add_child(scene)
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	rank_one_matches_stock()
	await capture_and_pause()
	pattern_roles()
	scene.fixture_results = false
	scene.retry()
	check(scene._ledger == null and not scene._uses_fixed_pod() and store.profile == profile_before,
		"No public rank, gear, duration or records change")
	for player: AudioStreamPlayer in scene.find_children("*", "AudioStreamPlayer", true, false):
		player.stop()
		player.stream = null
	scene.queue_free()
	await process_frame
	if failures == 0:
		print("E04 Relay Pod verified: exact stock, fixed capture, actual fuse/charge and distinct salvo roles")
	quit(0 if failures == 0 else 1)
