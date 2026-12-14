extends SceneTree

const Fixture := preload("res://combat/c23_colony_recovery_fixture.tscn")
const Fixed := preload("res://combat/c22_colony_trial_fixture.tscn")
const Seed := preload("res://combat/core_attempt_seed.gd")
const Drop := preload("res://combat/adaptive_recovery.gd")
const Adapt := preload("res://combat/pressure/manifest_recovery.gd")
const Library := preload("res://combat/pressure/dead_colony_trial_library.gd")
const Outcome := preload("res://profile/core_outcome.gd")
const Sentinel := preload("res://combat/foundry_sentinel.gd")
const Terminal := preload("res://combat/terminal_encounter.gd")
const STEP := 1.0 / 60.0
const LEAD := &"colony.approach.lead"
var failures := 0


func _initialize() -> void:
	go.call_deferred()


func expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr(message)


func launch(which: PackedScene):
	var x = which.instantiate()
	root.add_child(x)
	x.set_physics_process(false)
	x._ship.set_physics_process(false)
	return x


func record_for(scene, require_offer: bool) -> Dictionary:
	for i in range(1, 1024):
		var raw := Seed.derive("%032x" % i, Seed.COLONY)
		var chance := Drop.base_chance(306, 1, 10)
		var offered := Drop.sample_uint32(raw.loot, LEAD) < int(chance * float(Drop.UINT32_RANGE) / Drop.SCALE)
		if offered != require_offer:
			continue
		var copy := raw.duplicate()
		copy.launch = scene.internal_attempt_seed().launch
		return copy
	return {}


func actor(scene, name: StringName):
	for enemy in scene._waves.live_enemies:
		if enemy.spawn.id == name:
			return enemy
	return null


func equivalent_slots() -> void:
	var seen := {}
	var expected := {}
	for i in 200:
		var seed := "%016x" % i
		var shape := "/".join(Library.select(seed))
		if seen.has(shape):
			continue
		seen[shape] = true
		var built := Library.compile(seed)
		var adapter := Adapt.create(built.encounter, built.receipts, 12345) as Adapt
		expect(adapter != null, "Every internal seed composition resolves the same actual sources")
		if adapter == null:
			continue
		for row: Array in Adapt.SLOTS:
			var id: StringName = row[0]
			var result := adapter._drop.evaluate(id, 3, 0)
			var fingerprint: Array = [result.expected_rank_centi, result.sample, result.chance]
			if expected.has(id):
				expect(expected[id] == fingerprint, "Identical token/rank/loot draw across distinct enemy variants")
			else:
				expected[id] = fingerprint
	expect(seen.size() == 12 and expected.size() == 11, "All 12 named layouts preserve all 11 finite opportunities")


func adaptive_cases(scene) -> void:
	var a: Dictionary = scene.internal_attempt_seed()
	expect(a.get("director") == Seed.COLONY and a.enemy != a.loot and a.is_read_only()
		and scene._manifest_recovery != null and scene.run.primary_tier_cap == 10, "Fresh independent Core streams and real director")
	if scene._manifest_recovery == null:
		return
	var debug := record_for(scene, true)
	expect(not debug.is_empty() and scene.reproduce_internal_attempt(debug), "Explicit non-banking read-only internal reproduction")
	scene._ship.set_physics_process(false)
	var first: Dictionary = scene.internal_attempt_seed()
	var variant: StringName = scene.encounter.waves[5].id
	var lead: Object
	for tick in 15:
		scene._physics_process(STEP)
		lead = actor(scene, &"p00_first_rook")
		if lead != null:
			break
	expect(lead != null, "Named real spawn reaches opening")
	if lead == null:
		return
	scene.run.primary_tier = 1
	scene._waves.damage(lead, 1000)
	scene._physics_process(STEP)
	var trace: Array[Dictionary] = scene._manifest_recovery.trace
	expect(trace.size() == 1 and trace[0].proof == &"kill" and trace[0].id == LEAD
		and trace[0].outcome == Drop.Outcome.OFFERED and scene._range.has_adaptive_offer(),
		"Actual kill offers exact one fixed opportunity at depleted rank")
	if trace.is_empty():
		return
	var recorded_sample: int = trace[0].sample
	scene._ship.position.x = trace[0].position.x
	for tick in 600:
		scene._physics_process(STEP)
		if scene.run.primary_tier != 1 or not scene.run.is_alive():
			break
	expect(scene.run.primary_tier == 2 and not scene._range.has_adaptive_offer(), "Actual falling pickup restores rank only on collection")
	scene.reproduce_internal_attempt(debug)
	scene._ship.set_physics_process(false)
	expect(scene.internal_attempt_seed() == first and scene.encounter.waves[5].id == variant and scene._manifest_recovery.trace.is_empty(),
		"Exact debug seed reproduces same wave and resets the entire opportunity state")
	# Let the actual first Rook exit; test waits outside its lane with no damage.
	scene._ship.position.x = 630
	scene.run.primary_tier = 1
	for tick in 1300:
		scene._physics_process(STEP)
		if not scene._manifest_recovery.trace.is_empty() or not scene.run.is_alive():
			break
	trace = scene._manifest_recovery.trace
	expect(not trace.is_empty() and trace[0].id == LEAD and trace[0].proof == &"exit" and trace[0].sample == recorded_sample,
		"Actual natural exit resolves same fixed token, not another draw")
	scene.reproduce_internal_attempt(debug)
	scene._ship.set_physics_process(false)
	scene.run.primary_tier = 1
	scene._physics_process(STEP)
	lead = actor(scene, &"p00_first_rook")
	expect(lead != null, "Retry restores initial actual spawn")
	if lead != null:
		scene._waves.damage(lead, 1000)
	scene._launch_terminal_bolt(scene._ship.position, Vector2.DOWN)
	scene._physics_process(STEP)
	trace = scene._manifest_recovery.trace
	expect(not scene.run.is_alive() and not scene._range.has_adaptive_offer()
		and trace.size() == 1 and trace[0].outcome == Drop.Outcome.DEAD and not scene._manifest_score.clear,
		"Fatal hit settles before ready token and never revives or normalizes score")
	Input.action_press("primary_fire")
	scene.retry()
	scene._ship.set_physics_process(false)
	var fresh: Dictionary = scene.internal_attempt_seed()
	expect(fresh.root != first.root and fresh.enemy != first.enemy and fresh.loot != first.loot
		and not scene._range.has_adaptive_offer() and scene._manifest_recovery.trace.is_empty(),
		"Ordinary real Retry is fresh rather than a replay")
	scene._physics_process(STEP)
	expect(scene._cannon.pulses.is_empty(), "Held fire does not leak into new variant")
	Input.action_release("primary_fire")


