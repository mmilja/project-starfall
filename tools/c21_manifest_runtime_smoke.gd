extends SceneTree

const Assembly := preload("res://combat/pressure/manifest_encounter.gd")
const Catalog := preload("res://combat/encounters/encounter_catalog.gd")
const Reference := preload("res://combat/pressure/authored_reference.gd")
const Pricing := preload("res://combat/pressure/quarter_pricing.gd")
const Director := preload("res://combat/wave_director.gd")
const Terminal := preload("res://combat/terminal_encounter.gd")
const Fixture := preload("res://combat/c21_manifest_fixture.tscn")
const DirectFixture := preload("res://combat/sortie.tscn")
const Warden := preload("res://combat/warden_encounter.tscn")
const CourierFixture := preload("res://combat/encounters/courier_reinforcement_fixture.tres")
const STEP := 1.0 / 60.0
var failures := 0


func _initialize() -> void:
	go.call_deferred()


func expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		printerr(message)


func proof_catalog() -> void:
	var compiled := Assembly.authored_colony()
	expect(compiled.ok, "Compile actual Dead Colony catalog")
	if not compiled.ok:
		printerr(compiled.reason)
		return
	var source: CombatEncounter = Assembly.COLONY
	var built: CombatEncounter = compiled.encounter
	expect(built != source and built.waves[2].id == &"p02_broken_conveyor"
		and source.waves[2].id == &"broken_conveyor" and built.waves[4].spawns[0] != source.waves[4].spawns[0],
		"Source unchanged and packet-local waves and actors namespaced")
	expect(built.waves[2].rails[0] != source.waves[2].rails[0]
		and compiled.receipts[2].start_q == 98 and compiled.receipts[4].start_q == 156
		and compiled.receipts[-1].start_q == 266, "Exact fixed anchors and isolated rail copy")
	var rows: Array[Dictionary] = []
	for receipt in compiled.receipts:
		var row: Dictionary = receipt.duplicate()
		row.base_q = row.debit_q
		row.edge_q = 0
		rows.append(row)
	var plan := {"ok": true, "version": Assembly.Planner.VERSION, "pricing_version": Pricing.VERSION,
		"mode": "internal", "field": "classic", "total_q": 266, "packets": rows}
	var gates := {"broken_conveyor": 98, "relay_gantry": 156}
	rows[2].edge_q = 1
	expect(not Assembly.assemble(source, plan, gates, "foundry_sentinel").ok, "Paid overlap cannot silently cross C21 boundary")
	rows[2].edge_q = 0
	rows[2].debit_q += 1
	expect(not Assembly.assemble(source, plan, gates, "foundry_sentinel").ok, "Source-price mismatch fails")
	rows[2].debit_q -= 1
	gates.broken_conveyor += 1
	expect(not Assembly.assemble(source, plan, gates, "foundry_sentinel").ok, "Wrong mandatory anchor fails")


