extends "dead_colony_smoke.gd"

var aim_cache := {}

func lane(ship: Node2D, point: Vector2) -> float:
	var grid := point.snapped(Vector2(4, 4))
	if not aim_cache.has(grid):
		aim_cache[grid] = firing_x(ship, grid)
	return aim_cache[grid]

func verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	var ctx := root.get_node("LaunchContext")
	var chain := "--l04-chain" in OS.get_cmdline_user_args()
	store.save_path = "user://i02-remix-test.save" if chain else "user://k02-remixes.save"
	var empty: Dictionary[StringName, String] = {}
	if chain:
		check(store.load_profile() == OK and store.profile.completed_objectives.size() == 4 and store.profile.remix_records.size() == 4, "Open actual Phase I/J chain")
		check(store.profile.sector_records.size() == 6 and store.resolved_equipment(store.profile) == store.STARTERS, "All originals and starter gear")
	else:
		store.profile = store.fresh_profile()
		await verify_selector(store, ctx, empty)
		store.profile = store.fresh_profile()
	var chain_start: Dictionary = store.profile.duplicate(true)
	for original: String in ["orbital_defense", "final_armada"]:
		var id := original + "_remix"
		check(ctx.available(id) == chain, "Banked original gates " + id)
		if chain:
			pass # The earlier migrated profile already cleared originals.
		elif "--migrated" in OS.get_cmdline_user_args() and original == "orbital_defense":
			var legacy: Dictionary = store.profile.duplicate(true)
			legacy.version = 2
			for key in ["completed_objectives", "preset_slots", "remix_records", "appearance_choices"]:
				legacy.erase(key)
			legacy.sector_records[original] = {"best_score": 1200}
			var file := FileAccess.open(store.save_path, FileAccess.WRITE)
			file.store_var(legacy)
			file.close()
			check(store.load_profile() == OK, "Migrate original before recovering carriers")
		else:
			check(store.bank_victory(original, empty, 1200) == OK, "Bank prerequisite")
		var original_styles: Array = store.profile.owned_styles.duplicate()
		var originals: Dictionary = store.profile.sector_records.duplicate(true)
		for mouse in [false, true]:
			var matched_entry := {}
			for attempt in (3 if mouse else 4):
				var late_interrupt: bool = attempt == 3
				var trial: int = 0 if late_interrupt else attempt
				await select_original(ctx, original)
				current_scene.options.get_node("ChooseRemix").pressed.emit()
				current_scene.options.get_node("Hangar").pressed.emit()
				await scene_changed
				current_scene.get_node("Content/Back").pressed.emit()
				await scene_changed
				check(ctx.sector_id == id and current_scene.options.has_node("ChooseOriginal"), "Hangar returns to selected remix")
				var objective := "clear_passage" if original == "final_armada" else "cut_the_signal"
				var rule: Dictionary = preload("res://combat/objective_rules.gd").BY_ROUTE[id]
				current_scene.options.get_node(("Launch with " + str(rule.label)).to_pascal_case()).pressed.emit()
				await scene_changed
				var scene := current_scene
				check(scene.sector_id == id and scene._waves.validation_errors.is_empty(), str(scene._waves.validation_errors))
				if failures:
					quit(1)
					return
				var save_path: String = store.save_path
				var carrier: String = store.catalog.sectors[id].carrier
				var prior: Dictionary = store.profile.duplicate(true)
				# Fail each final-remix write until the sixth actual goal is banked.
				# This avoids assuming which flight gets the first qualifying hit pair.
				var threshold_pending: bool = chain and original == "final_armada" and prior.completed_objectives.size() == 5
				var fail_bank: bool = (not mouse and attempt == 0) or threshold_pending
				if fail_bank:
					store.save_path += "/missing"
				var entry := await fly(scene, mouse, trial, original == "final_armada", late_interrupt)
				if original == "orbital_defense" or trial == 2:
					check(scene.completed_objective() == (objective if original == "final_armada" or trial == 0 else ""), "Matched wave-three objective")
				if fail_bank:
					check(scene.get_node("%SaveRetry").visible and store.profile == prior, "Failed bank keeps exact prior profile")
					check((carrier in store.profile.owned_modules) == (carrier in prior.owned_modules), "No extra carrier recovery")
					if threshold_pending and scene.completed_objective() == objective:
						check(not store.has_livery(store.profile, "mastery_sixfold") and "Pending livery: Mastery Sixfold" in scene._final_score.text, "Sixth objective and livery pending together")
					store.save_path = save_path
					scene.get_node("%SaveRetry").pressed.emit()
				check(store.profile.owned_modules.count(carrier) == 1, "Exactly one marked recovery")
				if threshold_pending and scene.completed_objective() == objective:
					check(store.has_livery(store.profile, "mastery_sixfold") and "Unlocked livery: Mastery Sixfold" in scene._final_score.text, "Sixth actual goal unlocks Sixfold after bank")
				if original == "orbital_defense" and late_interrupt:
					check(store.profile.owned_modules.count("warden_missile_rack") == 1, "Spared Warden missile rack banked once")
				if attempt == 0:
					matched_entry = entry
				elif trial == 2 or late_interrupt:
					check(entry == matched_entry, "Matched mixed-wave entry")
				if failures:
					quit(1)
					return
				if original == "orbital_defense" or trial == 2:
					check(store.profile.completed_objectives.count(objective) == 1, "Unique completion in victory candidate")
				check(scene._victory_saved and scene._final_score.text.contains(store.catalog.sectors[id].display_name), "Banked route result")
				check(store.profile.owned_styles.count("glacier_stencil") == original_styles.count("glacier_stencil") and not scene.get_node("%ResultTitle").text.contains("Campaign complete"), "Remix result preserves original ending and final style")
				var best: int = store.profile.remix_records[id].best_score
				for score: int in [best, best - 1]:
					check(store.bank_victory(id, empty, score) == OK, "Duplicate/lower replay")
				check(store.load_profile() == OK and store.profile.sector_records == originals and store.profile.remix_records[id].best_score == best, "Independent durable best")
	if chain:
		check(store.profile.sector_records == chain_start.sector_records and store.profile.remix_records.size() == 6 and store.profile.completed_objectives.size() == 6, "Six independent actual objective records")
		for id in chain_start.remix_records:
			check(store.profile.remix_records[id] == chain_start.remix_records[id], "Earlier remix best unchanged " + id)
		check(store.profile.preset_slots == chain_start.preset_slots, "Earlier preset unchanged")
		check(store.has_livery(store.profile, "mastery_triad") and store.has_livery(store.profile, "mastery_sixfold"), "Both actual threshold liveries available")
	current_scene.queue_free()
	await process_frame
	var drain_until := Time.get_ticks_msec() + 400
	while Time.get_ticks_msec() < drain_until:
		await process_frame
	quit(int(failures > 0))

