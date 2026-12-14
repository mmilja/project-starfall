extends SceneTree

const STEP := 1.0 / 60.0
const Fixture := preload("res://combat/e07_signal_specialization_fixture.tscn")
const Case := preload("res://combat/e07_signal_specialization_fixture.gd")
const Ledger := preload("res://combat/secondary_specialization.gd")
const Dart := preload("res://shared/signal_dart_rank_profile.gd")
const Director := preload("res://combat/wave_director.gd")
const Bastion := preload("res://combat/command_bastion.tscn")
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
	Input.action_release("primary_fire")
	scene.comparison_path = path
	scene.retry()
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	for i in level - 1:
		var mark: Dictionary = scene.MARKS[i]
		scene._ledger.observe(mark.wave, mark.kind, mark.get("source", &""))
		scene._ledger.settle(true)
	check(scene._ledger.rank() == level and scene.run.primary_tier == 3 and scene.run.missile_capacity == 2
		and scene.run.missile_charges == 2 and scene.secondary_context().attempt.launch.gear.secondary == Dart.MODULE,
		"Signal loaner selected before exact attempt; regular two charges and independent primary")


func actor(offset: Vector2, serial: int, radius := 12.0, visibility := 1.0) -> Director.LiveEnemy:
	var definition := EnemyDefinition.new()
	definition.health = 100
	definition.radius = radius
	var origin := scene.to_local(scene._muzzle.global_position)
	var spawn := SpawnEvent.new()
	spawn.id = StringName("signal-target:%d" % serial)
	var route := FlightRoute.new()
	route.points = PackedVector2Array([origin + offset])
	var target := Director.LiveEnemy.new(serial, spawn, definition, route, false, 0.0)
	target.visibility = visibility
	scene._waves.live_enemies.append(target)
	return target


func fly() -> int:
	for tick in range(1, 120):
		scene.run.advance(STEP)
		scene._advance_signal_darts(STEP, scene.field_rect)
		if scene._missiles.is_empty():
			return tick
	return -1


func hit(target: Director.LiveEnemy, primary: bool) -> void:
	check(scene._range.hit_target(target.position + Vector2.DOWN * 28, target.position + Vector2.UP * 28, 1, null, primary),
		"Actual target has eligible swept contact")


func tables_and_legacy() -> void:
	var a := [[680,2.0], [740,2.0], [820,1.8], [900,1.7], [960,1.6]]
	var b := [[680,2.0], [740,2.0], [700,2.3], [680,2.5], [660,2.8]]
	var stock_tick := -1
	for path: Ledger.Path in [Ledger.Path.STOCK, Ledger.Path.A, Ledger.Path.B]:
		for i in 5:
			var row := Dart.rank(path, i + 1)
			var want: Array = a[0] if path == Ledger.Path.STOCK else (a if path == Ledger.Path.A else b)[i]
			check(row.speed == want[0] and row.mark_seconds == want[1] and row.on_launch_damage == 0
				and row.max_bonus == 3 and row.charge == 1, "Exact Dart row %d" % (i + 1))
		prepare(path, 1)
		var target := actor(Vector2.UP * 360, 12)
		action(true)
		action(true)
		check(scene.run.missile_charges == 1 and scene._missiles.size() == 1, "One paid Dart despite holding input")
		action(false)
		var steps := fly()
		if path == Ledger.Path.STOCK:
			stock_tick = steps
		else:
			check(steps == stock_tick, "Rank1 A/B matches actual Legacy arrival frame")
		check(scene._range.marked_target == target and target.health == 100
			and is_equal_approx(scene._range.mark_until - scene.run.elapsed_time, 2.0), "Exact mark at first eligible contact, not launch")


func speed_and_duration() -> void:
	var at := {}
	for path: Ledger.Path in [Ledger.Path.A, Ledger.Path.B]:
		prepare(path, 5)
		var target := actor(Vector2.UP * 360, 14)
		action(true)
		action(false)
		var dart := scene._missiles[0] as Dart.ProfileDart
		check(dart.firing().is_read_only() and dart.firing().rank == 5 and dart.firing().path == path
			and dart.firing().seed_root == scene.secondary_context().attempt.root,
			"Paid dart records immutable rank/role/attempt seed")
		at[path] = fly()
		var seconds := 1.6 if path == Ledger.Path.A else 2.8
		check(scene._range.marked_target == target and scene._range.mark_duration == seconds
			and is_equal_approx(scene._range.mark_until - scene.run.elapsed_time, seconds),
			"First live impact uses its speed/duration snapshot")
		scene.run.advance(2.4)
		scene._range.update_mark()
		check((scene._range.marked_target == target) == (path == Ledger.Path.B),
			"Only Patient keeps the same target mark for a 2.4 s follow-up")
		hit(target, true)
		check(target.health == (96 if path == Ledger.Path.B else 99) and scene._range.marked_target == null,
			"Actual primary follow-up adds capped +3 only while live")
	check(at[Ledger.Path.A] < at[Ledger.Path.B], "Actual A5 Dart arrives sooner than actual B5")

	prepare(Ledger.Path.B, 3)
	var target := actor(Vector2.UP * 330, 15)
	action(true)
	action(false)
	var old := scene._missiles[0] as Dart.ProfileDart
	var before := old.position
	for i in [3]:
		var mark: Dictionary = scene.MARKS[i]
		scene._ledger.observe(mark.wave, mark.kind, mark.get("source", &""))
		scene._ledger.settle(true)
	scene._advance_signal_darts(STEP, scene.field_rect)
	check(scene._ledger.rank() == 4 and old.profile_speed == 700.0
		and is_equal_approx(old.position.distance_to(before), 700.0 * STEP), "Later rank cannot alter in-flight travel")
	fly()
	check(scene._range.marked_target == target and is_equal_approx(scene._range.mark_duration, 2.3),
		"Older rank kept its own mark duration on real late contact")


