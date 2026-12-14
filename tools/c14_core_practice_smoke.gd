extends "access_smoke.gd"
const Sortie := preload("res://combat/sortie.gd")
const Coach := preload("res://combat/core_practice_coach.gd")
const BRIEFING := "res://ui/c14_practice_briefing.tscn"
const STEP := 1.0 / 60.0
var scene: Sortie
var coach: Coach

func verify() -> void:
	root.size = Vector2i(540, 720)
	AudioServer.set_bus_mute(0, true)
	var store := root.get_node("LocalProfile")
	store.save_path = "user://c14-practice-%d.save" % OS.get_process_id()
	var profile: Dictionary = store.fresh_profile()
	profile.settings = {"UI scale": 175, "High contrast": true, "Reduced flash": true, "Reduced shake": true}
	profile.sector_records["orbital_defense"] = {"best_score": 440, "wide_best_score": 630}
	profile.owned_modules.append("plasma_spreader")
	profile.equipment.primary = "plasma_spreader"
	check(store.save_profile(profile) == OK and store.load_profile() == OK, "Persist original non-loaner setup")
	var banked: Dictionary = store.profile.duplicate(true)
	var context := root.get_node("LaunchContext")
	change_scene_to_file(BRIEFING)
	await scene_changed
	await process_frame
	check(current_scene.scene_file_path == BRIEFING and not current_scene is Sortie, "Reading internal briefing never launches a sortie")
	activate("Settings", true)
	await process_frame
	check(current_scene.options.has_node("OptionsPages"), "Existing accessible Settings opens from internal briefing")
	activate("Back", true)
	await process_frame
	check(current_scene.scene_file_path == BRIEFING and not context.has_meta(&"core_practice_seen"), "Settings Back does not mark or auto-start")
	activate("Learn rules in practice", true)
	await scene_changed
	scene = current_scene as Sortie
	coach = scene.get_node("PracticeCoach")
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	check(scene.is_core_practice() and scene.run.uses_core_rules() and scene._cannon.module_id == "pulse_cannon" and scene._secondary == "missile_burst",
		"Explicit practice opens guarded true Core with named loaner")
	check(scene.run.passive_shields == 0 and not scene.run.pending_unlocks and scene._terminal == null, "Practice starts with no bonus charges or qualification")
	await process_frame
	check(Rect2(Vector2.ZERO, root.get_visible_rect().size).encloses(coach._panel.get_global_rect()), "Large practice controls inside Classic client")

	key_event(KEY_A, true)
	steps(24, true)
	key_event(KEY_A, false)
	check(coach.lesson == Coach.Lesson.AIM and coach.proof.has(&"moved"), "Actual keyboard flight reaches one lane marker")

	var fire := scene.control_action(&"primary_fire")
	move_mouse(360)
	steps(26, true)
	Input.action_press(fire)
	for _frame in 200:
		if coach.proof.has(&"primary_contacts"):
			break
		if coach._stationary_hit:
			for enemy in scene._waves.live_enemies:
				if enemy.spawn.id == &"moving_drone":
					move_mouse(enemy.position.x)
		steps(1, true)
	Input.action_release(fire)
	check(coach.lesson == Coach.Lesson.SECONDARY and coach._stationary_hit and coach._moving_hit, "Actual primary contacts reach both authored drones")
	key(KEY_X)
	steps(1)
	check(coach.lesson == Coach.Lesson.SHIELD and coach.proof.has(&"secondary_spent"), "An actual secondary shot consumes a charge before teaching shield")
	move_mouse(360)
	steps(36, true)
	check(coach.lesson == Coach.Lesson.ABSORB and scene.run.passive_shields == 1, "Real falling shield pickup collected")
	coach._action.pressed.emit()
	move_mouse(155)
	steps(105, true)
	check(coach.lesson == Coach.Lesson.ABSORB and scene.run.passive_shields == 1, "Opt-in shot can be dodged without advancing proof or losing the charge")
	move_mouse(360)
	steps(30, true)
	coach._action.pressed.emit()
	steps(36)
	check(coach.lesson == Coach.Lesson.RANK_LOSS and scene.run.passive_shields == 0 and scene.run.primary_tier == 3, "Opt-in live shot proves unchanged tier through shield")
	steps(60)
	coach._action.pressed.emit()
	steps(36)
	check(coach.lesson == Coach.Lesson.RECOVER and scene.run.primary_tier == 2, "Opt-in unshielded damage really lowers rank")
	steps(36, true)
	check(coach.lesson == Coach.Lesson.RAIL and scene.run.primary_tier == 3, "Collect actual guaranteed sandbox upgrade for +1")
	coach._action.pressed.emit()
	steps(6)
	check(scene._waves.current_rail() == coach._rail() and not scene._waves.rail_active(coach._rail()), "Real authored rail warning precedes active hitbox")
	move_mouse(155)
	steps(190, true)
	check(coach.lesson == Coach.Lesson.COMPLETE and coach.proof.has(&"rail_safe") and scene.run.primary_tier == 3 and scene.run.is_alive(),
		"Actual gap traversal survives full real rail interval")
	check(context.get_meta(&"core_practice_seen", {}) == {"version": 1, "status": "completed"}, "Completed beats retained only in versioned session status")
	check(scene.run.pending_unlocks.is_empty() and store.load_profile() == OK and store.profile == banked, "No score, gear, ammo or completion is saved")

	coach._action.pressed.emit()
	scene._ship.set_physics_process(false)
	check(coach.lesson == Coach.Lesson.STEER and coach.proof.is_empty() and scene.run.primary_tier == 3, "Practice again resets session-only state")
	for _step in 7:
		coach._skip.pressed.emit()
	coach._action.pressed.emit()
	steps(175)
	check(coach.lesson == Coach.Lesson.RAIL and coach._rail_failed and scene.run.primary_tier == 2 and not coach.proof.has(&"rail_safe"),
		"Actual unsafe rail contact lowers rank and never credits the safe crossing")
	coach._skip.pressed.emit()
	check(coach.lesson == Coach.Lesson.COMPLETE and coach.proof.is_empty() and coach.skipped, "Every teaching beat can be skipped without waiting")
	coach.back()
	await scene_changed
	check(current_scene.scene_file_path == BRIEFING, "Return stops at briefing, no automatic combat")
	activate("Skip practice", true)
	await scene_changed
	check(current_scene.scene_file_path == context.TITLE and not current_scene is Sortie, "Briefing skip returns to ordinary title")
	var public_has_practice := current_scene.find_children("*", "Button", true, false).any(
		func(b: Button) -> bool: return "Learn rules" in b.text or "Learn to fly" in b.text)
	check(not public_has_practice and store.profile == banked, "No public tutorial or profile migration")
	current_scene.queue_free()
	var deadline := Time.get_ticks_msec() + 350
	while Time.get_ticks_msec() < deadline:
		await process_frame
	if failures == 0:
		print("C14 optional briefing, all live Core practice beats, skip and no bank passed")
	quit(int(failures != 0))

func move_mouse(x: float) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = root.get_final_transform() * Vector2(x, 500)
	motion.relative = Vector2.RIGHT
	motion.screen_relative = Vector2.RIGHT
	root.push_input(motion)

func steps(count: int, steer := false) -> void:
	for _index in range(count):
		if steer:
			scene._ship._physics_process(STEP)
		scene._physics_process(STEP)
