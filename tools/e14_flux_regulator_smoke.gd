extends "e09_utility_progression_smoke.gd"

const AdaptiveFixture := preload("res://combat/c04_adaptive_pickup_fixture.tscn")
const Pilot := preload("res://combat/orbital_recovery_pilot.gd")
const Drop := preload("res://combat/adaptive_recovery.gd")
const LEAD := &"orbital.scout.lead"

func flux(path: String, stock := false) -> Sortie:
	var scene := AdaptiveFixture.instantiate() as Sortie
	check(scene.configure_utility_comparison(Utility.RIG if stock else Utility.FLUX, path, "pulse_cannon"), "Named exact adaptive pilot")
	for audio in scene.find_children("*", "AudioStreamPlayer", true, false):
		audio.stream = null
	root.add_child(scene)
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	check(scene._adaptive_pickup != null and scene.run.primary_tier_cap == 10, "Actual C04 runtime enabled")
	earn(scene)
	return scene

func new_opening(scene: Sortie, late := false) -> Dictionary:
	# Restart the exact C04 opening ledger for matched utility ranks. This
	# isolates speed effects from unrelated prior kills/loot; runtime still
	# reads actual authored actor events and the real candidate seed.
	scene._adaptive_pickup = Pilot.new()
	scene._range.reset()
	scene._waves.reset()
	scene.run.reset()
	scene._ship.reset_to_center()
	scene._previous_ship_position = scene._ship.position
	var t := 12.0 if late else 1.0
	scene.run.advance(t)
	scene._waves.advance(t)
	for enemy in scene._waves.live_enemies.duplicate():
		if enemy.spawn.id in ([&"first_left", &"second_right"] if late else [&"first_left"]):
			scene._waves.damage(enemy, enemy.health)
	scene._adaptive_pickup.settle(scene.run, scene._range, scene._waves.wave_index)
	for event in scene._adaptive_pickup.trace:
		if event.id == LEAD and event.has("outcome"):
			return event
	return {}

func drive_to(scene: Sortie, target: float, mouse: bool) -> void:
	for i in 180:
		if not scene._range.has_adaptive_offer():
			break
		var ship := scene._ship
		if mouse:
			var motion := InputEventMouseMotion.new()
			motion.position = Vector2(target, ship.position.y)
			motion.screen_relative = Vector2(target - ship.position.x, 0)
			ship._input(motion)
		else:
			if absf(target - ship.position.x) > 7.0:
				Input.action_press("steer_right" if target > ship.position.x else "steer_left")
		ship._physics_process(STEP)
		Input.action_release("steer_right")
		Input.action_release("steer_left")
		scene._physics_process(STEP)

func verify() -> void:
	var baseline := flux("A",true)
	var stock_event := new_opening(baseline)
	check(stock_event.get("outcome") == Drop.Outcome.OFFERED and baseline._range._pickups[0].fall_speed == 200.0,
		"Matched actual stock C04 token and fall speed")
	baseline.queue_free()
	await process_frame
	for i in 2:
		var path := "A" if i == 0 else "B"
		var scene := flux(path)
		var event := new_opening(scene)
		check(event == stock_event and scene._range.has_adaptive_offer() and scene._range._pickups.size() == 1
			and scene.run.primary_tier == 3, "Exact sampled outcome/source/position/pity identical at equal seed, expected and actual rank")
		var item = scene._range._pickups[0]
		var speed := 140.0 if path == "A" else 245.0
		var start: float = item.position.y
		check(item.fall_speed == speed and item.expires_after_wave == 0, "Item snapshots exact R5 speed and retains original wave deadline")
		scene._utility.configure(Utility.FLUX, "B" if path == "A" else "A")
		scene._range.advance_pickups(.20, scene.field_rect, scene._ship.position, scene._ship.position)
		check(is_equal_approx(item.position.y - start, speed * 0.20) and item.fall_speed == speed, "Actual fall retains launch speed after rank/path changed")
		scene._range._add_pickup(State.Pickup.SHIELD, Vector2(700,300))
		check(scene._range._pickups.back().fall_speed == 200.0, "Nonweapon pickup unaffected")
		drive_to(scene,item.position.x, i == 1)
		check(scene.run.primary_tier == 4 and not scene._range.has_adaptive_offer()
			and scene._adaptive_pickup.trace.any(func(e): return e.get("removed") == &"collected"),
			"Actual keyboard/mouse physical pickup grants one tier")
		new_opening(scene,true)
		check(scene._range.has_adaptive_offer() and scene._range._pickups.size() == 1
			and scene._adaptive_pickup.trace.any(func(e): return e.get("outcome") == Drop.Outcome.PENDING),
			"Two actual kill proofs retain one pending token and unchanged suppression")
		for enemy in scene._waves.live_enemies.duplicate():
			scene._waves.damage(enemy, enemy.health)
		scene._waves.resolve_clear()
		check(scene._waves.wave_index == 1 and not scene._range.has_adaptive_offer()
			and scene._adaptive_pickup.trace.any(func(e): return e.get("removed") == &"wave_clear"),
			"Actual authored clear expires offer with no delay or duplicate")
		new_opening(scene)
		var just_miss := scene._range._pickups[0].fall_speed
		scene._range.advance_pickups(3.0, scene.field_rect, Vector2(80, 800), Vector2(80, 800))
		check(not scene._range.has_adaptive_offer() and scene.run.primary_tier == 3 and just_miss == 190.0
			and scene._adaptive_pickup.trace.any(func(e): return e.get("removed") == &"missed"),
			"Actual offscreen expiry remains, no instant tier or pity change")
		new_opening(scene)
		scene.run.primary_tier = 1
		scene._range._pickups[0].position = scene._ship.position
		scene._launch_terminal_bolt(scene._ship.position, Vector2.DOWN)
		scene._physics_process(STEP)
		check(not scene.run.is_alive() and not scene._range.has_adaptive_offer()
			and scene._adaptive_pickup.trace.any(func(e): return e.get("removed") == &"fatal"),
			"Actual co-located pickup cannot override C04 fatal ordering")
		scene.retry()
		scene._ship.set_physics_process(false)
		check(scene._utility.rank == 1 and scene._adaptive_pickup.trace.is_empty() and not scene._range.has_adaptive_offer(), "Actual Retry clears utility run rank and C04 ledger")
		scene.queue_free()
		await process_frame
	if failures == 0:
		print("E14 Flux verified: actual same C04 tokens/rolls, immutable physical timing, both inputs, clear/miss/fatal/Retry")
	quit(int(failures > 0))
