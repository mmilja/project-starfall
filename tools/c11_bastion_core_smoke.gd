extends SceneTree

const STEP := 1.0 / 60.0
const Fixture := preload("res://combat/c11_bastion_fixture.tscn")
const Case := preload("res://combat/c11_bastion_fixture.gd")
const Bastion := preload("res://combat/command_bastion.gd")
const State := preload("res://combat/run_state.gd")
const Terminal := preload("res://combat/terminal_encounter.gd")

var failures := 0
var scene: Case


func _initialize() -> void:
	verify.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr(message)


func release() -> void:
	for action in [&"steer_left", &"steer_right", &"primary_fire", &"secondary_fire"]:
		Input.action_release(action)


func steer(ship: Node2D, target: float, mouse: bool) -> void:
	var delta := target - ship.position.x
	if mouse:
		var event := InputEventMouseMotion.new()
		event.screen_relative = Vector2(1, 0)
		event.position = ship.get_parent().get_global_transform_with_canvas() * Vector2(target, ship.position.y)
		ship._input(event)
	else:
		Input.action_release("steer_left")
		Input.action_release("steer_right")
		if absf(delta) > 4.6:
			Input.action_press("steer_right" if delta > 0 else "steer_left")
	ship._physics_process(STEP)


func step(target: float, firing: bool, mouse: bool) -> void:
	steer(scene._ship, target, mouse)
	if firing and absf(scene._ship.position.x - target) < 6.0:
		Input.action_press("primary_fire")
	else:
		Input.action_release("primary_fire")
	scene._physics_process(STEP)


func offer(kind: State.Pickup) -> void:
	var position := scene.to_local(scene._ship.global_position)
	scene._range._add_pickup(kind, position)
	scene._range.advance_pickups(STEP, scene.field_rect, position, position)


func prepare(gear: String, core: bool, narrow: bool, tier: int, charges: int, fixed: bool) -> void:
	release()
	scene.comparison_primary = gear
	scene.core_survival_fixture = core
	scene.short_first_window = narrow
	scene.retry()
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	check(scene.run.uses_core_rules() and scene._cannon.module_id == gear
		and scene._cannon.deep_profile_enabled and scene.run.primary_tier_cap == 10, "Matched profile and rule launch")
	if fixed:
		scene.run.primary_tier = tier
		scene.run.missile_charges = 0
		scene._waves.wave_index = scene.encounter.waves.size() - 1
		scene._waves._begin_wave()
	for _i in charges:
		offer(State.Pickup.SHIELD)
	check(scene.run.passive_shields == charges and not "shield_energy" in scene.run, "Held charges are actual pickups, no Legacy battery in control")


func boss_trace(mouse: bool, challenge := "dodge") -> Dictionary:
	var contacts: Array[Dictionary] = []
	var on_core := func(event: Dictionary): contacts.append(event)
	scene.run.core_damage_accepted.connect(on_core)
	for _i in 220:
		if scene._terminal != null:
			break
		step(360, false, mouse)
	var boss := scene._terminal as Bastion
	if boss == null:
		check(false, "Terminal must be produced by actual WaveDirector")
		scene.run.core_damage_accepted.disconnect(on_core)
		return {"won": false}
	var start_tier := scene.run.primary_tier
	var start_shields := scene.run.passive_shields
	var attacks: Array[String] = []
	var on_bolt := func(_a, _b): attacks.append(Bastion.NAMES[boss.cycle])
	var on_curve := func(_a): attacks.append(Bastion.NAMES[boss.cycle])
	boss.bolt_launched.connect(on_bolt)
	boss.curve_launched.connect(on_curve)
	var openings: Array[int] = []
	var first_open := -1
	var tick := -1
	var previous_open := false
	var recovery := false
	var previous_hp: int = boss.hp[0]
	var crossing_distance := 0.0
	var old_x := float(scene._ship.position.x)
	for i in 2700:
		tick = i
		var open := boss.exposed(0)
		if open and not previous_open:
			if first_open < 0:
				first_open = i
			openings.append(0)
		var aim := 360.0
		# Deliberately enter the real first ambush bolt, then read the normal
		# center opening. No injected enemy hit or altered projectile clock.
		if challenge != "dodge" and contacts.is_empty() and boss._completed_cycles == 0 and boss.elapsed < 2.8:
			aim = 300.0
		step(aim, open and aim == 360.0, mouse)
		crossing_distance += absf(float(scene._ship.position.x) - old_x)
		old_x = float(scene._ship.position.x)
		if boss.hp[0] < previous_hp and not openings.is_empty():
			openings[-1] += previous_hp - int(boss.hp[0])
		previous_hp = boss.hp[0]
		previous_open = open
		if challenge == "recovery" and not recovery and not contacts.is_empty() and scene.run.is_alive():
			var before := scene.run.primary_tier
			offer(State.Pickup.WEAPON)
			recovery = scene.run.primary_tier == before + 1
		if not scene.run.is_alive() or boss.outcome != Terminal.Outcome.FIGHTING:
			break
	scene.run.core_damage_accepted.disconnect(on_core)
	boss.bolt_launched.disconnect(on_bolt)
	boss.curve_launched.disconnect(on_curve)
	release()
	var affordable := boss.outcome in [Terminal.Outcome.OFFER, Terminal.Outcome.VICTORY]
	return {"won": affordable, "at": tick, "first_open": first_open, "attack_families": attacks,
		"open_damage": openings, "parts": boss.hp.slice(1, 4), "entry_tier": start_tier,
		"end_tier": scene.run.primary_tier, "shield_start": start_shields,
		"shield_end": scene.run.passive_shields, "contacts": contacts, "recovery": recovery,
		"crossing_distance": snappedf(crossing_distance, 0.1)}