func branches() -> void:
	# Production courier resources through existing WaveDirector (no alternate
	# spawner). A short internal test assembly binds its actual first packet.
	var catalog := Catalog.new(CourierFixture)
	var wave: WaveDefinition = CourierFixture.waves[0]
	var facts := Reference.wave_facts(wave, catalog)
	var cost: int = Pricing.price(facts.rows, facts.links).total
	var boss := String(CourierFixture.waves[-1].id)
	var manifest := {"ok": true, "version": Assembly.Planner.VERSION,
		"pricing_version": Pricing.VERSION, "mode": "internal", "field": "classic", "total_q": cost,
		"packets": [{"id": "courier", "variant": String(wave.id), "kind": "gate",
			"base_q": cost, "start_q": 0, "end_q": cost, "debit_q": cost},
			{"id": "boss", "variant": boss, "kind": "terminal", "start_q": cost, "end_q": cost, "debit_q": 0}]}
	var compiled := Assembly.assemble(CourierFixture, manifest, {String(wave.id): 0}, boss)
	expect(compiled.ok, "Assemble real reinforcement references")
	if not compiled.ok:
		printerr(compiled.reason)
		return
	var drive := Director.new(compiled.encounter)
	drive.bind_internal_budget(compiled.receipts, compiled.total_q, func() -> bool: return true)
	for late in [false, true]:
		drive.reset()
		var reinforcements := {}
		for tick in range(1, 1500):
			drive.advance(tick * STEP)
			for actor in drive.live_enemies.duplicate():
				if actor.spawn.id in [&"p00_running_orders_port", &"p00_running_orders_starboard"]:
					reinforcements[actor.spawn.id] = true
				var courier: bool = actor.spawn.id == &"p00_running_orders_courier"
				if not late or not courier or tick > 580:
					drive.damage(actor, 1000)
			drive.resolve_specials()
			drive.resolve_clear()
			if drive.wave_index > 0:
				break
		expect(drive.wave_index == 1 and drive.budget.resolved_q == cost
			and drive.budget.events()[1].event == "settle", "Both real branch outcomes settle same reserve exactly")
		expect(reinforcements.size() == (2 if late else 0), "Courier canceled before or actual pair spawns after commitment")


func setup():
	var scene = Fixture.instantiate()
	for child in scene.find_children("*", "AudioStreamPlayer", true, false):
		child.stream = null
	root.add_child(scene)
	if is_instance_valid(scene._rail_audio):
		scene._rail_audio.stream = null
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	return scene


func actual_route() -> void:
	var scene = setup()
	var drive: Director = scene._waves
	expect(scene.run.uses_core_rules() and drive.budget != null and drive.validation_errors.is_empty(),
		"Actual no-bank Sortie joins guarded budget director")
	if drive.budget == null:
		scene.queue_free()
		return
	var budget = drive.budget
	expect(budget.active == 0 and budget.resolved_q == 0 and budget.committed_q == 45,
		"First live packet commits but does not settle on reset")
	# Let the core stock fire actually kill opening actors, then drive
	# intended kill timing through production damage for exact boundary stimuli.
	var first_scene_tick := -1
	var saw_rail := false
	var saw_pending_tail := false
	var injected := false
	for tick in range(1, 12000):
		var x := 120.0
		if drive.wave_index == 2:
			x = 550.0
		elif drive.wave_index == 5:
			x = 570.0
		scene._ship.position.x = x
		if drive.wave_index == 0 and tick < 30:
			scene._ship.position.x = 286.0
			Input.action_press("primary_fire")
		else:
			Input.action_release("primary_fire")
		if drive.wave_index == 0 and not injected and drive._next_spawn == drive._spawns.size():
			# Actual production hostile bolt on a safe side; it must persist
			# until swept out of bounds, not disappear at the attempted clear.
			scene._launch_terminal_bolt(Vector2(650, 400), Vector2.DOWN)
			injected = true
		if tick >= 30:
			for actor in drive.live_enemies.duplicate():
				drive.damage(actor, 1000)
		scene._physics_process(STEP)
		if injected and drive.wave_index == 0 and drive.clear_blockers().is_empty() and not scene._bolts.is_empty():
			saw_pending_tail = true
			expect(budget.resolved_q == 0, "Live hostile projectile delays budget settlement")
		if drive.wave_index == 2 and drive.current_rail() != null:
			saw_rail = true
			expect(budget.resolved_q == 98, "Rail gate paid after first threshold; not settled during warning/attack")
		if scene._terminal != null:
			first_scene_tick = tick
			break
		if not scene.run.is_alive():
			printerr("Unexpected death in live route at wave %d / %d" % [drive.wave_index, tick])
			break
	Input.action_release("primary_fire")
	print("C21 trace: tail=%s rail=%s boss_tick=%s resolved=%s committed=%s wave=%s" % [saw_pending_tail, saw_rail, first_scene_tick, budget.resolved_q, budget.committed_q, drive.wave_index])
	if first_scene_tick < 0:
		print("Stuck: t=%f started=%f bolts=%d actors=%d next=%d/%d hazard=%s" % [scene.run.elapsed_time, drive._wave_started_at, scene._bolts.size(), drive.clear_blockers().size(), drive._next_spawn, drive._spawns.size(), drive._pending_authored_hazard()])
	expect(saw_pending_tail and saw_rail and first_scene_tick > 0 and budget.resolved_q == 266 and budget.committed_q == 266
		and drive.wave_index == 6, "Real projectile/rail tails preserved through fixed thresholds to actual boss")
	if scene._terminal != null:
		var boss: Terminal = scene._terminal

		for tick in 600:
			scene._ship.position.x = 120.0
			if boss.exposed(0):
				var center := boss.target_center(0)
				boss.hit_target(center + Vector2.DOWN * 60, center, 99)
			scene._physics_process(STEP)
			if boss.outcome != Terminal.Outcome.FIGHTING:
				break
		expect(budget.ended and not budget.failed and budget.events()[-1].kind == "terminal"
			and budget.events()[-1].event == "settle", "Actual boss settles once after accepted terminal clear")
		var recorded: int = budget.events().size()
		drive.resolve_clear(true)
		expect(budget.events().size() == recorded, "Repeat terminal clearance cannot duplicate receipt")
	scene.retry()
	scene._ship.set_physics_process(false)
	expect(budget.events().size() == 1 and budget.resolved_q == 0 and budget.active == 0,
		"Retry rebuilds attempt ledger for fixed control")
	scene.run.primary_tier = 1
	scene._launch_terminal_bolt(scene._ship.position, Vector2.DOWN)
	scene._physics_process(STEP)
	expect(not scene.run.is_alive() and budget.failed and budget.resolved_q == 0 and budget.events()[-1].event == "loss",
		"Real fatal projectile freezes current debit and cannot advance")
	scene.queue_free()
	await process_frame


