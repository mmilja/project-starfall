extends SceneTree

const Library := preload("res://combat/pressure/dead_colony_trial_library.gd")
const Binding := preload("res://combat/pressure/manifest_encounter.gd")
const Fixture := preload("res://combat/c22_colony_trial_fixture.tscn")
const Fixed := preload("res://combat/c21_manifest_fixture.tscn")
const Vanguard := preload("res://prototype/vanguard.gd")
const Sentinel := preload("res://combat/foundry_sentinel.gd")
const STEP := 1.0 / 60.0
const LEFT := 72.0
const RIGHT := 648.0
var failures := 0


func _initialize() -> void:
	go.call_deferred()


func expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr(message)


func steer(ship: Node2D, target: float, mouse: bool) -> void:
	if mouse:
		var event := InputEventMouseMotion.new()
		event.screen_relative = Vector2(1, 0)
		event.position = ship.get_parent().get_global_transform_with_canvas() * Vector2(target, ship.position.y)
		ship._input(event)
	else:
		Input.action_release("steer_left")
		Input.action_release("steer_right")
		var error := target - ship.position.x
		if absf(error) > 4.6:
			Input.action_press("steer_right" if error > 0 else "steer_left")
	ship._physics_process(STEP)


func named_seeds() -> Dictionary:
	var cases := {}
	for i in 1024:
		var seed := "%016x" % i
		var shape := "/".join(Library.select(seed))
		if not cases.has(shape):
			cases[shape] = seed
	expect(cases.size() == 12 and Library.select("ffffffffffffffff").size() == 3
		and Library.select("bad").is_empty(), "Twelve bounded actual route combinations and repeatable trial selection")
	return cases


func inspect_library(seeds: Dictionary) -> void:
	var source: CombatEncounter = Binding.COLONY
	for shape in seeds:
		var sample := Library.compile(seeds[shape])
		expect(sample.ok, "Recompute all selected actual packet prices: " + shape)
		if not sample.ok:
			printerr(sample.reason)
			continue
		var staged: CombatEncounter = sample.encounter
		expect(sample.total_q == 266 and sample.receipts[0].variant == "approach"
			and sample.receipts[2].variant == "broken_conveyor" and sample.receipts[2].start_q == 98
			and sample.receipts[4].variant == "relay_gantry" and sample.receipts[4].start_q == 156
			and sample.receipts[-1].variant == "foundry_sentinel" and staged.waves[-1].terminal_encounter == source.waves[-1].terminal_encounter,
			"Intro, target gate thresholds and same boss")
		var tagged := false
		for reward in staged.rewards:
			if reward.unlock_id == &"rail_capacitor":
				tagged = true
		expect(tagged and staged.clear_conditions[1].required_carriers == [&"p01_rook_carrier"],
			"Actual salvage remains both reachable and required")
		var choices: Array = sample.trial_variants
		var carrier_route := staged.waves[1].spawns[0].route_id
		expect(String(carrier_route).contains("mirror") == (choices[0] == "mirror"), "Real carrier flank changes")
		var loading_route := staged.waves[3].spawns[0].route_id
		expect(String(loading_route).contains("eastbound") == (choices[1] == "eastbound_pass"), "Real Wraith pass reverses")
		var furnace_rail := staged.waves[5].rails[0]
		expect(is_equal_approx(furnace_rail.escape_x, 150.0 if choices[2] == "mirror" else 570.0),
			"Real mirror moves rail safe side; stock and priority variant retain original rail")
	expect(Binding.COLONY.waves[1].id == &"salvage_line" and Binding.COLONY.waves[5].rails[0].escape_x == 570,
		"Original wave and rail data remain unchanged")


func make_trial(seed: String):
	return (Fixed if seed.is_empty() else Fixture).instantiate()


func observe_pressure(_scene, _wave: int, _age: float, _threat_count: int, _tick: int) -> void:
	pass


