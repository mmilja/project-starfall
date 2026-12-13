extends "dead_colony_smoke.gd"

const Fields := preload("res://combat/combat_field.gd")
const Intent := preload("res://combat/intent_presentation.gd")
const Enemy := preload("res://combat/encounters/enemy_definition.gd")
const Encounter := preload("res://combat/encounters/combat_encounter.gd")
const Sortie := preload("res://combat/sortie.gd")
const RookFixture := preload("res://combat/encounters/jammer_rook_fixture.tres")
var scene: Node


func verify() -> void:
	root.size = Vector2i(540, 720)
	var store := root.get_node("LocalProfile")
	store.profile = store.fresh_profile()
	store.profile.settings = {"Music": 0, "Effects": 0, "Warning Signals": 0, "Background Motion": false}
	root.get_node("Access").apply()
	for behavior in Enemy.Behavior.values():
		check(Intent.REQUIRED.has(behavior), "Inventory covers behavior " + str(behavior))
		for cue in Intent.REQUIRED.get(behavior, []):
			check(not Intent.hides(behavior, false, cue) and not Intent.hides(behavior, true, cue), "Essential cue kept " + String(cue))
		for cue in Intent.OPTIONAL.get(behavior, []):
			check(not Intent.hides(behavior, false, cue) and Intent.hides(behavior, true, cue), "Only owning tagged source hides optional prediction " + String(cue))
	for field in [Fields.CLASSIC, Fields.WIDE]:
		var expected := []
		var normal_frame: Image
		for jammed in [false, true]:
			await open_wave(RookFixture, 0, field, jammed)
			var traces := []
			for tick in 240:
				scene._physics_process(STEP)
				traces.append(snapshot())
				if tick == 99:
					var rook = scene._waves.live_enemies.front()
					check(is_equal_approx(rook.next_attack_at, 2.0) and rook.next_attack_at - scene.run.elapsed_time <= .6, "Same real .6-second warning window")
					var frame := await capture("rook-%s-%s" % ["jammed" if jammed else "normal", scene.field_name().to_lower()])
					if not jammed:
						normal_frame = frame
					elif frame != null and normal_frame != null:
						check(projected_difference(normal_frame, frame) > 40, "Actual future lane disappears; frames otherwise same geometry")
			if not jammed:
				expected = traces
			else:
				check(traces == expected, "Identical actual Rook attack clocks, paths, bolts, and contact in " + scene.field_name())
			check(scene.run.lives < 3, "Actual contact while staying in lane")
			for mouse in [false, true]:
				scene.retry()
				scene.set_physics_process(false)
				scene._ship.set_physics_process(false)
				for tick in 240:
					if scene.run.elapsed_time >= 1.4:
						steer(scene._ship, 216, mouse)
					scene._physics_process(STEP)
				check(scene.run.lives == 3, "Same safe starter escape with physical barrel cue")
		# Production mixed flag authored per enemy; no global setting.
		await open_wave(RookFixture, 1, field, false, true)
		for tick in 100:
			scene._physics_process(STEP)
		var normal = scene._waves.belt_member(&"normal_port")
		var tagged = scene._waves.belt_member(&"jammed_starboard")
		check(not normal.spawn.jammed_intent and tagged.spawn.jammed_intent and not Intent.hides(normal.definition.behavior, normal.spawn.jammed_intent, &"rook_lane") and Intent.hides(tagged.definition.behavior, tagged.spawn.jammed_intent, &"rook_lane"), "Mixed fixture preserves neighbor overlay")
		await capture("mixed-" + scene.field_name().to_lower())
		store.profile.settings["Reduced flash"] = true
		store.profile.settings["Gameplay Effects"] = "Low"
		store.profile.settings["High contrast"] = true
		store.profile.settings["Warning outlines"] = true
		scene._show_damage_feedback()
		await capture("mixed-high-contrast-" + scene.field_name().to_lower())
		# Actual pause stops clock; Retry retains authored tags, not toggles.
		scene.set_physics_process(true)
		paused = true
		var clock: float = scene.run.elapsed_time
		for tick in 5:
			await physics_frame
		check(scene.run.elapsed_time == clock, "Pause freezes same cue")
		paused = false
		scene.set_physics_process(false)
		scene.retry()
		scene.set_physics_process(false)
		scene._ship.set_physics_process(false)
		scene._physics_process(STEP)
		check(scene._waves.belt_member(&"jammed_starboard").spawn.jammed_intent and not scene._waves.belt_member(&"normal_port").spawn.jammed_intent, "Retry keeps only tagged variant")
		for key in ["Reduced flash", "Gameplay Effects", "High contrast", "Warning outlines"]:
			store.profile.settings.erase(key)
		await compare_all_behaviors(field)
	print("N01b mechanism, exact traces and normal/jammed cues failures=", failures)
	quit(int(failures > 0))


