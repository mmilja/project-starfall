extends "n04_normal_campaign_smoke.gd"

const Library := preload("res://combat/pressure/orbital_trial_library.gd")
const Fit := preload("res://profile/core_fit_contract.gd")
const Recovery := preload("res://combat/orbital_recovery_pilot.gd")
const Records := preload("res://profile/core_mode_records.gd")
const Warden := preload("res://combat/iron_warden.gd")
const Vanguard := preload("res://prototype/vanguard.gd")
const Drop := preload("res://combat/adaptive_recovery.gd")
const STEP := 1.0 / 60.0
const LEFT := 72.0
const RIGHT := 648.0
var routes := 0
var trace_rows: Array[Dictionary] = []


func roots() -> Dictionary:
	var result := {}
	for i in 1024:
		var root := "%032x" % i
		var seed := Seed.derive(root, Seed.NORMAL)
		var choice := Library.select("%016x" % seed.enemy)
		if not result.has(choice): result[choice] = root
	check(result.size() == 2, "Two actual seeded authored route choices")
	return result


func inspect_library(seeds: Dictionary) -> void:
	for choice in seeds:
		var seed := "%016x" % Seed.derive(seeds[choice], Seed.NORMAL).enemy
		var manifest := Library.compile(seed)
		check(Library.verify(manifest) and manifest.choice == choice and manifest.total_q == 358 and manifest.receipts.size() == 10 and manifest.receipts[3].start_q == 102 and manifest.receipts[6].start_q == 170 and manifest.receipts[-1].debit_q == 0, "Actual priced fixed gate contract and stable canonical packet IDs")
		for i in manifest.encounter.waves.size():
			check(manifest.receipts[i].wave == manifest.encounter.waves[i].id and manifest.encounter.waves[i].id == Library.Source.waves[i].id, "Canonical IDs are one-to-one, not naive prefix stripping")
		check(Recovery.supports(manifest.encounter) and manifest.encounter.waves[5].spawns[0].route_id == (&"right_sweep" if choice == "right_first" else &"left_sweep") and manifest.encounter.waves[5].spawns[1].route_id == (&"left_sweep" if choice == "right_first" else &"right_sweep"), "Actual Wraith path order changes without adaptive source proof loss")
		check(manifest.encounter.waves[5].clear_reward_id == &"wraith_charge" and manifest.encounter.waves[5].spawns[0].at_seconds == 2.0 and manifest.encounter.waves[5].spawns[1].at_seconds == 7.0 and manifest.encounter.waves[-1].terminal_encounter == Library.Source.waves[-1].terminal_encounter, "Actual timing, charge reward and boss unchanged")
		var wrong: Dictionary = manifest.duplicate()
		wrong.choice = "left_first" if choice == "right_first" else "right_first"
		wrong.make_read_only()
		check(not Library.verify(wrong), "Forged variant/manifest mismatch rejected")
	check(Library.Source.waves[5].spawns[0].route_id == &"left_sweep" and not Library.compile("bad").ok, "Original source immutable; malformed seed refused")


func mount(store: Node, root: String, primary := "pulse_cannon", recovery_comparison := false) -> Sortie:
	var value := Fit.current_draft(store)
	value.gear.primary = primary
	if primary == "plasma_spreader":
		value.secondary_path = "A"
		value.utility_path = "A"
	var selected := Fit.inspect(store, Fit.ROUTE, value)
	check(selected.ok, "Explicit actual owned selected fit")
	if not selected.ok: return null
	var session: Session = Session.from_title(store, Fit.ROUTE, false, false, true, root, recovery_comparison)
	if session == null:
		check(false, "Fresh isolated exact diagnostic standalone origin")
		return null
	var scene := Fit.scene_for(selected.fit).instantiate() as Sortie
	scene.sector_id = Fit.ROUTE
	scene.encounter = Library.Source
	check(scene.configure_core_campaign_sortie(store, "", {}, session, selected.fit), "Actual guarded live route candidate")
	for audio in scene.find_children("*", "AudioStreamPlayer", true, false): audio.stream = null
	root_node().add_child(scene)
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	check(scene._waves.budget != null and Library.verify(scene.orbital_qualification_manifest()) and scene.normal_campaign_attempt().seed.root == root and scene._adaptive_pickup != null and scene.run.primary_tier == 3 and scene.run.primary_tier_cap == 10, "Actual bound seeded budget and C04 candidate recovery")
	return scene


