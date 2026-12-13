extends "dead_colony_smoke.gd"

const Trials := preload("res://combat/trial_catalog.gd")
var scene: Node


func verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	var ctx := root.get_node("LaunchContext")
	store.save_path = "user://o01-trials-%d.save" % OS.get_process_id()
	var profile: Dictionary = store.fresh_profile()
	profile.settings = {"Music": 0, "Effects": 0, "Warning Signals": 0}
	profile.owned_modules.append("plasma_spreader")
	profile.equipment.primary = "plasma_spreader"
	check(store.save_profile(profile) == OK, "Save owned active build")
	root.get_node("Access").apply()
	check(Trials.PUBLIC_IDS.size() == 3 and Trials.TRIALS.size() == 4, "Stable distinct IDs")
	for id in Trials.PUBLIC_IDS:
		for slot in Trials.TRIALS[id].loaner:
			check(Trials.TRIALS[id].loaner[slot] in store.SLOT_MODULES[slot], "Valid loaner slot")
	check(not ctx.launch_trial("bad", Trials.LOANER, "Classic") and not ctx.launch_trial(Trials.HOLD, "bad", "Classic"), "Reject invalid trial/category")
	check(not ctx.launch_trial(Trials.HOLD, Trials.LOANER, "Classic", Trials.ONE_HIT) and not ctx.launch_trial(Trials.COMPARISON, Trials.OWNED, "Classic"), "Rule scoped only to fixed comparison")
	check(not ctx.launch_trial(Trials.COMPARISON, Trials.LOANER, "Wide") and not ctx.launch_trial(Trials.COMPARISON, Trials.LOANER, "Classic", Trials.NONE), "O01 only runs current baseline; alternatives deferred")
	for field in ["Classic", "Wide"]:
		for category in [Trials.LOANER, Trials.OWNED]:
			var before: Dictionary = store.profile.duplicate(true)
			check(ctx.launch_trial(Trials.HOLD, category, field), "Single actual trial launch path")
			await scene_changed
			scene = current_scene
			await quiet()
			var snapshot: Dictionary = scene.trial_snapshot()
			check(snapshot.field == field and snapshot.category == category and snapshot.rule == Trials.CURRENT, "Captured field, category, baseline")
			check(scene._waves.validation_errors.is_empty() and scene.field_name() == field and scene._visual_gear == snapshot.gear and scene.get_node("%RouteName").text.contains(category), "Actual fixture route/gear")
			var primary := "threadbeam" if category == Trials.LOANER else "plasma_spreader"
			check(scene._visual_gear.primary == primary and store.profile == before and not store.profile.owned_modules.has("threadbeam"), "Loaner does not mutate active build or ownership")
			var first := trace()
			var changed: Dictionary = store.profile.duplicate(true)
			changed.equipment.primary = "pulse_cannon"
			check(store.save_profile(changed) == OK, "Change profile while fixture owns launch")
			snapshot.gear.primary = "pulse_cannon"
			scene.retry()
			scene.set_physics_process(false)
			scene._ship.set_physics_process(false)
			check(scene._visual_gear.primary == primary and scene.field_name() == field and scene.trial_snapshot().gear.primary == primary, "Retry immutable despite caller and profile changes")
			check(trace() == first, "Same fixture step trace and state")
			check(store.save_profile(before) == OK, "Restore owned profile")
	check(ctx.launch_trial(Trials.COMPARISON, Trials.LOANER, "Classic"), "Same comparison launch path")
	await scene_changed
	scene = current_scene
	await quiet()
	var comparison: Dictionary = scene.trial_snapshot()
	check(comparison.id == Trials.COMPARISON and comparison.rule == Trials.CURRENT and scene._visual_gear == store.STARTERS, "Fixed comparison loaner")
	scene.retry()
	check(scene.trial_snapshot() == comparison and scene.run.lives == 3 and scene.run.shield_energy == 100, "Comparison Retry resets baseline state")
	ctx.launch("orbital_defense")
	await scene_changed
	scene = current_scene
	await quiet()
	check(scene.trial_snapshot().is_empty() and scene._visual_gear.primary == "plasma_spreader" and not store.profile.owned_modules.has("threadbeam"), "Ordinary campaign restores actual owned build, no loaner access")
	check(store.profile.sector_records.is_empty() and store.profile.remix_records.is_empty() and store.load_profile() == OK and store.profile.equipment.primary == "plasma_spreader", "No campaign records or loaner ownership on disk")
	current_scene.queue_free()
	await process_frame
	print("O01 trial snapshot failures=", failures)
	quit(int(failures > 0))


func quiet() -> void:
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	for child in scene.get_children():
		if child is AudioStreamPlayer:
			child.stop()
	await process_frame
	OS.delay_msec(60)
	await process_frame
	for child in scene.get_children():
		if child is AudioStreamPlayer:
			child.stream = null
	await process_frame


func trace() -> Array:
	var result := []
	for i in 180:
		steer(scene._ship, 280.0 if i < 90 else 435.0, false)
		scene._physics_process(STEP)
		result.append([scene.run.elapsed_time, scene.run.lives, scene.run.score, scene._ship.position, scene._waves.live_enemies.map(func(e): return [e.spawn.id, e.position, e.health])])
	Input.action_release("steer_left")
	Input.action_release("steer_right")
	return result