func proof_run(scene) -> void:
	var drive = scene._waves
	var relay_observed := false
	for tick in range(1, 13000):
		if not scene.run.is_alive() or drive.wave_index >= 6:
			break
		var rail = drive.current_rail()
		scene._ship.position.x = rail.escape_x if rail != null else 120.0
		for enemy in drive.live_enemies.duplicate():
			if drive.wave_index == 4 and enemy.spawn.id in [&"p04_gantry_relay", &"p04_gantry_left", &"p04_gantry_right"]:
				if enemy.spawn.id == &"p04_gantry_relay" and scene._manifest_tactics._protecting_now:
					relay_observed = true
					drive.damage(enemy, 1000)
				elif not relay_observed:
					continue
			drive.damage(enemy, 1000)
		scene._physics_process(STEP)
	expect(relay_observed and drive.wave_index == 6 and scene.run.is_alive(), "Actual relay protection disrupted and fixed gates resolved")
	for tick in 700:
		if not scene.run.is_alive():
			break
		scene._ship.position.x = 120.0
		var boss: Sentinel = scene._terminal
		if boss != null:
			# Actual controller and core hit testing against existing parts,
			# leave Coil intact. Controller interruption is a real alternative.
			var which := Sentinel.Part.CONTROLLER if boss.hp[Sentinel.Part.CONTROLLER] > 0 else Sentinel.Part.CORE
			if boss.exposed(which):
				var center := boss.target_center(which)
				boss.hit_target(center + Vector2.DOWN * 60, center, 99)
		scene._physics_process(STEP)
		if boss != null and boss.outcome != Terminal.Outcome.FIGHTING:
			break
	var boss: Sentinel = scene._terminal
	var score: Dictionary = scene._manifest_score
	expect(boss != null and boss.outcome == Terminal.Outcome.OFFER and score.get("evaluated", false)
		and score.proof_trace.size() == 6 and score.score == 1000 - 25 * mini(6, score.accepted_contacts), "Actual source proofs and C15 score freeze at Foundry clear")
	if boss == null or boss.outcome != Terminal.Outcome.OFFER:
		return
	var seen := {}
	for row in scene._manifest_recovery.trace:
		if not row.has("proof"):
			continue
		expect(not seen.has(row.id), "Actor kill/fallback clear never evaluate the same token twice")
		seen[row.id] = true

	boss.confirm_salvage(Sentinel.Part.COIL)
	var capture := Outcome.capture(boss, {"receipt": "internal", "revision": 0, "route": "dead_colony",
		"field": "Classic", "gear": scene._visual_gear}, {}, score)
	expect(not capture.is_empty() and capture.score == score.get("score") and capture.salvage == "induction_coil"
		and "rail_capacitor" in capture.rewards, "Existing atomic outcome accepts real score and selected actual salvage")
	expect(scene._manifest_score == score and not root.get_node("LocalProfile").profile.sector_records.has("dead_colony"),
		"Debug qualification freezes score but never banks in live profile")


func go() -> void:
	node_added.connect(func(node: Node) -> void:
		if node is AudioStreamPlayer:
			node.stream = null)
	var store := root.get_node("LocalProfile")
	store.profile = store.fresh_profile()
	var x = launch(Fixture)
	if x._waves.budget == null or x._manifest_recovery == null:
		printerr("C23 fixture failed: ", x._waves.validation_errors, " ", x._wave_label.text)
		x.queue_free()
		await process_frame
		quit(1)
		return
	equivalent_slots()
	adaptive_cases(x)
	x.retry()
	x._ship.set_physics_process(false)
	proof_run(x)
	x.queue_free()
	await process_frame
	var control = launch(Fixed)
	expect(control._waves.budget != null and control._manifest_recovery == null and control.internal_attempt_seed().is_empty(),
		"C22 fixed qualification and ordinary source remain independent")
	control.queue_free()
	await process_frame
	if failures == 0:
		print("C23 actual Core reroll and independent loot, source fallback, fatal order, normalized proof, and salvage verified")
	quit(failures)
