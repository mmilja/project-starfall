extends "c26r_colony_qualification_smoke.gd"

const CrimsonLibrary := preload("res://combat/pressure/crimson_trial_library.gd")
const Frigate := preload("res://combat/veil_frigate.gd")
const Cannon := preload("res://shared/pulse_cannon.gd")
var crimson_rows: Array[Dictionary] = []

func crimson_roots() -> Dictionary:
	var result := {}
	for i in 1024:
		var root_id := "%032x" % i
		var seed := Seed.derive(root_id, Seed.NORMAL)
		var choice := CrimsonLibrary.select("%016x" % seed.enemy)
		if not result.has(choice): result[choice] = root_id
	check(result.size() == 2, "Two actual seeded Crimson shapes")
	for choice in result:
		var seed := "%016x" % Seed.derive(result[choice], Seed.NORMAL).enemy
		var manifest := CrimsonLibrary.compile(seed)
		check(CrimsonLibrary.verify(manifest) and manifest.receipts[2].start_q == 51 and manifest.receipts[4].start_q == 90 and manifest.receipts[-1].start_q == 106 and manifest.receipts[-1].debit_q == 0, "Exact verified authored X/Y/terminal receipts")
		check(CrimsonLibrary.Source.requires_terminal and manifest.encounter.waves[-1].terminal_encounter == CrimsonLibrary.Source.waves[-1].terminal_encounter and Fit.crimson_proofs(manifest).ok and ColonyRecovery.create_crimson(manifest, 654) != null, "Actual source terminal, exact proof marks and recovery slots")
		var ambushes = manifest.encounter.waves[3].ambushes
		check(ambushes[0].side == (1 if choice == "mirror" else 0) and ambushes[1].side == (0 if choice == "mirror" else 1), "Actual reflected clue sides")
	return result

func crimson_store(path: String, selected := false, reduced := false) -> Node:
	var store := fresh(path)
	var prior: Dictionary = store.profile.duplicate(true)
	prior.sector_records[Session.CHAIN[0]] = {"best_score": 100}
	prior.sector_records[Session.CHAIN[1]] = {"best_score": 100}
	if selected:
		prior.owned_modules.append("plasma_spreader")
		prior.owned_modules.append("engine_accelerator")
	prior.settings["Reduced flash"] = reduced
	prior.settings["Reduced shake"] = reduced
	check(store.save_profile(prior) == OK, "Isolated prior sector access and actual settings")
	return store

func mount_crimson(store: Node, seed_root: String, selected := false) -> Sortie:
	var draft := Fit.current_draft(store)
	if selected:
		draft.gear.primary = "plasma_spreader"
		draft.gear.utility = "engine_accelerator"
		draft.secondary_path = "A"
		draft.utility_path = "A"
	var value := Fit.inspect(store, Fit.CRIMSON, draft, true)
	var session := Session.from_title(store, Fit.CRIMSON, false, false, true, seed_root)
	if not value.ok or session == null:
		check(false, "Crimson explicit owned fit and isolated diagnostic")
		return null
	var scene := Fit.scene_for(value.fit).instantiate() as Sortie
	scene.sector_id = Fit.CRIMSON
	scene.encounter = CrimsonLibrary.Source
	check(scene.configure_core_campaign_sortie(store, "", {}, session, value.fit), "Actual route bound")
	for audio in scene.find_children("*", "AudioStreamPlayer", true, false): audio.stream = null
	root.add_child(scene)
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	check(scene._waves.budget != null and CrimsonLibrary.verify(scene.crimson_qualification_manifest()) and scene._manifest_recovery != null and scene._ledger != null and scene.run.primary_tier == 8 and scene.run.passive_shields == 0 and scene.run.primary_tier_cap == 10, "Actual T8 provisional entry, exact selected manifest, independent recovery/fit")
	return scene

func shot_speed(scene: Sortie) -> float:
	var id := scene._cannon.module_id
	if scene.run.primary_tier > 3:
		var events := Cannon.DeepProfiles.volley(id, scene.run.primary_tier, 1, false, 1)
		if not events.is_empty(): return events[0].speed
	return Cannon.SPEED * (0.6 if id == "plasma_spreader" else 1.0)

