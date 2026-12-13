extends "j02_remix_smoke.gd"

func verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	var ctx := root.get_node("LaunchContext")
	store.save_path = "user://m04-remix.save"
	var profile: Dictionary = store.fresh_profile()
	profile.sector_records["orbital_defense"] = {"best_score": 100}
	profile.sector_records["dead_colony"] = {"best_score": 200}
	check(store.save_profile(profile) == OK, "Seed prior original clear")
	for field in ["Wide", "Classic"]:
		ctx.sector_id = "dead_colony_remix"
		check(ctx.choose_field("dead_colony_remix", field), "Select " + field)
		change_scene_to_file(ctx.SELECTOR)
		await scene_changed
		check(ctx.select_objective("dead_colony_remix", "disarmed"), "Select objective")
		ctx.launch("dead_colony_remix")
		await scene_changed
		var scene := current_scene
		check(scene.field_name() == field and scene._waves.validation_errors.is_empty(), "Valid " + field)
		var high := 0
		for mouse in [false, true]:
			for alternate in [false, true]:
				var evidence := await fly(scene, mouse, alternate, true)
				check(not evidence.is_empty(), "Completed actual matched sortie")
				if evidence.is_empty():
					quit(1)
					return
				check(scene.completed_objective() == ("" if alternate else "disarmed"), "Real interruption credit")
				print("M04 ", field, " mouse=", mouse, " alternate=", alternate, " ", evidence)
				var boss = scene._terminal
				if boss.outcome == boss.Outcome.OFFER:
					boss.confirm_salvage(2)
				check(scene._victory_saved, "Banked remix " + field)
				high = maxi(high, scene.run.score)
				check(store.route_best("dead_colony_remix", field) == high, "Independent best")
				check(scene._visual_gear == store.STARTERS and "sweep_disc" in store.profile.owned_modules, "Starter recovery")
				scene.retry()
				check(scene.field_name() == field, "Retry field unchanged")
	check(store.load_profile() == OK and store.profile.completed_objectives.count("disarmed") == 1, "Shared mastery after cold reload")
	check(store.route_best("dead_colony_remix", "Classic") > 0 and store.route_best("dead_colony_remix", "Wide") > 0, "Both records persisted")
	current_scene.queue_free()
	await process_frame
	quit(int(failures > 0))
