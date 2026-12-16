extends SceneTree

const STEP := 1.0 / 60.0
const Fixture := preload("res://combat/e06_interceptor_specialization_fixture.tscn")
const Case := preload("res://combat/e06_interceptor_specialization_fixture.gd")
const Sortie := preload("res://combat/sortie.gd")
const Ledger := preload("res://combat/secondary_specialization.gd")
const Interceptor := preload("res://shared/interceptor_rank_profile.gd")
const Objectives := preload("res://combat/objective_rules.gd")
const State := preload("res://combat/run_state.gd")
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
	scene._objective.clear()
	scene.retry()
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	for i in level - 1:
		var mark: Dictionary = scene.MARKS[i]
		scene._ledger.observe(mark.wave, mark.kind, mark.get("source", &""))
		scene._ledger.settle(true)
	check(scene._ledger.rank() == level and scene.run.primary_tier == 3 and scene.run.missile_capacity == 1
		and scene.run.missile_charges == 1 and scene.secondary_context().attempt.launch.gear.secondary == Interceptor.MODULE,
		"Seeded Interceptor loaner and one charge, independent from primary life-tier")


func bolt(degrees: float, distance: float, shieldable := true) -> Sortie.HostileBolt:
	var position := scene.to_local(scene._ship.global_position) + Vector2.UP.rotated(deg_to_rad(degrees)) * distance
	var shot := Sortie.HostileBolt.new(position, Vector2.ZERO, 3.0, shieldable)
	scene._append_bolt(shot)
	return shot


func paid_press() -> void:
	action(true)
	check(scene.run.missile_charges == 1, "The captured request does not charge before its fixed step")
	scene._physics_process(STEP)
	action(false)
	check(scene.run.missile_charges == 0, "One actual fixed-step activation pays one charge")


func table_rows() -> void:
	var a := [[160,45],[170,45],[190,35],[210,30],[225,25]]
	var b := [[160,45],[170,45],[150,55],[145,65],[140,75]]
	for path: Ledger.Path in [Ledger.Path.STOCK, Ledger.Path.A, Ledger.Path.B]:
		for i in range(5):
			var expected: Array = a[0] if path == Ledger.Path.STOCK else (a if path == Ledger.Path.A else b)[i]
			var row := Interceptor.rank(path, i + 1)
			check(row.range == expected[0] and is_equal_approx(rad_to_deg(row.half_angle), expected[1])
				and row.cap == 4 and row.charge == 1, "Exact Interceptor row %d" % (i + 1))


func stock_parity() -> void:
	for path: Ledger.Path in [Ledger.Path.STOCK, Ledger.Path.A, Ledger.Path.B]:
		prepare(path, 1)
		var shots := [bolt(0, 150), bolt(45, 70), bolt(-45, 70), bolt(0, 80), bolt(0, 80),
			bolt(46, 60), bolt(-46, 60), bolt(0, 161), bolt(0, 40, false)]
		var curve := Sortie.GravityCurve.new(false)
		scene._launch_curve(curve)
		var curved := scene._bolts.back() as Sortie.HostileBolt
		curved.position = scene.to_local(scene._ship.global_position) + Vector2.UP * 32
		paid_press()
		for i in shots.size():
			check(scene._bolts.has(shots[i]) == (i not in [1, 2, 3]),
				"Stock/rank-one exact cone edges, nearest distances and launch-order tie %d" % i)
		check(not scene._bolts.has(curved) and not scene.has_signal("shield_contact_resolved") and scene.run.score == 0,
			"Ordinary curved projectile clears without reflected projectile or score")
		if path != Ledger.Path.STOCK:
			check(scene.paid_intercept().bolt_serials == [curved.serial, shots[1].serial, shots[2].serial, shots[3].serial],
				"Actual paid receipt preserves nearest-first order and four-target cap")