func fly_crimson(scene: Sortie, mouse: bool, tier: int, destroy: bool, fail_save := false, diagnostic := true, alternate := false) -> Dictionary:
	var waves := scene._waves
	var ship := scene._ship
	var primary := scene.control_action(&"primary_fire")
	var shape: String = scene.crimson_qualification_manifest().choice
	scene.run.primary_tier = tier
	var peak_tier := tier
	var contacts := [0, 0]
	var raw_rewards := {}
	var physical_weapon_without_token := false
	var reduced: bool = root.get_node("LocalProfile").profile.settings.get("Reduced flash", false)
	check(ship.get_node("PortPlume").visible != reduced, "Actual selected full/reduced presentation configuration")
	waves.pickup_spawned.connect(func(kind: int, _position: Vector2):
		raw_rewards[kind] = raw_rewards.get(kind, 0) + 1)
	scene.run.core_damage_accepted.connect(func(row: Dictionary):
		contacts[0] += 1
		if row.absorbed: contacts[1] += 1)
	var marked := {}
	var gates := {}
	var cues := {}
	var quiet_ticks := 0
	var quiet_max := 0
	var quiet_sources := {}
	var worst_sources := {}
	var peak := 0
	var boss_entry := 0
	var wraith_start := -1.0
	var wraith_visible := false
	var wraith_progress := false
	var wraith_threat := false
	var wraith_contacts := 0
	var shortened := false
	var extended := false
	var fire := true
	var paid := 0
	var paid_rank := 0
	var preboss := 0.0
	var prior := -1
	for tick in 24000:
		if not scene.run.is_alive() or (scene._terminal != null and scene._terminal.outcome != Terminal.Outcome.FIGHTING): break
		var wave: int = waves.wave_index
		if wave != prior:
			gates[str(wave)] = snappedf(scene.run.elapsed_time, 0.001)
			if wave == 5:
				boss_entry = scene.run.primary_tier
				preboss = scene.run.elapsed_time
			prior = wave
		var target := 360.0
		fire = true
		if wave < 5:
			var cost := INF
			for enemy in waves.live_enemies:
				if enemy.ambush != null and not cues.has(enemy.spawn.id):
					cues[enemy.spawn.id] = {"side": enemy.ambush.side, "initial_visibility": enemy.visibility}
				if enemy.spawn.id == &"crosswind_wraith":
					wraith_start = enemy.route.points[0].x
					if enemy.visibility >= 1.0:
						wraith_visible = true
						if enemy.last_threat_at >= enemy.started_at + enemy.ambush.first_attack: wraith_threat = true
						if absf(enemy.position.x - wraith_start) > 40.0: wraith_progress = true
				if not waves.can_damage(enemy): continue
				var travel := maxf(0.0, ship.position.y - enemy.position.y) / shot_speed(scene)
				var age: float = scene.run.elapsed_time - enemy.started_at + travel
				if enemy.ambush != null: age -= enemy.ambush.reveal_start
				var future: Vector2 = enemy.route.position_at(age)
				var distance := absf(ship.position.x - future.x) - (720.0 if enemy.required else 0.0)
				if distance < cost:
					cost = distance
					target = clampf(future.x, LEFT, RIGHT)
			var nearest := INF
			for item in scene._range._pickups:
				if item.kind == Run.Pickup.WEAPON and item.adaptive_id.is_empty(): physical_weapon_without_token = true
				if item.position.y < ship.position.y - 235.0 or item.position.y > ship.position.y + 30.0: continue
				var useful := (item.kind == Run.Pickup.WEAPON and scene.run.primary_tier < 10) or (item.kind == Run.Pickup.SHIELD and scene.run.passive_shields < 3) or (item.kind == Run.Pickup.MISSILE and scene.run.missile_charges < scene.run.missile_capacity)
				if useful and absf(ship.position.x-item.position.x)<nearest:
					nearest=absf(ship.position.x-item.position.x)
					target=item.position.x
			# Actual Wraith teaching witness: stay ahead of the visible pass,
			# then return to the center before it crosses. Mirrored clue chooses flank.
			if wave == 3:
				var age: float = scene.run.elapsed_time - waves._wave_started_at
				if age >= 2.0 and age < 8.0:
					target = (648.0 if shape == "mirror" else 72.0) if age < 3.5 else 360.0
					fire = false
			target = safe_target(scene, target)
			var threats := int(not scene._bolts.is_empty())
			for enemy in waves.live_enemies:
				if enemy.visibility >= 1.0 and enemy.position.y >= 0.0 and enemy.position.y <= ship.position.y: threats += 1
			peak = maxi(peak, threats)
			if threats == 0:
				if quiet_ticks == 0: quiet_sources = {}
				quiet_ticks += 1
				var cause := String(scene.encounter.waves[wave].id) + ":boundary"
				if waves._next_spawn < waves._spawns.size(): cause = String(scene.encounter.waves[wave].id) + ":pending:" + String(waves._spawns[waves._next_spawn].id)
				quiet_sources[cause] = quiet_sources.get(cause,0)+1
				if quiet_ticks > quiet_max:
					quiet_max = quiet_ticks
					worst_sources = quiet_sources.duplicate()
			else: quiet_ticks = 0
		elif scene._terminal != null:
			var boss := scene._terminal as Frigate
			if boss.phase == Frigate.Phase.MARKED: marked[boss.exit_index] = true
			if boss.hp[1] == 0 and boss.phase == Frigate.Phase.COVERED and boss.duration < 1.5: shortened = true
			if boss.hp[1] == 0 and boss.phase == Frigate.Phase.OPEN and boss.duration > 2.3: extended = true
			var part := 1 if destroy and boss.hp[1] > 0 else 0
			var center := boss.target_center(part)
			var lead := maxf(0.0, ship.position.y - center.y) / shot_speed(scene)
			var next_point: Vector2 = Frigate.BEACONS[boss.exit_index].lerp(Frigate.CENTER, clampf((boss.elapsed + lead)/boss.duration, 0.0, 1.0))
			var aim: float = next_point.x + (56.0 if part == 1 else (-70.0 if alternate else (-8.0 if not destroy else 0.0)))
			target = safe_target(scene, aim)
			fire = marked.size() == 2 and boss.phase == Frigate.Phase.OPEN and boss.elapsed + lead < boss.duration and absf(ship.position.x - aim) < 15.0 and absf(target-aim) < 15.0
			if destroy and boss.hp[1] > 0 and scene.selected_core_fit().secondary_path == "A" and fire and paid == 0 and scene.run.missile_charges > 0:
				var stock: int = scene.run.missile_charges
				secondary_input(scene, mouse)
				paid = stock - scene.run.missile_charges
				if paid > 0 and not scene._missiles.is_empty(): paid_rank = scene._missiles.back().firing().rank
		else:
			target = 640.0
			fire = false
		if fire: Input.action_press(primary)
		else: Input.action_release(primary)
		steer(scene, target, mouse)
		var before_contacts: int = contacts[0]
		scene._physics_process(STEP)
		if wave == 3: wraith_contacts += contacts[0] - before_contacts
		peak_tier = maxi(peak_tier,scene.run.primary_tier)
	for action in [primary, &"steer_left", &"steer_right"]: Input.action_release(action)
	var boss := scene._terminal as Frigate
	var complete := boss != null and boss.outcome in [Terminal.Outcome.OFFER, Terminal.Outcome.VICTORY] and waves.budget.ended and not waves.budget.failed
	var saved := false
	var salvage := ""
	var retry_save := false
	if complete and boss.outcome == Terminal.Outcome.OFFER:
		var store: Node = scene._core_record_probe_store
		var path: String = store.save_path
		var before: Dictionary = store.profile.duplicate(true)
		if fail_save: store.save_path = BLOCKED
		boss.confirm_salvage(1)
		salvage = String(boss.confirmed_id)
		if fail_save:
			var pending := scene._core_record_probe_snapshot
			check(not scene._victory_saved and scene.get_node("%SaveRetry").visible and store.profile == before, "Actual Veil failed save remains frozen")
			scene.retry()
			check(is_same(scene._core_record_probe_snapshot,pending),"Retry preserves actual Veil receipt")
			store.save_path = path
			scene.get_node("%SaveRetry").pressed.emit()
			retry_save = scene._victory_saved and is_same(scene._core_record_probe_snapshot,pending)
		saved=scene._victory_saved
	elif complete: saved=scene._victory_saved
	var trace: Array = scene._manifest_recovery.trace
	var tokens := {}
	for slot in ColonyRecovery.CRIMSON_SLOTS: tokens[slot[0]]=true
	var seen := {}
	for event in trace:
		check(tokens.has(event.id),"Exact named Crimson opportunity")
		if event.has("outcome"):
			check(not seen.has(event.id),"No duplicated adaptive token")
			seen[event.id]=true
			if event.sample >= 0: check(event.sample == Drop.sample_uint32(scene.normal_campaign_attempt().seed.loot,event.id),"Independent actual loot stream")
	var row := {"shape":shape,"mouse":mouse,"reduced":reduced,"raw_rewards":raw_rewards,"initial_tier":tier,"finish_tier":scene.run.primary_tier,"boss_entry":boss_entry,"peak_tier":peak_tier,"primary":scene._cannon.module_id,"destroy_requested":destroy,"alternate":alternate,"boss_hp":[] if boss==null else boss.final_hp,"alive":scene.run.is_alive(),"complete":complete,"banked":saved,"salvage":salvage,"save_retry":retry_save,"marked":marked.keys(),"cues":cues,"wraith_start":wraith_start,"wraith_visible":wraith_visible,"wraith_progress":wraith_progress,"wraith_threat":wraith_threat,"crosswind_contacts":wraith_contacts,"shortened":shortened,"extended":extended,"contacts":contacts[0],"absorbed":contacts[1],"offered":trace.filter(func(x):return x.get("outcome")==Drop.Outcome.OFFERED).size(),"collected":trace.filter(func(x):return x.get("removed")==&"collected").size(),"ledger":waves.budget.events().size(),"resolved_q":waves.budget.resolved_q,"seconds":snappedf(scene.run.elapsed_time,0.001),"preboss_seconds":snappedf(preboss,0.001),"quiet":snappedf(quiet_max*STEP,0.001),"quiet_sources":worst_sources,"peak":peak,"gates":gates,"paid":paid,"paid_rank":paid_rank,"secondary_rank":scene._ledger.rank(),"utility_rank":scene._utility.rank,"seed_root":scene.normal_campaign_attempt().seed.root,"diagnostic":diagnostic}
	if complete:
		check(raw_rewards.get(Run.Pickup.SHIELD,0)==1 and raw_rewards.get(Run.Pickup.MISSILE,0)==1 and raw_rewards.get(Run.Pickup.WEAPON,0)==1 and not physical_weapon_without_token,"Actual shield/ammo unchanged; original weapon clear payout replaced by keyed adaptive offer only")
		check(saved and waves.budget.resolved_q==106 and waves.budget.events().size()==12 and marked.size()==2 and wraith_start==(688.0 if shape=="mirror" else 32.0) and wraith_visible and wraith_progress and wraith_threat and cues.size()==7,"Actual complete route, two Veil marked exits and mirrored Wraith witness")
	print("C27r trace ",JSON.stringify(row))
	crimson_rows.append(row)
	return row

