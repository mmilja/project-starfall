extends "dead_colony_smoke.gd"

const Fields := preload("res://combat/combat_field.gd")
const Wide := preload("res://combat/encounters/wide_layouts.gd")
const Belt := preload("res://combat/encounters/derelict_belt.tres")
const Intent := preload("res://combat/intent_presentation.gd")
var scene: Node


func verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	for field in [Fields.CLASSIC, Fields.WIDE]:
		for mouse in [false, true]:
			await open_route(field, false, "pulse_cannon", true)
			await fly(mouse)
		for trial in ["quiet_survivor", "main_removed", "committed_hazard"]:
			var starter_order := []
			for primary in ["pulse_cannon", "plasma_spreader"]:
				await open_route(field, true, primary, false)
				var trace := await pacing(trial, primary, field, false)
				if trial == "main_removed":
					if primary == "pulse_cannon":
						starter_order = trace[5]
						check(not starter_order.is_empty() and starter_order[0] == "cross_barge", "Starter center target is the barge")
					else:
						check(not trace[5].is_empty() and trace[5][0] != "cross_barge" and trace[5] != starter_order, "Spreader coverage actually changes kill order")
				if trial == "main_removed" and primary == "pulse_cannon":
					await open_route(field, true, primary, true)
					var tagged := await pacing(trial, primary, field, true)
					check(trace == tagged, "One actual matched jammed ending has identical simulation")
	if current_scene:
		current_scene.queue_free()
	await process_frame
	print("N02 actual Belt route and pacing failures=", failures)
	quit(int(failures > 0))


func open_route(field: Rect2, isolated: bool, primary: String, tagged: bool) -> void:
	var store := root.get_node("LocalProfile")
	store.profile = store.fresh_profile()
	store.profile.settings = {"Music": 0, "Effects": 0, "Warning Signals": 0, "Background Motion": false}
	if primary != "pulse_cannon":
		store.profile.owned_modules.append(primary)
		store.profile.equipment.primary = primary
	root.get_node("Access").apply()
	var copy := Belt.duplicate_deep(Resource.DEEP_DUPLICATE_ALL) as CombatEncounter
	if isolated:
		copy.waves = [copy.waves[3]]
		copy.requires_terminal = false
	if not tagged or isolated:
		for wave in copy.waves:
			for spawn in wave.spawns:
				spawn.jammed_intent = isolated and tagged and spawn.id == &"cross_port"
	if field == Fields.WIDE:
		copy = Wide.authored("derelict_belt", copy)
	var next := (load("res://combat/derelict_belt_fixture.tscn") as PackedScene).instantiate()
	# Fixed-step muted pilots do not open audio playbacks during rapid scene swaps.
	for child in next.get_children():
		if child is AudioStreamPlayer:
			child.stream = null
	next.encounter = copy
	next.field_rect = field
	change_scene_to_node(next)
	await scene_changed
	scene = current_scene
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	check(scene._waves.validation_errors.is_empty(), "Actual authored Belt layout " + str(scene._waves.validation_errors))
	check(scene._visual_gear.primary == primary and scene.get_node("%RouteName").text.contains("Derelict Belt"), "Actual fixture route/gear")


