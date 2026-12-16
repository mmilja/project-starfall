extends SceneTree

const State := preload("res://combat/run_state.gd")
const Sortie := preload("res://combat/sortie.gd")
const Fixture := preload("res://combat/c02_passive_shield_fixture.tscn")
const BentShot := preload("res://combat/encounters/gravity_curve.gd")
const Warden := preload("res://combat/warden_encounter.tscn")
const STEP := 1.0 / 60.0

var failures := 0


func _initialize() -> void:
	verify.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr(message)


func step(slice: Sortie) -> void:
	slice._physics_process(STEP)


func add_pickup(slice: Sortie) -> void:
	slice._range._add_pickup(State.Pickup.SHIELD, slice._ship.position)


func state_cases() -> void:
	for grace: float in [0.35, 0.55, 0.85]:
		var state := State.new()
		state.configure_rules(State.Rules.CORE_V1, State.TerminalTie.FATAL_CONTACT, 3, grace)
		state.reset()
		state.primary_tier = 1
		check(state.collect_pickup(State.Pickup.SHIELD), "First passive shield collects")
		state.queue_core_contact(State.ContactSource.RAIL, 0, &"rail", &"Rail")
		state.settle_core_contacts()
		check(state.passive_shields == 0 and state.is_alive() and state.primary_tier == 1 and is_equal_approx(state.invulnerability_remaining, grace), "Rank-one charge prevents fatal contact at each comparison grace")
		state.advance(grace)
		state.queue_core_contact(State.ContactSource.MINE, 0, &"mine", &"Mine")
		state.settle_core_contacts()
		check(not state.is_alive() and state.primary_tier == 1, "Next accepted unshielded damage after comparison grace is fatal")


func verify() -> void:
	state_cases()
	var store := root.get_node("LocalProfile")
	var previous: Dictionary = store.profile.settings.duplicate(true)
	store.profile.settings["UI scale"] = 175
	store.profile.settings["High contrast"] = true
	store.profile.settings["Reduced Flash"] = true
	store.profile.settings["Reduced Shake"] = true
	AudioServer.set_bus_mute(0, true)
	var scene := Fixture.instantiate() as Sortie
	root.add_child(scene)
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	check(scene.run.uses_core_rules() and scene.run.passive_shields == 0 and scene.run.passive_shield_cap == 3, "C02 guarded fixture starts without charge")
	for amount in [1, 2, 3]:
		add_pickup(scene)
		step(scene)
		check(scene.run.passive_shields == amount, "Actual shield pickups stack one at a time")
	add_pickup(scene)
	step(scene)
	check(scene.run.passive_shields == 3 and scene._range._pickups.size() == 1 and scene.run.score == 0, "Capped item remains on its original path and gives no score")
	var traced: Array[Dictionary] = []
	var on_contact := func(event: Dictionary): traced.append(event)
	scene.run.core_damage_accepted.connect(on_contact)
	check(not InputMap.has_action("active_shield"),"Obsolete active shield action absent")
	# The old intercept radius must not spend any charges on a non-hull hit.
	scene._launch_terminal_bolt(scene._ship.position + Vector2(30, 0), Vector2.DOWN)
	step(scene)
	check(traced.is_empty() and scene.run.passive_shields == 3 and not scene.has_signal("shield_contact_resolved"), "Holding former shield button cannot intercept a hull near miss")
	scene._launch_heavy(scene._ship.position)
	scene._launch_terminal_bolt(scene._ship.position, Vector2.DOWN)
	step(scene)
	check(traced.size() == 1 and traced[0].absorbed and traced[0].shield_after == 2 and scene.run.passive_shields == 3 and scene.run.primary_tier == 3 and not scene.has_signal("shield_contact_resolved"),
		"One of simultaneous real shots spends one charge, then still-reachable over-cap pickup refills it; no reflection")
	scene.run.advance(State.CORE_GRACE_SECONDS)
	var curve := BentShot.new(false)
	var curve_contact := curve.position_at(0.0)
	scene._ship.position = curve_contact
	scene._previous_ship_position = curve_contact
	scene._launch_curve(curve)
	step(scene)
	check(traced.size() == 2 and traced[1].cause == &"Curved shot" and traced[1].absorbed and scene.run.passive_shields == 2,
		"Actual curved hull contact is absorbed")
	scene.run.advance(15.0)
	check(scene.run.passive_shields == 2 and not "shield_energy" in scene.run, "No passive recharge or legacy energy")
	check("Shield 2 / 3" in scene._loadout_label.text and "Shield spent" in scene.get_node("%ContactFact").text
		and scene.get_node("%ContactFact").visible and not scene.has_node("%ShieldStatus"),
		"Reduced/high-contrast muted HUD uses numeric count and explicit damage outcome, not the legacy battery")
	var boss := Warden.instantiate()
	boss.ship = scene._ship
	boss.run = scene.run
	scene.add_child(boss)
	boss.set_physics_process(false)
	scene._terminal = boss
	boss.beat = boss.Beat.SWEEP
	scene._ship.position.x = 80.0
	scene._previous_ship_position = scene._ship.position
	step(scene)
	check(traced.size() == 3 and traced[2].cause == &"Boss attack" and traced[2].absorbed and scene.run.passive_shields == 1,
		"Actual normally unblockable Warden sweep spends one passive shield")
	scene.retry()
	scene._ship.set_physics_process(false)
	scene.run.primary_tier = 1
	add_pickup(scene)
	scene._launch_heavy(scene._ship.position)
	step(scene)
	check(not scene.run.is_alive() and scene.run.passive_shields == 0, "Same-step shield pickup cannot save a fatal earlier hull contact")
	scene.retry()
	check(scene.run.is_alive() and scene.run.primary_tier == 3 and scene.run.passive_shields == 0, "Retry resets shield stack and tier")
	scene.run.core_damage_accepted.disconnect(on_contact)
	for player: AudioStreamPlayer in scene.find_children("*", "AudioStreamPlayer", true, false):
		player.stop()
	scene.queue_free()
	store.profile.settings = previous
	AudioServer.set_bus_mute(0, false)
	await process_frame
	if failures == 0:
		print("C02 passive shield verified: pickup, cap, actual hull contact, grace, tier and Retry")
	quit(0 if failures == 0 else 1)