func select_original(ctx: Node, original: String) -> void:
	change_scene_to_file(ctx.TITLE)
	await scene_changed
	current_scene.options.get_node("CombatRun").pressed.emit()
	await scene_changed
	if ctx.sector_id == original + "_remix":
		current_scene.options.get_node("ChooseOriginal").pressed.emit()
	elif ctx.sector_id != original:
		current_scene.options.get_node(original.to_pascal_case()).pressed.emit()


func verify_selector(store: Node, ctx: Node, empty: Dictionary[StringName, String]) -> void:
	for migrated in [false, true]:
		store.profile = store.fresh_profile()
		for original: String in store.catalog.sectors:
			if not store.catalog.is_campaign(original):
				continue
			var remix := original + "_remix"
			check(not ctx.available(remix), "Requires banked clear: " + remix)
			await select_original(ctx, original)
			if current_scene.options.has_node("ChooseRemix"):
				current_scene.options.get_node("ChooseRemix").pressed.emit()
				check(current_scene.options.get_node("LaunchSortie").disabled, "Locked briefing")
				current_scene.options.get_node("ChooseOriginal").pressed.emit()
			if migrated:
				var legacy: Dictionary = store.profile.duplicate(true)
				legacy.version = 2
				for key in ["completed_objectives", "preset_slots", "remix_records", "appearance_choices"]:
					legacy.erase(key)
				legacy.sector_records[original] = {"best_score": 1200}
				var file := FileAccess.open(store.save_path, FileAccess.WRITE)
				file.store_var(legacy)
				file.close()
				check(store.load_profile() == OK, "Load earlier profile")
			else:
				check(store.bank_victory(original, empty, 1200) == OK, "Bank original clear")
			await select_original(ctx, original)
			current_scene.options.get_node("ChooseRemix").pressed.emit()
			check(not current_scene.options.get_node("LaunchSortie").disabled, "Remix available")
			current_scene.options.get_node("LaunchSortie").pressed.emit()
			await scene_changed
			check(current_scene.sector_id == remix, "Launch " + remix)
			await select_original(ctx, original)
			current_scene.options.get_node("LaunchSortie").pressed.emit()
			await scene_changed
			check(current_scene.sector_id == original, "Replay " + original)
		check(store.profile.sector_records.size() == 6 and store.profile.remix_records.is_empty(), "Six independent original records")