func fly(mouse: bool) -> void:
	var previous := -1
	var wave_lives := 3
	var seen := {}
	var captures := {}
	scene.run.life_lost.connect(func(cause, lives): print("N02 loss ", scene.field_name(), " wave=", scene._waves.wave_index, " time=", scene.run.elapsed_time-scene._waves._wave_started_at," cause=",cause," lives=",lives," ship=",scene._ship.position, " bolts=",scene._bolts.map(func(b): return b.position)))
	for tick in 18000:
		var director = scene._waves
		var wave: int = director.wave_index
		if wave >= 4 or scene.run.lives == 0:
			break
		var age: float = scene.run.elapsed_time - director._wave_started_at
		if wave != previous:
			wave_lives = scene.run.lives
			previous = wave
		var aim := 360.0
		var fire := false
		var target = null
		match wave:
			0:
				if age + 0.000001 < 4.25:
					aim = 570
					check(director.live_enemies.is_empty(), "No other threat before debris passage clears")
					if director.current_rail() != null:
						seen.debris = true
						if age > 1 and not captures.has("debris"):
							captures.debris = true
							if not mouse:
								await capture("debris-" + scene.field_name().to_lower())
				else:
					aim = 570
					if not director.live_enemies.is_empty():
						var rook = director.live_enemies.front()
						check(rook.spawn.id == &"teaching_rook" and rook.spawn.jammed_intent, "Only one familiar tagged Rook after passage")
						seen.jammer = true
					if age > 5.55 and age < 6.05 and not captures.has("jammer"):
						captures.jammer = true
						if not mouse:
							await capture("jammer-" + scene.field_name().to_lower())
					if age > 7.45:
						target = director.belt_member(&"teaching_rook")
			1:
				if mouse and age < 3.85:
					aim = 180
				else:
					target = director.belt_member(&"wake_anchor")
					if target == null:
						target = director.belt_member(&"wake_grappler")
			2:
				if age < 4.25:
					aim = 360
				else:
					target = first_present([&"escort_barge", &"escort_port", &"escort_starboard"])
			3:
				if age <= 5.05:
					aim = 180
					if age >= 4.2 and age < 5 and director.belt.tethers[0].committed and director.belt_member(&"cross_port") != null:
						seen.overlap = true
						if age > 4.75 and director.belt_member(&"cross_starboard") != null and not captures.has("overlap"):
							captures.overlap = true
							seen.dense = true
							if not mouse:
								await capture("overlap-" + scene.field_name().to_lower())
				else:
					if not seen.has("safe"):
						seen.safe = true
						check(scene.run.lives == wave_lives, "Final overlap safe route preserves lives")
					# After the staggered entries, cross back to the central safe
					# corridor for the actual first starboard volley. Resume
					# target work after it has passed the contact lane.
					if age >= 6.2 and age < 7.6:
						aim = 360
					else:
						target = first_present([&"cross_port", &"cross_starboard", &"cross_barge", &"cross_grappler", &"cross_anchor"])
		if target != null:
			aim = target.position.x
			var safe := dodge(aim)
			fire = is_equal_approx(aim, safe)
			aim = safe
		control(aim, fire, mouse)
		if wave != director.wave_index:
			print("N02 ", scene.field_name(), " mouse=", mouse, " wave=", wave, " clear_s=", age + STEP, " lives=", scene.run.lives)
	for action in ["primary_fire", "steer_left", "steer_right"]:
		Input.action_release(action)
	check(scene._waves.wave_index == 4 and scene.run.lives == 3 and seen.get("dense", false) and seen.get("debris", false) and seen.get("jammer", false) and seen.get("overlap", false) and seen.get("safe", false), "Four full starter clears, readable taught jammer and final overlap")
	check(scene._ship.used_mouse if mouse else scene._ship.used_keyboard, "Actual selected steering")


func first_present(ids: Array):
	for id in ids:
		var enemy = scene._waves.belt_member(id)
		if enemy != null:
			return enemy
	return null


func control(aim: float, fire: bool, mouse: bool) -> void:
	if fire and absf(aim - scene._ship.position.x) < 7:
		Input.action_press("primary_fire")
	else:
		Input.action_release("primary_fire")
	steer(scene._ship, aim, mouse)
	scene._physics_process(STEP)


func dodge(desired: float) -> float:
	var ship: Vector2 = scene._ship.position
	var lanes: Array[float] = []
	for bolt in scene._bolts:
		if bolt.position.y > ship.y - 260 and bolt.position.y < ship.y + 25:
			lanes.append(bolt.position.x)
	var best := INF
	var answer := desired
	for x in [desired, ship.x, ship.x-75, ship.x+75, desired-75, desired+75, 72.0, 648.0]:
		var candidate: float = clampf(x, scene.field_rect.position.x+72, scene.field_rect.end.x-72)
		var clear := true
		for lane in lanes:
			if absf(candidate-lane) < 46 or ((ship.x-lane)*(candidate-lane) < 0 and absf(ship.x-lane)>46):
				clear = false
				break
		if clear and absf(candidate-desired) < best:
			best = absf(candidate-desired)
			answer = candidate
	return answer