func open_wave(source: Encounter, index: int, field: Rect2, tagged: bool, keep_authored := false) -> void:
	var copy := source.duplicate_deep(Resource.DEEP_DUPLICATE_ALL) as Encounter
	var wave := copy.waves[index]
	copy.waves = [wave]
	copy.requires_terminal = false
	copy.timed_drops.clear()
	if not keep_authored:
		for spawn in wave.spawns:
			spawn.jammed_intent = tagged
	var next := (load("res://combat/sortie.tscn") as PackedScene).instantiate()
	next.encounter = copy
	next.field_rect = field
	next.fixture_results = true
	change_scene_to_node(next)
	await scene_changed
	scene = current_scene
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	check(scene._waves.validation_errors.is_empty(), "Valid matched isolated layout " + String(wave.id) + " " + str(scene._waves.validation_errors))


func snapshot() -> Array:
	var result := [scene.run.lives, scene.run.score, scene._waves.wave_index, scene.run.elapsed_time, scene.run.shield_energy, scene.run.primary_tier, scene.run.missile_charges, scene._ship.position]
	for enemy in scene._waves.live_enemies:
		result.append([enemy.spawn.id, enemy.position, enemy.health, enemy.next_attack_at, enemy.visibility, enemy.spent, enemy.dive_contact, enemy.lane_locked, enemy.lane_origin, enemy.plate_normal, enemy.opening_index])
	for bolt in scene._bolts:
		result.append([bolt.position, bolt.velocity, bolt.shieldable, bolt.age])
	for mine in scene._waves.mines:
		result.append([mine.origin, mine.active_at, mine.ends_at, mine.active])
	for activation in scene._waves.activations.values():
		result.append([activation.owner.id, activation.resolved, activation.committed, activation.charging])
	for state in scene._waves.belt.tethers + scene._waves.belt.releases:
		result.append([state.event.id, state.resolved, state.committed])
	return result


func compare_all_behaviors(field: Rect2) -> void:
	var covered := {}
	var files := ["opening_waves", "dead_colony", "ambush_fixture", "conductor_fixture",
		"mender_fixture", "mine_layer_fixture", "broadside_fixture", "rail_tender_fixture",
		"drift_pylon_fixture", "guarded_approach_fixture", "courier_call_fixture", "grappler_fixture", "salvage_barge_fixture"]
	var actual := {}
	for name in files:
		var source := load("res://combat/encounters/%s.tres" % name) as Encounter
		var types := {}
		for definition in source.enemies:
			types[definition.id] = definition.behavior
		for index in source.waves.size():
			var wave = source.waves[index]
			var found := {}
			var last := 0.0
			for spawn in wave.spawns:
				found[types[spawn.enemy_id]] = true
				last = maxf(last, spawn.at_seconds)
			if not found.keys().any(func(b): return not covered.has(b)):
				continue
			for kind in found:
				covered[kind] = true
			var reference := []
			for tagged in [false, true]:
				await open_wave(source, index, field, tagged)
				var trace := []
				for tick in roundi((last + 6.0) * 60):
					scene._physics_process(STEP)
					for enemy in scene._waves.live_enemies:
						actual[enemy.definition.behavior] = true
					trace.append(snapshot())
					if tick == 89 and name in ["courier_call_fixture", "grappler_fixture", "salvage_barge_fixture"]:
						await capture("%s-%s-%s" % [name.trim_suffix("_fixture"), "jammed" if tagged else "normal", scene.field_name().to_lower()])
				if not tagged:
					reference = trace
				else:
					check(trace == reference, "Presentation-only actual trace " + name + "/" + String(wave.id))
			print("N01b matched ", name, "/", wave.id, " ", scene.field_name(), " behaviors=", found.keys(), " frames=", reference.size())
	check(covered.size() == Enemy.Behavior.size() and actual.size() == Enemy.Behavior.size(), "All behavior fixtures actually encountered: " + str(actual.keys()))


func capture(label: String) -> Image:
	if "--capture" not in OS.get_cmdline_user_args() or DisplayServer.get_name() == "headless":
		return null
	scene.queue_redraw()
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	check(frame.save_png("user://n01b-%s.png" % label) == OK, "Native capture " + label)
	return frame


func projected_difference(normal: Image, tagged: Image) -> int:
	if normal.get_size() != tagged.get_size():
		return 0
	var count := 0
	for y in range(int(normal.get_height() * .45), int(normal.get_height() * .75)):
		for x in range(int(normal.get_width() * .46), int(normal.get_width() * .54)):
			var a := normal.get_pixel(x,y)
			var b := tagged.get_pixel(x,y)
			if Vector3(a.r-b.r, a.g-b.g, a.b-b.b).length() > .08:
				count += 1
	return count
