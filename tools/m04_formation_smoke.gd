extends "k02_remix_smoke.gd"

func verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	var ctx := root.get_node("LaunchContext")
	store.save_path = "user://m04-formation.save"
	var profile: Dictionary = store.fresh_profile()
	profile.sector_records["orbital_defense"] = {"best_score": 100}
	check(store.save_profile(profile) == OK, "Seed prior original clear")
	for field in ["Wide", "Classic"]:
		for mouse in [false, true]:
			var matched := {}
			for trial in [0, 2]:
				ctx.sector_id = "orbital_defense_remix"
				check(ctx.choose_field("orbital_defense_remix", field), "Select " + field)
				change_scene_to_file(ctx.SELECTOR)
				await scene_changed
				check(ctx.select_objective("orbital_defense_remix", "cut_the_signal"), "Select objective")
				ctx.launch("orbital_defense_remix")
				await scene_changed
				var scene := current_scene
				check(scene.field_name() == field and scene._waves.validation_errors.is_empty(), "Valid formation layout")
				var evidence := await fly(scene, mouse, trial, false, false)
				print("M04 formation ", field, " mouse=", mouse, " trial=", trial, " ", evidence)
				if trial == 0:
					matched = evidence
				else:
					check(evidence == matched, "Matched formation entry")
				check(scene._victory_saved, "Banked formation")
				check(scene.completed_objective() == ("cut_the_signal" if trial == 0 else ""), "Actual objective outcome")
				if failures:
					quit(1)
					return
	check(store.load_profile() == OK and store.profile.completed_objectives.count("cut_the_signal") == 1, "Shared mastery")
	check(store.route_best("orbital_defense_remix", "Wide") > 0 and store.route_best("orbital_defense_remix", "Classic") > 0, "Both field records")
	current_scene.queue_free()
	await process_frame
	quit(int(failures > 0))
