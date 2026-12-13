extends "dead_colony_smoke.gd"

const Rules := preload("res://combat/objective_rules.gd")
var sortie: Node
var store: Node
var context: Node


func verify() -> void:
	store = root.get_node("LocalProfile")
	context = root.get_node("LaunchContext")
	store.save_path = "user://l01-objectives.save"
	store.profile = store.fresh_profile()
	for route: String in Rules.BY_ROUTE:
		var rule: Dictionary = Rules.BY_ROUTE[route]
		store.profile.sector_records[route.trim_suffix("_remix")] = {"best_score": 100}
		check(context.select_objective(route, rule.id), "Validate authored source " + route)
		context.launch(route)
		await scene_changed
		sortie = current_scene
		sortie.set_physics_process(false)
		sortie._ship.set_physics_process(false)
		check(not sortie.select_objective(rule.id), "Selection frozen after launch")
		for opening in rule.threshold:
			sortie._record_objective(rule.wave, &"other", rule.event, 1, opening, rule.get("attack", &""))
			sortie._record_objective(&"other", rule.source, rule.event, 1, opening, rule.get("attack", &""))
			sortie._record_objective(rule.wave, rule.source, &"other", 1, opening, rule.get("attack", &""))
		check(sortie.completed_objective().is_empty(), "Reject unrelated wave, source and event " + rule.id)
		match rule.id:
			"disarmed", "cut_the_signal":
				for before in [false, true]:
					var director = enter_wave(rule.wave)
					var boundary := 3.0 if rule.id == "disarmed" else 4.0
					director.advance(boundary)
					var unit = director._member(rule.source, boundary)
					if before:
						director.damage(unit, unit.health)
					director.resolve_controllers()
					director.resolve_specials()
					if not before:
						director.damage(unit, unit.health)
					check(sortie.completed_objective() == (rule.id if before else ""), "Same-step ordering " + rule.id)
				while sortie.run.lives > 0:
					sortie.run.advance(2.0)
					sortie.run.try_take_hit()
				check(sortie.completed_objective().is_empty() and store.profile.completed_objectives.is_empty(), "Defeat discards " + rule.id)
			"clean_approach":
				var director = enter_wave(rule.wave)
				director.advance(4.0)
				var escort = director._member(&"beacon_escort", 4.0)
				director.damage(escort, escort.health)
				check(sortie.completed_objective().is_empty(), "Escort alone")
				director.resolve_specials()
				var mender = director._member(rule.source, 4.0)
				director.damage(mender, mender.health)
				check(sortie.completed_objective().is_empty(), "No-op repair still closed opportunity")
			"clear_floor":
				for prevent in [true, false]:
					var director = enter_wave(rule.wave)
					director.advance(1.0)
					var layer = director._member(rule.source, 1.0)
					if prevent:
						director.damage(layer, layer.health)
					director.resolve_specials()
					if not prevent:
						var mine = director.mines[0]
						director.advance(mine.ends_at)
						director.resolve_specials()
					check(director.mines.is_empty() and sortie.completed_objective().is_empty(), "Prevented or expired mine")
			"clear_passage":
				var director = enter_wave(rule.wave)
				director.advance(1.6)
				var guard = director._member(rule.source, 1.6)
				director.damage(guard, 1)
				director.damage(guard, 1)
				check(sortie.completed_objective().is_empty(), "Duplicate opening")
				director.advance(4.4)
				sortie._range.resolve_contact(guard, -1, 0, false, true)
				sortie._record_objective(rule.wave, rule.source, rule.event, guard.serial + 1, guard.opening_index, &"")
				check(sortie.completed_objective().is_empty(), "Open pose, mark and different instance")
				director.damage(guard, 1)
				check(sortie.completed_objective() == rule.id, "Accepted damage in second opening")
				sortie.retry()
				check(sortie.completed_objective().is_empty(), "Fresh retry")
				director = enter_wave(rule.wave)
				director.advance(1.6)
				guard = director._member(rule.source, 1.6)
				director.damage(guard, 1)
				director.advance(4.4)
				director.damage(guard, 1)
				check(sortie.completed_objective() == rule.id, "Completed before abandonment")
		print(route, "/", rule.wave, "/", rule.source, " ", rule.event)
		change_scene_to_file(context.TITLE)
		await scene_changed
		check(store.profile.completed_objectives.is_empty(), "Abandon leaves profile empty")
	current_scene.queue_free()
	await process_frame
	var drain_until := Time.get_ticks_msec() + 400
	while Time.get_ticks_msec() < drain_until:
		await process_frame
	quit(int(failures > 0))


func enter_wave(id: StringName):
	sortie.retry()
	var director = sortie._waves
	for i in sortie.encounter.waves.size():
		if sortie.encounter.waves[i].id == id:
			director.live_enemies.clear()
			director.wave_index = i
			director._begin_wave()
			return director
	return null
