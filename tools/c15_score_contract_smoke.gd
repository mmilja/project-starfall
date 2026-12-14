extends SceneTree

const State := preload("res://combat/run_state.gd")
const Score := preload("res://combat/score_contract.gd")
const Sortie := preload("res://combat/sortie.gd")
const Terminal := preload("res://combat/terminal_encounter.gd")
const Fixture := preload("res://combat/c02_passive_shield_fixture.tscn")
const Warden := preload("res://combat/warden_encounter.tscn")
const COHORT := {"route": &"dead_colony", "mode": &"normal", "rules": &"core_v1",
	"layout": &"classic", "pressure": &"candidate_v1", "gear": &"loaner"}
const ANCHORS := {&"x": &"broken_conveyor", &"y": &"relay_gantry", &"boss": &"foundry_sentinel"}
const ROWS := [
	{"key": &"left_rail", "alternatives": [[&"LeftConveyor", &"safe"]]},
	{"key": &"right_rail", "alternatives": [[&"RightConveyor", &"safe"]]},
	{"key": &"gantry_rail", "alternatives": [[&"GantryRail", &"safe"]]},
	{"key": &"relay", "alternatives": [[&"gantry_relay", &"interrupt"], [&"gantry_rook", &"opening"]]},
	{"key": &"pattern", "alternatives": [[&"sentinel_rail", &"safe"]]},
	{"key": &"opening", "alternatives": [[&"sentinel_core", &"opening"], [&"sentinel_core", &"rapid_exposed_clear"]]},
]
var failures := 0


func _initialize() -> void:
	verify.call_deferred()


func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		printerr(label)


func manifest_for(contract: Dictionary) -> Dictionary:
	return {"cohort": contract.cohort.duplicate(true), "anchors": contract.anchors.duplicate(true),
		"proofs": contract.proofs.duplicate(true)}


func feed(attempt: Score.Attempt, contract: Dictionary, earned := 6, offered := 6) -> void:
	for i in offered:
		var row: Dictionary = ROWS[i]
		var key: StringName = row.key
		var anchor: StringName = contract.proofs[key].anchor
		var option: Array = row.alternatives.back()
		if i < earned:
			check(attempt.observe_proof(key, anchor, option[0], option[1], StringName("event_%d" % i)), "Actual allowed alternate admitted")
		else:
			check(attempt.observe_opportunity(key, anchor, option[0], option[1]), "Opportunity can be missed without invalidating metadata")


func core() -> State:
	var state := State.new()
	state.configure_rules(State.Rules.CORE_V1, State.TerminalTie.FATAL_CONTACT, 3)
	state.primary_tier_cap = 10
	state.reset()
	return state


func contact(state: State, id: StringName) -> void:
	state.queue_core_contact(State.ContactSource.RAIL, 0, id, &"Rail")
	state.settle_core_contacts()