func go() -> void:
	# Dynamic boss children enter before their parent _ready plays a cue.
	node_added.connect(func(node: Node) -> void:
		if node is AudioStreamPlayer:
			node.stream = null)
	proof_catalog()
	branches()
	await actual_route()
	var base = DirectFixture.instantiate()
	for child in base.find_children("*", "AudioStreamPlayer", true, false):
		child.stream = null
	root.add_child(base)
	expect(base._waves.budget == null and base.run.uses_core_rules(), "Ordinary Core entry cannot opt into a guarded budget")
	var store := root.get_node("LocalProfile")
	var baseline: Dictionary = store.profile.duplicate(true)
	base.set_physics_process(false)
	base._ship.set_physics_process(false)
	var boss := Warden.instantiate() as Terminal
	boss.ship = base._ship
	boss.run = base.run
	base.add_child(boss)
	boss.set_physics_process(false)
	base._terminal = boss
	boss.salvage_confirmed.connect(base._show_victory)
	boss.damage_part(0, boss.hp[0])
	base._physics_process(STEP)
	expect(boss.outcome == Terminal.Outcome.OFFER and not boss.survivors.is_empty(), "Actual direct unqualified clear offers diagnostic salvage")
	if not boss.survivors.is_empty():boss.confirm_salvage(boss.survivors[0])
	expect(boss.outcome == Terminal.Outcome.VICTORY and base._unbanked_result_shown and not base._victory_saved and not base.get_node("%SaveRetry").visible and not base.get_node("%NextSector").visible and store.profile==baseline, "Direct unqualified terminal victory cannot save recovery or advance campaign")
	expect(not root.get_node("LaunchContext").has_method("launch"), "No old generic launch entry")
	base.queue_free()
	await process_frame
	if failures == 0:
		print("C21 budget verified: real rail and projectile tails, both courier outcomes, 98/156/266 gates, boss, fatal and Retry")
	quit(failures)
