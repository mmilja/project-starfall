extends "res://../tools/relay_pod_smoke.gd"

func run_checks() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	var context := root.get_node("LaunchContext")
	var path := "user://g03-%d.save" % OS.get_process_id()
	store.save_path = path
	store.profile = store.fresh_profile()
	var rewards: Dictionary[StringName, String] = {}
	for id in ["orbital_defense", "dead_colony", "crimson_nebula", "the_hive"]:
		check(not context.available("event_horizon"), "Only a banked Hive opens Event Horizon")
		check(store.bank_victory(id, rewards, 100) == OK, "Bank " + id)
	check(context.available("event_horizon"), "New campaign progression")
	store.profile = store.fresh_profile()
	check(store.load_profile() == OK and context.available("event_horizon"), "Existing Hive clear")
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	current_scene.find_child("CombatRun", true, false).pressed.emit()
	await scene_changed
	current_scene.find_child("EventHorizon", true, false).pressed.emit()
	for intact in [false, true]:
		current_scene.find_child("LaunchSortie", true, false).pressed.emit()
		await scene_changed
		var scene := current_scene
		check(scene.sector_id == "event_horizon" and not scene.fixture_results, "Public launch")
		scene.set_physics_process(false)
		scene._waves.wave_index = 5
		scene.run.elapsed_time = scene._waves._wave_started_at + 3
		scene._physics_process(0.016)
		var boss = scene._terminal
		scene.run.score = 500 if intact else 300
		boss.damage_part(0, 99)
		if not intact:
			boss.damage_part(1, 99)
		var before: Dictionary = store.profile.duplicate(true)
		store.save_path = path + "/missing"
		scene._physics_process(0.016)
		boss.confirm_salvage(1)
		check(scene.get_node("%SaveRetry").visible and store.profile == before, "Failed transaction preserves profile")
		store.save_path = path
		check(store.load_profile() == OK and store.profile == before, "Failed attempt preserves disk")
		scene.get_node("%SaveRetry").pressed.emit()
		scene._show_victory()
		check(store.load_profile() == OK and store.profile.sector_records.event_horizon.best_score == scene.run.score, "Captured best persisted")
		check(store.profile.owned_modules.count("flux_regulator") == int(intact), "Only surviving regulator banks once")
		check(scene.get_node("%NextSector").visible, "Banked Event Horizon opens Final Armada")
		scene.get_node("%SectorSelect").pressed.emit()
		await scene_changed
	current_scene.find_child("Hangar", true, false).pressed.emit()
	await scene_changed
	var choice := current_scene.find_child("flux_regulator", true, false) as CheckBox
	choice.button_pressed = true
	choice.pressed.emit()
	context.launch("orbital_defense")
	await scene_changed
	var replay := current_scene
	replay.set_physics_process(false)
	check(replay._shield.flux_equipped, "Earlier sector uses equipped regulator")
	var shield = replay._shield
	var run = replay.run
	run.set_shield_energy(50)
	shield.set_held(true)
	shield.set_held(false)
	check(run.shield_energy == 50 and not shield.refund_cue_active(), "Unsuccessful release")
	shield.intercept()
	shield.set_held(true)
	shield.set_held(false)
	check(run.shield_energy == 50, "Tap-tail reflect cannot carry into next hold")
	var fitted_image: Image
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		fitted_image = root.get_texture().get_image()
		check(fitted_image.save_png("user://g03-fitted.png") == OK, "Rendered fitting")
	shield.set_held(true)
	for i in 3:
		check(shield.intercept() == shield.Mode.REFLECT, "Successful reflection")
	shield.set_held(false)
	shield.set_held(false)
	check(run.shield_energy == 58 and shield.refund_cue_active(), "One refund per activation")
	replay._show_shield_feedback()
	check(replay._fittings.get_node("Utility/Cue").visible, "Refund cue on release")
	if "--capture" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		var refund_image := root.get_texture().get_image()
		var socket: Vector2 = replay._fittings.get_node("Utility").get_global_transform_with_canvas().origin
		var region := Rect2i(Vector2i(socket) - Vector2i(8, 8), Vector2i(16, 16))
		check(fitted_image.get_region(region).get_data() != refund_image.get_region(region).get_data(), "Release changes fitted socket pixels")
		check(refund_image.save_png("user://g03-refund.png") == OK, "Rendered refund")
	run.advance(0.12)
	shield.advance(0.12)
	var energy: float = run.shield_energy
	run.advance(1.38)
	shield.advance(1.38)
	check(is_equal_approx(run.shield_energy, energy) and not shield.refund_cue_active(), "Delay from release")
	run.advance(0.2)
	shield.advance(0.2)
	check(is_equal_approx(run.shield_energy, energy + 5), "Normal recharge rate")
	run.set_shield_energy(99)
	shield.set_held(true)
	shield.intercept()
	shield.set_held(false)
	check(run.shield_energy == run.MAX_SHIELD_ENERGY, "Capped refund")
	run.set_shield_energy(1)
	shield.set_held(true)
	shield.intercept()
	run.advance(0.3)
	shield.advance(0.3)
	check(shield.needs_release(), "Forced depletion requires release")
	shield.set_held(false)
	check(run.shield_energy == 0 and not shield.refund_cue_active(), "Depletion forfeits refund")
	run.set_shield_energy(50)
	shield.set_held(true)
	shield.intercept()
	Input.action_press("active_shield")
	replay.retry()
	Input.action_release("active_shield")
	run.set_shield_energy(50)
	shield.set_held(false)
	check(run.shield_energy == 50 and not shield.refund_cue_active(), "Retry clears activation")
	if failures == 0:
		print("G03 progression, salvage transaction, fitted replay and shield release passed.")
	quit(int(failures > 0))