func distinctly_shaped() -> void:
	for path: Ledger.Path in [Ledger.Path.A, Ledger.Path.B]:
		prepare(path, 5)
		var far := bolt(0, 225)
		var mid := bolt(25, 190)
		var wide := bolt(70, 100)
		var near := bolt(0, 137)
		var beyond_b := bolt(0, 141)
		var outside := bolt(76, 80)
		var heavy := bolt(0, 80, false)
		paid_press()
		var receipt := scene.paid_intercept()
		check(scene._bolts.has(far) == (path == Ledger.Path.B) and scene._bolts.has(mid) == (path == Ledger.Path.B)
			and scene._bolts.has(wide) == (path == Ledger.Path.A) and not scene._bolts.has(near)
			and scene._bolts.has(beyond_b) == (path == Ledger.Path.B)
			and scene._bolts.has(outside) and scene._bolts.has(heavy),
			"Real A far/narrow and B close/wide geometry differ; heavy and outside survive")
		check(receipt.is_read_only() and receipt.bolt_serials.is_read_only() and receipt.rank == 5 and receipt.charge == 1
			and receipt.seed_root == scene.secondary_context().attempt.root
			and scene._cone_reach == receipt.range and scene._cone_half_angle == receipt.half_angle
			and is_equal_approx(scene._intercept_until - receipt.at, 0.18), "Exact paid dimensions drive the timed existing cue")
		var later := bolt(0, 90)
		action(true)
		scene._physics_process(STEP)
		action(false)
		check(scene._bolts.has(later) and scene.paid_intercept() == receipt and scene.run.primary_tier == 3
			and scene.run.passive_shields == 0 and scene.run.score == 0 and scene.run.missile_charges == 0,
			"An active cue cannot cancel a later bolt or refund an empty press")


func seed_pause_and_settlement() -> void:
	prepare(Ledger.Path.A, 1)
	var context := scene.secondary_context()
	var far := bolt(0, 165)
	action(true)
	paused = true
	paused = false
	scene._physics_process(STEP)
	check(scene.run.missile_charges == 1 and scene.paid_intercept().is_empty() and scene._bolts.has(far),
		"Actual pause discards queued unpaid press; held input has no pulse")
	action(false)
	var mark: Dictionary = scene.MARKS[0]
	scene._ledger.observe(mark.wave, mark.kind)
	paid_press()
	check(scene.paid_intercept().bolt_serials.is_empty() and scene.paid_intercept().rank == 1
		and scene._ledger.rank() == 2 and scene._bolts.has(far),
		"Paid empty activation uses old rank; same-step milestone neither refunds nor widens it retroactively")
	check(scene.reproduce_secondary_attempt(context) and scene.secondary_context() == context
		and scene.paid_intercept().is_empty() and scene.run.missile_charges == 1,
		"Exact C05 seeded retry reuses correct path but starts with empty activation history")
	action(true)
	scene.retry()
	action(true)
	scene._physics_process(STEP)
	check(scene.run.missile_charges == 1 and scene.paid_intercept().is_empty()
		and scene.secondary_context().attempt.root != context.attempt.root, "Fresh Retry changes seed and requires physical release")
	action(false)


func preserve_reflection_fact() -> void:
	prepare(Ledger.Path.B, 5)
	var rule: Dictionary = Objectives.BY_ROUTE["event_horizon_remix"].duplicate()
	rule.wave = scene.encounter.waves[scene._waves.wave_index].id
	scene._objective = rule
	scene._objective_wave = scene._waves.wave_index
	var curve := Sortie.GravityCurve.new(false)
	curve.controller_id = rule.source
	curve.attack_id = rule.attack
	curve.emitter_id = rule.emitter
	curve.bolt_index = rule.bolt
	scene._launch_curve(curve)
	var protected := scene._bolts.back() as Sortie.HostileBolt
	protected.position = scene.to_local(scene._ship.global_position) + Vector2.UP * 60
	var other := bolt(0, 75)
	paid_press()
	check(scene._bolts.has(protected) and not scene._bolts.has(other) and scene.completed_objective().is_empty()
		and scene.paid_intercept().bolt_serials == [other.serial], "An identical marked reflection fact is not arbitrarily canceled or falsely credited")
	scene._objective.clear()


func verify() -> void:
	table_rows()
	scene = Fixture.instantiate() as Case
	var store := root.get_node("LocalProfile")
	var profile_before: Dictionary = store.profile.duplicate(true)
	root.add_child(scene)
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	stock_parity()
	distinctly_shaped()
	seed_pause_and_settlement()
	preserve_reflection_fact()
	scene.fixture_results = false
	scene.retry()
	check(scene._ledger == null and scene.paid_intercept().is_empty() and store.profile == profile_before,
		"No public activation, profile progress or role choice")
	for player: AudioStreamPlayer in scene.find_children("*", "AudioStreamPlayer", true, false):
		player.stop()
		player.stream = null
	scene.queue_free()
	await process_frame
	if failures == 0:
		print("E06 Interceptor verified: exact stock, paid geometry, bounded targets, timing and independent seed")
	quit(0 if failures == 0 else 1)
