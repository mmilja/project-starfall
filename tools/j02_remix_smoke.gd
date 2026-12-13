extends "dead_colony_smoke.gd"

func verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	var ctx := root.get_node("LaunchContext")
	var chain := "--l04-chain" in OS.get_cmdline_user_args()
	store.save_path = "user://i02-remix-test.save" if chain else "user://j02-remixes.save"
	if "--reopen" in OS.get_cmdline_user_args():
		check(store.load_profile() == OK, "Cold reopen of banked victories")
		if chain:
			check(store.profile.completed_objectives.size() == 4 and store.profile.remix_records.size() == 4, "Four actual objectives survive restart")
			check(store.has_livery(store.profile, "mastery_triad") and not store.has_livery(store.profile, "mastery_sixfold"), "Third objective unlock survives restart")
		for module in ["sweep_disc", "vector_lens", "induction_coil", "flux_regulator"]:
			check(store.profile.owned_modules.count(module) == 1, "Cold reward " + module)
		change_scene_to_file(ctx.TITLE)
		await scene_changed
		current_scene.options.get_node("CombatRun").pressed.emit()
		await scene_changed
		for source: String in ["dead_colony", "event_horizon"]:
			current_scene.options.get_node(store.catalog.sectors[source].display_name.to_pascal_case()).pressed.emit()
			var expected := 123456 if chain else 1200
			check(current_scene.options.get_node("Briefing").text.contains("Personal best   %d" % expected), "Original best on reopen")
			current_scene.options.get_node("ChooseRemix").pressed.emit()
			var best: int = store.profile.remix_records[source + "_remix"].best_score
			var briefing: String = current_scene.options.get_node("Briefing").text
			check(best > 0 and briefing.contains("Completed") and briefing.contains("Personal best   %d" % best), "Remix best on reopen")
		quit(int(failures > 0))
		return
	if chain:
		check(store.load_profile() == OK and store.profile.completed_objectives.size() == 2, "Open actual banked Phase I objective profile")
		check(store.profile.sector_records.size() == 6 and store.profile.remix_records.size() == 2, "Preserve earlier originals and remixes")
		var candidate: Dictionary = store.profile.duplicate(true)
		candidate.equipment = store.STARTERS.duplicate()
		check(store.save_profile(candidate) == OK, "Starter gear without changing preset/ownership")
	else:
		store.profile = store.fresh_profile()
	var chain_start: Dictionary = store.profile.duplicate(true)
	var empty: Dictionary[StringName, String] = {}
	for source: String in ["dead_colony", "event_horizon"]:
		var id := source + "_remix"
		check(ctx.available(id) == chain, "Original clear prerequisite")
		change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
		await scene_changed
		current_scene.options.get_node("CombatRun").pressed.emit()
		await scene_changed
		current_scene.options.get_node(store.catalog.sectors[source].display_name.to_pascal_case()).pressed.emit()
		check(current_scene.options.has_node("ChooseRemix") == chain, "Original clear gates remix")
		if chain:
			pass # Earlier migrated profile already cleared originals.
		elif source == "event_horizon":
			check(store.bank_victory(source, empty, 1200) == OK, "Bank original")
		else:
			var legacy: Dictionary = store.profile.duplicate(true)
			legacy.version = 2
			for field in ["completed_objectives", "preset_slots", "remix_records", "appearance_choices"]:
				legacy.erase(field)
			legacy.sector_records[source] = {"best_score": 1200}
			var file := FileAccess.open(store.save_path, FileAccess.WRITE)
			file.store_var(legacy)
			file.close()
			check(store.load_profile() == OK, "Load migrated original clear")
		current_scene.options.get_node("OrbitalDefense").pressed.emit()
		current_scene.options.get_node(store.catalog.sectors[source].display_name.to_pascal_case()).pressed.emit()
		current_scene.options.get_node("ChooseRemix").pressed.emit()
		check(current_scene.options.get_node("Briefing").text.contains("Incomplete"), "Independent remix record")
		current_scene.options.get_node("Hangar").pressed.emit()
		await scene_changed
		var objective := "disarmed" if source == "dead_colony" else "return_path"
		current_scene.get_node("Content/Back").pressed.emit()
		await scene_changed
		var rule: Dictionary = preload("res://combat/objective_rules.gd").BY_ROUTE[id]
		current_scene.options.get_node(("Launch with " + str(rule.label)).to_pascal_case()).pressed.emit()
		await scene_changed
		var scene := current_scene
		check(scene.sector_id == id and scene._waves.validation_errors.is_empty(), str(scene._waves.validation_errors))
		if not scene._waves.validation_errors.is_empty():
			quit(1)
			return
		var originals: Dictionary = store.profile.sector_records.duplicate(true)
		var previous: Dictionary = store.profile.remix_records.duplicate(true)
		var high := 0
		for mouse in [false, true]:
			var entry := {}
			for alternate in [false, true]:
				var evidence := await fly(scene, mouse, alternate, source == "dead_colony")
				check(scene.completed_objective() == (objective if alternate == (source == "event_horizon") else ""), "Matched objective flight " + objective)
				if evidence.is_empty():
					quit(1)
					return
				print(id, " mouse=", mouse, " alternate=", alternate, " ", evidence)
				check(scene._ship.used_mouse if mouse else scene._ship.used_keyboard, "Starter steering exercised")
				check(evidence.entry.gear == store.STARTERS and evidence.entry.tier == 1, "Matched starter loadout")
				if not alternate:
					entry = evidence.entry
				else:
					check(evidence.entry == entry, "Matched featured wave entry")
				var part := 2 if source == "dead_colony" else 1
				var boss = scene._terminal
				var missed: bool = mouse and alternate
				check(boss.survivors.is_empty() if missed else boss.survivors.has(part), "Original boss salvage outcome")
				var carrier: String = store.catalog.sectors[id].carrier
				check(scene.run.pending_unlocks.has(carrier), "Marked carrier in pending rewards")
				var prior: Dictionary = store.profile.duplicate(true)
				var earns_triad: bool = chain and prior.completed_objectives.size() == 2 and scene.completed_objective() == objective
				var path: String = store.save_path
				if not mouse and not alternate:
					store.save_path += "/missing"
				if not missed:
					boss.confirm_salvage(part)
				if not mouse and not alternate:
					check(scene.get_node("%SaveRetry").visible and carrier not in store.profile.owned_modules, "Failed write leaves recovery pending")
					if earns_triad:
						check(store.profile == prior and not store.has_livery(store.profile, "mastery_triad") and "Pending livery: Mastery Triad" in scene._final_score.text, "Third objective and livery pending together")
					store.save_path = path
					scene.run.pending_unlocks.clear()
					scene.get_node("%SaveRetry").pressed.emit()
				check(store.profile.owned_modules.count(carrier) == 1, "Carrier banked once")
				check(scene._victory_saved and store.load_profile() == OK, "Victory banked")
				if earns_triad:
					check(store.has_livery(store.profile, "mastery_triad") and "Unlocked livery: Mastery Triad" in scene._final_score.text, "Third actual objective unlocks Triad after bank")
				var expected_count := int(source == "dead_colony" or alternate or mouse)
				check(store.profile.completed_objectives.count(objective) == expected_count, "Unique completion alongside ordinary victory")
				var reward := "induction_coil" if part == 2 else "flux_regulator"
				check(store.profile.owned_modules.count(reward) == 1, "Salvage retained once")
				check(store.profile.sector_records == originals, "Original records unchanged")
				for other in previous:
					check(previous[other] == store.profile.remix_records[other], "Other remix untouched")
				check(scene._final_score.text.contains(store.catalog.sectors[id].display_name), "Remix results")
				high = maxi(high, scene.run.score)
				check(store.profile.remix_records[id].best_score == high, "Best retained on replay")

				if mouse and alternate:
					check(scene.run.score < high, "Lower scoring final replay")
				scene.get_node("%RetryButton").pressed.emit()
				check(scene.sector_id == id and scene.run.elapsed_time == 0, "Retry route context")
	if chain:
		check(store.profile.sector_records == chain_start.sector_records and store.profile.remix_records.size() == 4 and store.profile.completed_objectives.size() == 4, "Four independent actual objective records")
		for id in chain_start.remix_records:
			check(store.profile.remix_records[id] == chain_start.remix_records[id], "Earlier remix best retained " + id)
		check(store.profile.preset_slots == chain_start.preset_slots, "Prior preset preserved")
	current_scene.queue_free()
	await process_frame
	var until := Time.get_ticks_msec() + 400
	while Time.get_ticks_msec() < until:
		await process_frame
	quit(int(failures > 0))


