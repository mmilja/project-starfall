extends SceneTree

const State := preload("res://combat/run_state.gd")
const Utility := preload("res://combat/utility_progression.gd")
const Fixture := preload("res://combat/c02_passive_shield_fixture.tscn")
const Sortie := preload("res://combat/sortie.gd")
const Vanguard := preload("res://prototype/vanguard.gd")
const STEP := 1.0 / 60.0
var failures := 0

func _initialize() -> void:
	verify.call_deferred()

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		printerr(label)

func mount(module: String, path: String, core := true) -> Sortie:
	var scene := Fixture.instantiate() as Sortie
	scene.core_survival_fixture = core
	check(scene.configure_utility_comparison(module, path) == core, "Candidate scoped to reviewed Core fixture")
	for audio in scene.find_children("*", "AudioStreamPlayer", true, false):
		audio.stream = null
	root.add_child(scene)
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	return scene

func earn(scene: Sortie, late := false) -> void:
	var now := 0.0
	for tick in 4500:
		now += 0.05
		scene._waves.advance(now)
		scene._threats.advance(scene._waves.live_enemies, now, scene._ship.position, scene._ship.position)
		scene._bolts.clear()
		for enemy in scene._waves.live_enemies.duplicate():
			var priority: bool = enemy.spawn.id in [&"center_right", &"shield_rook"]
			if not late or not priority or now >= enemy.started_at + enemy.spawn.attack_at_seconds + .01:
				scene._waves.damage(enemy, enemy.health)
		scene._waves.resolve_clear()
		scene._settle_tier_progression()
		if scene._waves.wave_index >= 9:
			break
	check(scene._waves.wave_index >= 9 and scene._utility.rank == (3 if late else 5),
		"Actual authored clear and priority events; late proofs stay optional (wave %d rank %d)" % [scene._waves.wave_index, scene._utility.rank])

func collect(scene: Sortie, kind: int, distance: float) -> void:
	scene._range._pickups.clear()
	scene._range._add_pickup(kind, scene._ship.position + Vector2(distance, 0.0))
	scene._range.advance_pickups(STEP, scene.field_rect, scene._ship.position, scene._ship.position)

func move_one(scene: Sortie, mouse: bool) -> float:
	var ship := scene._ship
	ship.reset_to_center()
	var start := ship.position
	if mouse:
		var motion := InputEventMouseMotion.new()
		motion.position = start + Vector2(220, 0)
		motion.screen_relative = Vector2(220, 0)
		ship._input(motion)
	else:
		Input.action_press("steer_right")
	ship._physics_process(STEP)
	Input.action_release("steer_right")
	check(is_equal_approx(start.y, ship.position.y) and is_zero_approx(ship.rotation), "Actual input movement remains flat")
	return ship.position.x - start.x

func toggle(scene: Sortie) -> void:
	var event := InputEventAction.new()
	event.action = &"primary_fire"
	event.pressed = true
	scene._unhandled_input(event)
	event = InputEventAction.new()
	event.action = &"primary_fire"
	event.pressed = false
	scene._unhandled_input(event)

func verify() -> void:
	for path in ["A", "B"]:
		var rig := mount(Utility.RIG, path)
		check(rig._utility.rank == 1 and rig.run.passive_shields == 0, "Stock utility starts R1 and no shield")
		rig.run.primary_tier = 2
		collect(rig, State.Pickup.WEAPON, 33.0)
		check(rig.run.primary_tier == 2, "Rank1 does not extend actual pickup")
		earn(rig)
		var snap := rig._utility.snapshot()
		check(snap.is_read_only() and snap.rank == 5 and snap.path == path and rig.run.primary_tier == 2,
			"Utility proofs never change primary tier")
		collect(rig, State.Pickup.WEAPON, 33.0)
		check(rig.run.primary_tier == (3 if path == "A" else 2), "Real R5 weapon reach only on Recovery path")
		rig.run.missile_charges = 0
		collect(rig, State.Pickup.MISSILE, 33.0)
		check(rig.run.missile_charges == (1 if path == "B" else 0), "Real R5 missile reach only on Supply path")
		var before := rig.run.score
		collect(rig, State.Pickup.SCORE, 33.0)
		check(rig.run.score - before == (State.SCORE_PICKUP_POINTS if path == "B" else 0), "Real R5 score item reach only on Supply path")
		collect(rig, State.Pickup.SHIELD, 33.0)
		check(rig.run.passive_shields == 0, "No shield radius improvement")
		collect(rig, State.Pickup.SHIELD, 20.0)
		check(rig.run.passive_shields == 1 and rig.run.shield_energy == 0.0, "Stock physical passive shield remains independent")
		rig.retry()
		rig._ship.set_physics_process(false)
		check(rig._utility.rank == 1 and rig._utility.snapshot().path == path and rig.run.passive_shields == 0 and rig.run.primary_tier == 3,
			"Real Retry resets run-only ranks, stock and power")
		rig.queue_free()
		await process_frame
	var late := mount(Utility.RIG, "A")
	earn(late, true)
	late.queue_free()
	await process_frame
	for path in ["A", "B"]:
		var engine := mount(Utility.ENGINE, path)
		var stock := engine._ship._speed * STEP
		check(is_equal_approx(move_one(engine, false), stock * 1.25), "Real R1 engine retains 25% stock speed")
		earn(engine)
		for mouse in [false, true]:
			var full := 1.35 if path == "A" else 1.32
			var active := full if path == "A" else 1.10
			check(is_equal_approx(move_one(engine, mouse), stock * full), "Full straight movement with actual keyboard/mouse")
			Input.action_press("primary_fire")
			check(is_equal_approx(move_one(engine, mouse), stock * active), "Actual Hold firing intent selects speed without curve")
			Input.action_release("primary_fire")
			check(is_equal_approx(move_one(engine, mouse), stock * full), "Actual release restores immediate full cap")
			engine._cannon.set_fire_mode("Toggle")
			toggle(engine)
			check(is_equal_approx(move_one(engine, mouse), stock * active), "Actual Toggle firing intent selects speed")
			toggle(engine)
			check(is_equal_approx(move_one(engine, mouse), stock * full), "Toggle off restores immediate full cap")
			engine._cannon.set_fire_mode("Hold")
		check(engine.run.passive_shields == 0 and engine.run.shield_energy == 0.0
			and engine._utility.reach_bonus(State.Pickup.WEAPON) == 0.0, "No active shield or pickup change in Engine")
		engine.queue_free()
		await process_frame
	var legacy := mount(Utility.RIG, "A", false)
	check(not legacy.run.uses_core_rules() and legacy.run.shield_energy == 100.0 and legacy._range.utility_pickup_candidate == null,
		"Legacy inventory, rechargeable shield and range are not adapted")
	legacy.queue_free()
	await process_frame
	var fatal := mount(Utility.RIG, "A")
	fatal._waves.wave_cleared.emit(0)
	fatal.run.primary_tier = 1
	fatal._launch_terminal_bolt(fatal._ship.position, Vector2.DOWN)
	fatal._physics_process(STEP)
	check(not fatal.run.is_alive() and fatal._utility.rank == 1, "Actual fatal step discards queued utility proof")
	fatal.queue_free()
	await process_frame
	if failures == 0:
		print("E09 utility verified: actual authored rank proofs, physical pickup radii, straight keyboard/mouse Hold/Toggle and Legacy separation")
	quit(int(failures > 0))