# Controlled ending setup uses actual accepted target damage to isolate the
# final clear condition. The remaining fight uses actual player fire/steering.
func pacing(trial: String, primary: String, field: Rect2, tagged: bool) -> Array:
	var far: float = field.end.x - 72.0
	for tick in 100:
		steer(scene._ship, far, true)
	scene._physics_process(STEP)
	if trial == "quiet_survivor":
		kill(&"cross_grappler")
		kill(&"cross_barge")
	elif trial == "main_removed":
		kill(&"cross_grappler")
	else:
		for tick in 251:
			control(180, false, true)
		check(scene._waves.belt.tethers[0].committed, "Controlled ending has actual committed hazard")
		kill(&"cross_grappler")
		kill(&"cross_barge")
		kill(&"cross_port")
	var log := []
	var previous := ""
	var start: float = scene.run.elapsed_time
	var old_at: float = start
	var max_quiet := 0.0
	var old_quiet := false
	var tagged_seen := false
	var actual_kill_order := []
	var previous_ids := []
	for tick in 3600:
		if scene._waves.wave_index == 1 or scene.run.lives == 0:
			break
		var tagged_enemy = scene._waves.belt_member(&"cross_port")
		if tagged_enemy != null and tagged_enemy.spawn.jammed_intent and tagged_enemy.next_attack_at - scene.run.elapsed_time < .6:
			tagged_seen = true
		var live_ids := []
		for living in scene._waves.live_enemies:
			live_ids.append(String(living.spawn.id))
		for id in previous_ids:
			if id not in live_ids:
				actual_kill_order.append(id)
		previous_ids = live_ids
		var snapshot := blockers()
		var label: String = str(snapshot.ids) + "/" + str(snapshot.pressure)
		if label != previous:
			if old_quiet:
				max_quiet = maxf(max_quiet, scene.run.elapsed_time - old_at)
			log.append([snappedf(scene.run.elapsed_time-start,.001), snapshot.ids, snapshot.pressure])
			previous = label
			old_at = scene.run.elapsed_time
			old_quiet = snapshot.ids.size() == 1 and not snapshot.pressure
		var enemy = first_present([&"cross_barge", &"cross_port", &"cross_starboard", &"cross_grappler", &"cross_anchor"])
		var aim := 180.0
		var fire := false
		if trial == "main_removed" and scene.run.elapsed_time < 4.76:
			aim = 360
		elif trial == "main_removed" and primary == "plasma_spreader" and (scene._waves.belt_member(&"cross_port") != null or scene._waves.belt_member(&"cross_starboard") != null):
			# From the same central gap, the fan's side shots can cover
			# both offset escorts instead of targeting the barge directly.
			aim = dodge(360)
			fire = is_equal_approx(aim, 360)
		elif enemy:
			aim = dodge(enemy.position.x)
			fire = is_equal_approx(aim, enemy.position.x)
		if scene._waves.belt.tethers[0].committed and scene.run.elapsed_time < scene._waves.belt.tethers[0].event.ends_at() and aim > 235 and aim < 485:
			aim = 180
			fire = false
		control(aim, fire, true)
	if old_quiet:
		max_quiet = maxf(max_quiet, scene.run.elapsed_time - old_at)
	for action in ["primary_fire", "steer_left", "steer_right"]:
		Input.action_release(action)
	check(scene._waves.wave_index == 1 and scene.run.lives > 0, "Controlled ending actually clears with " + primary)
	if tagged:
		check(tagged_seen, "Matched tagged escort actually enters its physical warning")
	var result := [log, snappedf(scene.run.elapsed_time-start,.001), scene.run.lives, scene.run.score, snappedf(max_quiet,.001), actual_kill_order]
	print("N02 pacing field=", scene.field_name(), " trial=", trial, " gear=", primary, " tagged=", tagged, " blockers/pressure=", log, " clear_s=", result[1], " lives=", result[2], " longest quiet solo=", result[4], " flag=", max_quiet > 3.0, " actual_kill_order=", actual_kill_order)
	return result


func blockers() -> Dictionary:
	var director = scene._waves
	var ids := []
	var pressure: bool = not scene._bolts.is_empty()
	for enemy in director.live_enemies:
		ids.append(String(enemy.spawn.id))
		if enemy.definition.behavior == EnemyDefinition.Behavior.ROOK:
			pressure = true
	for state in director.belt.tethers:
		if not state.resolved or (state.committed and scene.run.elapsed_time < state.event.ends_at()):
			ids.append(String(state.event.id))
			pressure = true
	for state in director.belt.releases:
		if not state.resolved:
			ids.append(String(state.event.id))
			pressure = true
	for i in range(director._next_spawn, director._spawns.size()):
		ids.append("scheduled:" + String(director._spawns[i].id))
		pressure = true
	ids.sort()
	return {"ids": ids, "pressure": pressure}


func kill(id: StringName) -> void:
	var enemy = scene._waves.belt_member(id)
	check(enemy != null, "Actual controlled source " + String(id))
	if enemy != null:
		scene._range.hit_target(enemy.position + Vector2.DOWN*30, enemy.position, 100, null, true)


func capture(label: String) -> void:
	if "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		scene.queue_redraw()
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("user://n02-%s.png" % label)==OK, "Actual capture "+label)
