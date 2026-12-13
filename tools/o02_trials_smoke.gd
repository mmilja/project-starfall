extends "o01_trial_snapshot_smoke.gd"

const Shield := preload("res://combat/active_shield.gd")
var emitted: Array = []
var saves: Array = []


func verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	store.save_path = "user://o02-trials-%d.save" % OS.get_process_id()
	var profile: Dictionary = store.fresh_profile()
	profile.settings = {"Music": 0, "Effects": 0, "Warning Signals": 0, "High contrast": true, "Gameplay Effects": "Low", "Reduced flash": true}
	check(store.save_profile(profile) == OK, "Isolated starter profile")
	root.get_node("Access").apply()
	for field in ["Classic", "Wide"]:
		for category in [Trials.LOANER, Trials.OWNED]:
			for mouse in [false, true]:
				await open(Trials.HOLD, category, field)
				await clear_formation(false, mouse)
				await open(Trials.THREAD, category, field)
				await clear_formation(true, mouse)
				await open(Trials.RETURN, category, field)
				await return_curve(mouse)
	var banked: Dictionary = store.profile.duplicate(true)
	var pattern: Array = []
	for rule in Trials.SHIELD_RULES:
		for mouse in [false, true]:
			await open(Trials.COMPARISON, Trials.LOANER, "Classic", rule)
			await survival(mouse)
			if pattern.is_empty():
				pattern = emitted.duplicate(true)
			else:
				check(emitted == pattern, "Identical fixed emitted times and geometry across rules and inputs")
	for rule in [Trials.CURRENT, Trials.ONE_HIT]:
		await open(Trials.COMPARISON, Trials.LOANER, "Classic", rule)
		await survival(true, true)
		check(emitted == pattern and saves == [&"Reflected"], "A purposeful reflect does not shorten or change the full pattern")
	await open(Trials.COMPARISON, Trials.LOANER, "Classic", Trials.ONE_HIT)
	await spend_once(false)
	scene.retry()
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	check(scene.run.shield_energy == 100 and scene.trial_snapshot().rule == Trials.ONE_HIT, "Retry restores one-hit charge")
	await spend_once(true)
	await open(Trials.COMPARISON, Trials.LOANER, "Classic", Trials.ONE_HIT)
	Input.action_press("active_shield")
	step(360, false, false)
	scene._launch_terminal_bolt(scene._ship.position, Vector2.DOWN)
	scene._launch_terminal_bolt(scene._ship.position, Vector2.DOWN)
	step(360, false, false)
	check(saves.size() == 1 and scene.run.lives == 2 and scene.run.shield_energy == 0, "Two actual same-step contacts: one save then life loss")
	Input.action_release("active_shield")
	await open(Trials.COMPARISON, Trials.LOANER, "Classic", Trials.NONE)
	Input.action_press("active_shield")
	step(360, false, false)
	scene._launch_terminal_bolt(scene._ship.position, Vector2.DOWN)
	step(360, false, false)
	check(saves.is_empty() and scene.run.lives == 2 and scene.run.shield_energy == 0, "None never absorbs or reflects")
	Input.action_release("active_shield")
	await quiet()
	root.get_node("LaunchContext").launch("orbital_defense")
	await scene_changed
	scene = current_scene
	await quiet()
	check(scene._shield.trial_rule == Trials.CURRENT and scene.run.shield_energy == 100 and scene.trial_snapshot().is_empty(), "Campaign shield unchanged")
	check(store.profile == banked and store.profile.owned_modules == profile.owned_modules and store.profile.sector_records.is_empty(), "Internal comparison adds no record, rule, ownership or campaign progress")
	if current_scene:
		current_scene.queue_free()
	await process_frame
	print("O02 authored trials and shield failures=", failures)
	quit(int(failures > 0))


func open(id: String, category: String, field: String, rule := Trials.CURRENT) -> void:
	if is_instance_valid(scene) and current_scene == scene:
		await quiet()
	check(root.get_node("LaunchContext").launch_trial(id, category, field, rule), "Actual trial launch " + id)
	await scene_changed
	scene = current_scene
	await quiet()
	emitted = []
	saves = []
	scene.trial_curve_emitted.connect(func(at, path): emitted.append([snappedf(at,.0001), path]))
	scene.shield_contact_resolved.connect(func(kind, _at): saves.append(kind))
	check(scene._waves.validation_errors.is_empty(), "Authored layout " + str(scene._waves.validation_errors))


func step(aim: float, fire: bool, mouse: bool) -> void:
	if fire and absf(aim - scene._ship.position.x) < 8:
		Input.action_press("primary_fire")
	else:
		Input.action_release("primary_fire")
	steer(scene._ship, aim, mouse)
	scene._physics_process(STEP)


