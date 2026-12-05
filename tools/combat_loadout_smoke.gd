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
	current_scene.find_child("CombatButton", true, false).pressed.emit()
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
	Input.action_press("primary_fire")
	combat._cannon.advance(0.01, Transform2D.IDENTITY, field, Callable(), 3)
	shots = combat._cannon.pulses
	check(shots.size() == 3 and shots.front().direction == Vector2.UP and shots.back().position.x <= 5, "Cannon tier three keeps a narrow profile")
	check(combat._cannon.damage > 1 and combat._cannon._cooldown > 0.125, "Cannon bolts hit harder at a slower cadence")
	Input.action_release("primary_fire")
	quit(1 if failed else 0)