func root_node() -> Window:
	return root


func steer(scene: Sortie, target: float, mouse: bool) -> void:
	var ship := scene._ship
	if mouse:
		var motion := InputEventMouseMotion.new()
		motion.screen_relative = Vector2(1, 0)
		motion.position = ship.get_parent().get_global_transform_with_canvas() * Vector2(target, ship.position.y)
		ship._input(motion)
	else:
		Input.action_release(&"steer_left")
		Input.action_release(&"steer_right")
		var error: float = target - ship.position.x
		if absf(error) > 4.6: Input.action_press(&"steer_right" if error > 0 else &"steer_left")
	ship._physics_process(STEP)


func safe_target(scene: Sortie, desired: float) -> float:
	var ship := scene._ship
	var threats := []
	for bolt in scene._bolts:
		if bolt.velocity.y <= 1.0: continue
		var eta: float = (ship.position.y - bolt.position.y) / bolt.velocity.y
		if eta < -0.07 or eta > 0.70: continue
		threats.append([bolt.position.x + bolt.velocity.x * maxf(eta, 0.0), maxf(eta, 0.0), bolt.radius + Vanguard.CONTACT_RADIUS + 14.0])
	if threats.is_empty(): return clampf(desired, LEFT, RIGHT)
	var best := INF
	var selected := desired
	var candidates := [clampf(desired, LEFT, RIGHT), ship.position.x]
	for i in 13: candidates.append(LEFT + i * (RIGHT - LEFT) / 12.0)
	for x: float in candidates:
		var cost := absf(x - desired) + 0.15 * absf(x - ship.position.x)
		for threat in threats:
			var at := move_toward(ship.position.x, x, ship._speed * threat[1])
			if absf(at - threat[0]) < threat[2]:
				cost += 1000.0 + (threat[2] - absf(at - threat[0])) * 10.0
		if cost < best:
			best = cost
			selected = x
	return selected


