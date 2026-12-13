extends SceneTree

const Sortie = preload("res://combat/sortie.gd")
const State = preload("res://combat/run_state.gd")
var failed := false


func _initialize() -> void:
	verify.call_deferred()


func check(condition: bool, message: String) -> void:
	if not condition:
		printerr(message)
		failed = true


func verify() -> void:
	var store := root.get_node("LocalProfile")
	var saved: Dictionary = store.fresh_profile()
	saved.equipment = {"primary": "unknown", "secondary": "warden_missile_rack", "utility": "pulse_cannon"}
	check(store.resolved_equipment(saved) == store.STARTERS, "Unknown, unowned and wrong-slot selections must fall back")
	saved.owned_modules.append_array(store.RECOVERIES)
	saved.equipment = {"primary": "plasma_spreader", "secondary": "warden_missile_rack", "utility": "standard_shield"}
	store.profile = saved
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	current_scene.find_child("CombatRun", true, false).pressed.emit()
	await scene_changed
	current_scene.find_child("LaunchSortie", true, false).pressed.emit()
	await scene_changed
	var combat := current_scene as Sortie
	combat.set_physics_process(false)
	check(combat._cannon.module_id == "plasma_spreader" and combat.run.missile_charges == 1, "Launch must apply saved gear")
	var field := Rect2(-1000, -1000, 2000, 2000)
	Input.action_press("primary_fire")
	combat._cannon.advance(0.01, Transform2D.IDENTITY, field, Callable(), 2)
	var shots := combat._cannon.pulses
	check(shots.size() == 4 and shots.front().direction.x < -0.2 and shots.back().direction.x > 0.2, "Spreader tier two fans outward")
	check(absf(shots.front().position.y) < 8 and combat._cannon._cooldown > 0.125, "Spreader travels and fires more slowly")
	Input.action_release("primary_fire")
	combat._waves.advance(3.0)
	check(combat._waves.live_enemies.size() > 0, "Opening wave must provide a tracking target")
	if combat._waves.live_enemies.size() > 0:
		combat._launch_missiles()
		var missile := combat._missiles.front() as Sortie.RackMissile
		check(combat._missiles.size() == 1 and missile.enemy != null, "Rack acquires a single forward target")
		if missile.enemy != null:
			missile.enemy.position.x += 80
			combat._steer_rack_missiles()
			check(missile.direction.is_equal_approx(missile.position.direction_to(missile.enemy.position)), "Rack must follow its moving target")
	check(combat.run.try_spend_missile() and not combat.run.try_spend_missile(), "Rack carries one charge")
	combat.run.collect_pickup(State.Pickup.MISSILE)
	combat.run.collect_pickup(State.Pickup.MISSILE)
	check(combat.run.missile_charges == 1, "Rack pickups respect the reduced cap")
	store.profile.equipment.primary = "warden_plasma_cannon"
	combat.retry()
	check(combat._cannon.module_id == "plasma_spreader", "Retry preserves launch equipment")
	root.get_node("LaunchContext").launch("orbital_defense")
	await scene_changed
	combat = current_scene as Sortie
	combat.set_physics_process(false)
	Input.action_press("primary_fire")
	combat._cannon.advance(0.01, Transform2D.IDENTITY, field, Callable(), 3)
	shots = combat._cannon.pulses
	check(shots.size() == 3 and shots.front().direction == Vector2.UP and shots.back().position.x <= 5, "Cannon tier three keeps a narrow profile")
	check(combat._cannon.damage > 1 and combat._cannon._cooldown > 0.125, "Cannon bolts hit harder at a slower cadence")
	Input.action_release("primary_fire")
	await verify_utilities(combat, store)
	quit(1 if failed else 0)


func travel(combat: Sortie, keyboard: bool) -> float:
	var ship := combat._ship
	ship.reset_to_center()
	if keyboard:
		Input.action_press("steer_right")
	else:
		var motion := InputEventMouseMotion.new()
		motion.position = Vector2(10000, 0)
		motion.screen_relative = Vector2.RIGHT
		ship._input(motion)
	ship._physics_process(0.05)
	Input.action_release("steer_right")
	return ship._distance


func verify_utilities(combat: Sortie, store: Node) -> void:
	var starter_speed := travel(combat, true)
	check(is_equal_approx(starter_speed, travel(combat, false)), "Starter steering caps must match")
	for utility in ["engine_accelerator", "reflection_lens", "warden_shield_core", "standard_shield"]:
		store.profile.equipment.utility = utility
		root.get_node("LaunchContext").launch("orbital_defense")
		await scene_changed
		combat = current_scene as Sortie
		combat.set_physics_process(false)
		var distance := travel(combat, true)
		check(is_equal_approx(distance, travel(combat, false)), "%s steering caps differ" % utility)
		var expected := starter_speed * (1.25 if utility == "engine_accelerator" else 1.0)
		check(starter_speed > 0 and is_equal_approx(distance, expected), "%s movement changed unexpectedly" % utility)
		var shield := combat._shield
		shield.set_held(true)
		combat.run.elapsed_time = 0.15
		shield.advance(0.15)
		var lens: bool = utility == "reflection_lens"
		var core: bool = utility == "warden_shield_core"
		check(shield.mode() == (shield.Mode.REFLECT if lens else shield.Mode.ABSORB), "%s reflect window" % utility)
		combat.run.elapsed_time = 1.6
		shield.advance(1.45)
		check(shield.mode() == (shield.Mode.OFF if lens else shield.Mode.ABSORB), "%s hold duration" % utility)
		combat.run.elapsed_time = 2.1
		shield.advance(0.5)
		check(shield.mode() == (shield.Mode.ABSORB if core else shield.Mode.OFF), "%s extended absorption" % utility)
		shield.set_held(false)
		var energy := combat.run.shield_energy
		combat.run.elapsed_time += 1.2
		shield.advance(1.2)
		check((combat.run.shield_energy > energy) == (not core), "%s recharge delay" % utility)
		combat.run.elapsed_time += 0.4
		shield.advance(0.4)
		check(combat.run.shield_energy > energy, "%s recharge must resume" % utility)
