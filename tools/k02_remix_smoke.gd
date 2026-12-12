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
	store.save_path = "user://k02-remixes.save"
	store.profile = store.fresh_profile()
	var empty: Dictionary[StringName, String] = {}
	for original: String in ["orbital_defense", "final_armada"]:
		var id := original + "_remix"
		check(not ctx.available(id), "Fresh profile gates " + id)
		check(store.bank_victory(original, empty, 1200) == OK, "Bank prerequisite")
		var original_styles: Array = store.profile.owned_styles.duplicate()
		var originals: Dictionary = store.profile.sector_records.duplicate(true)
		for mouse in [false, true]:
			var matched_entry := {}
			for trial in 3:
				ctx.launch_remix(id)
				await scene_changed
				var scene := current_scene
				check(scene.sector_id == id and scene._waves.validation_errors.is_empty(), str(scene._waves.validation_errors))
				if failures:
					quit(1)
					return
				var save_path: String = store.save_path
				var carrier: String = store.catalog.sectors[id].carrier
				var fail_bank: bool = not mouse and trial == 0
				if fail_bank:
					store.save_path += "/missing"
				var entry := fly(scene, mouse, trial, original == "final_armada")
				if fail_bank:
					check(scene.get_node("%SaveRetry").visible and carrier not in store.profile.owned_modules, "Failed bank keeps marked recovery pending")
					store.save_path = save_path
					scene.get_node("%SaveRetry").pressed.emit()
				check(store.profile.owned_modules.count(carrier) == 1, "Exactly one marked recovery")
				if trial == 0:
					matched_entry = entry
				elif trial == 2:
					check(entry == matched_entry, "Matched mixed-wave entry")
				if failures:
					quit(1)
					return
				check(scene._victory_saved and scene._final_score.text.contains(store.catalog.sectors[id].display_name), "Banked route result")
				check(store.profile.owned_styles.count("glacier_stencil") == original_styles.count("glacier_stencil") and not scene.get_node("%ResultTitle").text.contains("Campaign complete"), "Remix result preserves original ending and final style")
				var best: int = store.profile.remix_records[id].best_score
				for score: int in [best, best - 1]:
					check(store.bank_victory(id, empty, score) == OK, "Duplicate/lower replay")
				check(store.load_profile() == OK and store.profile.sector_records == originals and store.profile.remix_records[id].best_score == best, "Independent durable best")
	current_scene.queue_free()
	await process_frame
	await create_timer(1.0).timeout
	quit(int(failures > 0))

func fly(scene: Node, mouse: bool, trial: int, final: bool) -> Dictionary:
	var w = scene._waves
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	var escorts := {}
	var holds := {}
	var last := {}
	var guard_hits := {}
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
				var part := 1 if boss.hp[1] > 0 else (2 if boss.hp[2] > 0 else 0)
				aim = [360.0, 144.0, 550.0][part]
				target = boss.target_center(part)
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
		if target != Vector2.ZERO and (boss == null or final):
			aim = lane(scene._ship, target)
		if target != Vector2.ZERO and absf(aim - scene._ship.position.x) < 8:
			Input.action_press("primary_fire")
		else:
			Input.action_release("primary_fire")
		steer(scene._ship, aim, mouse)
		var blockers := []
		for e in w.live_enemies:
			blockers.append(e.spawn.id)
		scene._physics_process(STEP)
		if index == 2 and not blockers.is_empty():
			last_enemy_at = age + STEP
		if index != w.wave_index:
			last[index] = [snappedf(age + STEP, 0.01), blockers,scene.run.lives]
	for action in ["steer_left","steer_right","primary_fire"]:
		Input.action_release(action)
	print(scene.sector_id, " mouse=", mouse, " trial=", trial, " mixed_entry=", entry, " clear_time/blockers/lives=", last, " escorts=", escorts.keys(), " holds=", holds.keys(), " openings=", guard_hits, " escape_x=", escape_x, " final_enemy_s=", last_enemy_at)
	check(scene._ship.used_mouse if mouse else scene._ship.used_keyboard, "Steering exercised")
	check(escorts.size() == ([0, 6 if final else 4, 2][trial]), "Warned pairs follow actual decision")
	check(trial != 1 or not holds.is_empty(), "Carrier held inside playfield")
	check(boss != null and boss.core_destroyed(), "Starter clear through boss, last wave " + str(w.wave_index))
	if boss != null and boss.outcome == boss.Outcome.OFFER:
		check(not final and not boss.survivors.is_empty(), "Original Warden salvage")
		boss.confirm_salvage(boss.survivors[0])
	check(last[2][2] == entry.lives, "Mixed-wave branch preserved entry lives")
	if trial != 0:
		check(escape_x > 425, "Starter stepped away after first opening")
		check(guard_hits.has(0) and guard_hits.has(1) and guard_hits[0][0] == guard_hits[1][0] and guard_hits[0][1] == 5, "One starter hit and same surviving Guard")
	return entry
