extends SceneTree
## Controlled, matched pressure fixtures, not a population or campaign balance result.
const State := preload("res://combat/run_state.gd")
const Ledger := preload("res://combat/secondary_specialization.gd")
const Utility := preload("res://combat/utility_progression.gd")
const Seed := preload("res://combat/core_attempt_seed.gd")
const Pilot := preload("res://combat/e06_interceptor_specialization_fixture.gd")
const Fixture := preload("res://combat/e06_interceptor_specialization_fixture.tscn")
const STEP := 1.0 / 60.0
const MATCH_ROOT := "79ca8248beb34568a4663698a3ee1551"
const CASES := [
	{"name": "Stock", "path": Ledger.Path.STOCK, "shield": ""},
	{"name": "Reach A / reserve A", "path": Ledger.Path.A, "shield": "A"},
	{"name": "Reach A / retrieval B", "path": Ledger.Path.A, "shield": "B"},
	{"name": "Wide B / reserve A", "path": Ledger.Path.B, "shield": "A"},
	{"name": "Wide B / retrieval B", "path": Ledger.Path.B, "shield": "B"},
]
var failures := 0

func _initialize() -> void:
	verify.call_deferred()

func verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	store.profile = store.fresh_profile()
	store.profile.owned_modules.append("plasma_spreader")
	store.profile.settings = {"Music": 0, "Effects": 0, "Warning Signals": 0}
	root.get_node("Access").apply()
	var profile: Dictionary = store.profile.duplicate(true)
	var row_count := 0
	for primary: String in ["pulse_cannon", "plasma_spreader"]:
		store.profile.equipment.primary = primary
		for tier: int in [1, 8, 10]:
			for plan: Dictionary in CASES:
				for schedule: String in ["early_far", "late_reserve"]:
					var pilot := mount(plan, primary)
					if pilot == null:
						quit(1)
						return
					pilot.run.primary_tier = tier
					var row := measure(pilot, plan, primary, tier, schedule)
					print("E16 paired ", JSON.stringify(row))
					row_count += 1
					dispose(pilot)
					await process_frame
	store.profile.equipment.primary = profile.equipment.primary
	check(store.profile == profile, "No local profile, utility, seed, health, ownership or record persistence")
	check(row_count == 60, "Actual complete 2 primary × 3 rank × 5 pair × 2 pressure schedule matrix")
	var until := Time.get_ticks_msec() + 350
	while Time.get_ticks_msec() < until:
		await process_frame
	print("E16 paired evidence rows=", row_count, " failures=", failures)
	quit(int(failures != 0))

func mount(plan: Dictionary, primary: String) -> Pilot:
	Input.action_release(&"primary_fire")
	Input.action_release(&"secondary_fire")
	var pilot := Fixture.instantiate() as Pilot
	pilot.core_passive_shield_cap = 3
	pilot.comparison_path = plan.path
	if not plan.shield.is_empty():
		check(pilot.configure_utility_comparison(Utility.SHIELD, plan.shield, primary, "interceptor_pod"), "Guarded physical shield pair is available")
	for audio in pilot.find_children("*", "AudioStreamPlayer", true, false):
		audio.stream = null
	root.add_child(pilot)
	pilot.set_physics_process(false)
	pilot._ship.set_physics_process(false)
	var launch := pilot.internal_attempt_seed()
	if launch.is_empty() or pilot._ledger == null:
		check(false, "Missing real immutable C05/E01 seed or ledger")
		return null
	var record := Seed.derive(MATCH_ROOT).duplicate()
	record["launch"] = launch.launch
	record.make_read_only()
	check(pilot.reproduce_internal_attempt(record), "Matched attempt uses actual frozen launch shape and shared seed")
	pilot._ship.set_physics_process(false)
	check(pilot.run.missile_capacity == 1 and pilot.run.missile_charges == 1 and pilot.run.passive_shields == 0
		and pilot.run.primary_tier == 3 and pilot._cannon.deep_profile_enabled and pilot._cannon.module_id == primary,
		"Every case starts same actual one-charge budget and zero shields")
	earn_matched_ranks(pilot)
	check(pilot._ledger.rank() == 5 and pilot._utility.rank == (1 if plan.shield.is_empty() else 5)
		and pilot.run.missile_charges == 1 and pilot.run.passive_shields == 0 and pilot.run.primary_tier == 3,
		"Separate real proof events do not grant primary health, stock or charges")
	return pilot

func earn_matched_ranks(pilot: Pilot) -> void:
	# Earn through real authored wave/priority events. Scripted kills establish
	# equivalent ranks for the pressure measurement; do not score player skill.
	var adaptive := pilot._adaptive_pickup
	pilot._adaptive_pickup = null
	var time := 0.0
	for index in 4500:
		time += 0.05
		pilot._waves.advance(time)
		pilot._threats.advance(pilot._waves.live_enemies, time, pilot._ship.position, pilot._ship.position)
		pilot._bolts.clear()
		for enemy in pilot._waves.live_enemies.duplicate():
			pilot._waves.damage(enemy, enemy.health)
		pilot._waves.resolve_clear()
		pilot._settle_tier_progression()
		pilot._ledger.settle(pilot.run.is_alive())
		if pilot._waves.wave_index >= 9:
			break
	check(pilot._waves.wave_index == 9, "Actual matched authored milestone route completed for setup")
	pilot._waves._time = pilot.run.elapsed_time
	pilot._waves.wave_index = 0
	pilot._waves._begin_wave()
	pilot._range.reset()
	pilot._adaptive_pickup = adaptive
	pilot._bolts.clear()