func fly(seed: String, mouse: bool, controlled: bool) -> Dictionary:
	var scene = make_trial(seed)
	if not seed.is_empty():
		scene.core_manifest_trial_seed = seed
	# Compare the routes with no safety from shield pickups.
	scene.core_passive_shield_cap = 0
	root.add_child(scene)
	scene.set_physics_process(false)
	var ship: Vanguard = scene._ship
	ship.set_physics_process(false)
	var waves = scene._waves
	if waves.budget == null:
		expect(false, "C22 fixture did not bind: " + String(waves.validation_errors))
		scene.queue_free()
		await process_frame
		return {"complete": false, "crossings": [], "seconds": 0.0, "quiet": 0.0, "peak": 0, "contacts": 0}
	var crossings := {}
	var active_contacts := [0]
	scene.run.core_damage_accepted.connect(func(_event): active_contacts[0] += 1)
	var peak := 0
	var quiet := 0
	var max_quiet := 0
	var safe_margin := INF
	var gate_clock := {}
	var current_wave := -1
	var boundary_tick := 0.0
	for tick in range(1, 21000):
		var wave: int = waves.wave_index
		if wave != current_wave:
			gate_clock[wave] = scene.run.elapsed_time
			current_wave = wave
			boundary_tick = scene.run.elapsed_time
		if wave >= 6 or not scene.run.is_alive():
			break
		var age: float = scene.run.elapsed_time - boundary_tick
		var target := 120.0
		if not controlled:
			var aim_dist := INF
			for enemy in waves.live_enemies:
				if not waves.can_damage(enemy):
					continue
				var distance: float = absf(ship.position.x - enemy.position.x)
				if enemy.required:
					distance -= 720.0
				if distance < aim_dist:
					aim_dist = distance
					target = clampf(enemy.position.x, LEFT, RIGHT)
		var rail_id := -1
		var rail = null
		var active = waves.current_rail()
		if active != null:
			rail = active
			rail_id = scene.encounter.waves[wave].rails.find(rail)
			target = rail.escape_x
		elif controlled:
			for i in scene.encounter.waves[wave].rails.size():
				var next = scene.encounter.waves[wave].rails[i]
				if age < next.warning_at:
					target = LEFT if next.escape_x > 360.0 else RIGHT
					break
		if controlled:
			for enemy in waves.live_enemies.duplicate():
				# Keep real threats alive through first committed attack where
				# possible, then apply matched test target damage, not player DPS.
				if scene.run.elapsed_time - enemy.started_at > 4.0:
					waves.damage(enemy, 1000)
		else:
			if active == null:
				for bolt in scene._bolts:
					if bolt.position.y > 580 and absf(bolt.position.x - ship.position.x) < 34.0:
						target = clampf(bolt.position.x + (55.0 if bolt.position.x < 360.0 else -55.0), LEFT, RIGHT)
						break
			Input.action_press("primary_fire")
		steer(ship, target, mouse)
		var threat_count: int = int(active != null) + int(not scene._bolts.is_empty())
		for enemy in waves.live_enemies:
			if enemy.visibility >= 1.0 and enemy.position.y >= 0.0 and enemy.position.y <= ship.position.y:
				threat_count += 1
		peak = maxi(peak, threat_count)
		quiet = quiet + 1 if threat_count == 0 else 0
		max_quiet = maxi(max_quiet, quiet)
		observe_pressure(scene, wave, age, threat_count, tick)
		var crossing_key := "%d:%d" % [wave, rail_id]
		if rail != null:
			var key := crossing_key
			if not crossings.has(key):
				crossings[key] = {"start_x": ship.position.x, "arrived": false, "sweeps": 0,
					"contacts_before": active_contacts[0], "contacts_after": active_contacts[0]}
			var trace: Dictionary = crossings[key]
			if not trace.arrived and absf(ship.position.x - rail.escape_x) <= 5.0:
				trace.arrived = true
				trace.margin = rail.active_at() - age
				safe_margin = minf(safe_margin, trace.margin)
			if waves.rail_active(rail):
				trace.sweeps += 1
		scene._physics_process(STEP)
		if rail != null:
			crossings[crossing_key].contacts_after = active_contacts[0]
	Input.action_release("primary_fire")
	Input.action_release("steer_left")
	Input.action_release("steer_right")
	var complete: bool = waves.wave_index == 6 and scene.run.is_alive()
	var result := {"complete": complete,
		"seconds": scene.run.elapsed_time, "quiet": max_quiet * STEP, "peak": peak,
		"crossings": crossings, "margin": safe_margin, "contacts": active_contacts[0],
		"gate_clock": gate_clock, "salvage": scene.run.pending_unlocks.has(&"rail_capacitor"),
		"movement": ship.used_mouse if mouse else ship.used_keyboard}
	if complete:
		for tick in 240:
			scene._physics_process(STEP)
			if scene._terminal != null:
				break
		expect(scene._terminal is Sentinel, "Production Foundry spawns after the exact final threshold")
	scene.queue_free()
	await process_frame
	return result


func go() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	store.profile = store.fresh_profile()
	node_added.connect(func(node: Node) -> void:
		if node is AudioStreamPlayer:
			node.stream = null)
	var cases := named_seeds()
	inspect_library(cases)
	var times: Array[float] = []
	var max_quiet := 0.0
	var worst_margin := INF
	var max_peak := 0
	for shape in cases:
		for mouse in [false, true]:
			var trial := await fly(cases[shape], mouse, true)
			expect(trial.complete and trial.salvage and trial.movement,
				"Controlled actual sortie reaches boss, keeps salvage, uses requested input: %s %s" % [shape, mouse])
			expect(trial.crossings.size() == 5 and trial.margin > 0.25,
				"Five actual marked gaps reachable before each rail: %s %s %s" % [shape, mouse, trial])
			for rail in trial.crossings.values():
				expect(rail.arrived and rail.sweeps > 0 and rail.contacts_before == rail.contacts_after,
					"Marked crossing does not take a hit: %s %s %s" % [shape, mouse, rail])
			times.append(trial.seconds)
			max_quiet = maxf(max_quiet, trial.quiet)
			worst_margin = minf(worst_margin, trial.margin)
			max_peak = maxi(max_peak, trial.peak)
	times.sort()
	print("C22 controlled: %d trials seconds[min/median/max]=%.3f/%.3f/%.3f; mean pressure %.3f BP/s at median, peak proxy %d, max quiet %.3fs, minimum gap margin %.3fs" %
		[times.size(), times.front(), (times[11] + times[12]) * 0.5, times.back(),
		66.5 / ((times[11] + times[12]) * 0.5), max_peak, max_quiet, worst_margin])
	for mouse in [false, true]:
		var fixed := await fly("", mouse, false)
		var varied := await fly(cases["mirror/eastbound_pass/mirror"], mouse, false)
		expect(fixed.complete and varied.complete and fixed.salvage and varied.salvage,
			"Both real stock routes reach the existing boss and preserve salvage without shields")
		print("C22 actual stock pilot %s fixed %s %.3fs peak %d quiet %.3fs contacts %d; mirrored %s %.3fs peak %d quiet %.3fs contacts %d" %
			["mouse" if mouse else "keyboard", fixed.complete, fixed.seconds, fixed.peak, fixed.quiet,
			fixed.contacts, varied.complete, varied.seconds, varied.peak, varied.quiet, varied.contacts])
	if failures == 0:
		print("C22 candidate qualification: 12 actual compositions across 24 timed-crossing sorties verified; no public selection")
	quit(failures)