func guide(scene: Sortie, mouse: bool, tier: int, fail_save := false, diagnostic := true, use_secondary := false, unbanked := false, preserve_plasma := false, primary_aim := Callable()) -> Dictionary:
	var waves := scene._waves
	var ship := scene._ship
	var primary := scene.control_action(&"primary_fire")
	var shape: String = scene.orbital_qualification_manifest().choice
	scene.run.primary_tier = tier
	var max_rank := tier
	var before_boss := 0.0
	var entry_rank := tier
	var quiet := 0
	var max_quiet := 0
	var quiet_start := 0.0
	var quiet_counts := {}
	var max_quiet_counts := {}
	var max_quiet_start := 0.0
	var max_quiet_end := 0.0
	var peak := 0
	var contacts := [0]
	var absorbs := [0]
	var gates := {}
	var wraiths := {}
	scene.run.core_damage_accepted.connect(func(row: Dictionary):
		contacts[0] += 1
		if row.absorbed: absorbs[0] += 1)
	var last_wave := -1
	var highest_boss_rank := 0
	var fire := true
	var paid_count := 0
	var paid_rank := 0
	for tick in range(1, 36000):
		if not scene.run.is_alive() or (scene._terminal != null and scene._terminal.outcome != Terminal.Outcome.FIGHTING): break
		var wave: int = waves.wave_index
		if wave != last_wave:
			gates[str(wave)] = snappedf(scene.run.elapsed_time, 0.001)
			last_wave = wave
			if wave == 9:
				before_boss = scene.run.elapsed_time
				highest_boss_rank = scene.run.primary_tier
		var target := 360.0
		fire = true
		if wave < 9:
			var cost := INF
			for enemy in waves.live_enemies:
				if not waves.can_damage(enemy): continue
				var travel := 0.0 if scene._cannon.module_id=="threadbeam" else maxf(0.0, ship.position.y - enemy.position.y) / (465.0 if scene._cannon.module_id == "plasma_spreader" else 800.0)
				var future: Vector2 = enemy.route.position_at(scene.run.elapsed_time - enemy.started_at + travel)
				var distance := absf(ship.position.x - future.x) - (720.0 if enemy.required else 0.0)
				if distance < cost:
					cost = distance
					target = clampf(float(primary_aim.call(scene,future)) if primary_aim.is_valid() else future.x, LEFT, RIGHT)
			# Recover actual falling items while in reach, rather than granting
			# a tier directly. Near-field pickups take precedence over aim.
			var nearest := INF
			for item in scene._range._pickups:
				if item.position.y < ship.position.y - 235.0 or item.position.y > ship.position.y + 30.0: continue
				var useful := (item.kind == Run.Pickup.WEAPON and scene.run.primary_tier < scene.run.primary_tier_cap) or (item.kind == Run.Pickup.SHIELD and scene.run.passive_shields < 3) or (item.kind == Run.Pickup.MISSILE and scene.run.missile_charges < scene.run.missile_capacity)
				if useful and absf(ship.position.x - item.position.x) < nearest:
					nearest = absf(ship.position.x - item.position.x)
					target = item.position.x
			for capsule in scene._range._capsules:
				if capsule.position.y>=ship.position.y-260.0 and capsule.position.y<=ship.position.y+26:
					target=capsule.position.x
					break
			for enemy in waves.live_enemies:
				if enemy.definition.behavior != EnemyDefinition.Behavior.WRAITH: continue
				if wave == 5:
					wraiths[String(enemy.spawn.id)] = String(enemy.route.id)
				var age: float = scene.run.elapsed_time - enemy.started_at
				if age < 3.0 and enemy.position.y > 690.0:
					target = 575.0 if enemy.route.points[0].x < 360.0 else 145.0
					break
			target = safe_target(scene, target)
			var threats: int = int(not scene._bolts.is_empty())
			for enemy in waves.live_enemies:
				if enemy.visibility >= 1.0 and enemy.position.y >= 0.0 and enemy.position.y <= ship.position.y:
					threats += 1
			peak = maxi(peak, threats)
			if threats == 0:
				if quiet == 0:
					quiet_start = scene.run.elapsed_time
					quiet_counts = {}
				quiet += 1
				var cause := String(scene.encounter.waves[wave].id) + ":offscreen_or_boundary"
				if waves._next_spawn < waves._spawns.size():
					cause = String(scene.encounter.waves[wave].id) + ":pending:" + String(waves._spawns[waves._next_spawn].id)
				quiet_counts[cause] = quiet_counts.get(cause, 0) + 1
				if quiet > max_quiet:
					max_quiet = quiet
					max_quiet_start = quiet_start
					max_quiet_end = scene.run.elapsed_time + STEP
					max_quiet_counts = quiet_counts.duplicate()
			else:
				quiet = 0
		elif scene._terminal != null:
			var boss := scene._terminal as Warden
			var part := Warden.Part.PLASMA if boss.hp[Warden.Part.PLASMA] > 0 and not preserve_plasma else Warden.Part.CORE
			target = float(primary_aim.call(scene,boss.target_center(part))) if primary_aim.is_valid() else boss.target_center(part).x
			fire = boss.exposed(part)
			if boss.hp[Warden.Part.PLASMA] > 0 and boss.beat in [Warden.Beat.PLASMA_WARNING, Warden.Beat.SWEEP]:
				target = 640.0
				fire = false
			elif boss.hp[Warden.Part.MISSILE] > 0 and (boss.beat == Warden.Beat.VOLLEY or (boss.beat == Warden.Beat.MISSILE_WARNING and boss.elapsed > 0.45)) and absf(target - boss.missile_lane) < 70.0:
				target = clampf(boss.missile_lane + (100.0 if boss.missile_lane < 360.0 else -100.0), LEFT, RIGHT)
				fire = false
			if absf(ship.position.x - target) > 18.0: fire = false
			if use_secondary and paid_count == 0 and fire and part == Warden.Part.CORE and scene.run.missile_charges > 0:
				var stock: int = scene.run.missile_charges
				secondary_input(scene, mouse)
				paid_count = stock - scene.run.missile_charges
				if not scene._missiles.is_empty() and scene._missiles.back().has_method("firing"):
					var paid: Dictionary = scene._missiles.back().firing()
					paid_rank = paid.rank
					check(paid.path == Fit.secondary_enum("A") and paid.volley_charge_cost == 1, "Actual paid selected A shot retains earned ledger snapshot")
		else:
			target = 640.0
			fire = false
		if fire: Input.action_press(primary)
		else: Input.action_release(primary)
		steer(scene, target, mouse)
		scene._physics_process(STEP)
		max_rank = maxi(max_rank, scene.run.primary_tier)
	Input.action_release(primary)
	Input.action_release(&"steer_left")
	Input.action_release(&"steer_right")
	var boss := scene._terminal as Warden
	var survived := scene.run.is_alive()
	var complete := boss != null and boss.outcome in [Terminal.Outcome.OFFER, Terminal.Outcome.VICTORY] and waves.budget.ended and not waves.budget.failed
	var carriers := scene.run.pending_unlocks.keys().map(func(x): return String(x))
	# Current physical drops suppress already-owned cargo after an actual
	# accepted kill. Preserve the existing carrier proof even on the
	# armed non-banking control reached via a real completed campaign.
	if scene._range.physical_drop_origins:
		for event in scene._range.capsule_trace:
			var id := String(event.id)
			if event.outcome=="already_owned_or_pending" and event.proof==&"kill" and id in scene._range.owned_recovery and id not in carriers:carriers.append(id)
	var banked := false
	var save_retry_exercised := false
	var salvage := ""
	if complete and boss.outcome == Terminal.Outcome.OFFER:
		var desired := boss.survivors[0]
		if preserve_plasma and Warden.Part.PLASMA in boss.survivors: desired = Warden.Part.PLASMA
		elif Warden.Part.MISSILE in boss.survivors: desired = Warden.Part.MISSILE
		var store: Node = scene._core_record_probe_store
		var save_path: String = store.save_path
		var before: Dictionary = store.profile.duplicate(true)
		if fail_save: store.save_path = BLOCKED
		boss.confirm_salvage(desired)
		salvage = String(boss.confirmed_id)
		if fail_save:
			var pending := scene._core_record_probe_snapshot
			check(not scene._victory_saved and scene.get_node("%SaveRetry").visible and store.profile == before and not scene.get_node("%NextSector").visible, "Actual complete Orbital failed bank remains frozen and no successor is granted")
			scene.retry()
			check(is_same(scene._core_record_probe_snapshot, pending), "Retry preserves pending actual seeded route receipt")
			store.save_path = save_path
			scene.get_node("%SaveRetry").pressed.emit()
			check(scene._victory_saved and is_same(scene._core_record_probe_snapshot, pending), "Exact actual Orbital Retry Save commits once")
			save_retry_exercised = scene._victory_saved and is_same(scene._core_record_probe_snapshot, pending)
		banked = scene._victory_saved
	elif complete:
		banked = scene._victory_saved
	var trace: Array = scene._adaptive_pickup.trace
	var tokens := {}
	var loot: int = scene.qualification_attempt().seed.loot
	for slot in Recovery.SLOTS: tokens[slot[0]] = slot
	var unique := {}
	for event in trace:
		check(tokens.has(event.id), "Actual retained canonical C04 opportunity " + String(event.id))
		if event.has("outcome"):
			check(not unique.has(event.id), "No loot duplicate from canonical source or fallback")
			unique[event.id] = true
			if event.sample >= 0:
				check(event.sample == Drop.sample_uint32(loot, event.id), "Actual loot sample uses independent immutable attempt seed")
			var slot: Array = tokens[event.id]
			var lane: float = 720.0 - float(slot[4]) if shape == "right_first" and slot[1] == 5 else float(slot[4])
			if scene._range.physical_drop_origins:
				check(event.get("placement_policy")=="physical_origin_v2" and event.position==event.source_position,"Actual physical opportunity retains exact source")
			else:
				check(absf(event.position.x - lane) <= Recovery.LANE_DRIFT + 0.01, "Actual mirror opportunity lane remains bounded")
	var row := {"shape": shape, "mouse": mouse, "primary": scene._visual_gear.primary, "initial_tier": entry_rank,
		"finish_tier": scene.run.primary_tier, "boss_entry_tier": highest_boss_rank, "peak_tier": max_rank,
		"preboss_seconds": snappedf(before_boss, 0.001), "seconds": snappedf(scene.run.elapsed_time, 0.001), "quiet": snappedf(max_quiet * STEP, 0.001), "peak": peak,
		"contacts": contacts[0], "absorbs": absorbs[0], "wave": waves.wave_index, "alive": survived,
		"complete": complete, "banked": banked, "save_retry_exercised": save_retry_exercised, "salvage": salvage, "carriers": carriers,
		"offered": trace.filter(func(x): return x.get("outcome") == Drop.Outcome.OFFERED).size(),
		"collected": trace.filter(func(x): return x.get("removed") == &"collected").size(),
		"movement": ship.used_mouse if mouse else ship.used_keyboard, "gates": gates, "wraiths": wraiths,
		"ledger": waves.budget.events().size(), "resolved_q": waves.budget.resolved_q,
		"seed_root": scene.qualification_attempt().seed.root, "diagnostic": diagnostic, "selected_paid_probe": use_secondary, "paid_secondary": paid_count, "paid_rank": paid_rank,
		"recovery_base": scene.qualification_attempt().entry.recovery.base_chance,
		"quiet_begin": snappedf(max_quiet_start, 0.001), "quiet_end": snappedf(max_quiet_end, 0.001), "quiet_source_ticks": max_quiet_counts,
		"forced": trace.filter(func(x): return x.get("forced", false)).size(), "samples": trace.filter(func(x): return x.get("sample", -1) >= 0).size()}
	if complete:
		check((scene.expert_diagnostic_completed() if unbanked else banked) and waves.budget.events().size() == 20 and waves.budget.resolved_q == (365 if scene.orbital_qualification_manifest().has("pacing_version") else 358) and waves.budget.ended and not waves.budget.failed and carriers.has("plasma_spreader") and carriers.has("engine_accelerator") and carriers.has("reflection_lens"), "Actual complete priced route and all required carriers bank successfully")
		var debit := waves.budget.events()
		check(debit[6].resolved_q == (109 if scene.orbital_qualification_manifest().has("pacing_version") else 102) and debit[12].resolved_q == (177 if scene.orbital_qualification_manifest().has("pacing_version") else 170) and debit[18].resolved_q == (365 if scene.orbital_qualification_manifest().has("pacing_version") else 358) and debit[19].kind == "terminal", "Actual X/Y/terminal membership/debit receipts")
		check(wraiths.get("left_sweep") == ("right_sweep" if shape == "right_first" else "left_sweep") and wraiths.get("right_sweep") == ("left_sweep" if shape == "right_first" else "right_sweep"), "Actual live ordered Wraith path witness")
	elif not survived:
		check(waves.budget.failed and not banked, "Actual fatal route does not bank or fabricate complete debit")
	check(row.movement and scene.run.passive_shield_cap == 3, "Actual chosen steering and hard cap3 retained")
	trace_rows.append(row)
	print("C25r trace ", JSON.stringify(row))
	return row