func measure(pilot: Pilot, plan: Dictionary, primary: String, tier: int, schedule: String) -> Dictionary:
	var accepted: Array[Dictionary] = []
	pilot.run.core_damage_accepted.connect(func(row: Dictionary): accepted.append(row))
	var origin := pilot._ship.position
	var far := [Vector2(0, -195), Vector2(30, -185)]
	var wings := [Vector2(-113, -55), Vector2(113, -55)]
	for offset: Vector2 in far + wings + [Vector2(-16, -70)]:
		pilot._launch_terminal_bolt(origin + offset, Vector2.DOWN)
	pilot._launch_heavy(origin + Vector2(12, -102))
	var score := pilot.run.score
	var expected_removed := 1 if plan.path == Ledger.Path.STOCK else 3
	var far_serials := [pilot._bolts[0].serial, pilot._bolts[1].serial]
	var wing_serials := [pilot._bolts[2].serial, pilot._bolts[3].serial]
	secondary(pilot, true)
	Input.action_press(&"primary_fire")
	pilot._physics_process(STEP)
	Input.action_release(&"primary_fire")
	secondary(pilot, false)
	var removed := 6 - pilot._bolts.size()
	var removed_far: int = 2 - pilot._bolts.filter(func(bolt) -> bool: return bolt.serial in far_serials).size()
	var removed_wing: int = 2 - pilot._bolts.filter(func(bolt) -> bool: return bolt.serial in wing_serials).size()
	var retained_heavy := pilot._bolts.any(func(bolt) -> bool: return not bolt.shieldable)
	check(removed == expected_removed and removed_far == (2 if plan.path == Ledger.Path.A else 0)
		and removed_wing == (2 if plan.path == Ledger.Path.B else 0) and retained_heavy,
		"Exact pair leaves unshieldable danger and preserves A reach vs B width")
	check(pilot.run.missile_charges == 0 and pilot.run.score == score and pilot.run.primary_tier == tier and not pilot._cannon.pulses.is_empty(),
		"Actual paid pulse suppressed no health/score and the tier can fire")
	secondary(pilot, true)
	pilot._bolts.clear()
	pilot._physics_process(STEP)
	secondary(pilot, false)
	check(pilot.run.missile_charges == 0 and pilot.run.primary_tier == tier and accepted.is_empty(), "Fresh empty press cannot produce another paid effect")

	var collected := 0
	if schedule == "early_far":
		collected = int(collect(pilot, 33.0))
		check(collected == int(plan.shield == "B"), "Only actual retrieval path reaches same early offset shield")
	else:
		for _pickup in 4:
			collected += int(collect(pilot, 20.0))
		check(collected == (4 if plan.shield == "A" else 3), "Actual reserve needs all four nearby pickups to fill")
	var common_hits := 1 if schedule == "early_far" else 4
	for _hit in common_hits:
		if not pilot.run.is_alive():
			break
		pilot.run.advance(1.0)
		pilot._launch_heavy(pilot._ship.position)
		pilot._physics_process(STEP)
	var absorbed := accepted.filter(func(row: Dictionary) -> bool: return row.absorbed).size()
	var expected_tier := maxi(1, tier - (common_hits - collected))
	var should_live := tier > common_hits - collected
	check(absorbed == collected and pilot.run.passive_shields == 0 and pilot.run.primary_tier == expected_tier
		and pilot.run.is_alive() == should_live and pilot.run.lives == 0 and pilot.run.missile_charges == 0,
		"Identical actual hull threat spends only collected charges, then one rank or T1 defeat")
	return {"pair": plan.name, "primary": primary, "start": tier, "schedule": schedule,
		"enemy_seed": pilot.internal_attempt_seed().enemy, "loot_seed": pilot.internal_attempt_seed().loot,
		"initial_secondary_charges": 1, "intercept_far": removed_far, "intercept_wing": removed_wing,
		"intercepted": removed, "heavy_retained": retained_heavy, "collected": collected, "absorbed": absorbed,
		"end": pilot.run.primary_tier, "alive": pilot.run.is_alive()}

func collect(pilot: Pilot, dx: float) -> bool:
	var start := pilot._ship.position
	var before := pilot.run.passive_shields
	pilot._range._add_pickup(State.Pickup.SHIELD, start + Vector2(dx, 0))
	pilot._range.advance_pickups(STEP, pilot.field_rect, start, start)
	var caught := pilot.run.passive_shields > before
	if not caught:
		# Measure the same finite opportunity, then let that original item
		# leave the playfield instead of letting it refill a later empty slot.
		var leave := start + Vector2(125, 0)
		pilot._range.advance_pickups(1.0, pilot.field_rect, leave, leave)
	return caught

func secondary(pilot: Pilot, down: bool) -> void:
	var event := InputEventAction.new()
	event.action = &"secondary_fire"
	event.pressed = down
	if down:
		Input.action_press(event.action)
	else:
		Input.action_release(event.action)
	pilot._unhandled_input(event)

func dispose(pilot: Pilot) -> void:
	for audio: AudioStreamPlayer in pilot.find_children("*", "AudioStreamPlayer", true, false):
		audio.stop()
		audio.stream = null
	pilot.queue_free()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr(label)
