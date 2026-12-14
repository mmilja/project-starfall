extends "e09_utility_progression_smoke.gd"

const Induction := preload("res://shared/induction_travel_profile.gd")

func coil(secondary: String, path: String) -> Sortie:
	var scene := Fixture.instantiate() as Sortie
	check(scene.configure_utility_comparison(Induction.ID, path, "pulse_cannon", secondary), "Explicit compatible secondary loaner")
	for audio in scene.find_children("*", "AudioStreamPlayer", true, false):
		audio.stream = null
	root.add_child(scene)
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	earn(scene)
	return scene

func press(scene: Sortie, held: bool) -> void:
	var event := InputEventAction.new()
	event.action = &"secondary_fire"
	event.pressed = held
	scene._unhandled_input(event)

func targets(scene: Sortie, positions: Array) -> Array:
	scene._waves.reset()
	scene._waves.advance(12.0)
	var actors: Array = scene._waves.live_enemies.duplicate()
	for i in actors.size():
		var actor = actors[i]
		var at: Vector2 = positions[i] if i < positions.size() else Vector2(640, 200.0 + 80.0 * i)
		actor.previous_position = at + Vector2(4, 0)
		actor.position = at
		actor.health = 10
	return actors

func verify() -> void:
	for rank in range(1, 6):
		var expected_a := [1.03,1.05,1.10,1.15,1.20]
		var expected_b := [1.00,1.00,1.05,1.10,1.15]
		check(is_equal_approx(Induction.snapshot("missile_burst", rank, "A").speed, 680.0 * expected_a[rank-1])
			and is_equal_approx(Induction.snapshot("missile_burst",rank,"B").range,640.0*expected_b[rank-1]),
			"Exact authored speed/range rows")
	for unsupported in ["interceptor_pod", "sweep_disc", "relay_pod", "anchor_shot"]:
		check(Induction.snapshot(unsupported,5,"B").is_empty(), "Unsupported mode never silently adapts")
	for secondary in Induction.COMPATIBLE:
		for path in ["A", "B"]:
			var scene := coil(secondary, path)
			var charges: int = scene.run.missile_charges
			press(scene, true)
			var count := 3 if secondary == "missile_burst" else 1
			check(scene._missiles.size() == count and scene.run.missile_charges == charges - 1, "Real fresh press pays exactly one charge with normal count")
			press(scene, true)
			check(scene._missiles.size() == count and scene.run.missile_charges == charges - 1, "Held input does not repeat")
			press(scene, false)
			var shot = scene._missiles[0]
			var initial := Induction.snapshot(secondary,5,path)
			check(shot.profile_speed == initial.speed and shot.profile_range == initial.range
				and shot.profile_payload == (0 if secondary == "signal_dart" else 3), "Actual launch snapshots per-form payload and travel")
			var from: Vector2 = shot.position
			scene._utility.configure(Induction.ID, "B" if path == "A" else "A")
			scene._advance_secondary_projectiles(0.10, scene.field_rect)
			check(is_equal_approx(shot.position.distance_to(from), initial.speed * 0.1)
				and is_equal_approx(shot.profile_range, initial.range - initial.speed * 0.1), "Live shot keeps paid speed/range through rank/path reset")
			var travel_left: float = shot.profile_range
			var from2: Vector2 = shot.position
			scene._advance_secondary_projectiles(2.0, scene.field_rect)
			check(scene._missiles.is_empty() and is_equal_approx(shot.position.distance_to(from2), travel_left),
				"Committed shot expires at exact field-bounded nominal range")
			scene.run.missile_charges = 0
			press(scene, true)
			press(scene, false)
			check(scene._missiles.is_empty(), "No zero-charge launch")
			scene.retry()
			scene._ship.set_physics_process(false)
			check(scene._utility.rank == 1 and scene.run.missile_charges == charges and scene.run.passive_shields == 0,
				"Actual Retry resets comparison rank and stock charge, no refill mid-run")
			scene.queue_free()
			await process_frame
	for path in ["A", "B"]:
		var scene := coil("signal_dart",path)
		var muzzle: Vector2 = scene._muzzle.position + scene._ship.position
		var actors := targets(scene, [muzzle + Vector2(0,-635)])
		check(not actors.is_empty(), "Actual marked scout target exists")
		press(scene,true)
		press(scene,false)
		scene._advance_secondary_projectiles(2.0, scene.field_rect)
		var marked: bool = scene._range.marked_target == actors[0]
		check(marked == (path == "B") and actors[0].health == 10, "Real far target: B reaches normal Signal mark, A expires early without damage")
		if marked:
			check(is_equal_approx(scene._range.mark_until - scene.run.elapsed_time, scene._range.MARK_SECONDS), "Signal mark duration unchanged")
		scene.queue_free()
		await process_frame
	var rail := coil("rail_capacitor","A")
	var muzzle: Vector2 = rail._muzzle.position + rail._ship.position
	var actors := targets(rail,[muzzle + Vector2(0,-40),muzzle + Vector2(0,-88),muzzle + Vector2(0,-124)])
	press(rail,true)
	press(rail,false)
	rail._advance_secondary_projectiles(0.25, rail.field_rect)
	check(actors[0].health == 7 and actors[1].health == 7 and actors[2].health == 10
		and rail._missiles.is_empty(), "Actual Rail retains only two eligible ordinary contacts and normal damage")
	var stock_clip := Induction.inside_step(Vector2(50,5),Vector2.UP,70,Rect2(0,0,100,100))
	check(is_equal_approx(stock_clip,5.0), "No extension past field edge")
	rail.queue_free()
	await process_frame
	if failures == 0:
		print("E13 induction verified: actual paid travel snapshots, A/B ranged mark, bounded clip and Rail contact limit")
	quit(int(failures > 0))
