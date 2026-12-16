extends SceneTree

const State := preload("res://combat/run_state.gd")
const Sortie := preload("res://combat/sortie.gd")
const CoreFixture := preload("res://combat/c01_survival_fixture.tscn")
const Terminal := preload("res://combat/terminal_encounter.gd")
const Warden := preload("res://combat/warden_encounter.tscn")
const WaveDirector := preload("res://combat/wave_director.gd")
const STEP := 1.0 / 60.0

var failures := 0


func _initialize() -> void:
	verify.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr(message)


func bolt(state: State, id: StringName, fraction := -1.0) -> void:
	state.queue_core_contact(State.ContactSource.BOLT, 0, id, &"Incoming shot", fraction)


func state_cases() -> void:
	var state := State.new()
	var events: Array[Dictionary] = []
	state.core_damage_accepted.connect(func(event: Dictionary): events.append(event))
	state.configure_rules(State.Rules.CORE_V1)
	state.reset()
	check(state.is_alive() and state.primary_tier == 3 and state.lives == 0 and state.lives_lost == 0 and not "shield_energy" in state, "Core starts at tier 3 without lives or battery")
	state.record_wave_clear(1)
	check(not state.has_method("queue_protected_floor") and not state.has_method("queue_tier_credit"), "Protected floor and automatic tier credit implementation retired")
	state.queue_core_contact(State.ContactSource.TETHER, 0, &"tether-1", &"Tether")
	bolt(state, &"later", 0.7)
	bolt(state, &"first", 0.2)
	bolt(state, &"first", 0.2)
	state.settle_core_contacts()
	check(events.size() == 1 and events[0].id == &"first" and state.primary_tier == 2, "One earliest swept contact; duplicate candidates do not stack")
	state.advance(State.CORE_GRACE_SECONDS - 0.001)
	bolt(state, &"before-grace")
	state.settle_core_contacts()
	check(state.primary_tier == 2, "Contact before boundary ignored")
	state.advance(0.001)
	bolt(state, &"first", 0.2)
	state.settle_core_contacts()
	check(state.primary_tier == 2, "Same committed event cannot hit again after grace")
	state.advance(STEP)
	state.queue_core_contact(State.ContactSource.BOSS, 0, &"boss-first", &"Boss attack")
	state.queue_core_contact(State.ContactSource.RAIL, 0, &"rail-first", &"Rail")
	state.settle_core_contacts()
	check(state.primary_tier == 1 and events[1].id == &"rail-first", "Fallback source precedence reaches tier 1 without death")
	state.advance(State.CORE_GRACE_SECONDS)
	state.record_recovery(&"saved", "Saved")
	bolt(state, &"fatal")
	state.settle_core_contacts(true)
	state.collect_pickup(State.Pickup.WEAPON)
	state.record_wave_clear(2, true)
	state.record_recovery(&"late", "Late", true)
	check(not state.is_alive() and not state.allows_terminal_victory(true) and state.pending_unlocks.is_empty() and state.primary_tier == 1 and not state.try_spend_missile(), "Fatal tie is defeat, diagnostic tier 1, no pickup/spend/reward after death")
	state.configure_rules(State.Rules.CORE_V1, State.TerminalTie.CORE_DESTRUCTION)
	state.reset()
	state.primary_tier = 1
	bolt(state, &"fatal")
	state.settle_core_contacts(true)
	check(state.allows_terminal_victory(true), "Alternate internal terminal tie remains selectable")
	state.reset()
	state.settle_core_contacts(true)
	bolt(state, &"after-confirmed")
	state.advance(1.0)
	state.settle_core_contacts()
	check(state.primary_tier == 3 and state.allows_terminal_victory(true), "Confirmed victory freezes later contacts")
	state.configure_rules(State.Rules.LEGACY)
	state.reset()
	state.primary_tier = 3
	check(state.try_take_hit() and state.lives == 2 and state.invulnerability_remaining == 1.5 and not "shield_energy" in state and not state.has_method("set_shield_energy"), "Legacy initial reserve and grace unchanged")


func impact(scene: Sortie) -> void:
	scene._launch_terminal_bolt(scene._ship.position, Vector2.DOWN)
	scene._physics_process(STEP)