func dodge_aim(scene: Node, desired: float) -> float:
	var ship: Vector2 = scene._ship.position
	var lanes: Array[float] = []
	for bolt in scene._bolts:
		if bolt.position.y > ship.y - 180 and bolt.position.y < ship.y + 24:
			if bolt.curve != null:
				var at: Vector2 = bolt.curve.position_at(minf(bolt.age + 0.2, 1.5))
				lanes.append(at.x)
			else:
				lanes.append(bolt.position.x)
	if lanes.is_empty():
		return desired
	var best := INF
	var answer := desired
	for x in [desired, ship.x, ship.x - 75, ship.x + 75, desired - 75, desired + 75, 72.0, 648.0]:
		var candidate: float = clampf(x, 72, 648)
		var clear := true
		for lane in lanes:
			if absf(candidate - lane) < 42 or ((ship.x - lane) * (candidate - lane) < 0 and absf(ship.x - lane) > 42):
				clear = false
				break
		if clear and absf(candidate - desired) < best:
			best = absf(candidate - desired)
			answer = candidate
	return answer


func fly(scene: Node, mouse: bool, alternate: bool, dc: bool) -> Dictionary:
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	var w = scene._waves
	var flat: bool = scene._ship.flight_profile == preload("res://prototype/flight_path.gd").Profile.FLAT
	var log := {}
	var aims := {}
	var resolved := func(owner, attack, committed, at):
		if owner == &"switchyard_tender":
			check(attack == &"switchyard_rail" and committed == alternate, "Tender decision")
			log.tender_step = roundi((at - w._wave_started_at) / STEP)
	var reflected := func(curve, contact):
		if curve.controller_id == &"bend_and_brake_pylon" and curve.emitter_id == &"bend_and_brake_rook" and curve.attack_id == &"bend_and_brake_curve" and curve.bolt_index == 0:
			log.reflect_seconds = curve.launched_at + contact - w._wave_started_at
			log.reflect_step = ceili(log.reflect_seconds / STEP)
	w.controller_resolved.connect(resolved)
	scene.assisted_curve_reflected.connect(reflected)
	var previous := -1
	var entry_lives := 0
	var featured := 0 if dc else 2
	for tick in 12000:
		var i: int = w.wave_index
		var age: float = scene.run.elapsed_time - w._wave_started_at
		var step := roundi(age / STEP)
		var aim := 504.0
		var target := Vector2.ZERO
		var boss = scene._terminal
		if i != previous and i == featured:
			log.entry = {"position": scene._ship.position, "tier": scene.run.primary_tier, "gear": scene._visual_gear.duplicate()}
			entry_lives = scene.run.lives
		previous = i
		if scene.run.lives == 0 or (boss != null and boss.outcome != boss.Outcome.FIGHTING):
			break
		if boss != null:
			var part := 1 if dc and boss.hp[1] > 0 else 0
			var salvage := 2 if dc else 1
			if mouse and alternate and boss.hp[salvage] > 0:
				part = salvage
			if not flat or boss.exposed(part):
				target = boss.target_center(part)
			else:
				aim = 640
		elif dc and i == 0 and alternate:
			aim = 360 if age < 3 else 216
			var rail = w.current_rail()
			if rail != null and w.rail_active(rail) and absf(scene._ship.position.x - 216) < 6:
				if not log.has("dodge_step"):
					log.dodge_step = step
		elif i == 1 and age < 5.6:
			for enemy in w.live_enemies:
				if enemy.required and age > 5 and enemy.position == Vector2(426, 335):
					log.hold = true
		elif i == 2 and (not dc or age < 5):
			aim = 504 if dc or (alternate and age < 3.55) else 575
			var rail = w.current_rail()
			if dc and not w.mines.is_empty() and rail == null:
				log.mine_first = true
			if rail != null and w.rail_active(rail):
				if dc and w.mines.is_empty():
					log.stagger = true
				for bolt in scene._bolts:
					if not dc and bolt.curve != null and bolt.curve.attack_id == &"bend_and_brake_curve":
						log.overlap = true
			if not dc and age > 4.75 and rail == null:
				for bolt in scene._bolts:
					if bolt.curve != null:
						log.second_clear = true
			if not dc and alternate and step == 203:
				Input.action_press("active_shield")
			if step == 211:
				Input.action_release("active_shield")
		elif not w.live_enemies.is_empty():
			target = w.live_enemies[0].position
			# Pick the authored escort before the pylon on both source and exported runs.
			if not dc and i == 0:
				for enemy in w.live_enemies:
					if enemy.spawn.id == &"arc_station_rook":
						target = enemy.position
						break
		if target != Vector2.ZERO:
			if not aims.has(target):
				aims[target] = firing_x(scene._ship, target)
			aim = aims[target]
		for item in scene._range._pickups:
			if item.kind == scene.run.Pickup.SCORE and (i != 2 or age < 2.7):
				target = Vector2.ZERO
				aim = 540.0 if mouse else item.position.x + 20.0
		# Flat aim enters the target's lane; leave approaching projectiles
		# before contact outside the matched featured response.
		if flat and (i != featured or boss != null):
			var safe := dodge_aim(scene, aim)
			if not is_equal_approx(safe, aim):
				target = Vector2.ZERO
				aim = safe
		if target != Vector2.ZERO and absf(scene._ship.position.x - aim) < 7:
			Input.action_press("primary_fire")
		else:
			Input.action_release("primary_fire")
		steer(scene._ship, aim, mouse)
		scene._physics_process(STEP)
		if "--capture" in OS.get_cmdline_user_args() and not mouse and alternate and i == featured:
			var cue := ""
			if step == 75:
				cue = "switchyard-warning" if dc else "bend-and-brake-warning"
			elif dc and log.has("dodge_step"):
				cue = "switchyard-committed"
			elif not dc and log.has("overlap"):
				cue = "bend-and-brake-overlap"
			if cue != "" and not log.has(cue):
				log[cue] = true
				await RenderingServer.frame_post_draw
				check(root.get_texture().get_image().save_png("user://j05-%s.png" % cue) == OK, "Capture " + cue)
		if i == featured:
			if w.live_enemies.is_empty() and not log.has("last_enemy_step") and step > 1:
				log.last_enemy_step = step + 1
			if i != w.wave_index:
				log.clear_step = step + 1
				check(scene.run.lives == entry_lives, "Featured response took no damage")
	for action in ["primary_fire", "steer_left", "steer_right", "active_shield"]:
		Input.action_release(action)
	w.controller_resolved.disconnect(resolved)
	scene.assisted_curve_reflected.disconnect(reflected)
	if "--capture" in OS.get_cmdline_user_args() and not mouse and alternate:
		var cues := ["switchyard-warning", "switchyard-committed"] if dc else ["bend-and-brake-warning", "bend-and-brake-overlap"]
		for cue in cues:
			check(log.has(cue), "Rendered " + cue)
	check(log.has("hold"), "Required carrier held")
	if dc:
		check(log.has("tender_step") and (not alternate or log.has("dodge_step")) and log.has("mine_first") and log.has("stagger"), "Tender and mine/rail sequence")
	else:
		check(log.has("reflect_step") == alternate and log.has("overlap") and log.has("second_clear"), "Paired curve response and clear second volley")
	if scene._terminal == null or scene._terminal.outcome == scene._terminal.Outcome.FIGHTING:
		printerr("Pilot stopped at wave ", w.wave_index, " ", log)
		return {}
	return log