func natural_route(mouse: bool, gear: String, core: bool) -> Dictionary:
	prepare(gear, core, false, 0, 0, false)
	# Fair fixed starting power for Core and Legacy; no GF06 experimental
	# floor, authored rank grant, shield drop or adaptive token is added here.
	scene.run.primary_tier = 3
	var launch := InputEventAction.new()
	launch.action = &"secondary_fire"
	launch.pressed = true
	scene._unhandled_input(launch)
	check(scene.run.missile_charges == 1, "The natural route spends an actual missile before its existing refill")
	var clears: Array[int] = []
	for _i in 4200:
		var wave: int = scene._waves.wave_index
		if wave >= 3 or not scene.run.is_alive():
			break
		var age: float = scene.run.elapsed_time - scene._waves._wave_started_at
		var aim := 360.0
		var firing := false
		match wave:
			0:
				aim = 430.0
			1:
				aim = 570.0
				if age >= 4.5:
					for id: StringName in [&"beacon_bastion", &"outer_signal", &"outer_first", &"outer_second"]:
						var target = scene._waves._member(id, scene.run.elapsed_time)
						if target != null:
							aim = target.position.x
							firing = true
							break
			2:
				if age >= 7.85 and age < 9.0:
					aim = 216.0
					firing = true
		step(aim, firing, mouse)
		if scene._waves.wave_index != wave:
			clears.append(scene.run.primary_tier)
	var pre := scene.run.primary_tier
	var ammo := scene.run.missile_charges
	var entry_time := scene.run.elapsed_time
	var result := boss_trace(mouse) if scene.run.is_alive() and scene._waves.wave_index == 3 else {"won": false}
	return {"real_wave_clears": clears, "entry_rank": pre, "entry_ammo": ammo, "route_seconds": entry_time, "boss": result}


func verify() -> void:
	root.size = Vector2i(720, 960)
	scene = Fixture.instantiate() as Case
	var store := root.get_node("LocalProfile")
	var profile_before: Dictionary = store.profile.duplicate(true)
	root.add_child(scene)
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	check(scene._waves.validation_errors.is_empty(), "Real Final Armada resources are valid")
	# Common ranks, both primaries, two actual input paths, matched gear,
	# zero secondary and zero shields. S2 stresses the same terminal with an
	# intended contact. Fixed outcome rows are independent of natural-route loot.
	for gear in ["pulse_cannon", "plasma_spreader"]:
		for mouse in [false, true]:
			for rank in [1, 3, 6, 8, 10]:
				var traces := {}
				for mode in ["core_repeat", "core", "short_first", "stack"]:
					prepare(gear, true, mode == "short_first", rank, 2 if mode == "stack" else 0, true)
					var trace := boss_trace(mouse, "tank" if mode == "stack" else "dodge")
					traces[mode] = trace
					print("C11 fixed ", JSON.stringify({"gear": gear, "mouse": mouse, "rank": rank, "mode": mode, "trace": trace}))
					check(trace.won and trace.parts.size() == 3 and not trace.attack_families.is_empty()
						and trace.open_damage.reduce(func(total, dealt): return total + dealt, 0) == 24,
						"Actual boss is clearable and real core damage is accounted for: %s %d %s" % [gear, rank, mode])
					# Off-axis collateral is an observed outcome, not a harness
					# failure. Preserve and compare assembly HP separately.
					if mode == "stack":
						check(trace.contacts.size() == 1 and trace.contacts[0].absorbed and trace.shield_end == 1 and trace.end_tier == rank,
							"Actual aimed Ambush bolt uses one charge, not life or rank")
					else:
						check(trace.contacts.is_empty() and trace.entry_tier == trace.end_tier, "No-charge dodge route remains viable")
				check(traces.core_repeat.open_damage == traces.core.open_damage and traces.core_repeat.at == traces.core.at
					and traces.core_repeat.parts == traces.core.parts and traces.core_repeat.attack_families == traces.core.attack_families,
					"Repeated no-contact Core baseline changes no boss timing, damage, parts or actual attacks")
			prepare(gear, true, false, 3, 0, true)
			var recovery := boss_trace(mouse, "recovery")
			print("C11 injected-recovery-control ", JSON.stringify({"gear": gear, "mouse": mouse, "trace": recovery}))
			check(recovery.contacts.size() == 1 and recovery.contacts[0].before == 3 and recovery.contacts[0].after == 2
				and recovery.recovery and recovery.won and recovery.end_tier == 3,
				"Real boss hull damage loses a rank; separate actual pickup collision restores one")
			for core in [false, true]:
				var result := natural_route(mouse, gear, core)
				print("C11 natural ", JSON.stringify({"gear": gear, "mouse": mouse, "core": core, "trace": result}))
				check(result.real_wave_clears.size() == 3 and result.entry_ammo == 2 and result.boss.won,
					"Actual authored natural route and original refill survive")
	check(store.profile == profile_before, "No fixture rewards or settings are published to the profile")
	for player: AudioStreamPlayer in scene.find_children("*", "AudioStreamPlayer", true, false):
		player.stop()
	scene.queue_free()
	await process_frame
	print("C11 matched Bastion comparison failures: ", failures)
	quit(0 if failures == 0 else 1)