func verify() -> void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer: node.stream=null)
	var seeds:=crimson_roots()
	var live := root.get_node("LocalProfile")
	var untouched: Dictionary = live.profile.duplicate(true)
	var count:=0
	for shape in ["original","mirror"]:
		for mouse in [false,true]:
			live.profile.settings["Reduced flash"] = mouse != (shape=="mirror")
			live.profile.settings["Reduced shake"] = mouse != (shape=="mirror")
			for selected in [false,true]:
				for destroy in [false,true]:
					var store:=crimson_store("user://c16-probe/c27-%d.save"%count,selected,mouse)
					var scene:=mount_crimson(store,seeds[shape],selected)
					if scene==null:quit(1);return
					var row := fly_crimson(scene,mouse,8,destroy)
					if row.banked:
						check(store.profile.core_mode_records.modes.normal.standalone[Fit.CRIMSON].qualification == Session.LIVE_RECORD_CLASS and not store.profile.has(Session.PROGRESS_KEY), "Actual standalone S3 cannot unlock S4")
					count+=1
					scene.queue_free()
					await process_frame
					store.free()
			for tier in [1,6,10]:
				var store:=crimson_store("user://c16-probe/c27-%d.save"%count,false,mouse)
				var scene:=mount_crimson(store,seeds[shape])
				if scene==null:quit(1);return
				fly_crimson(scene,mouse,tier,false)
				count+=1
				scene.queue_free()
				await process_frame
				store.free()
	for shape in ["original","mirror"]:
		for mouse in [false,true]:
			live.profile.settings["Reduced flash"] = mouse != (shape=="mirror")
			live.profile.settings["Reduced shake"] = mouse != (shape=="mirror")
			var store:=crimson_store("user://c16-probe/c27-alt-%d.save"%count,true,mouse)
			var alt_scene:=mount_crimson(store,seeds[shape],true)
			if alt_scene==null:quit(1);return
			fly_crimson(alt_scene,mouse,8,false,false,true,true)
			count+=1
			alt_scene.queue_free()
			await process_frame
			store.free()

	live.profile.settings = untouched.settings.duplicate(true)
	var diagnostic_rows := crimson_rows.duplicate()
	# Genuine S1 and S2 full sorties, then actual same-origin S3 selected
	# gear, actual fatal contact and retry, and atomic Veil salvage bank.
	var auth_store:=fresh("user://c16-probe/c27-auth.save")
	Route.open_normal_title(self,auth_store)
	await scene_changed
	current_scene.options.get_node("StartNormalRouteQualification").pressed.emit()
	await scene_changed
	var auth: Session=current_scene._normal_campaign
	var origin:=auth.origin()
	current_scene.options.get_node("LaunchLiveRoute").pressed.emit()
	await scene_changed
	var scene:=current_scene as Sortie
	await quiet(scene)
	var first:=guide(scene,false,3,false,false)
	check(first.banked and Session.unlocked(auth_store,Fit.COLONY),"Real S1 bank grants S2")
	if not first.banked:quit(1);return
	scene.get_node("%NextSector").pressed.emit()
	await scene_changed
	current_scene.options.get_node("LaunchLiveRoute").pressed.emit()
	await scene_changed
	scene=current_scene as Sortie
	await quiet(scene)
	var second:=fly_colony(scene,true,6,false,false)
	check(second.banked and Session.unlocked(auth_store,Fit.CRIMSON),"Real S2 bank grants S3")
	if not second.banked:quit(1);return
	scene.get_node("%NextSector").pressed.emit()
	await scene_changed
	check(current_scene._core_campaign_route==Fit.CRIMSON and current_scene._normal_campaign==auth and current_scene.options.has_node("LaunchLiveRoute"),"Actual carried same-origin S3 briefing")
	var utility: OptionButton=current_scene.options.get_node("FitUtility")
	for i in utility.item_count:
		if utility.get_item_metadata(i)=="engine_accelerator":
			utility.select(i)
			utility.item_selected.emit(i)
	var sp:OptionButton=current_scene.options.get_node("FitSecondaryPath")
	var up:OptionButton=current_scene.options.get_node("FitUtilityPath")
	sp.select(1); sp.item_selected.emit(1)
	up.select(1); up.item_selected.emit(1)
	current_scene._fit_launch.pressed.emit()
	await scene_changed
	scene=current_scene as Sortie
	await quiet(scene)
	var initial:=scene.normal_campaign_attempt()
	check(initial.origin==origin and scene.run.primary_tier==8 and scene.run.passive_shields==0 and initial.entry.gear.utility=="engine_accelerator","Real S3 distinct entry/owned fitting")
	scene.run.primary_tier=1
	scene._launch_terminal_bolt(scene._ship.position,Vector2.DOWN)
	scene._physics_process(STEP)
	check(not scene.run.is_alive() and scene._waves.budget.failed and not Session.unlocked(auth_store,Session.CHAIN[3]),"S3 fatal cannot unlock Hive")
	scene.get_node("%RetryButton").pressed.emit()
	await quiet(scene)
	var retry:=scene.normal_campaign_attempt()
	check(retry.origin==origin and retry.entry==initial.entry and retry.seed.root!=initial.seed.root and retry.seed.enemy!=initial.seed.enemy and retry.seed.loot!=initial.seed.loot and scene.run.primary_tier==8,"Actual S3 fresh independent streams and same frozen entry")
	var actual:=fly_crimson(scene,true,8,false,true,false)
	check(actual.banked and actual.save_retry and actual.salvage=="flare_cannon" and Session.unlocked(auth_store,Session.CHAIN[3]) and auth_store.profile[Records.KEY].access_prefix_evidence.size()==3 and not Records.publicly_eligible(auth_store.profile),"Actual three-sector bank and atomic Veil salvage")
	if actual.banked:
		var reopened := Store.new()
		reopened.save_path = auth_store.save_path
		check(reopened.load_profile()==OK and reopened.profile==auth_store.profile and reopened.profile[Records.KEY].access_prefix_evidence.size()==3 and not Records.publicly_eligible(reopened.profile),"Actual three-sector atomic bank survives cold reopen without public certificate")
		reopened.free()
		scene.get_node("%NextSector").pressed.emit()
		await scene_changed
		check(current_scene._core_campaign_route==Session.CHAIN[3] and current_scene._normal_campaign==auth and (current_scene.options.get_node_or_null("LaunchLiveRoute")!=null)==auth.live_route_supported(Session.CHAIN[3]),"Only actual supported successor without public activation")
	check(live.profile==untouched,"Public profile not mutated")
	var result:Dictionary={"rows":count,"clears":diagnostic_rows.filter(func(r):return r.banked).size(),"ordinary":diagnostic_rows.filter(func(r):return r.initial_tier==8 and not r.alternate).size(),"ordinary_finish":diagnostic_rows.filter(func(r):return r.initial_tier==8 and not r.alternate).map(func(r):return r.finish_tier),"public_hold":true}
	var stock := diagnostic_rows.filter(func(r): return r.initial_tier==8 and r.primary=="pulse_cannon")
	var base_selected := diagnostic_rows.filter(func(r):return r.initial_tier==8 and r.primary=="plasma_spreader" and not r.alternate)
	var alternate_rows := diagnostic_rows.filter(func(r):return r.alternate)
	result["stock_preserve"] = stock.filter(func(r):return not r.destroy_requested and r.salvage=="flare_cannon").size()
	result["stock_destroy"] = stock.filter(func(r):return r.destroy_requested and r.salvage=="" and r.boss_hp[1]==0).size()
	result["selected_preserve"] = base_selected.filter(func(r):return not r.destroy_requested and r.salvage=="flare_cannon").size()
	result["selected_paid_rank5"] = base_selected.filter(func(r):return r.destroy_requested and r.paid==1 and r.paid_rank==5).size()
	result["alternate_preserve"] = alternate_rows.filter(func(r):return r.salvage=="flare_cannon").size()
	result["worst_quiet"] = diagnostic_rows.map(func(r):return r.quiet).max()
	check(count==32 and result.clears==32 and result.ordinary==16 and result.stock_preserve==4 and result.stock_destroy==4 and result.selected_preserve==0 and result.selected_paid_rank5==4 and result.alternate_preserve==3,"Measured actual source choices, stress and alternative fit parity hold")
	check(result.worst_quiet>3.0 and stock.any(func(r):return r.shortened and r.extended),"Actual pacing hold and changed emitter cycle observed")
	print("C27r decision ",JSON.stringify(result))
	current_scene.queue_free()
	await process_frame
	auth_store.free()
	print("C27r Crimson qualification rows=",count," failures=",failures)
	quit(int(failures>0))