func verify() -> void:
	root.size = Vector2i(720, 960)
	node_added.connect(func(node: Node):
		if node is AudioStreamPlayer: node.stream = null)
	var live := root.get_node("LocalProfile")
	var untouched: Dictionary = live.profile.duplicate(true)
	var chosen := roots()
	inspect_library(chosen)
	# A real Warden arbitrated in an otherwise incomplete route is not an
	# actual live candidate receipt. Exact diagnosis is isolated standalone.
	var forged_store := fresh("user://c16-probe/c25r-forged.save")
	check(Session.from_title(forged_store, Fit.ROUTE, true, false, true, chosen.left_first) == null, "Fixed diagnostic root cannot mint authenticated origin")
	var incomplete := mount(forged_store, chosen.left_first)
	var wrong_boss := actual_terminal(incomplete)
	check(wrong_boss.outcome == Terminal.Outcome.VICTORY and not incomplete._victory_saved and incomplete._core_record_probe_snapshot.is_empty() and not forged_store.profile.has(Records.KEY), "Injected actual terminal alone cannot bank an incomplete live route")
	incomplete.queue_free()
	await process_frame
	forged_store.free()
	for recovery_comparison in [false, true]:
		for shape in ["left_first", "right_first"]:
			for primary in ["pulse_cannon", "plasma_spreader"]:
				for mouse in [false, true]:
					for tier in [1, 3, 8, 10]:
						var store := fresh("user://c16-probe/c25r-%s-%s-%s-%s-%d.save" % [str(recovery_comparison), shape, primary, str(mouse), tier])
						if primary == "plasma_spreader":
							var owned: Dictionary = store.profile.duplicate(true)
							owned.owned_modules.append("plasma_spreader")
							check(store.save_profile(owned) == OK, "Explicit isolated owned selected primary")
						var scene := mount(store, chosen[shape], primary, recovery_comparison)
						if scene == null: quit(1); return
						var row := guide(scene, mouse, tier)
						if row.banked:
							check(store.profile.core_mode_records.modes.normal.standalone.has(Fit.ROUTE) and not store.profile.has(Session.PROGRESS_KEY) and not Records.publicly_eligible(store.profile), "Standalone actual full candidate route cannot grant campaign or public eligibility")
						else:
							check(not store.profile.has(Records.KEY), "No disconnected/fatal full-route bank")
						routes += 1
						scene.queue_free()
						await process_frame
						store.free()
	var diagnostic := trace_rows.duplicate()
	var baseline := diagnostic.filter(func(row): return row.recovery_base == Drop.BASE)
	var comparison := diagnostic.filter(func(row): return row.recovery_base == Recovery.CALIBRATION_BASE)
	var standard := baseline.filter(func(row): return row.initial_tier == 3)
	var low := baseline.filter(func(row): return row.initial_tier == 1)
	var high := baseline.filter(func(row): return row.initial_tier >= 8)
	var clears := baseline.filter(func(row): return row.complete and row.banked)
	var starter := standard.filter(func(row): return row.primary == "pulse_cannon")
	var starter_pass := starter.filter(func(row): return row.banked)
	check(routes == 64 and baseline.size() == 32 and comparison.size() == 32 and standard.size() == 8 and low.size() == 8 and high.size() == 16, "Complete matched shape/input/primary/rank/recovery diagnostic matrix")
	var baseline_collected := 0
	for row in standard: baseline_collected += row.collected
	check(baseline_collected == 23 and roundi(Drop.BASE * 5.0 / (baseline_collected / 8.0)) == Recovery.CALIBRATION_BASE, "Actual matched baseline derives single comparison knob from 23 collected upgrades, not an arbitrary number")
	# Actual genuine S1 title start and live route, not a hardcoded terminal.
	# A deliberately accepted test bolt demonstrates real defeat and Retry;
	# then the player's guided starter path actually clears and banks.
	var paid_fits := 0
	for mouse in [false, true]:
		var fitted_store := fresh("user://c16-probe/c25r-paid-fit-%s.save" % str(mouse))
		var owned: Dictionary = fitted_store.profile.duplicate(true)
		owned.owned_modules.append("plasma_spreader")
		check(fitted_store.save_profile(owned) == OK, "Explicit selected owned test fitting")
		var fitted_scene := mount(fitted_store, chosen.left_first, "plasma_spreader")
		if fitted_scene == null: quit(1); return
		var paid_row := guide(fitted_scene, mouse, 3, false, true, true)
		check(paid_row.banked and paid_row.paid_secondary == 1 and paid_row.paid_rank >= 3, "Actual selected fitted rank branch paid and actual route banks, both inputs")
		paid_fits += 1
		fitted_scene.queue_free()
		await process_frame
		fitted_store.free()
	var auth_store := fresh("user://c16-probe/c25r-auth.save")
	Route.open_normal_title(self, auth_store)
	await scene_changed
	var practice_before: Dictionary = auth_store.profile.duplicate(true)
	current_scene.options.get_node("OptionalCorePractice").pressed.emit()
	await scene_changed
	check(current_scene.scene_file_path == "res://ui/c14_practice_briefing.tscn", "Existing real optional no-reward Core practice is reachable before launch")
	current_scene.options.get_node("SkipPractice").pressed.emit()
	await scene_changed
	check(current_scene.options.has_node("StartNormalRouteQualification") and auth_store.profile == practice_before, "Practice skip returns to guarded title with no persistent changes")
	current_scene.options.get_node("StartNormalRouteQualification").pressed.emit()
	await scene_changed
	var briefing := current_scene
	var auth: Session = briefing._normal_campaign
	check(auth.origin().kind == "campaign" and auth.is_live_qualification(), "Actual S1 authored title creates authentic live candidate origin")
	briefing.options.get_node("LaunchLiveRoute").pressed.emit()
	await scene_changed
	var actual := current_scene as Sortie
	await quiet(actual)
	var before := actual.normal_campaign_attempt()
	actual.run.primary_tier = 1
	actual._launch_terminal_bolt(actual._ship.position, Vector2.DOWN)
	actual._physics_process(STEP)
	check(not actual.run.is_alive() and actual._waves.budget.failed and not auth_store.profile.has(Records.KEY), "Actual accepted fatal live source contact stops budget and banks nothing")
	actual.get_node("%RetryButton").pressed.emit()
	await quiet(actual)
	var retried := actual.normal_campaign_attempt()
	check(retried.origin == before.origin and retried.seed.root != before.seed.root and retried.seed.enemy != before.seed.enemy and retried.seed.loot != before.seed.loot and actual.run.primary_tier == 3 and actual.run.passive_shields == 0 and Library.verify(actual.orbital_qualification_manifest()), "Actual Retry rerolls independent streams and resets authored candidate loadout")
	var auth_row := guide(actual, false, 3, true, false)
	for retry in 2:
		if auth_row.banked or actual.run.is_alive(): break
		actual.get_node("%RetryButton").pressed.emit()
		await quiet(actual)
		auth_row = guide(actual, retry == 1, 3, true, false)
	check(auth_row.banked and auth_row.save_retry_exercised and Session.unlocked(auth_store, Session.CHAIN[1]) and auth_store.profile.core_mode_records.modes.normal.campaign[Fit.ROUTE].qualification == Session.LIVE_RECORD_CLASS and not Records.publicly_eligible(auth_store.profile), "Actual complete authenticated Orbital bank enables only S2 and never public completion")
	if auth_row.banked:
		actual.get_node("%NextSector").pressed.emit()
		await scene_changed
		check(current_scene._core_campaign_route == Session.CHAIN[1] and current_scene._normal_campaign == auth and current_scene.options.get_node_or_null("LaunchCoreFixture") == null and ((current_scene.options.get_node_or_null("LaunchLiveRoute") != null) == auth.live_route_supported(Session.CHAIN[1])), "Actual Continue enters the same-origin next live briefing, never a mixed fixture or auto-launch")
	var worst_quiet := 0.0
	var max_peak := 0
	var finished := []
	for row in clears:
		worst_quiet = maxf(worst_quiet, row.quiet)
		max_peak = maxi(max_peak, row.peak)
	for row in standard:
		if row.banked: finished.append(row.finish_tier)
	var comparison_standard := comparison.filter(func(row): return row.initial_tier == 3)
	var comparison_finishes := comparison_standard.map(func(row): return row.finish_tier)
	var comparison_collected := 0
	for row in comparison_standard: comparison_collected += row.collected
	var decision := {"rows": routes, "comparison_clears": comparison.filter(func(row): return row.banked).size(), "comparison_finish_tiers": comparison_finishes,
		"baseline_standard_collected": baseline_collected, "comparison_standard_collected": comparison_collected, "comparison_base": Recovery.CALIBRATION_BASE, "paid_fits": paid_fits,
		"clears": clears.size(), "starter_baseline_clears": starter_pass.size(), "standard_clears": standard.filter(func(row): return row.banked).size(), "low_clears": low.filter(func(row): return row.banked).size(), "high_clears": high.filter(func(row): return row.banked).size(), "standard_finish_tiers": finished, "worst_success_quiet": worst_quiet, "peak": max_peak, "public_hold": true}
	check(clears.size() == 32 and decision.comparison_clears == 32 and starter_pass.size() == 4, "All matched actual guided routes and both starter inputs have reachable carrier and boss answers")
	check(comparison_collected == 28 and finished.max() < 8 and comparison_finishes.max() < 8 and worst_quiet > 3.0, "Measured offer improvement does not select unfinished rank target or release quiet hold")
	check(baseline.filter(func(row): return row.initial_tier == 10 and row.offered != 0).is_empty() and comparison.filter(func(row): return row.initial_tier == 10 and row.offered != 0).is_empty(), "No actual above-cap weapon offers at T10")
	print("C25r decision ", JSON.stringify(decision))
	check(live.profile == untouched, "Actual public live profile untouched")
	current_scene.queue_free()
	await process_frame
	auth_store.free()
	print("C25r Orbital qualification rows=", routes, " paid_fits=", paid_fits, " failures=", failures)
	quit(int(failures > 0))
