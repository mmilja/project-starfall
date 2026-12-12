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
	store.save_path = "user://k02-remixes.save"
	check(store.load_profile() == OK, "Reopen banked remix rewards")
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	current_scene.find_child("CombatRun", true, false).pressed.emit()
	await scene_changed
	current_scene.find_child("Hangar", true, false).pressed.emit()
	await scene_changed
	for id in ["crossline_cannon", "signal_dart"]:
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
	var other := Sortie.WaveDirector.LiveEnemy.new(100, enemy.spawn, enemy.definition, enemy.route, false, 0)
	scene._waves.live_enemies.append(other)
	for item in [other, enemy]:
		item.health = 100
		item.visibility = 1.0
	other.position = Vector2(100, 200)
	enemy.position = Vector2(100, 100)
	for item in [other, enemy]:
		item.previous_position = item.position
	var area := scene._range
	var start := Vector2(100, 300)
	var end := Vector2(100, 20)
	check(not area.hit_target(Vector2.ZERO, Vector2.LEFT * 20, 0, null, false, true), "Dart miss")
	var event := InputEventAction.new()
	event.action = "secondary_fire"
	event.pressed = true
	var charges := scene.run.missile_charges
	scene._unhandled_input(event)
	check(scene._missiles.size() == 1 and scene.run.missile_charges == charges - 1, "Single charged dart")
	scene._missiles[0].position = start
	scene._missiles[0].direction = Vector2.UP
	Sortie.ProjectileStream.advance(scene._missiles, 280, scene.get_viewport_rect(), area.hit_target.bind(0, null, false, true))
	check(area.marked_target == other and scene._missiles.is_empty(), "Dart stops on nearest eligible enemy")
	area.hit_target(Vector2(100, 150), end, 1, null, true)
	check(enemy.health == 99 and area.marked_target == other, "Wrong primary target")
	area.hit_target(Vector2(100, 150), end, 0, null, false, true)
	check(area.marked_target == enemy, "Second valid dart replaces mark")
	for i in 2:
		area.hit_target(Vector2(100, 150), end, 1, null, true)
	check(enemy.health == 94 and area.marked_target == null, "Same-step hits consume one bonus")
	area.hit_target(start, end, 0, null, false, true)
	scene.run.advance(area.MARK_SECONDS)
	area.update_mark()
	check(area.marked_target == null, "Expired mark cleared")
	var terminal := TestTerminal.new()
	terminal.hp = [12, 12]
	area.hit_target(Vector2(0, -110), Vector2.ZERO, 0, terminal, false, true)
	area.hit_target(Vector2.ZERO, Vector2(0, -110), 1, terminal, true)
	check(terminal.hp == [11, 12] and area.marked_part == 1, "Core isolated from marked part")
	area.hit_target(Vector2(0, -110), Vector2.ZERO, 1, terminal, true)
	check(terminal.hp == [11, 8] and area.marked_target == null, "Exact part receives bonus")
	terminal.free()
	var score := scene.run.score
	other.health = 1
	area.hit_target(start, end, 1, null, true)
	var ordinary_points := scene.run.score - score
	enemy.health = 1
	score = scene.run.score
	area.hit_target(start, end, 1)
	check(scene.run.score - score == ordinary_points and scene._waves.live_enemies.is_empty(), "Unmarked primary preserves ordinary kill and score")
	for tier in range(1, 4):
		scene.retry()
		var cannon := scene._cannon
		check(cannon.module_id == "crossline_cannon" and cannon.next_side == -1, "Retry starts left")
		var stock := Sortie.PulseCannon.new()
		var shots := 0
		Input.action_press("primary_fire")
		for tick in 40:
			var previous := cannon.pulses.size()
			for gun in [cannon, stock]:
				gun.advance(1.0 / 60, Transform2D.IDENTITY, Rect2(-1000, -1000, 2000, 2000), Callable(), tier)
			check(cannon.pulses.size() == stock.pulses.size() / tier, "Stock primary cadence")
			if cannon.pulses.size() > previous:
				var side := -1 if shots % 2 == 0 else 1
				check(is_equal_approx(cannon.pulses[-1].direction.x, sin(deg_to_rad(side * (6.0 + 3.0 * tier)))) and cannon.next_side == -side, "Alternating tier angle")
				check(scene._fittings.get_node("Primary/Cue").flip_h == (cannon.next_side > 0), "Cue matches next side")
				shots += 1
		Input.action_release("primary_fire")
		check(shots >= 5, "Repeated tier volleys")
	scene.queue_free()
	await process_frame
	print("K03 equipment failures: ", failures)
	quit(int(failures > 0))
