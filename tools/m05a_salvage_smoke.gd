extends "crimson_nebula_smoke.gd"

func run_checks() -> void:
	root.size = Vector2i(540, 720)
	var store := root.get_node("LocalProfile")
	var ctx := root.get_node("LaunchContext")
	store.save_path = "user://m05a-salvage.save"
	var profile: Dictionary = store.fresh_profile()
	profile.sector_records["orbital_defense"] = {"best_score": 100}
	profile.sector_records["dead_colony"] = {"best_score": 200}
	profile.settings = {"UI scale": 175, "Music": 0, "Effects": 0, "Warning Signals": 0, "Reduced flash": true, "Reduced shake": true}
	check(store.save_profile(profile) == OK, "Save seeded original progression")
	root.get_node("Access").apply()
	for trial in 3:
		ctx.sector_id = "crimson_nebula"
		change_scene_to_file(ctx.SELECTOR)
		await scene_changed
		ctx.launch("crimson_nebula")
		await scene_changed
		var scene := current_scene
		scene.set_physics_process(false)
		scene._ship.set_physics_process(false)
		var before: Dictionary = store.profile.duplicate(true)
		# Actual authored boss fight, using the existing starter flight pilot.
		await fly(scene, true, true, false)
		var path: String = store.save_path
		if trial == 0:
			store.save_path += "/missing"
		await check_frigate(scene, true, true, trial == 2, true)
		if trial == 0:
			check(not scene._victory_saved and "pending" in scene.get_node("%ResultTitle").text and "Flare Cannon" in scene.get_node("%ResultTitle").text, "Failed write says pending, not recovered")
			check(store.profile == before and not scene.get_node("%NextSector").visible and scene.get_node("%SaveRetry").has_focus(), "Failed publication leaves same profile and no Continue")
			if "--capture" in OS.get_cmdline_user_args():
				await process_frame
				await RenderingServer.frame_post_draw
				check(root.get_texture().get_image().save_png("user://m05a-salvage-pending.png") == OK, "Pending result capture")
			store.save_path = path
			scene.get_node("%SaveRetry").pressed.emit()
			check(scene._victory_saved and "recovered Flare Cannon" in scene.get_node("%ResultTitle").text, "Retry truthfully saved new recovery")
			check(scene.get_node("%NextSector").text == "Continue to The Hive" and scene.get_node("%NextSector").has_focus(), "First-clear Continue")
		elif trial == 1:
			check(scene._victory_saved and "Flare Cannon already owned" in scene.get_node("%ResultTitle").text, "Already owned")
		else:
			check(scene._victory_saved and "emitter destroyed" in scene.get_node("%ResultTitle").text and "no Flare Cannon recovery" in scene._final_score.text, "Destroyed emitter remains normal victory")
		await process_frame
		var button := scene.get_node("%NextSector") as Button
		check(Rect2(Vector2.ZERO, root.get_visible_rect().size).encloses(button.get_global_rect()), "Continue visible at max scale")
		check(ctx.available("the_hive") and store.profile.owned_modules.count("flare_cannon") == 1, "Shared progression and one recovery")
		if "--capture" in OS.get_cmdline_user_args():
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_png("user://m05a-salvage-%d.png" % trial) == OK, "Capture truthful result")
	print("M05a Crimson saved/pending/already owned/destroyed, failures=", failures)
	quit(int(failures > 0))
