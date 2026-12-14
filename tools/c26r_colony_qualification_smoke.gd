extends "c25r_orbital_qualification_smoke.gd"

const ColonyLibrary := preload("res://combat/pressure/dead_colony_trial_library.gd")
const ColonyRecovery := preload("res://combat/pressure/manifest_recovery.gd")
const Sentinel := preload("res://combat/foundry_sentinel.gd")
const ColonySource := preload("res://combat/encounters/dead_colony.tres")
var colony_rows: Array[Dictionary] = []


func colony_roots() -> Dictionary:
	var result := {}
	for i in 4096:
		var origin := "%032x" % i
		var seed := Seed.derive(origin, Seed.NORMAL)
		var shape := "/".join(ColonyLibrary.select("%016x" % seed.enemy))
		if not result.has(shape): result[shape] = origin
	check(result.size() == 12, "Actual twelve named Colony seed combinations")
	return result


func inspect_colony(seeds: Dictionary) -> void:
	for shape in seeds:
		var seed := "%016x" % Seed.derive(seeds[shape], Seed.NORMAL).enemy
		for pace in ["baseline", "early_furnace", "tail_only", "combined"]:
			var candidate := ColonyLibrary.compile_live(seed, pace)
			check(ColonyLibrary.verify_live(candidate) and candidate.total_q == 266 and candidate.receipts[2].start_q == 98 and candidate.receipts[4].start_q == 156 and candidate.receipts[-1].start_q == 266 and candidate.receipts[-1].debit_q == 0, "Actual repriced C26 source, gates and terminal: " + shape + " / " + pace)
			if not candidate.get("ok", false): continue
			var enc: CombatEncounter = candidate.encounter
			check(enc.waves[1].spawns[3].id == &"p01_tail_escort" and enc.waves[1].spawns[3].at_seconds == (20.0 if pace in ["tail_only", "combined"] else 22.0) and enc.waves[5].rails[0].warning_at == (5.5 if pace in ["early_furnace", "combined"] else 17.5), "Only actual precommitted timing knobs applied, stable actor proof")
			check(enc.waves[-1].terminal_encounter == ColonySource.waves[-1].terminal_encounter and Fit.colony_proofs(candidate).ok, "Actual Foundry source and validated distinct fitting proof IDs")
			check(ColonyRecovery.create(enc, candidate.receipts, 706, ColonyRecovery.CARRYOVER_PROFILE) != null, "Actual 11 distinct fixed adaptive opportunities remain bound")


func mount_colony(store: Node, root: String, primary: String, pace: String, entry: String) -> Sortie:
	var value := Fit.current_draft(store)
	value.gear.primary = primary
	if primary == "plasma_spreader":
		value.gear.utility = "engine_accelerator"
		value.secondary_path = "A"
		value.utility_path = "A"
	var selected := Fit.inspect(store, Fit.COLONY, value, true)
	check(selected.ok, "Explicit actual owned Colony selected fit")
	if not selected.ok: return null
	var session: Session = Session.from_title(store, Fit.COLONY, false, false, true, root, false, {"pace": pace, "entry": entry})
	check(session != null, "Fresh isolated prior-unlocked standalone Colony diagnostic")
	if session == null: return null
	var scene := Fit.scene_for(selected.fit).instantiate() as Sortie
	scene.sector_id = Fit.COLONY
	scene.encounter = ColonySource
	check(scene.configure_core_campaign_sortie(store, "", {}, session, selected.fit), "Actual guarded selected Colony variant")
	for audio in scene.find_children("*", "AudioStreamPlayer", true, false): audio.stream = null
	root_node().add_child(scene)
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	check(scene._waves.budget != null and ColonyLibrary.verify_live(scene.colony_qualification_manifest()) and scene.normal_campaign_attempt().seed.root == root and scene._manifest_recovery != null and scene._ledger != null and scene.run.primary_tier == (3 if entry == "baseline" else 6) and scene.run.primary_tier_cap == 10 and scene.run.passive_shields == 0, "Actual seeded selected Colony budget, profile-driven tier and independent proof ledgers")
	return scene


func colony_store(path: String, selected := false) -> Node:
	var store := fresh(path)
	var prior: Dictionary = store.profile.duplicate(true)
	prior.sector_records[Session.CHAIN[0]] = {"best_score": 100}
	if selected:
		prior.owned_modules.append("plasma_spreader")
		prior.owned_modules.append("engine_accelerator")
	check(store.save_profile(prior) == OK, "Explicit old S1 access and selected ownership fixture")
	return store


