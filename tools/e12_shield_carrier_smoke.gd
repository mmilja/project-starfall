extends "e09_utility_progression_smoke.gd"

func carrier(path: String) -> Sortie:
	var scene := Fixture.instantiate() as Sortie
	scene.deep_weapon_pilot = true
	check(scene.configure_utility_comparison(Utility.SHIELD, path, "pulse_cannon"), "Named Core shield-carrier loaner")
	for audio in scene.find_children("*", "AudioStreamPlayer", true, false):
		audio.stream = null
	root.add_child(scene)
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	return scene

func move_input(scene: Sortie, mouse: bool) -> void:
	var start := scene._ship.position
	if mouse:
		var motion := InputEventMouseMotion.new()
		motion.position = start + Vector2(30, 0)
		motion.screen_relative = Vector2(30, 0)
		scene._ship._input(motion)
	else:
		Input.action_press("steer_right")
	scene._ship._physics_process(STEP)
	Input.action_release("steer_right")
	check(scene._ship.position.x > start.x and is_equal_approx(scene._ship.position.y,start.y), "Normal real keyboard or mouse steering stays unchanged")

func accepted_hit(scene: Sortie) -> void:
	scene.run.advance(1.0)
	scene._launch_terminal_bolt(scene._ship.position, Vector2.DOWN)
	scene._physics_process(STEP)

func verify() -> void:
	for path in ["A", "B"]:
		for mouse in [false, true]:
			var scene := carrier(path)
			var cap := 4 if path == "A" else 3
			check(scene.run.passive_shields == 0 and scene.run.passive_shield_cap == 3 and scene.run.shield_energy == 0.0, "Stock cap, zero shield and no battery at R1")
			for i in 2:
				collect(scene, State.Pickup.SHIELD, 20.0)
			check(scene.run.passive_shields == 2, "Two actual physical pickup contacts")
			earn(scene)
			check(scene.run.passive_shields == 2 and scene.run.passive_shield_cap == cap, "Proof unlock opens empty reserve, no free charge")
			move_input(scene, mouse)
			collect(scene, State.Pickup.SHIELD, 33.0)
			check(scene.run.passive_shields == (2 if path == "A" else 3), "Only B reaches one farther physical shield")
			while scene.run.passive_shields < cap:
				collect(scene, State.Pickup.SHIELD, 20.0)
			var score_before: int = scene.run.score
			collect(scene, State.Pickup.SHIELD, 20.0)
			check(scene._range._pickups.size() == 1 and scene.run.passive_shields == cap
				and scene.run.score == score_before and scene.run.shield_energy == 0.0,
				"Overcap retains the same item, no score or recharge")
			var item = scene._range._pickups[0]
			scene.run.primary_tier = 10
			Input.action_press("active_shield")
			accepted_hit(scene)
			check(scene.run.primary_tier == 10 and scene.run.passive_shields == cap and scene._range._pickups.is_empty()
				and item.kind == State.Pickup.SHIELD and scene._reflected.is_empty(),
				"Actual first hull hit spends one before collecting existing falling overcap item")
			for i in cap:
				accepted_hit(scene)
				check(scene.run.passive_shields == cap - i - 1 and scene.run.primary_tier == 10,
					"Exactly one stored shield spends before tier damage")
			accepted_hit(scene)
			check(scene.run.primary_tier == 9 and scene.run.passive_shields == 0 and scene.run.shield_energy == 0.0,
				"Accepted unshielded hit changes only normal primary tier")
			scene.run.primary_tier = 1
			collect(scene, State.Pickup.SHIELD, 20.0)
			accepted_hit(scene)
			check(scene.run.is_alive() and scene.run.primary_tier == 1 and scene.run.passive_shields == 0,
				"Actual T1 shield absorbs one ordinary accepted hit")
			scene._range._add_pickup(State.Pickup.SHIELD, scene._ship.position)
			accepted_hit(scene)
			Input.action_release("active_shield")
			check(not scene.run.is_alive() and scene.run.passive_shields == 0 and scene.run.primary_tier == 1,
				"Fatal unshielded T1 hit beats actual co-located pickup")
			scene.retry()
			scene._ship.set_physics_process(false)
			check(scene.run.primary_tier == 3 and scene.run.passive_shields == 0 and scene.run.passive_shield_cap == 3
				and scene._utility.rank == 1 and scene.run.shield_energy == 0.0,
				"Actual Retry clears empty/filled reserve and restarts at stock")
			scene.queue_free()
			await process_frame
	var legacy := mount(Utility.RIG, "A", false)
	check(not legacy.run.uses_core_rules() and legacy.run.shield_energy == 100.0 and legacy.run.passive_shield_cap == 0,
		"Legacy recharge setup and current active rules remain exact")
	legacy.queue_free()
	await process_frame
	if failures == 0:
		print("E12 finite shield verified: empty reserve versus reach, both inputs, cap/same-step pickup, T10/T1/fatal and Retry")
	quit(int(failures > 0))
