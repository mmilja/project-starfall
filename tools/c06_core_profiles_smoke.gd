extends "c04_adaptive_pickup_smoke.gd"

const ProfilesFixture := preload("res://combat/c06_core_profiles_fixture.tscn")
const FIRE := &"primary_fire"

func _verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	store.profile = store.fresh_profile()
	store.profile.owned_modules.append("plasma_spreader")
	var scene := ProfilesFixture.instantiate() as Sortie
	for player in scene.find_children("*", "AudioStreamPlayer", true, false):
		player.stream = null
	change_scene_to_node(scene)
	await scene_changed
	_combat = scene
	scene.set_physics_process(false)
	var signatures := {}
	for module in ["pulse_cannon", "plasma_spreader"]:
		store.profile.equipment.primary = module
		var expected: Dictionary = store.profile.duplicate(true)
		# Natural T3 -> real aimed kill -> physical drop collection -> T4.
		restart()
		_check(scene.run.uses_core_rules() and scene.run.primary_tier == 3 and not "lives" in scene.run
			and scene._cannon.deep_profile_enabled and scene.run.primary_tier_cap == 10 and scene.run.passive_shields == 0, "Core-only natural entry with no extra life/shield: " + module)
		var frames := shoot_lead()
		_check(frames >= 0 and scene._range.has_adaptive_offer(), "Natural firing earns a real adaptive item: " + module)
		if scene._range.has_adaptive_offer():
			set_ship_x(offers(LEAD)[0].position.x)
			step(90)
			_check(removed(LEAD, &"collected") and scene.run.primary_tier == 4, "Collect actual offered item at ship: " + module)
		print("C06 natural module=", module, " kill_frames=", frames, " rank=", scene.run.primary_tier)

		restart()
		frames = shoot_lead()
		set_ship_x(72.0)
		step(140)
		_check(frames >= 0 and removed(LEAD, &"missed") and scene.run.primary_tier == 3, "Deliberately missed item gives no progression: " + module)
		hit()
		step(34)
		hit()
		_check(scene.run.primary_tier == 1 and scene.run.is_alive(), "Two accepted spaced hits from natural T3 leave critical T1")
		hit()
		_check(scene.run.is_alive(), "Clustered hit stays within contact grace")
		step(34)
		hit()
		_check(not scene.run.is_alive() and scene._defeat_menu.visible and not "lives" in scene.run, "Later T1 hit ends the attempt without a spare life")

		for tier in [1, 6, 8, 10]:
			restart()
			scene.run.primary_tier = tier
			set_ship_x(360)
			Input.action_press(FIRE)
			step(12)
			Input.action_release(FIRE)
			var shots := scene._cannon.pulses.duplicate()
			_check(not shots.is_empty(), "T%d still has real primary fire: %s" % [tier, module])
			var max_angle := 0.0
			for shot in shots:
				max_angle = maxf(max_angle, absf(shot.direction.angle_to(Vector2.UP)))
				_check(shot.launch_tier == tier and shot.profile_payload == 1, "Flight payload snapshots current launch tier")
			signatures[[module, tier]] = max_angle
			print("C06 fixed module=", module, " tier=", tier, " live_shots=", shots.size(), " max_angle=", max_angle)
			if tier == 10:
				for count in [1, 2, 3]:
					scene._range._add_pickup(RunState.Pickup.SHIELD, scene._ship.position)
					step(1)
					_check(scene.run.passive_shields == count and scene.run.primary_tier == tier, "Physical shield pickup stacks without adding weapon rank")
				for strikes in [2, 1, 0]:
					hit()
					_check(scene.run.is_alive() and scene.run.passive_shields == strikes and scene.run.primary_tier == tier, "Each real contact consumes one charge without losing a tier")
					step(34)
				hit()
				_check(scene.run.is_alive() and scene.run.primary_tier == 9 and not "lives" in scene.run, "After shields, next accepted hit spends rank, not a life")

		restart()
		scene.run.primary_tier = 10
		set_ship_x(360)
		Input.action_press(FIRE)
		step(1)
		var launched = scene._cannon.pulses.front()
		var launch_speed: float = launched.profile_speed
		var launch_payload: int = launched.profile_payload
		hit()
		step(18)
		Input.action_release(FIRE)
		_check(scene.run.primary_tier == 9 and launched.launch_tier == 10 and launched.profile_speed == launch_speed
			and launched.profile_payload == launch_payload and scene._cannon.pulses.has(launched)
			and scene._cannon.pulses.any(func(shot) -> bool: return shot.launch_tier == 9), "Accepted loss changes new volleys but not the surviving rank-10 launch snapshot")

		restart()
		scene.run.primary_tier = 1
		_check(shoot_lead() >= 0, "Fixed T1 can still kill actual aimed Scout: " + module)
		_check(store.profile == expected, "No bank/progression change from calibration: " + module)

	for tier in [1, 6, 8, 10]:
		_check(signatures[["plasma_spreader", tier]] > signatures[["pulse_cannon", tier]], "At matched rank the Spreader covers a wider fan than the Pulse")
	for failure in _failures:
		printerr(failure)
	if _failures.is_empty():
		print("C06 Core profile pilot: both real weapon roles, natural recovery, critical contact and shields passed")
	await _finish_progression()

func restart() -> void:
	_combat.retry()
	_combat._ship.set_physics_process(false)

func shoot_lead() -> int:
	set_ship_x(286)
	step(50)
	Input.action_press(FIRE)
	var frames := -1
	for frame in 190:
		step(1)
		if _enemy(&"first_left") == null:
			frames = frame + 1
			break
	Input.action_release(FIRE)
	return frames

func hit() -> void:
	_combat._launch_terminal_bolt(_combat._ship.position, Vector2.DOWN)
	step(1)