func contact_sources(scene: Sortie) -> void:
	var events: Array[Dictionary] = []
	var collect_event := func(event: Dictionary): events.append(event)
	scene.run.core_damage_accepted.connect(collect_event)
	scene.run.advance(STEP)
	var tether := TetherSweep.new()
	tether.id = &"actual_tether"
	tether.from_x = scene._ship.position.x
	tether.to_x = tether.from_x
	tether.warning_at = 0.0
	tether.warning_seconds = 0.0
	scene._waves.belt.tethers.append({"event": tether, "committed": true, "resolved": true})
	scene._physics_process(STEP)
	check(events.size() == 1 and events[0].cause == &"Tether sweep" and scene.run.primary_tier == 2, "Actual tether geometry queues a stable damage source")
	scene.run.advance(State.CORE_GRACE_SECONDS)
	var mine := WaveDirector.Mine.new()
	mine.origin = scene._ship.position
	mine.active_at = 0.0
	mine.ends_at = 8.0
	mine.spawn = SpawnEvent.new()
	mine.spawn.id = &"actual_mine"
	scene._waves.mines.append(mine)
	scene._physics_process(STEP)
	check(events.size() == 2 and events[1].cause == &"Mine" and scene.run.primary_tier == 1, "Actual mine detector debits after prior tether is coalesced")
	scene.retry()
	scene._ship.set_physics_process(false)
	var spawn := SpawnEvent.new()
	spawn.id = &"actual_dive"
	var definition := EnemyDefinition.new()
	definition.behavior = EnemyDefinition.Behavior.WRAITH
	var route := FlightRoute.new()
	route.points = PackedVector2Array([scene._ship.position, scene._ship.position + Vector2.UP])
	var enemy := WaveDirector.LiveEnemy.new(42, spawn, definition, route, false, 0.0)
	enemy.position = scene._ship.position
	enemy.previous_position = enemy.position
	scene.run.advance(STEP)
	scene._threats.advance([enemy], scene.run.elapsed_time, enemy.position, enemy.position)
	scene.run.settle_core_contacts()
	check(events.size() == 3 and events[2].id == &"dive:42" and scene.run.primary_tier == 2, "Actual Wraith dive detector emits a stable source independent of the legacy signal")
	scene.run.core_damage_accepted.disconnect(collect_event)


func verify() -> void:
	state_cases()
	var scene := CoreFixture.instantiate() as Sortie
	# Copy wave resources so the harness never edits the shared authored asset.
	scene.encounter = scene.encounter.duplicate(true)
	var wave: WaveDefinition = scene.encounter.waves[0]
	var rail := WaveDefinition.Rail.new()
	rail.left = 300.0
	rail.right = 420.0
	rail.warning_at = 0.0
	rail.warning_seconds = STEP
	rail.active_seconds = 4.0
	rail.escape_x = 200.0
	wave.rails.append(rail)
	root.add_child(scene)
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	check(scene.run.uses_core_rules() and scene._waves.validation_errors.is_empty(), "Only internal fixture enables Core with a valid route")
	if scene._waves.validation_errors.is_empty():
		scene._physics_process(STEP)
		check(scene.run.primary_tier == 2, "Actual rail lane contact debits tier")
		for _i in 40:
			scene._physics_process(STEP)
		check(scene.run.primary_tier == 2, "Continuous authored rail activation does not retry damage after grace")
		impact(scene)
		check(scene.run.primary_tier == 1, "Actual hostile bolt is a distinct accepted contact")
		# A weapon pickup physically overlaps the hull on the fatal bolt step.
		scene.run.advance(State.CORE_GRACE_SECONDS)
		scene._range._add_pickup(State.Pickup.WEAPON, scene._ship.position)
		impact(scene)
		check(not scene.run.is_alive() and scene.run.primary_tier == 1 and scene._defeat_menu.visible, "Fatal real bolt beats actual pickup and stops the sortie")
	scene.retry()
	scene._ship.set_physics_process(false)
	check(scene.run.is_alive() and scene.run.primary_tier == 3 and scene.run.lives == 0, "Real Retry resets only Core survivability")
	# Keep the Core rail comparison independent of the other actual detectors.
	scene.encounter.waves[0].rails.clear()
	scene.retry()
	scene._ship.set_physics_process(false)
	contact_sources(scene)
	# Resolve actual Warden twice using a sliver of core HP and the real boss
	# hit handler, with a hostile projectile reaching the hull in that step.
	for rank in [1, 2]:
		scene.retry()
		scene._ship.set_physics_process(false)
		scene.run.primary_tier = rank
		var boss := Warden.instantiate() as Terminal
		boss.ship = scene._ship
		boss.run = scene.run
		scene.add_child(boss)
		boss.set_physics_process(false)
		scene._terminal = boss
		boss.hp[0] = 1
		boss.damage_part(0, 1)
		impact(scene)
		var expected := Terminal.Outcome.DEFEAT if rank == 1 else Terminal.Outcome.OFFER
		check(boss.outcome == expected and scene.run.primary_tier == 1 and (boss.survivors.is_empty() if rank == 1 else not boss.survivors.is_empty()), "Actual Warden simultaneous core destruction respects fatal precedence and surviving salvage")
	scene.fixture_results = false
	scene.retry()
	check(not scene.run.uses_core_rules() and scene.run.lives == 3, "Fixture flag alone cannot activate Core rules on a public-style sortie")
	for player: AudioStreamPlayer in scene.find_children("*", "AudioStreamPlayer", true, false):
		player.stop()
	await create_timer(0.35).timeout
	scene.queue_free()
	await process_frame
	if failures == 0:
		print("C01 Core survival verified: tier health, actual rail/bolt contact, retry, and Warden settlement")
	quit(0 if failures == 0 else 1)
