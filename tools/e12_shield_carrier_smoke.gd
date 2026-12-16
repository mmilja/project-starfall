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
	check(not Utility.new().configure(Utility.SHIELD,"A"),"Obsolete fourth slot path rejected")
	for path in ["B"]:
		for mouse in [false, true]:
			var scene := carrier(path)
			var cap := 3
			check(scene.run.passive_shields == 0 and scene.run.passive_shield_cap == 3 and not "shield_energy" in scene.run, "Stock cap, zero shield and no battery at R1")
			for i in 2:
				collect(scene, State.Pickup.SHIELD, 20.0)
			check(scene.run.passive_shields == 2, "Two actual physical pickup contacts")
			earn(scene)
			check(scene.run.passive_shields == 2 and scene.run.passive_shield_cap == cap, "Shield reach proof never adds a charge or a fourth slot")
			move_input(scene, mouse)
			collect(scene, State.Pickup.SHIELD, 33.0)
			check(scene.run.passive_shields == 3, "B reaches one farther physical shield")
			while scene.run.passive_shields < cap:
				collect(scene, State.Pickup.SHIELD, 20.0)
			var score_before: int = scene.run.score
			collect(scene, State.Pickup.SHIELD, 20.0)
			check(scene._range._pickups.size() == 1 and scene.run.passive_shields == cap
				and scene.run.score == score_before and not "shield_energy" in scene.run,
				"Overcap retains the same item, no score or recharge")
			var item = scene._range._pickups[0]
			scene.run.primary_tier = 10
			check(not InputMap.has_action("active_shield"),"No active shield action")
			accepted_hit(scene)
			check(scene.run.primary_tier == 10 and scene.run.passive_shields == cap and scene._range._pickups.is_empty()
				and item.kind == State.Pickup.SHIELD and not scene.has_signal("shield_contact_resolved"),
				"Actual first hull hit spends one before collecting existing falling overcap item")
			for i in cap:
				accepted_hit(scene)
				check(scene.run.passive_shields == cap - i - 1 and scene.run.primary_tier == 10,
					"Exactly one stored shield spends before tier damage")
			accepted_hit(scene)
			check(scene.run.primary_tier == 9 and scene.run.passive_shields == 0 and not "shield_energy" in scene.run,
				"Accepted unshielded hit changes only normal primary tier")
			scene.run.primary_tier = 1
			collect(scene, State.Pickup.SHIELD, 20.0)
			accepted_hit(scene)
			check(scene.run.is_alive() and scene.run.primary_tier == 1 and scene.run.passive_shields == 0,
				"Actual T1 shield absorbs one ordinary accepted hit")
			scene._range._add_pickup(State.Pickup.SHIELD, scene._ship.position)
			accepted_hit(scene)
			check(not scene.run.is_alive() and scene.run.passive_shields == 0 and scene.run.primary_tier == 1,
				"Fatal unshielded T1 hit beats actual co-located pickup")
			scene.retry()
			scene._ship.set_physics_process(false)
			check(scene.run.primary_tier == 3 and scene.run.passive_shields == 0 and scene.run.passive_shield_cap == 3
				and scene._utility.rank == 1 and not "shield_energy" in scene.run,
				"Actual Retry clears charges and restarts at stock")
			scene.queue_free()
			await process_frame
	if failures == 0:
		print("E12 finite shield verified: cap three and reach, both inputs, cap/same-step pickup, T10/T1/fatal and Retry")
	quit(int(failures > 0))
