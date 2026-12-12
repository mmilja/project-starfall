extends "relay_pod_smoke.gd"

const Sortie = preload("res://combat/sortie.gd")

class TestTerminal extends Sortie.Terminal:
	func exposed(_part: int) -> bool:
		return true
	func target_center(part: int) -> Vector2:
		return Vector2(0, -50 - 30 * part)
	func target_radius(_part: int) -> float:
		return 6.0


func run_checks() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	store.save_path = "user://j02-remixes.save"
	check(store.load_profile() == OK, "Reopen banked remix rewards")
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	current_scene.find_child("CombatRun", true, false).pressed.emit()
	await scene_changed
	current_scene.find_child("Hangar", true, false).pressed.emit()
	await scene_changed
	for id in ["sweep_disc", "vector_lens"]:
		var choice := current_scene.find_child(id, true, false) as CheckBox
		if not choice or choice.disabled:
			check(false, "Missing banked module " + id)
			quit(1)
			return
		choice.button_pressed = true
		choice.pressed.emit()
	current_scene.get_node("Content/Launch").pressed.emit()
	await scene_changed
	var scene := current_scene as Sortie
	check(scene.sector_id == "orbital_defense", "Original sector launch")
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	while scene._waves.live_enemies.is_empty():
		scene._physics_process(1.0 / 60.0)
	var enemy := scene._waves.live_enemies[0]
	var event := InputEventAction.new()
	event.action = "secondary_fire"
	event.pressed = true
	scene._unhandled_input(event)
	scene._secondary_held = false
	scene._unhandled_input(event)
	check(scene._discs.size() == 1 and scene.run.missile_charges == 0, "One launch including empty attempt")
	var disc := scene._discs[0]
	var route := disc.route.duplicate()
	scene._ship.position.x += 90
	var group: Array[Sortie.WaveDirector.LiveEnemy] = [enemy]
	for n in 2:
		var escort := Sortie.WaveDirector.LiveEnemy.new(100 + n, enemy.spawn, enemy.definition, enemy.route, false, 0)
		escort.health = 100
		group.append(escort)
		scene._waves.live_enemies.append(escort)
	var before := 100
	enemy.health = before
	for i in range(1, route.size()):
		var middle := (route[i - 1] + route[i]) * 0.5
		enemy.previous_position = middle + Vector2.LEFT * 20
		enemy.position = middle + Vector2.RIGHT * 20
		for n in range(1, 3):
			var active := i == (17 if n == 1 else 24)
			group[n].previous_position = enemy.previous_position if active else Vector2(-500, -500)
			group[n].position = enemy.position if active else Vector2(-500, -500)
		scene._advance_discs(route[i - 1].distance_to(route[i]) / 740.0 + 0.000001)
		check(enemy.health == before - scene.MISSILE_DAMAGE, "Segment and deployment hit order %d" % i)
	check(group[1].health == 100 - scene.MISSILE_DAMAGE and group[2].health == 100 - scene.MISSILE_DAMAGE, "Moving escorts hit at turn and return")
	check(scene._discs.is_empty(), "Captured return completed")
	var terminal := TestTerminal.new()
	terminal.hp = [10, 10]
	scene._terminal = terminal
	enemy.previous_position = Vector2(0, -95)
	enemy.position = enemy.previous_position
	var hp := enemy.health
	var later_disc := Sortie.SweepDisc.new(Vector2.ZERO, Vector2.UP)
	var intercepted := scene._disc_contact(later_disc, Vector2.ZERO, Vector2(0, -110), 0, 1)
	check(intercepted and terminal.hp == [10 - scene.MISSILE_DAMAGE, 10] and enemy.health == hp, "First exposed part ends disc")
	scene._terminal = null
	terminal.free()
	for x in [120, 360, 600]:
		var motion := InputEventMouseMotion.new()
		motion.position.x = x
		motion.screen_relative.x = 1
		scene._ship._input(motion)
		scene._ship._physics_process(2.0)
		check(absf(scene._ship.position.x - x) < 2, "Steered to requested lane")
		var ship := scene._ship.position
		scene._previous_ship_position = ship
		var shield := scene._shield
		shield.reset(false)
		scene.run.set_shield_energy(100)
		shield.set_held(true)
		for age in [0.03, 0.06]:
			scene.run.advance(age)
			shield.advance(age)
			scene._bolts.append(Sortie.HostileBolt.new(ship + Vector2.LEFT * 35, Vector2.RIGHT * 600, 3, true))
			scene._advance_bolts(0.03, scene.get_viewport_rect(), ship)
			if age < 0.04:
				check(scene._reflected.size() == 1 and scene._reflected[0].direction.is_equal_approx(-scene._muzzle.global_transform.y.normalized()), "Aimed reflect %d" % x)
				scene._reflected.clear()
			else:
				check(scene._bolts.is_empty() and scene._reflected.is_empty(), "Late absorption %d" % x)
		scene.run.advance(3)
		shield.advance(3)
		check(shield.mode() == shield.Mode.OFF, "Depleted shield %d" % x)
	scene.queue_free()
	await process_frame
	var until := Time.get_ticks_msec() + 400
	while Time.get_ticks_msec() < until:
		await process_frame
	print("J03 fitted replay failures: ", failures)
	quit(int(failures > 0))