func fly_colony(scene: Sortie, mouse: bool, tier: int, fail_save := false, diagnostic := true, slow_carrier := false, preserve_coil := false) -> Dictionary:
	var waves := scene._waves
	var ship := scene._ship
	var primary := scene.control_action(&"primary_fire")
	var manifest := scene.colony_qualification_manifest()
	scene.run.primary_tier = tier
	var entry_rank := tier
	var max_rank := tier
	var before_boss := 0.0
	var boss_rank := 0
	var contacts := [0]
	var absorbed := [0]
	var rail_contacts := [0]
	var overlap_witness := false
	var crossings := {}
	var gates := {}
	var last_wave := -1
	var quiet := 0
	var max_quiet := 0
	var quiet_start := 0.0
	var quiet_counts := {}
	var max_counts := {}
	var max_start := 0.0
	var max_end := 0.0
	var peak := 0
	var paid := false
	var paid_rank := 0
	scene.run.core_damage_accepted.connect(func(row: Dictionary):
		contacts[0] += 1
		if row.absorbed: absorbed[0] += 1
		if row.source == Run.ContactSource.RAIL: rail_contacts[0] += 1)
	for tick in range(1, 42000):
		if not scene.run.is_alive() or (scene._terminal != null and scene._terminal.outcome != Terminal.Outcome.FIGHTING): break
		var wave: int = waves.wave_index
		var age: float = scene.run.elapsed_time - waves._wave_started_at
		if wave != last_wave:
			gates[str(wave)] = snappedf(scene.run.elapsed_time, 0.001)
			last_wave = wave
			if wave == 6:
				before_boss = scene.run.elapsed_time
				boss_rank = scene.run.primary_tier
		var target := 570.0
		var fire := true
		var rail = null
		var key := ""
		if wave < 6:
			var cost := INF
			for enemy in waves.live_enemies:
				if not waves.can_damage(enemy): continue
				var travel := maxf(0.0, ship.position.y - enemy.position.y) / (465.0 if scene._cannon.module_id == "plasma_spreader" else 800.0)
				var future: Vector2 = enemy.route.position_at(scene.run.elapsed_time - enemy.started_at + travel)
				var distance := absf(ship.position.x - future.x) - (720.0 if enemy.required else 0.0)
				if distance < cost:
					cost = distance
					target = clampf(future.x, LEFT, RIGHT)
			var nearest := INF
			for item in scene._range._pickups:
				if item.position.y < ship.position.y - 235.0 or item.position.y > ship.position.y + 30.0: continue
				var useful := (item.kind == Run.Pickup.WEAPON and scene.run.primary_tier < 10) or (item.kind == Run.Pickup.SHIELD and scene.run.passive_shields < 3) or (item.kind == Run.Pickup.MISSILE and scene.run.missile_charges < scene.run.missile_capacity)
				if useful and absf(ship.position.x - item.position.x) < nearest:
					nearest = absf(ship.position.x - item.position.x)
					target = item.position.x
			for enemy in waves.live_enemies:
				if enemy.definition.behavior == EnemyDefinition.Behavior.WRAITH and scene.run.elapsed_time - enemy.started_at < 3.0 and enemy.position.y > 690.0:
					target = 575.0 if enemy.route.points[0].x < 360.0 else 145.0
					break
			rail = waves.current_rail()
			if rail != null:
				key = "%d:%d" % [wave, scene.encounter.waves[wave].rails.find(rail)]
				target = rail.escape_x
				if not crossings.has(key): crossings[key] = {"started": ship.position.x, "arrived": false, "margin": null, "safe_arrived": false, "safe_margin": null, "overlap_ticks": 0, "before": contacts[0], "after": contacts[0], "active": 0}
				var crumb: Dictionary = crossings[key]
				if not crumb.arrived and absf(ship.position.x - rail.escape_x) <= 5.0:
					crumb.arrived = true
					crumb.margin = snappedf(rail.active_at() - age, 0.001)
				var hull_left := minf(ship.position.x, scene._previous_ship_position.x) - Vanguard.CONTACT_RADIUS
				var hull_right := maxf(ship.position.x, scene._previous_ship_position.x) + Vanguard.CONTACT_RADIUS
				var safe_side: bool = hull_right < rail.left if rail.escape_x < rail.left else hull_left > rail.right
				if safe_side and not crumb.safe_arrived:
					crumb.safe_arrived = true
					crumb.safe_margin = snappedf(rail.active_at() - age, 0.001)
				if waves.rail_active(rail):
					crumb.active += 1
					if hull_left <= rail.right and hull_right >= rail.left: crumb.overlap_ticks += 1
			else:
				target = safe_target(scene, target)
			if slow_carrier and wave == 0: fire = false
			if slow_carrier and wave == 1:
				# Retain the real required carrier until tail arrival; no
				# synthetic enemy/damage. This exposes actual slower-play
				# overlap even though C19 reference spans are disjoint.
				if age < 22.5: fire = false
				var carrier_present := waves.live_enemies.any(func(enemy): return enemy.spawn.id == &"p01_rook_carrier")
				var tail_present := waves.live_enemies.any(func(enemy): return enemy.spawn.id == &"p01_tail_escort")
				overlap_witness = overlap_witness or (carrier_present and tail_present)
			var threats: int = int(rail != null) + int(not scene._bolts.is_empty())
			for enemy in waves.live_enemies:
				if enemy.visibility >= 1.0 and enemy.position.y >= 0.0 and enemy.position.y <= ship.position.y: threats += 1
			peak = maxi(peak, threats)
			if threats == 0:
				if quiet == 0:
					quiet_start = scene.run.elapsed_time
					quiet_counts = {}
				quiet += 1
				var cause := String(scene.encounter.waves[wave].id) + ":offscreen_or_boundary"
				if waves._next_spawn < waves._spawns.size(): cause = String(scene.encounter.waves[wave].id) + ":pending:" + String(waves._spawns[waves._next_spawn].id)
				quiet_counts[cause] = quiet_counts.get(cause, 0) + 1
				if quiet > max_quiet:
					max_quiet = quiet
					max_counts = quiet_counts.duplicate()
					max_start = quiet_start
					max_end = scene.run.elapsed_time + STEP
			else: quiet = 0
		elif scene._terminal != null:
			var boss := scene._terminal as Sentinel
			var part := Sentinel.Part.CONTROLLER if boss.hp[Sentinel.Part.CONTROLLER] > 0 else Sentinel.Part.CORE
			target = boss.target_center(part).x
			fire = boss.exposed(part)
			if boss.hp[Sentinel.Part.CONTROLLER] > 0 and boss.phase in [Sentinel.Phase.WARNING, Sentinel.Phase.PULSE] and absf(target - boss.target_center(Sentinel.Part.CORE).x) < 70.0:
				target = 640.0
				fire = false
			var proposed := safe_target(scene, target)
			if absf(proposed - target) > 20.0: fire = false
			target = proposed
			if absf(ship.position.x - target) > 18.0: fire = false
			if preserve_coil:
				# Actual wide-primary salvage alternative: use precision
				# Burst on the controller, then fire from left-side core
				# openings; do not spray the adjacent right-bay coil.
				if part == Sentinel.Part.CONTROLLER:
					if fire and scene.run.missile_charges > 0 and not paid:
						var stock: int = scene.run.missile_charges
						secondary_input(scene, mouse)
						paid = scene.run.missile_charges == stock - 1
						if paid and not scene._missiles.is_empty() and scene._missiles.back().has_method("firing"):
							paid_rank = scene._missiles.back().firing().rank
					if paid and not scene._missiles.is_empty(): fire = false
					elif not paid: fire = false
					else:
						target = safe_target(scene, boss.target_center(part).x)
						fire = boss.exposed(part) and absf(ship.position.x - target) < 15.0
				else:
					var aim := boss.target_center(part).x
					target = safe_target(scene, aim)
					fire = boss.exposed(part) and boss.bay == 1 and absf(ship.position.x - aim) < 14.0 and absf(target - aim) < 15.0
			if not preserve_coil and fire and part == Sentinel.Part.CORE and not paid and scene.selected_core_fit().secondary_path == "A" and scene.run.missile_charges > 0:
				var stock: int = scene.run.missile_charges
				secondary_input(scene, mouse)
				paid = scene.run.missile_charges == stock - 1
				if paid and not scene._missiles.is_empty() and scene._missiles.back().has_method("firing"):
					paid_rank = scene._missiles.back().firing().rank
		else:
			fire = false
			target = 640.0
		if fire: Input.action_press(primary)
		else: Input.action_release(primary)
		steer(scene, target, mouse)
		scene._physics_process(STEP)
		if not key.is_empty(): crossings[key].after = contacts[0]
		max_rank = maxi(max_rank, scene.run.primary_tier)
	Input.action_release(primary)
	Input.action_release(&"steer_left")
	Input.action_release(&"steer_right")
	var boss := scene._terminal as Sentinel
	var complete := boss != null and boss.outcome in [Terminal.Outcome.OFFER, Terminal.Outcome.VICTORY] and waves.budget.ended and not waves.budget.failed
	var carrier := scene.run.pending_unlocks.has(&"rail_capacitor")
	var banked := false
	var salvage := ""
	var save_retry := false
	if complete and boss.outcome == Terminal.Outcome.OFFER:
		var store: Node = scene._core_record_probe_store
		var path: String = store.save_path
		var before: Dictionary = store.profile.duplicate(true)
		if fail_save: store.save_path = BLOCKED
		boss.confirm_salvage(boss.survivors[0])
		salvage = String(boss.confirmed_id)
		if fail_save:
			var pending := scene._core_record_probe_snapshot
			check(not scene._victory_saved and scene.get_node("%SaveRetry").visible and store.profile == before, "Actual Foundry failed save cannot publish entitlement")
			scene.retry()
			check(is_same(scene._core_record_probe_snapshot, pending), "Retry cannot destroy exact pending Foundry receipt")
			store.save_path = path
			scene.get_node("%SaveRetry").pressed.emit()
			save_retry = scene._victory_saved and is_same(scene._core_record_probe_snapshot, pending)
		banked = scene._victory_saved
	elif complete: banked = scene._victory_saved
	var trace: Array = scene._manifest_recovery.trace
	var tokens := {}
	for slot in ColonyRecovery.SLOTS: tokens[slot[0]] = true
	var seen := {}
	for event in trace:
		check(tokens.has(event.id), "Exact actual 11 source recovery tokens retained")
		if event.has("outcome"):
			check(not seen.has(event.id), "One recovery token obligation regardless of clear/kill/exit")
			seen[event.id] = true
			if event.sample >= 0: check(event.sample == Drop.sample_uint32(scene.normal_campaign_attempt().seed.loot, event.id), "Actual immutable independent loot sample")
	var minimum := INF
	var safe_crossings := 0
	var clear_corridors := 0
	for crossing in crossings.values():
		if crossing.safe_arrived and crossing.safe_margin >= 0.0 and crossing.overlap_ticks == 0 and crossing.active > 0: clear_corridors += 1
		if crossing.arrived:
			minimum = minf(minimum, crossing.margin)
			if crossing.margin >= 0.0 and crossing.after == crossing.before: safe_crossings += 1
	var row := {"shape": "/".join(manifest.trial_variants), "pace": manifest.pace, "profile": scene.normal_campaign_attempt().entry.recovery.adaptive_drop_profile,
		"mouse": mouse, "primary": scene._visual_gear.primary, "initial_tier": entry_rank, "boss_tier": boss_rank, "finish_tier": scene.run.primary_tier, "peak_tier": max_rank,
		"preboss_seconds": snappedf(before_boss, 0.001), "seconds": snappedf(scene.run.elapsed_time, 0.001), "quiet": snappedf(max_quiet * STEP, 0.001), "quiet_begin": snappedf(max_start, 0.001), "quiet_end": snappedf(max_end, 0.001), "quiet_sources": max_counts, "peak": peak,
		"contacts": contacts[0], "absorbed": absorbed[0], "rail_contacts": rail_contacts[0], "crossings": crossings.size(), "safe_crossings": safe_crossings, "clear_corridors": clear_corridors, "crossing_details": crossings, "margin": minimum if minimum != INF else null,
		"complete": complete, "banked": banked, "save_retry": save_retry, "carrier": carrier, "salvage": salvage, "alive": scene.run.is_alive(), "wave": waves.wave_index,
		"offered": trace.filter(func(x): return x.get("outcome") == Drop.Outcome.OFFERED).size(), "collected": trace.filter(func(x): return x.get("removed") == &"collected").size(),
		"forced": trace.filter(func(x): return x.get("forced", false)).size(), "secondary_rank": scene._ledger.rank(), "utility_rank": scene._utility.rank, "paid": paid, "paid_rank": paid_rank,
		"score": scene._manifest_score.get("score"), "boss_hp": boss.hp.duplicate() if boss != null else [], "movement": ship.used_mouse if mouse else ship.used_keyboard, "gate_clock": gates, "ledger": waves.budget.events().size(), "resolved_q": waves.budget.resolved_q, "seed_root": scene.normal_campaign_attempt().seed.root, "diagnostic": diagnostic, "slow_carrier": slow_carrier, "overlap_witness": overlap_witness, "preserve_coil": preserve_coil}
	if complete:
		check(banked and carrier and waves.budget.events().size() == 14 and waves.budget.resolved_q == (291 if scene.colony_qualification_manifest().has("pacing_version") else 266) and waves.budget.events()[4].resolved_q == (116 if scene.colony_qualification_manifest().has("pacing_version") else 98) and waves.budget.events()[8].resolved_q == (174 if scene.colony_qualification_manifest().has("pacing_version") else 156) and waves.budget.events()[12].resolved_q == (291 if scene.colony_qualification_manifest().has("pacing_version") else 266), "Actual full Foundry and required carrier bank, exact source-fixed live gate receipts")
	elif not scene.run.is_alive():
		check(waves.budget.failed and not banked, "Fatal actual route does not complete or bank")
	check(row.movement and scene.run.passive_shield_cap == 3, "Actual chosen steering and hard cap3 retained")
	colony_rows.append(row)
	print("C26r trace ", JSON.stringify(row))
	return row