func fly(scene: Node, mouse: bool, trial: int, final: bool, late_interrupt: bool) -> Dictionary:
	aim_cache.clear()
	var flat: bool = scene._ship.flight_profile == preload("res://prototype/flight_path.gd").Profile.FLAT
	var w = scene._waves
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	var escorts := {}
	var holds := {}
	var last := {}
	var guard_hits := {}
	var accepted_openings := {}
	var second_hit := false
	var courier_boundary := false
	var late_cancel := false
	var entry := {}
	var last_enemy_at := 0.0
	var escape_x := 0.0
	var boss = null
	for tick in 18000:
		var index: int = w.wave_index
		var called := trial == 1 or (trial == 2 and index == 2)
		var age: float = scene.run.elapsed_time - w._wave_started_at
		boss = scene._terminal
		if scene.run.lives == 0 or (boss != null and boss.outcome != boss.Outcome.FIGHTING):
			break
		var target := Vector2.ZERO
		var aim := 360.0
		var priority := -1
		if index == 2 and is_equal_approx(age, 2.0):
			escape_x = scene._ship.position.x
		if index == 2 and entry.is_empty():
			entry = {"ship": scene._ship.position, "tier": scene.run.primary_tier, "lives": scene.run.lives}
		if boss != null:
			target = boss.target_center(0)
			if not final:
				var part := 1 if boss.hp[1] > 0 else (2 if boss.hp[2] > 0 and not late_interrupt else 0)
				target = boss.target_center(part)
				aim = lane(scene._ship, target)
				if boss.hp[1] > 0 and boss.beat in [boss.Beat.PLASMA_WARNING, boss.Beat.SWEEP]:
					target = Vector2.ZERO
					aim = 640
				elif boss.hp[2] > 0 and (boss.beat == boss.Beat.VOLLEY or (boss.beat == boss.Beat.MISSILE_WARNING and boss.elapsed > 0.65)):
					if absf(aim - boss.missile_lane) < 65:
						aim += -85 if aim > 360 else 85
						target = Vector2.ZERO
		for e in w.live_enemies:
			var rank := 1
			if e.required and e.position == e.route.points[-1]:
				holds[e.spawn.id] = true
			if e.ambush:
				escorts[e.spawn.id] = true
				rank = 3 if e.visibility > 0.9 else -1
			elif e.definition.behavior == 12:
				rank = 6 if not called else -1
				if called and e.required and age > 8.2:
					rank = 6
			elif e.definition.behavior == 11:
				rank = 4
				if index == 2:
					if called and age < 3.8:
						rank = 4 if age >= 1.5 and age < 1.53 else -1
						aim = 360 if age < 1.55 else 450
					elif not called and age < 2.9:
						rank = -1
					if e.plate_normal == Vector2.ZERO:
						guard_hits[e.opening_index] = [e.serial,e.health]
			if rank > priority:
				priority = rank
				target = e.position
				if late_interrupt and index == 2 and e.definition.behavior == 12:
					target = e.route.position_at(age - e.spawn.at_seconds + 0.35)
		if target != Vector2.ZERO and (boss == null or final):
			aim = lane(scene._ship, target)
		# The earlier carrier's optional weapon drop can cross our straight
		# path into the first Guard opening. Avoid it rather than changing tier.
		if flat and index == 2 and called and not final and age < 1.5:
			for pickup in scene._range._pickups:
				if pickup.kind != scene.run.Pickup.WEAPON:
					continue
				var x: float = scene._ship.position.x
				if (x - pickup.position.x) * (aim - pickup.position.x) > 0:
					continue
				var crossing := absf(x - pickup.position.x) / (288.0 / 0.55)
				var at_y: float = pickup.position.y + scene.WeaponRange.PICKUP_SPEED * crossing
				if absf(at_y - scene._ship.position.y) <= 33:
					aim = x
					target = Vector2.ZERO
		# Measured Flat muzzle travel: both input paths cancel at step 239
		# before the unchanged step-240 call.
		var start_fire := (3.51 if final else 3.64) if flat else (3.55 if final else 3.67)
		var hold_fire := late_interrupt and index == 2 and age < start_fire
		if not hold_fire and target != Vector2.ZERO and absf(aim - scene._ship.position.x) < 8:
			Input.action_press("primary_fire")
		else:
			Input.action_release("primary_fire")
		steer(scene._ship, aim, mouse)
		var blockers := []
		for e in w.live_enemies:
			blockers.append(e.spawn.id)
		var guard
		var guard_hp := 0
		var courier
		if index == 2:
			for enemy in w.live_enemies:
				if enemy.spawn.id in [&"command_screen_guard", &"defense_relay_guard"]:
					guard = enemy
					guard_hp = enemy.health
				if enemy.spawn.id in [&"command_screen_courier", &"defense_relay_courier"]:
					courier = enemy
		if courier != null and not courier.spent and called and is_equal_approx(age + STEP, 4.0):
			courier_boundary = true
			if trial == 2 and not mouse:
				await cue_frame(scene, String(courier.spawn.id) + "-last-interrupt")

		scene._physics_process(STEP)
		if guard != null and guard.health < guard_hp and guard.plate_normal == Vector2.ZERO:
			var opening: int = guard.opening_index
			var hits: Array = accepted_openings.get(opening, [])
			hits.append([guard.serial, guard_hp, guard.health, scene.run.primary_tier])
			accepted_openings[opening] = hits
			if not second_hit and opening == 1 and accepted_openings.has(0) and accepted_openings[0][0][0] == guard.serial:
				second_hit = true
				print("Second body damage tick=", tick + 1, " wave_s=", age + STEP, " serial=", guard.serial, " hp=", guard_hp, "->", guard.health)
				if final and trial == 2 and not mouse:
					await cue_frame(scene, "command_screen_guard-second-hit")
		if courier != null and courier.health <= 0 and not courier.spent:
			if late_interrupt and is_equal_approx(age + STEP, 4.0 - STEP):
				late_cancel = not w.pending_pairs.has(courier.spawn.id)
				await cue_frame(scene, String(courier.spawn.id) + "-interrupted")
			print("Interrupted late=", late_interrupt, " ", courier.spawn.id, " wave_s=", age + STEP, " tick=", tick + 1)

		if index == 2 and not blockers.is_empty():
			last_enemy_at = age + STEP
		if index != w.wave_index:
			last[index] = [snappedf(age + STEP, 0.01), blockers,scene.run.lives]
	for action in ["steer_left","steer_right","primary_fire"]:
		Input.action_release(action)
	print(scene.sector_id, " mouse=", mouse, " trial=", trial, " mixed_entry=", entry, " clear_time/blockers/lives=", last, " escorts=", escorts.keys(), " holds=", holds.keys(), " openings=", guard_hits, " accepted_openings=", accepted_openings, " escape_x=", escape_x, " final_enemy_s=", last_enemy_at)
	if late_interrupt:
		check(late_cancel, "Starter shot canceled the pair one frame before call")
	check(scene._ship.used_mouse if mouse else scene._ship.used_keyboard, "Steering exercised")
	check(escorts.size() == ([0, 6 if final else 4, 2][trial]), "Warned pairs follow actual decision")
	check(trial != 1 or not holds.is_empty(), "Carrier held inside playfield")
	check(boss != null and boss.core_destroyed(), "Starter clear through boss, last wave " + str(w.wave_index))
	if boss != null and boss.outcome == boss.Outcome.OFFER:
		check(not final and not boss.survivors.is_empty(), "Original Warden salvage")
		boss.results.get_child(1).pressed.emit()
	check(last[2][2] == entry.lives, "Mixed-wave branch preserved entry lives")
	if trial != 0:
		check(courier_boundary, "Reached last pre-call frame")
		check(not final or second_hit, "Second accepted body damage in second Guard recovery")
		check(escape_x > 425, "Starter stepped away after first opening")
		# Require an actual single starter hit in the first opening and
		# the second opening's 5→4 accepted hit on that same surviving body.
		check(accepted_openings.has(0) and accepted_openings[0].size() == 1 and accepted_openings[0][0].slice(1) == [6, 5, 1]
				and accepted_openings.has(1) and accepted_openings[1][0].slice(1) == [5, 4, 1]
				and accepted_openings[0][0][0] == accepted_openings[1][0][0] and second_hit,
				"One starter hit in first opening and actual second on same surviving Guard")
	return entry

func cue_frame(scene: Node, label: String) -> void:
	if "--capture" in OS.get_cmdline_user_args():
		scene.queue_redraw()
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("user://k05-%s.png" % label) == OK, label)
