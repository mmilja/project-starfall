extends "e09_utility_progression_smoke.gd"

func supply(path: String, secondary: String) -> Sortie:
	var scene := Fixture.instantiate() as Sortie
	check(scene.configure_utility_comparison(Utility.SUPPLY, path, "pulse_cannon", secondary), "Explicit internal Supply Cell loaner")
	for audio in scene.find_children("*", "AudioStreamPlayer", true, false):
		audio.stream = null
	root.add_child(scene)
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	earn(scene)
	return scene

func paid_press(scene: Sortie) -> void:
	var start := InputEventAction.new()
	start.action = &"secondary_fire"
	start.pressed = true
	scene._unhandled_input(start)
	var stop := InputEventAction.new()
	stop.action = &"secondary_fire"
	stop.pressed = false
	scene._unhandled_input(stop)

func pilot_pickup(scene: Sortie, x: float, mouse: bool) -> void:
	for i in 200:
		var ship := scene._ship
		var previous: Vector2 = ship.position
		if mouse:
			var motion := InputEventMouseMotion.new()
			motion.position = Vector2(x, ship.position.y)
			motion.screen_relative = Vector2(x - ship.position.x, 0)
			ship._input(motion)
		elif absf(x - ship.position.x) > 5.0:
			Input.action_press("steer_right" if x > ship.position.x else "steer_left")
		ship._physics_process(STEP)
		Input.action_release("steer_right")
		Input.action_release("steer_left")
		scene._range.advance_pickups(STEP, scene.field_rect, previous, ship.position)
		if scene.run.missile_charges > 0:
			return

func verify() -> void:
	for path in ["A", "B"]:
		for secondary in ["warden_missile_rack", "missile_burst"]:
			var scene := supply(path, secondary)
			var cap := 1 if secondary == "warden_missile_rack" else 2
			var speed := 135.0 if path == "A" else 245.0
			check(scene.run.missile_capacity == cap and scene.run.missile_charges == cap and scene.run.passive_shields == 0,
				"Actual stock assembly has cap-one or cap-two, no new charge or shield")
			for i in cap:
				paid_press(scene)
			check(scene.run.missile_charges == 0, "Paid launches deplete ordinary stock charges")
			var ammo = null
			for item in scene._range._pickups:
				if item.kind == State.Pickup.MISSILE:
					ammo = item
			check(ammo != null and ammo.fall_speed == (165.0 if path == "A" else 215.0)
				and ammo.reach_at_spawn == (0.0 if path == "A" else 2.0),
				"Actual Wraith wave clear emitted one R3 item; later R5 rank doesn't rewrite it")
			if ammo != null:
				scene._range._pickups = scene._range._pickups.filter(func(item): return item.kind == State.Pickup.MISSILE)
				pilot_pickup(scene, ammo.position.x, secondary == "missile_burst")
			check(scene.run.missile_charges == 1, "Real authored fall and physical input replenish exactly one charge")
			paid_press(scene)
			scene._range._pickups.clear()
			scene._range._add_pickup(State.Pickup.MISSILE, scene._ship.position + Vector2(29,0))
			var fresh = scene._range._pickups[0]
			check(fresh.fall_speed == speed and fresh.reach_at_spawn == (0.0 if path == "A" else 4.0),
				"New R5 physical ammo item captures exact A/B rank and reach")
			var score: int = scene.run.score
			scene._utility.configure(Utility.SUPPLY, "A" if path == "B" else "B")
			scene._range.advance_pickups(STEP, scene.field_rect, scene._ship.position, scene._ship.position)
			check(scene.run.missile_charges == (0 if path == "A" else 1) and scene.run.score == score,
				"In-flight R5 reach is fixed despite subsequent path/rank reset")
			if path == "A":
				var start: float = fresh.position.y
				scene._range.advance_pickups(.2, scene.field_rect, scene._ship.position, scene._ship.position)
				check(is_equal_approx(fresh.position.y - start, speed * 0.2), "Real slow item remains at its original spawn speed")
			scene._range._pickups.clear()
			scene._range._add_pickup(State.Pickup.WEAPON, Vector2(75,600))
			scene._range._add_pickup(State.Pickup.SHIELD, Vector2(75,600))
			check(scene._range._pickups[0].fall_speed == 200 and scene._range._pickups[1].fall_speed == 200,
				"Flux weapon timing and shield handling cannot leak to Supply")
			scene._range._pickups.clear()
			scene._range._add_pickup(State.Pickup.MISSILE, Vector2(75,900))
			var before_miss: int = scene.run.missile_charges
			scene._range.advance_pickups(2.0, scene.field_rect, Vector2(500,800), Vector2(500,800))
			check(scene._range._pickups.is_empty() and scene.run.missile_charges == before_miss,
				"Actual offscreen miss expires with no free ammo")
			scene.run.missile_charges = cap
			collect(scene, State.Pickup.MISSILE, 20.0)
			check(scene._range._pickups.is_empty() and scene.run.missile_charges == cap and scene.run.score == score,
				"Existing capped pickup is consumed, no bonus store or score")
			paid_press(scene)
			var before_fatal: int = scene.run.missile_charges
			scene.run.primary_tier = 1
			scene._range._add_pickup(State.Pickup.MISSILE, scene._ship.position)
			scene._launch_terminal_bolt(scene._ship.position, Vector2.DOWN)
			scene._physics_process(STEP)
			check(not scene.run.is_alive() and scene.run.missile_charges == before_fatal,
				"Actual fatal T1 hull contact beats co-located ammo pickup %s %s alive=%s charges=%d before=%d" % [path, secondary, scene.run.is_alive(), scene.run.missile_charges, before_fatal])
			scene.retry()
			scene._ship.set_physics_process(false)
			check(scene._utility.rank == 1 and scene.run.missile_charges == cap and scene._range._pickups.is_empty(),
				"Retry restores only stock charges and resets finite items and rank")
			scene.queue_free()
			await process_frame
	if failures == 0:
		print("E15 Supply verified: actual authored ammo, frozen fall/reach, both inputs and cap classes, expiry, fatal and Retry")
	quit(int(failures > 0))