func verify() -> void:
	root.size = Vector2i(720, 960)
	node_added.connect(func(node: Node):
		if node is AudioStreamPlayer: node.stream = null)
	var live := root.get_node("LocalProfile")
	var untouched: Dictionary = live.profile.duplicate(true)
	var seeds := colony_roots()
	inspect_colony(seeds)
	var keys := seeds.keys()
	keys.sort()
	var counter := 0
	# Full actual controlled guide on all twelve named variants and both
	# logical steering paths, using either stock starter or an explicitly
	# owned preceding-sector fit. Both source families retain all gates.
	for shape: String in keys:
		var primary := "plasma_spreader" if shape.begins_with("mirror/") else "pulse_cannon"
		for mouse in [false, true]:
			var store := colony_store("user://c16-probe/c26-full-%d.save" % counter, primary == "plasma_spreader")
			var scene := mount_colony(store, seeds[shape], primary, "combined", "carryover")
			if scene == null: quit(1);return
			var row := fly_colony(scene, mouse, 6)
			if row.banked:
				check(store.profile.core_mode_records.modes.normal.standalone[Fit.COLONY].qualification == Session.LIVE_RECORD_CLASS and not store.profile.has(Session.PROGRESS_KEY), "Standalone prior-access S2 cannot unlock S3")
			else:
				check(not store.profile.has(Records.KEY), "Unbanked actual incomplete route contributes no record")
			counter += 1
			scene.queue_free()
			await process_frame
			store.free()
	# Matched baseline, N02 early Furnace, and combined tail20 on both sides;
	# use the same actual diagnostic seed/fit and C23 T3 profile. Compare the
	# already measured combined T6 row separately, isolating entry change.
	for shape: String in ["original/original/original", "mirror/eastbound_pass/mirror"]:
		var primary := "plasma_spreader" if shape.begins_with("mirror/") else "pulse_cannon"
		for mouse in [false, true]:
			for pace in ["baseline", "early_furnace", "combined"]:
				var store := colony_store("user://c16-probe/c26-matched-%d.save" % counter, primary == "plasma_spreader")
				var scene := mount_colony(store, seeds[shape], primary, pace, "baseline")
				if scene == null: quit(1);return
				fly_colony(scene, mouse, 3)
				counter += 1
				scene.queue_free()
				await process_frame
				store.free()
			for tier in [1, 10]:
				var store := colony_store("user://c16-probe/c26-stress-%d.save" % counter, primary == "plasma_spreader")
				var scene := mount_colony(store, seeds[shape], primary, "combined", "carryover")
				if scene == null: quit(1);return
				fly_colony(scene, mouse, tier)
				counter += 1
				scene.queue_free()
				await process_frame
				store.free()
	var diagnostic := colony_rows.duplicate()
	var regular := diagnostic.filter(func(row): return row.initial_tier == 6 and row.pace == "combined")
	var matched := diagnostic.filter(func(row): return row.initial_tier == 3)
	var low := diagnostic.filter(func(row): return row.initial_tier == 1)
	var high := diagnostic.filter(func(row): return row.initial_tier == 10)
	check(counter == 44 and regular.size() == 24 and matched.size() == 12 and low.size() == 4 and high.size() == 4, "Actual complete source-variant, paired-pacing and controlled-entry test matrix")
	var slow_rows := []
	for shape in ["original/original/original", "mirror/eastbound_pass/mirror"]:
		for mouse in [false, true]:
			for pace in ["early_furnace", "combined"]:
				var slow_store := colony_store("user://c16-probe/c26-slow-%d.save" % slow_rows.size())
				var slow_scene := mount_colony(slow_store, seeds[shape], "pulse_cannon", pace, "carryover")
				if slow_scene == null: quit(1);return
				var slow_row := fly_colony(slow_scene, mouse, 6, false, true, true)
				check(slow_row.overlap_witness, "Retained actual required carrier and real tail are simultaneously alive")
				slow_rows.append(slow_row)
				slow_scene.queue_free()
				await process_frame
				slow_store.free()
	var alternative := []
	for mouse in [false, true]:
		var alt_store := colony_store("user://c16-probe/c26-alt-%s.save" % str(mouse), true)
		var alt_scene := mount_colony(alt_store, seeds["mirror/eastbound_pass/mirror"], "plasma_spreader", "combined", "carryover")
		if alt_scene == null: quit(1);return
		alternative.append(fly_colony(alt_scene, mouse, 6, false, true, false, true))
		alt_scene.queue_free()
		await process_frame
		alt_store.free()
	# Real S1 title start and full Orbital, followed by genuine same-origin
	# live S2 briefing. Authentic ownership earned in S1 feeds explicit
	# selected Engine A/Burst A; no test inventory grants in this chain.
	var auth_store := fresh("user://c16-probe/c26-auth.save")
	Route.open_normal_title(self, auth_store)
	await scene_changed
	current_scene.options.get_node("StartNormalRouteQualification").pressed.emit()
	await scene_changed
	var auth: Session = current_scene._normal_campaign
	var origin := auth.origin()
	current_scene.options.get_node("LaunchLiveRoute").pressed.emit()
	await scene_changed
	var scene := current_scene as Sortie
	await quiet(scene)
	var s1 := guide(scene, false, 3, false, false)
	for retry in 2:
		if s1.banked or scene.run.is_alive(): break
		scene.get_node("%RetryButton").pressed.emit()
		await quiet(scene)
		s1 = guide(scene, false, 3, false, false)
	check(s1.banked and "engine_accelerator" in auth_store.profile.owned_modules and Session.unlocked(auth_store, Fit.COLONY), "Actual S1 guided clear, bank and real preceding recovery ownership")
	if not s1.banked: quit(1);return
	scene.get_node("%NextSector").pressed.emit()
	await scene_changed
	var briefing := current_scene
	check(briefing._core_campaign_route == Fit.COLONY and briefing._normal_campaign == auth and briefing._fit_source == -2 and briefing._fit_draft.gear.primary == "pulse_cannon" and briefing.options.has_node("LaunchLiveRoute"), "Actual same-origin C25 Continue admits real C26 live briefing, carried owned fit without auto-launch")
	var utility: OptionButton = briefing.options.get_node("FitUtility")
	for i in utility.item_count:
		if utility.get_item_metadata(i) == "engine_accelerator":
			utility.select(i)
			utility.item_selected.emit(i)
	var secondary_path: OptionButton = briefing.options.get_node("FitSecondaryPath")
	var utility_path: OptionButton = briefing.options.get_node("FitUtilityPath")
	secondary_path.select(1); secondary_path.item_selected.emit(1)
	utility_path.select(1); utility_path.item_selected.emit(1)
	check(not briefing._fit_launch.disabled, "Actual preceding owned Engine and selected compatible branches")
	briefing._fit_launch.pressed.emit()
	await scene_changed
	scene = current_scene as Sortie
	await quiet(scene)
	var second := scene.normal_campaign_attempt()
	check(second.origin == origin and second.entry.gear.utility == "engine_accelerator" and scene.run.primary_tier == 6 and scene.run.passive_shields == 0 and scene.run.missile_charges == 2, "Same origin, distinct derived entry and actual selected stock")
	scene.run.primary_tier = 1
	scene._launch_terminal_bolt(scene._ship.position, Vector2.DOWN)
	scene._physics_process(STEP)
	check(not scene.run.is_alive() and scene._waves.budget.failed and not Session.unlocked(auth_store, Session.CHAIN[2]), "Actual fatal S2 contact does not unlock S3")
	scene.get_node("%RetryButton").pressed.emit()
	await quiet(scene)
	var retried := scene.normal_campaign_attempt()
	check(retried.origin == origin and retried.seed.root != second.seed.root and retried.seed.enemy != second.seed.enemy and retried.seed.loot != second.seed.loot and retried.entry == second.entry and scene.run.primary_tier == 6 and scene.run.passive_shields == 0, "Actual same-origin S2 Retry new independent streams and frozen entry")
	var auth_row := fly_colony(scene, true, 6, true, false)
	for retry in 2:
		if auth_row.banked or scene.run.is_alive(): break
		scene.get_node("%RetryButton").pressed.emit()
		await quiet(scene)
		auth_row = fly_colony(scene, retry == 0, 6, true, false)
	check(auth_row.banked and auth_row.save_retry and auth_row.salvage == "induction_coil" and Session.unlocked(auth_store, Session.CHAIN[2]) and auth_store.profile.core_mode_records.modes.normal.campaign[Fit.COLONY].qualification == Session.LIVE_RECORD_CLASS and auth_store.profile[Records.KEY].access_prefix_evidence.size() == 2, "Real authentic S2 actual Foundry and Coil, atomic failed-save retry unlocks exactly S3")
	if auth_row.banked:
		scene.get_node("%NextSector").pressed.emit()
		await scene_changed
		check(current_scene._core_campaign_route == Session.CHAIN[2] and current_scene._normal_campaign == auth and (current_scene.options.get_node_or_null("LaunchLiveRoute") != null) == auth.live_route_supported(Session.CHAIN[2]) and not Records.publicly_eligible(auth_store.profile), "Actual Continue enters only supported C27 live briefing without fake public completion")
	var result := {"rows": counter, "regular_clears": regular.filter(func(row): return row.banked).size(), "matched_clears": matched.filter(func(row): return row.banked).size(), "low_clears": low.filter(func(row): return row.banked).size(), "high_clears": high.filter(func(row): return row.banked).size(), "regular_finish": regular.map(func(row): return row.finish_tier), "regular_coil": regular.filter(func(row): return row.salvage == "induction_coil").size(), "regular_safe_fives": regular.filter(func(row): return row.safe_crossings == 5).size(), "regular_clear_corridors": regular.filter(func(row): return row.clear_corridors == 5).size(), "regular_rail_contacts": 0, "slow_clears": slow_rows.filter(func(row): return row.banked).size(), "slow_overlap": slow_rows.filter(func(row): return row.overlap_witness).size(), "alternate_coil": alternative.filter(func(row): return row.salvage == "induction_coil").size(), "alternate_clears": alternative.filter(func(row): return row.banked).size(), "regular_worst_quiet": 0.0, "public_hold": true}
	for row in regular:
		result.regular_worst_quiet = maxf(result.regular_worst_quiet, row.quiet)
		result.regular_rail_contacts += row.rail_contacts
	check(result.regular_clears == 24 and result.regular_clear_corridors == 24 and result.regular_rail_contacts == 0 and result.matched_clears == 12 and result.low_clears == 4 and result.high_clears == 4, "Actual complete regular/matched/stress routes and observed clear corridors")
	check(result.slow_clears == 8 and result.slow_overlap == 8 and result.alternate_clears == 2 and result.alternate_coil == 1, "Actual observed slow overlap and representative alternative-target outcome")
	check(result.regular_worst_quiet > 3.0 and result.regular_coil == 12, "Measured pacing and role/salvage holds remain explicit rather than selecting public balance")
	print("C26r decision ", JSON.stringify(result))
	check(live.profile == untouched, "Actual live public profile untouched")
	current_scene.queue_free()
	await process_frame
	auth_store.free()
	print("C26r Colony qualification rows=", counter, " slow=", slow_rows.size(), " alternate=", alternative.size(), " failures=", failures)
	quit(int(failures > 0))
