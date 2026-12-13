extends "campaign_smoke.gd"

func _verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	var ctx := root.get_node("LaunchContext")
	store.save_path = "user://m04-colony.save"
	var profile: Dictionary = store.fresh_profile()
	profile.sector_records["orbital_defense"] = {"best_score": 100}
	_check(store.save_profile(profile) == OK, "Seed prior original clear")
	var high := {}
	for field in ["Wide", "Classic"]:
		for mouse in [false, true]:
			ctx.sector_id = "dead_colony"
			_check(ctx.choose_field("dead_colony", field), "Select playfield")
			change_scene_to_file(ctx.SELECTOR)
			await scene_changed
			await _launch("dead_colony", store)
			_check(_combat.field_name() == field and _combat._waves.validation_errors.is_empty(), "Layout validated " + field)
			verify_worst_entry(_combat, mouse)
			_combat.retry()
			_fly_colony(false, mouse, (720.0 if field == "Wide" else 648.0) if mouse else (0.0 if field == "Wide" else 72.0))
			var boss := _combat._terminal
			_check(boss != null and boss.outcome == boss.Outcome.OFFER, "Original boss recovery " + field)
			if boss == null or boss.outcome != boss.Outcome.OFFER:
				quit(1)
				return
			var path: String = store.save_path
			if field == "Wide" and not mouse:
				store.save_path += "/missing"
			boss.confirm_salvage(2)
			if field == "Wide" and not mouse:
				_check(not _combat._victory_saved and store.route_best("dead_colony", field) == -1, "Failed write preserves record")
				store.save_path = path
				ctx.choose_field("dead_colony", "Classic")
				_combat.get_node("%SaveRetry").pressed.emit()
			_check(_combat._victory_saved and store.route_best("dead_colony", field) == maxi(high.get(field, 0), _combat.run.score), "Bank selected field")
			_check(ctx.available("dead_colony_remix") and "induction_coil" in store.profile.owned_modules, "Shared progression and salvage")
			high[field] = store.route_best("dead_colony", field)
			_combat.retry()
			_check(_combat.field_name() == field and _combat._visual_gear == store.STARTERS, "Retry snapshot")
			print("M04 ", field, " records ", store.profile.sector_records)
	_check(store.load_profile() == OK and store.route_best("dead_colony", "Wide") >= 0 and store.route_best("dead_colony", "Classic") >= 0, "Both field bests survive reload")
	for message in _failures:
		printerr(message)
	quit(int(not _failures.is_empty()))


func verify_worst_entry(scene: Node, mouse: bool) -> void:
	var pilot := preload("dead_colony_smoke.gd").new()
	var field: Rect2 = scene.field_rect
	var ship: Node2D = scene._ship
	for wave in scene.encounter.waves:
		for rail in wave.rails:
			var start := field.position.x + 72.0 if rail.escape_x > 360 else field.end.x - 72.0
			for i in 100:
				pilot.steer(ship, start, mouse)
			_check(absf(ship.position.x - start) < 5, "Worst flank reached")
			var ticks := 0
			while absf(ship.position.x - rail.escape_x) > 5 and ticks < 150:
				pilot.steer(ship, rail.escape_x, mouse)
				ticks += 1
			var seconds := ticks / 60.0
			_check(absf(ship.position.x - rail.escape_x) <= 5 and seconds < rail.warning_seconds, "Worst flank escape before lock")
			print("M04 ", scene.field_name(), " ", wave.id, " mouse=", mouse, " worst entry ", start, " to ", rail.escape_x, " travel=", seconds, " margin=", rail.warning_seconds - seconds)
	pilot.free()
	Input.action_release("steer_left")
	Input.action_release("steer_right")
