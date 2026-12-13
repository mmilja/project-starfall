extends "hive_smoke.gd"

const ORIGINALS := ["crimson_nebula", "the_hive"]
const MASTERIES := preload("res://combat/objective_rules.gd")
const SEED_ROUTES := ["dead_colony_remix", "event_horizon_remix", "orbital_defense_remix", "final_armada_remix"]
const TRIAD := "mastery_triad"
const SIXFOLD := "mastery_sixfold"

func run_checks() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	var context := root.get_node("LaunchContext")
	var args := OS.get_cmdline_user_args()
	var seed: int = 2 if "--mastery-seed-2" in args else (4 if "--mastery-seed-4" in args else 0)
	var mastery := TRIAD if seed == 2 else SIXFOLD
	store.save_path = "user://i02-remix-test.save" if seed == 0 else "user://l03-mastery-%d.save" % seed
	if "--reopen-remix" in args:
		check(store.load_profile() == OK, "Cold reopen")
		for source in ORIGINALS:
			check(store.profile.sector_records[source].best_score == 123456 and store.profile.remix_records[source + "_remix"].best_score > 0, "Cold records " + source)
		for id in ["threadbeam", "interceptor_pod", "quick_charge_cell"]:
			check(store.profile.owned_modules.count(id) == 1, "Cold I03 recovery " + id)
		var last_valid: Dictionary = store.profile.duplicate(true)
		check(store.save_profile(last_valid) == OK, "Rotate last published remix profile")
		var interrupted := FileAccess.open(store.save_path, FileAccess.WRITE)
		interrupted.store_8(0)
		interrupted.close()
		check(store.load_profile() == OK and store.profile == last_valid, "Interrupted primary recovers exact reward and preset state")
		var preset: Dictionary = store.profile.preset_slots[0]
		check(preset.name == "Remix patrol", "Named preset after restart")
		if seed > 0:
			check(store.profile.completed_objectives.size() == seed + 2, "All banked objectives survive restart")
			check(store.has_livery(store.profile, mastery) and preset.choices.get("livery") == mastery, "Unlocked mastery preset survives restart")
		change_scene_to_file(context.TITLE)
		await scene_changed
		current_scene.options.get_node("CombatRun").pressed.emit()
		await scene_changed
		current_scene.options.get_node("CrimsonNebula").pressed.emit()
		current_scene.options.get_node("ChooseRemix").pressed.emit()
		current_scene.options.get_node("Hangar").pressed.emit()
		await scene_changed
		current_scene.find_child(store.STARTERS.primary, true, false).pressed.emit()
		current_scene.get_node("Content/View").button_pressed = true
		current_scene.get_node("Content/Appearance/Presets/Preview").pressed.emit()
		current_scene.get_node("Content/Appearance/Equip").pressed.emit()
		current_scene.get_node("Content/Launch").pressed.emit()
		await scene_changed
		check(current_scene.sector_id == "crimson_nebula_remix" and current_scene._visual_gear == preset.gear and store.profile.appearance_choices == preset.choices, "Reapplied look and equipment at launch")
		if seed > 0:
			check(current_scene._launch_choices.get("livery") == mastery and current_scene._fittings.get_node("Livery").texture.resource_path.ends_with(mastery + ".png"), "Mastery livery fitted on cold public launch")
		check("flare_cannon" in store.profile.owned_modules and "relay_pod" in store.profile.owned_modules, "Cold salvage")
		await finish_pilot()
		return
	var order := ORIGINALS.duplicate()
	if "--reverse" in OS.get_cmdline_user_args():
		order.reverse()
	var legacy: Dictionary = store.fresh_profile()
	legacy.version = 2
	for key in ["completed_objectives", "appearance_choices", "preset_slots", "remix_records"]:
		legacy.erase(key)
	for completed in [false, true]:
		if completed:
			for id in store.catalog.sectors:
				if not store.catalog.is_remix(id):
					legacy.sector_records[id] = {"best_score": 123456}
			legacy.owned_styles.append_array(["ceramic_patrol", "heatbloom_titanium"])
			legacy.equipped_style = "ceramic_patrol"
		var file := FileAccess.open(store.save_path, FileAccess.WRITE)
		file.store_var(legacy)
		file.close()
		check(store.load_profile() == OK, "Read H profile")
		for key in legacy:
			if key != "version":
				check(store.profile[key] == legacy[key], "Preserved H field " + key)
		check(store.profile.remix_records == {} and store.profile.appearance_choices == {} and store.profile.preset_slots == [null, null, null], "Phase I defaults")
		for source in ORIGINALS:
			check(context.available(source + "_remix") == completed, "Banked prerequisite " + source)
	check(store.save_profile(store.profile) == OK, "Publish migrated profile")
	var damaged := FileAccess.open(store.save_path, FileAccess.WRITE)
	damaged.store_8(42)
	damaged.close()
	check(store.load_profile() == OK and store.profile.sector_records == legacy.sector_records, "Recover H backup")
	if seed > 0:
		# Seed the earlier banked entries outside the two public flights.
		var candidate: Dictionary = store.profile.duplicate(true)
		for index in range(seed):
			var route: String = SEED_ROUTES[index]
			candidate.completed_objectives.append(MASTERIES.BY_ROUTE[route].id)
			candidate.remix_records[route] = {"best_score": 54321 + index}
		check(store.save_profile(candidate) == OK and store.load_profile() == OK, "Reopen pre-livery objective records")
		check(store.has_livery(store.profile, TRIAD) == (seed >= 3), "Prior banked records backfill Triad")
		check(not store.has_livery(store.profile, SIXFOLD), "Sixfold stays locked")
	for source in order:
		var id: String = source + "_remix"
		for mouse in [false, true]:
			store.profile.settings.primary_fire = {"key": KEY_V}
			store.profile.settings["Reduced flash"] = mouse
			store.profile.settings["Reduced shake"] = mouse
			store.profile.settings["Effects"] = 0
			store.profile.settings["Music"] = 0
			root.get_node("Access").apply()
			change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
			await scene_changed
			current_scene.options.get_node("CombatRun").pressed.emit()
			await scene_changed
			if context.sector_id != source:
				if context.sector_id == id:
					current_scene.options.get_node("ChooseOriginal").pressed.emit()
				else:
					current_scene.options.get_node(store.catalog.sectors[source].display_name.to_pascal_case()).pressed.emit()
			current_scene.options.get_node("ChooseRemix").pressed.emit()
			check(current_scene.options.get_node("Briefing").text.contains("Carrier recovery") or current_scene.options.get_node("Briefing").text.contains("Owned"), "Public recovery briefing")
			var objective := "clean_approach" if source == "crimson_nebula" else "clear_floor"
			var rule: Dictionary = preload("res://combat/objective_rules.gd").BY_ROUTE[id]
			current_scene.options.get_node(("Launch with " + str(rule.label)).to_pascal_case()).pressed.emit()
			await scene_changed
			var scene := current_scene
			scene.set_physics_process(false)
			scene._ship.set_physics_process(false)
			check(scene.sector_id == id and scene._waves.validation_errors.is_empty(), "Title launch " + id)
			check(scene.get_node("%RouteName").text == store.catalog.sectors[id].display_name, "Remix route HUD " + id)
			var old: Dictionary = store.profile.duplicate(true)
			var count: int = old.completed_objectives.size()
			var unlock := ""
			if not mouse:
				unlock = {2: TRIAD, 5: SIXFOLD}.get(count, "")
			var path: String = store.save_path
			if not mouse:
				store.save_path += "/missing"
			await fly_route(scene, mouse)
			var result_word := "missed" if mouse else "goal met"
			check(scene.get_node("%ObjectiveStatus").visible and result_word in scene.get_node("%ObjectiveStatus").text, "HUD reports attempt with current effects")
			check(scene.completed_objective() == ("" if mouse else objective), "Phase I matching and missed " + objective)
			var recovery := "threadbeam" if source == "crimson_nebula" else "interceptor_pod"
			check(scene.run.pending_unlocks.has(recovery) and store.profile == old, "Marked carrier pending until victory")
			if scene._waves.wave_index != 3:
				for enemy in scene._waves.live_enemies:
					print("Remaining ", enemy.spawn.id, " position=", enemy.position, " health=", enemy.health, " ship=", scene._ship.position)
				check(false, "Could not reach boss")
				quit(1)
				return
			if source == ORIGINALS[0]:
				await check_frigate(scene, mouse, mouse, false, true)
			else:
				await fly_regent(scene, 0, mouse, false)
			if not mouse:
				check(store.profile == old and scene.get_node("%SaveRetry").visible, "Unbanked result on failed write")
				if not unlock.is_empty():
					check(not store.has_livery(store.profile, unlock), "Failed bank keeps livery locked")
					check(scene._final_score.text.contains("Pending livery: " + unlock.capitalize()), "Pending threshold shown")
				store.save_path = path
				var score: int = scene.run.score
				scene.run.score = 0
				scene._openings.clear()
				scene.run.pending_unlocks.clear()
				scene.get_node("%SaveRetry").pressed.emit()
				check(store.profile.remix_records[id].best_score >= score, "Retry used captured score")
				scene.run.score = score
			check(result_word in scene._final_score.text and "Victory banked" in scene._final_score.text, "Results separate attempt and bank")
			check(scene._victory_saved and store.load_profile() == OK, "Reopen banked victory")
			check(store.profile.completed_objectives.count(objective) == 1, "Reopened unique objective after retry and missed victory")
			check(store.profile.completed_objectives.size() == count + int(not mouse), "Only a new successful attempt adds credit")
			if unlock.is_empty():
				check(not scene._final_score.text.contains("Unlocked livery:"), "No extra threshold award")
			else:
				check(store.has_livery(store.profile, unlock), "Threshold banked on retry")
				check(scene._final_score.text.contains("Unlocked livery: " + unlock.capitalize()), "Banked threshold shown")
				var unchanged: Dictionary = store.profile.duplicate(true)
				var no_rewards: Dictionary[StringName, String] = {}
				check(store.pending_liveries(id, objective).is_empty() and store.bank_victory(id, no_rewards, 0, {}, false, -1, objective) == OK and store.profile == unchanged, "Rebanking the same objective grants no extra credit")
			check(store.profile.sector_records == legacy.sector_records and store.profile.remix_records[id].best_score == maxi(scene.run.score, old.remix_records.get(id, {}).get("best_score", 0)), "Independent best")
			check(store.profile.owned_modules.count(recovery) == 1, "Carrier banked once")
			check(store.profile.owned_modules.count("quick_charge_cell") == int(source == order.back()), "Both remix clears bank the cell once")
			for other in old.remix_records:
				if other != id:
					check(store.profile.remix_records[other] == old.remix_records[other], "Other remix best")
			if mouse:
				scene.get_node("%RetryButton").pressed.emit()
				check("0/1" in scene.get_node("%ObjectiveStatus").text, "Retry resets selected goal")
				check(scene.sector_id == id and scene.run.elapsed_time == 0, "Same route Retry")
			else:
				scene.get_node("%DefeatReturnButton").pressed.emit()
				await scene_changed
				current_scene.get_node("Content/Launch").pressed.emit()
				await scene_changed
				check(current_scene.sector_id == id, "Public Hangar relaunch")
	# Use the final public Retry sortie to verify that defeat discards a pending recovery.
	var defeated := current_scene
	var before_defeat: Dictionary = store.profile.duplicate(true)
	defeated.run.pending_unlocks[&"threadbeam"] = "Threadbeam"
	while defeated.run.lives > 0:
		defeated.run.advance(defeated.run.INVULNERABILITY_SECONDS + 0.1)
		defeated.run.try_take_hit()
	check(defeated._defeat_menu.visible and store.profile == before_defeat and defeated.run.pending_unlocks.is_empty(), "Defeat discards pending recovery")
	check("Attempt:" in defeated._final_score.text and "unbanked" in defeated._final_score.text, "Defeat reports unbanked attempt")
	defeated.get_node("%RetryButton").pressed.emit()
	check(defeated._objective.id == ("clear_floor" if order.back() == "the_hive" else "clean_approach") and "0/1" in defeated.get_node("%ObjectiveStatus").text, "Defeat Retry keeps selection with fresh facts")
	while defeated.run.lives > 0:
		defeated.run.advance(defeated.run.INVULNERABILITY_SECONDS + 0.1)
		defeated.run.try_take_hit()
	defeated.get_node("%SectorSelect").pressed.emit()
	await scene_changed
	check(context.sector_id == order.back() + "_remix", "Results returns to selected briefing")
	current_scene.options.get_node("LaunchSortie").pressed.emit()
	await scene_changed
	defeated = current_scene
	check(defeated._objective.is_empty() and not defeated.get_node("%ObjectiveStatus").visible, "Ordinary launch clears objective")
	while defeated.run.lives > 0:
		defeated.run.advance(defeated.run.INVULNERABILITY_SECONDS + 0.1)
		defeated.run.try_take_hit()
	defeated.get_node("%DefeatReturnButton").pressed.emit()
	await scene_changed
	current_scene.find_child("threadbeam", true, false).pressed.emit()
	current_scene.get_node("Content/View").button_pressed = true
	current_scene.selectors.wingtips.pressed.emit()
	if seed > 0:
		var choices: Array = preload("res://art/vanguard/fittings.gd").OPTIONS.livery
		for index in range(choices.find(mastery) + 1):
			current_scene.selectors.livery.pressed.emit()
		check(current_scene.preview_choices.get("livery") == mastery, "Unlocked livery preview")
	current_scene.get_node("Content/Appearance/Equip").pressed.emit()
	current_scene.get_node("Content/Appearance/Presets/Name").text = "Remix patrol"
	current_scene.get_node("Content/Appearance/Presets/Save").pressed.emit()
	check(store.profile.preset_slots[0].gear.primary == "threadbeam" and not store.profile.preset_slots[0].choices.is_empty(), "Save named recovery fitting")
	if seed > 0:
		check(store.profile.preset_slots[0].choices.get("livery") == mastery, "Mastery livery saved in preset")
		print("L03 mastery objective bank passed with seed ", seed)
	await finish_pilot()