func consumption_replacement_and_miss() -> void:
	prepare(Ledger.Path.A, 5)
	var hidden := actor(Vector2.UP * 80, 19, 10.0, 0.5)
	var next := actor(Vector2.UP * 180, 22)
	var wrong := actor(Vector2(100, -130), 21)
	action(true)
	action(false)
	fly()
	check(scene._range.marked_target == next and hidden.health == 100 and scene.run.score == 0,
		"Hidden nearer body is ineligible; first visible target marks without damage or score")
	hit(wrong, true)
	hit(next, false)
	check(next.health == 99 and wrong.health == 99 and scene._range.marked_target == next,
		"Wrong primary or same secondary contact does not consume the mark")
	hit(next, true)
	hit(next, true)
	check(next.health == 94 and scene._range.marked_target == null,
		"Only one eligible hit consumes capped bonus, next hit is ordinary")
	next.position.x += 130
	next.previous_position = next.position
	action(true)
	action(false)
	fly()
	check(scene._range.marked_target == null and scene.run.missile_charges == 0 and scene.run.score == 0,
		"Real last-charge miss grants no mark, refund or score")

	prepare(Ledger.Path.B, 5)
	var first := actor(Vector2.UP * 110, 31)
	var second := actor(Vector2.UP * 200, 32)
	action(true)
	action(false)
	fly()
	first.position.x += 120
	first.previous_position = first.position
	action(true)
	action(false)
	fly()
	check(scene._range.marked_target == second, "New paid Dart replaces, not stacks, the single target")
	hit(first, true)
	check(first.health == 99 and scene._range.marked_target == second, "Old target no longer carries bonus")
	scene.run.advance(scene._range.mark_duration)
	hit(second, true)
	check(second.health == 99 and scene._range.marked_target == null, "Exact expiry boundary refuses a bonus")


func boss_identity_and_order() -> void:
	prepare(Ledger.Path.A, 4)
	var boss := Bastion.instantiate()
	boss.elapsed = 3.2
	scene._terminal = boss
	action(true)
	action(false)
	fly()
	check(scene._range.marked_target == boss and scene._range.marked_part == 0 and boss.hp == [24, 3, 3, 3],
		"Actual open Bastion core takes a mark but no direct damage")
	scene._range.hit_target(Vector2(260, 440), Vector2(260, 240), 1, boss, true)
	check(scene._range.marked_part == 0 and boss.hp[1] == 2, "Other exposed part cannot consume original part's mark")
	scene._range.hit_target(Vector2(360, 460), Vector2(360, 250), 1, boss, true)
	check(boss.hp[0] == 20 and scene._range.marked_target == null, "Only the identical part gets the one capped bonus")
	scene._terminal = null
	boss.free()

	prepare(Ledger.Path.A, 5)
	var same_step := actor(Vector2.UP, 39, 5)
	Input.action_press("primary_fire")
	action(true)
	scene._physics_process(STEP)
	action(false)
	Input.action_release("primary_fire")
	check(same_step.health == 99 and scene._range.marked_target == same_step,
		"Actual primary is processed before a paid Dart marking the same target that step")
	hit(same_step, true)
	check(same_step.health == 95 and scene._range.marked_target == null,
		"Next eligible primary consumes the mark in the ordinary handler")


func verify() -> void:
	scene = Fixture.instantiate() as Case
	var store := root.get_node("LocalProfile")
	var profile_before: Dictionary = store.profile.duplicate(true)
	root.add_child(scene)
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	tables_and_legacy()
	speed_and_duration()
	consumption_replacement_and_miss()
	boss_identity_and_order()
	var context := scene.secondary_context()
	check(scene.reproduce_secondary_attempt(context) and scene.secondary_context() == context
		and scene._range.marked_target == null and scene.run.missile_charges == 2, "Exact seed/path Retry resets prior marker")
	action(true)
	scene.retry()
	action(true)
	check(scene._missiles.is_empty() and scene.run.missile_charges == 2
		and scene.secondary_context().attempt.root != context.attempt.root, "Fresh Retry requires release and a new seed")
	action(false)
	scene.fixture_results = false
	scene.retry()
	check(scene._ledger == null and not scene._uses_fixed_dart() and store.profile == profile_before,
		"No public variation or durable profile changes")
	for player: AudioStreamPlayer in scene.find_children("*", "AudioStreamPlayer", true, false):
		player.stop()
		player.stream = null
	scene.queue_free()
	await process_frame
	if failures == 0:
		print("E07 Signal Dart verified: paid timing, exact stock, eligible mark identity and one bounded follow-up")
	quit(0 if failures == 0 else 1)