func clear_formation(gap: bool, mouse: bool) -> void:
	var seen_mine := false
	var seen_side := false
	var captured := false
	for i in 1800:
		if scene.trial_finished() or scene.run.lives == 0:
			break
		var aim := 150.0
		var fire := false
		if gap and scene.run.elapsed_time < 4.0:
			seen_mine = seen_mine or not scene._waves.mines.is_empty()
			seen_side = seen_side or not scene._bolts.is_empty()
		else:
			var ids := [&"spore", &"gap_broadside"] if gap else [&"beacon_mender", &"beacon_escort", &"staggered_rook", &"beacon"]
			for id in ids:
				var enemy = scene._waves.belt_member(id)
				if enemy != null:
					aim = enemy.position.x
					fire = true
					break
		if not captured and not mouse and scene.trial_snapshot().category == Trials.LOANER and scene.run.elapsed_time > (2.45 if gap else 2.25):
			captured = true
			await capture("thread" if gap else "hold")
		step(aim, fire, mouse)
	Input.action_release("primary_fire")
	check(scene.trial_won() and scene.run.lives == 3, "Actual formation trial success")
	if gap:
		check(seen_mine and seen_side, "Waited through actual marked mine and side volley")
	print("O02 ",scene.trial_snapshot().id," ",scene.field_name()," ",scene.trial_snapshot().category," seconds=",scene.run.elapsed_time," lives=",scene.run.lives)


func return_curve(mouse: bool) -> void:
	var contact_at := -1.0
	var captured := false
	for tick in 600:
		if scene.trial_finished() or scene.run.lives == 0:
			break
		if scene.run.elapsed_time >= 3.65 and scene.run.elapsed_time < 3.78:
			Input.action_press("active_shield")
		else:
			Input.action_release("active_shield")
		if not captured and not mouse and scene.trial_snapshot().category == Trials.LOANER and scene.run.elapsed_time > 1.4:
			captured = true
			await capture("return")
		step(504, false, mouse)
		if contact_at < 0 and not saves.is_empty():
			contact_at = scene.run.elapsed_time
	Input.action_release("active_shield")
	check(scene.trial_won() and scene._trial_marked_return and scene._trial_return_damage and saves == [&"Reflected"] and scene.run.lives == 3, "Actual marked curved bolt returns into exposed Guard")
	print("O02 return ",scene.field_name()," ",scene.trial_snapshot().category," contact=",contact_at," finish=",scene.run.elapsed_time," saves=",saves)


func survival(mouse: bool, purposeful := false) -> void:
	var captured := false
	for tick in 3700:
		if scene.trial_finished() or scene.run.lives == 0:
			break
		var age: float = scene.run.elapsed_time
		var aim := 150.0 if age < 28.0 else 570.0
		if purposeful and age >= 26 and age < 28.8:
			aim = 216
		if purposeful and age >= 28.65 and age < 28.8:
			Input.action_press("active_shield")
		else:
			Input.action_release("active_shield")
		if not captured and not mouse and scene.trial_snapshot().rule == Trials.NONE and age > 28.4:
			captured = true
			await capture("crossing")
		step(aim, false, mouse)
	Input.action_release("active_shield")
	check(scene.trial_won() and scene.run.lives == 3 and absf(scene.run.elapsed_time-60.0) < .02 and emitted.size() == 6 and (saves.size() == 1 if purposeful else saves.is_empty()), "Same fixed minute and readable gap crossing")
	print("O02 comparison ",scene.trial_snapshot().rule," mouse=",mouse," time=",scene.run.elapsed_time," lives=",scene.run.lives," emissions=",emitted.map(func(e): return e[0]))


func spend_once(reflect: bool) -> void:
	saves.clear()
	for tick in 800:
		var age: float = scene.run.elapsed_time
		if age >= (10.65 if reflect else 10.0) and age < 10.85:
			Input.action_press("active_shield")
		else:
			Input.action_release("active_shield")
		step(150 if age < 6.0 else 504, false, true)
		if not saves.is_empty():
			break
	Input.action_release("active_shield")
	check(saves == ([&"Reflected"] if reflect else [&"Absorbed"]) and scene.run.shield_energy == 0 and scene.run.lives == 3, "Actual first curve consumes charge on " + str(reflect))
	if reflect:
		check(not scene._reflected.is_empty(), "Reflect still returns projectile")
	for tick in 180:
		step(150, false, true)
	check(scene.run.shield_energy == 0 and scene._shield_status.text == "Shield broken", "No passive recharge after break")


func capture(cue: String) -> void:
	if "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		scene.queue_redraw()
		await RenderingServer.frame_post_draw
		var path := "user://o02-%s-%s.png" % [cue, scene.field_name().to_lower()]
		check(root.get_texture().get_image().save_png(path) == OK, "Actual trial cue capture " + cue)