func finish_pilot() -> void:
	current_scene.queue_free()
	await process_frame
	var until := Time.get_ticks_msec() + 400
	while Time.get_ticks_msec() < until:
		await process_frame
	quit(int(failures > 0))

func fly_route(scene: Node, mouse: bool) -> void:
	var lanes := {}
	var observed := {}
	for tick in 10800:
		var waves = scene._waves
		var index: int = waves.wave_index
		if not observed.has(str(index)):
			observed[str(index)] = true
			print("Entry ", index, " ship=", scene._ship.position)
		if index == 3 or scene.run.lives == 0:
			break
		var age: float = scene.run.elapsed_time - waves._wave_started_at
		var aim := 360.0
		var fire := false
		for enemy in waves.live_enemies:
			if enemy.visibility < 1.0 or enemy.route.exits_on_completion:
				continue
			if not lanes.has(enemy.position):
				lanes[enemy.position] = firing_x(scene._ship, enemy.position)
			aim = lanes[enemy.position]
			fire = true
			break
		if not waves.mines.is_empty():
			observed[index] = true
		if scene.sector_id == "the_hive_remix" and age < 3.0:
			aim = 200
			fire = false
		if mouse and index == 0 and scene.sector_id == "crimson_nebula_remix" and age < 4.1:
			fire = false
		if not mouse and index == 0:
			var point := Vector2(320, 220) if scene.sector_id == "crimson_nebula_remix" else Vector2(360, 260)
			if age < (4.0 if scene.sector_id == "crimson_nebula_remix" else 2.2):
				aim = firing_x(scene._ship, point)
				fire = age > (1.9 if scene.sector_id == "crimson_nebula_remix" else 0.85)
		steer(scene._ship, aim, mouse)
		set_remapped_fire(fire and absf(scene._ship.position.x - aim) < 8)
		scene._physics_process(STEP)
		if waves.wave_index != index:
			print(scene.sector_id, " mouse=", mouse, " wave=", index, " clear_tick=", tick+1, " lives=", scene.run.lives)
			check(waves.mines.is_empty(), "Outstanding mine resolved at transition")
		var frame_key := "wave%d" % index
		if index == 2 and age > 6.9:
			frame_key += "-late"
		if "--render-remix" in OS.get_cmdline_user_args() and index < 3 and age >= 1.45 and not observed.has(frame_key):
			observed[frame_key] = true
			scene.queue_redraw()
			await RenderingServer.frame_post_draw
			var frame := root.get_texture().get_image()
			check(frame != null and frame.save_png("user://%s-%s-%s-muted.png" % [scene.sector_id, frame_key, "reduced" if mouse else "full"]) == OK, "Rendered remix frame")
	set_remapped_fire(false)
	if scene.sector_id == "the_hive_remix":
		check(observed.has(0) and observed.has(1), "Witness isolated mine and holding carrier mine")


func set_remapped_fire(down: bool) -> void:
	if Input.is_action_pressed("primary_fire") != down:
		var event := InputEventKey.new()
		event.physical_keycode = KEY_V
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()