func verify() -> void:
	var authoring: Array = ROWS.duplicate(true)
	var contract := Score.build(COHORT, ANCHORS, authoring)
	check(not contract.is_empty() and contract.is_read_only() and contract.proofs.left_rail.options.LeftConveyor.is_read_only(),
		"Contract and all nested proof options immutable")
	authoring[0].alternatives[0][0] = &"mutated"
	check(contract.proofs.left_rail.options.has(&"LeftConveyor"), "Authoring mutation does not change compiled proof")
	authoring = ROWS.duplicate(true)
	authoring[1].alternatives[0] = authoring[0].alternatives[0]
	check(Score.build(COHORT, ANCHORS, authoring).is_empty(), "Reject two keys claiming the same source action")
	for count in [0, 1, 2, 6, 8]:
		var state := core()
		state.primary_tier = 10
		var attempt := Score.Attempt.new(state, contract, manifest_for(contract))
		state.collect_pickup(State.Pickup.SHIELD)
		for i in count:
			contact(state, StringName("contact_%d" % i))
			state.advance(1.0 / 60.0)
			contact(state, StringName("ignored_%d" % i))
			state.advance(1.0)
			contact(state, StringName("contact_%d" % i))
			state.advance(1.0 / 60.0)
		feed(attempt, contract, 5 if count == 2 else 6)
		check(not attempt.observe_proof(&"relay", &"relay_gantry", &"gantry_relay", &"interrupt", &"alt"),
			"Cannot award both relay alternatives")
		check(not attempt.observe_proof(&"opening", &"foundry_sentinel", &"sentinel_core", &"opening", &"event_0"),
			"Cannot replay accepted event on another key")
		check(not attempt.observe_proof(&"opening", &"foundry_sentinel", &"sentinel_core", &"warning_only", &"warning"),
			"Cannot treat a warning as an exposed opening")
		if count % 2 == 0:
			state.collect_pickup(State.Pickup.SCORE)
			state.elapsed_time += 25.0
		state.settle_core_contacts(true)
		var result := attempt.finish(true)
		var expected := 500 + (270 if count == 2 else 350) + 150 - 25 * mini(6, count)
		check(result.clear and result.evaluated and result.score == expected and result.accepted_contacts == count
			and result.tier_losses == maxi(0, count - 1), "Score counts real accepted shield & tier contacts; ignores grace/duplicates/raw score/time")
		check(attempt.finish(false) == result and result.is_read_only() and result.proof_trace.is_read_only(), "Terminal snapshot is immutable and idempotent")
		check(result.grade == (&"gold" if expected >= 925 else &"silver"), "Expected candidate grade")
	for malformed in [false, true]:
		var state := core()
		var manifest := manifest_for(contract)
		if malformed:
			manifest.proofs.opening.options.clear()
		var attempt := Score.Attempt.new(state, contract, manifest)
		if not malformed:
			feed(attempt, contract, 4, 5)
		state.settle_core_contacts(true)
		var result := attempt.finish(true)
		check(result.clear and not result.evaluated and result.score == null, "Missing proof metadata does not invalidate a legal clear")
	var low_state := core()
	low_state.primary_tier = 1
	var low_attempt := Score.Attempt.new(low_state, contract, manifest_for(contract))
	check(not low_attempt.observe_proof(&"left_rail", &"relay_gantry", &"LeftConveyor", &"safe", &"wrong_anchor")
		and not low_attempt.observe_proof(&"left_rail", &"broken_conveyor", &"GantryRail", &"safe", &"wrong_source"),
		"Reject a wrong anchor or wrong source in the same attempt")
	feed(low_attempt, contract, 0)
	low_state.settle_core_contacts(true)
	var low_result := low_attempt.finish(true)
	check(low_result.clear and low_result.evaluated and low_result.tactics == 0
		and low_result.score == 650 and low_result.grade == &"bronze", "All missed, but available: legitimate low-rank clear remains rated")
	var legacy := State.new()
	var legacy_attempt := Score.Attempt.new(legacy, contract, manifest_for(contract))
	check(not legacy_attempt.finish(true).evaluated, "Legacy does not enter Core score path")
	await actual_terminal()
	if failures == 0:
		print("C15 score contract verified: immutable metadata, real Core contacts and Warden terminal, proof-only normalized scoring")
	quit(0 if failures == 0 else 1)


func actual_terminal() -> void:
	var anchor: Dictionary = ANCHORS.duplicate()
	anchor.boss = &"iron_warden"
	var cohort: Dictionary = COHORT.duplicate()
	cohort.route = &"orbital"
	var rows := ROWS.duplicate(true)
	rows[4].alternatives = [[&"warden_rail", &"safe"]]
	rows[5].alternatives = [[&"warden_core", &"opening"]]
	var contract := Score.build(cohort, anchor, rows)
	for rank in [1, 3]:
		var scene := Fixture.instantiate() as Sortie
		for audio in scene.find_children("*", "AudioStreamPlayer", true, false):
			audio.stream = null
		root.add_child(scene)
		scene.set_physics_process(false)
		scene._ship.set_physics_process(false)
		scene.run.primary_tier = rank
		var attempt := Score.Attempt.new(scene.run, contract, manifest_for(contract))
		var boss := Warden.instantiate() as Terminal
		boss.ship = scene._ship
		boss.run = scene.run
		for audio in boss.find_children("*", "AudioStreamPlayer", true, false):
			audio.stream = null
		scene.add_child(boss)
		boss.set_physics_process(false)
		scene._terminal = boss
		boss.hp[0] = 1
		boss.damage_part(0, 1)
		scene._launch_terminal_bolt(scene._ship.position, Vector2.DOWN)
		scene._physics_process(1.0 / 60.0)
		var result := attempt.finish(true)
		check(result.clear == (rank > 1) and not result.evaluated and result.accepted_contacts == 1,
			"Actual Warden route uses terminal arbitration; missing real gate telemetry never manufactures score")
		scene.queue_free()
		await process_frame
