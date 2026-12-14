extends "c27r_crimson_qualification_smoke.gd"

const HiveLibrary := preload("res://combat/pressure/hive_trial_library.gd")
const Regent := preload("res://combat/brood_regent.gd")
var hive_rows: Array[Dictionary] = []

func hive_roots() -> Dictionary:
	var result := {}
	for i in 1024:
		var root_id := "%032x" % i
		var seed := Seed.derive(root_id, Seed.NORMAL)
		var choice := HiveLibrary.select("%016x" % seed.enemy)
		if not result.has(choice): result[choice] = root_id
	check(result.size()==2,"Two actual seeded Hive shapes")
	for choice in result:
		var manifest := HiveLibrary.compile("%016x" % Seed.derive(result[choice],Seed.NORMAL).enemy)
		check(HiveLibrary.verify(manifest) and manifest.receipts[2].start_q==89 and manifest.receipts[4].start_q==170 and manifest.receipts[-1].start_q==235 and manifest.receipts[-1].debit_q==0,"Exact Hive fixed gate receipts")
		check(HiveLibrary.Source.requires_terminal and manifest.encounter.waves[-1].terminal_encounter==HiveLibrary.Source.waves[-1].terminal_encounter and Fit.hive_proofs(manifest).ok and ColonyRecovery.create_hive(manifest,654)!=null,"Actual source terminal and independent Hive proofs")
		check(manifest.encounter.waves[1]==HiveLibrary.Source.waves[1] and manifest.encounter.waves[3].groups==HiveLibrary.Source.waves[3].groups,"Split withdrawal and ordered Shedding ownership unchanged")
	return result

func hive_store(path:String,selected:=false)->Node:
	var store:=crimson_store(path,selected)
	var prior:Dictionary=store.profile.duplicate(true)
	prior.sector_records[Session.CHAIN[2]]={"best_score":100}
	check(store.save_profile(prior)==OK,"Isolated prior Crimson access")
	return store

func mount_hive(store:Node,seed_root:String,selected:=false)->Sortie:
	var draft:=Fit.current_draft(store)
	if selected:
		draft.gear.primary="plasma_spreader"
		draft.gear.utility="engine_accelerator"
		draft.secondary_path="A"
		draft.utility_path="A"
	var value:=Fit.inspect(store,Fit.HIVE,draft,true)
	var session:=Session.from_title(store,Fit.HIVE,false,false,true,seed_root)
	if not value.ok or session==null:
		check(false,"Hive actual fit and diagnostic admitted")
		return null
	var scene:=Fit.scene_for(value.fit).instantiate() as Sortie
	scene.sector_id=Fit.HIVE
	scene.encounter=HiveLibrary.Source
	check(scene.configure_core_campaign_sortie(store,"",{},session,value.fit),"Actual guarded Hive route")
	for audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stream=null
	root.add_child(scene)
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	check(scene._waves.budget!=null and HiveLibrary.verify(scene.hive_qualification_manifest()) and scene._manifest_recovery!=null and scene._ledger!=null and scene.run.primary_tier==8 and scene.run.passive_shields==0 and scene.run.primary_tier_cap==10,"Actual seeded Hive at T8")
	return scene

func fly_hive(scene:Sortie,mouse:bool,tier:int,boss_target:int,dodge_first:=false,fail_save:=false,diagnostic:=true,alternate:=false)->Dictionary:
	var waves:=scene._waves
	var ship:=scene._ship
	var primary:=scene.control_action(&"primary_fire")
	var shape:String=scene.hive_qualification_manifest().choice
	scene.run.primary_tier=tier
	var reduced:bool=root.get_node("LocalProfile").profile.settings.get("Reduced flash",false)
	check(ship.get_node("PortPlume").visible != reduced,"Actual full/reduced effects")
	var contacts:=[0,0]
	scene.run.core_damage_accepted.connect(func(row:Dictionary):
		contacts[0]+=1
		if row.absorbed:contacts[1]+=1)
	var announcements:=[]
	var firings:=[]
	var defeated:=[]
	var withdrawals:=[]
	# Withdrawal is not a phantom kill; an optional physical shot before
	# a withdrawing actor exits is still a real kill (GF03's contract).
	var withdrawn_hit_ids:={}
	var on_withdrawn_hit:=func(wave:int,id:StringName,serial:int):
		if wave!=1:return
		for enemy in waves.live_enemies:
			if enemy.serial==serial and enemy.spawn.id==id and enemy.withdrawing():
				withdrawn_hit_ids[String(id)]=true
	waves.authored_enemy_hit.connect(on_withdrawn_hit)
	var raw_rewards:={}
	var boss_fired:=[]
	var wraith_start:={}
	var on_announce:=func(id:StringName,time:float):
		announcements.append([waves.wave_index,String(id),snappedf(time,0.001)])
	waves.linked_announced.connect(on_announce)
	var on_fired:=func(id:StringName,at:Vector2,time:float):
		firings.append([waves.wave_index,String(id),snappedf(time,0.001),snappedf(at.x,0.001)])
	waves.linked_fired.connect(on_fired)
	var on_pickup:=func(kind:int,_pos:Vector2):
		raw_rewards[kind]=raw_rewards.get(kind,0)+1
	waves.pickup_spawned.connect(on_pickup)
	var on_defeat:=func(wave:int,id:StringName,_pos:Vector2):
		defeated.append([wave,String(id)])
		if wave==3 and id in [&"shedding_first",&"shedding_second",&"diver"] and not wraith_start.has(id):
			# A carried player shot can defeat an actor on its first live
			# tick; record actual live catalog route following real kill.
			for actor in scene.encounter.waves[3].spawns:
				if actor.id==id:
					wraith_start[id]=waves._catalog.routes[actor.route_id].points[0].x
		if wave==1 and id in [&"left_signal",&"right_signal"]:
			var prefix:=String(id).trim_suffix("signal")
			var own:=[]
			var foreign:=[]
			var foreign_active:=[]
			for enemy in waves.live_enemies:
				if enemy.withdrawing():
					if String(enemy.spawn.id).begins_with(prefix):own.append(String(enemy.spawn.id))
					else:foreign.append(String(enemy.spawn.id))
				elif not String(enemy.spawn.id).begins_with(prefix):foreign_active.append(String(enemy.spawn.id))
			# Foreign withdrawal can predate the second controller; do not
			# attribute it to this kill. Record the distinct actual own IDs.
			withdrawals.append({"source":String(id),"own":own,"prior_foreign":foreign,"foreign_active":foreign_active,"pending_bolts":scene._bolts.size()})
	waves.authored_enemy_defeated.connect(on_defeat)
	var boss_hooked:=false
	var marks:={}
	var gates:={}
	var peak_tier:=tier
	var boss_entry:=0
	var preboss:=0.0
	var max_quiet:=0
	var quiet_ticks:=0
	var causes:={}
	var worst:={}
	var peak:=0
	var prior:=-1
	var paid:=0
	var paid_rank:=0
	var raw_weapon:=false
	var bad_tail:=false
	var shed_contacts:=0
	var active_diver:=false
	var shed_overlap:=false
	for tick in 24000:
		if not scene.run.is_alive() or (scene._terminal!=null and scene._terminal.outcome!=Terminal.Outcome.FIGHTING):break
		var wave:int=waves.wave_index
		if wave!=prior:
			if prior>=0 and not scene._bolts.is_empty():bad_tail=true
			gates[str(wave)]=snappedf(scene.run.elapsed_time,0.001)
			if wave==5:
				boss_entry=scene.run.primary_tier
				preboss=scene.run.elapsed_time
			prior=wave
		var target:=360.0
		var fire:=true
		if wave<5:
			var cost:=INF
			var age:float=scene.run.elapsed_time-waves._wave_started_at
			for enemy in waves.live_enemies:
				if enemy.spawn.id in [&"shedding_first",&"shedding_second",&"diver"] and not wraith_start.has(enemy.spawn.id):
					wraith_start[enemy.spawn.id]=enemy.route.points[0].x
				if wave==3 and enemy.spawn.id==&"diver" and enemy.position.y>650.0:
					active_diver=true
					if not scene._bolts.is_empty():shed_overlap=true
				if enemy.withdrawing() or not waves.can_damage(enemy):continue
				var travel:=maxf(0.0,ship.position.y-enemy.position.y)/shot_speed(scene)
				var future:Vector2=enemy.route.position_at(scene.run.elapsed_time-enemy.started_at+travel)
				var distance:=absf(ship.position.x-future.x)-(720.0 if enemy.definition.id==&"signal" else 0.0)
				if distance<cost:
					cost=distance
					target=clampf(future.x,LEFT,RIGHT)
			# Actual taught ordered volley path is distinct from natural
			# immediate interrupt. Leave both groups intact to fire first.
			if dodge_first and ((wave==0 and age<4.0) or (wave==1 and age<5.6)):
				target=360.0
				fire=false
			# Deliberate teaching witness of mirrored diver/group overlap and
			# finite shield. Natural cases do not artificially wait for it.
			if dodge_first and wave==2 and not scene._cannon.pulses.is_empty(): fire=false
			if dodge_first and wave==3 and age<5.1:
				target=360.0
				fire=false
			var nearest:=INF
			for item in scene._range._pickups:
				if item.kind==Run.Pickup.WEAPON and item.adaptive_id.is_empty():raw_weapon=true
				if item.position.y<ship.position.y-235.0 or item.position.y>ship.position.y+30.0:continue
				var useful:=(item.kind==Run.Pickup.WEAPON and scene.run.primary_tier<10) or (item.kind==Run.Pickup.SHIELD and scene.run.passive_shields<3) or (item.kind==Run.Pickup.MISSILE and scene.run.missile_charges<scene.run.missile_capacity)
				if useful and absf(ship.position.x-item.position.x)<nearest:
					nearest=absf(ship.position.x-item.position.x)
					target=item.position.x
			target=safe_target(scene,target)
			var threats:=int(not scene._bolts.is_empty())
			for enemy in waves.live_enemies:
				if not enemy.withdrawing() and enemy.position.y>=0.0 and enemy.position.y<=ship.position.y:threats+=1
			peak=maxi(peak,threats)
			if threats==0:
				if quiet_ticks==0:causes={}
				quiet_ticks+=1
				var cause:=String(scene.encounter.waves[wave].id)+":boundary"
				if waves._next_spawn<waves._spawns.size():cause=String(scene.encounter.waves[wave].id)+":pending:"+String(waves._spawns[waves._next_spawn].id)
				causes[cause]=causes.get(cause,0)+1
				if quiet_ticks>max_quiet:
					max_quiet=quiet_ticks
					worst=causes.duplicate()
			else:quiet_ticks=0
		elif scene._terminal!=null:
			var boss:=scene._terminal as Regent
			if not boss_hooked:
				boss_hooked=true
				boss.bolt_launched.connect(func(at:Vector2,_dir:Vector2):boss_fired.append(at.x))
			marks[boss.beat]=true
			var part:=boss_target if boss.hp[boss_target]>0 else Regent.Part.CORE
			var aim:=boss.target_center(part).x
			# For stock Pulse, actual assembly and organ have independent
			# narrow lanes. Selected wide gun remains a measured role hold.
			target=safe_target(scene,aim)
			fire=boss.exposed(part) and absf(ship.position.x-aim)<15.0 and absf(target-aim)<15.0
			if dodge_first and boss_fired.size()<2:
				target=safe_target(scene,360.0)
				fire=false
			if dodge_first and boss_target==Regent.Part.ASSEMBLY and part==Regent.Part.CORE and boss.hp[Regent.Part.ORGAN]>0 and boss_fired.size()<3:
				target=safe_target(scene,360.0)
				fire=false
			if alternate and part==Regent.Part.ASSEMBLY:
				if fire and paid==0 and scene.run.missile_charges>0:
					var count:int=scene.run.missile_charges
					secondary_input(scene,mouse)
					paid=count-scene.run.missile_charges
					if paid>0 and not scene._missiles.is_empty():paid_rank=scene._missiles.back().firing().rank
				if paid==0 or not scene._missiles.is_empty() or boss_fired.size()<2:fire=false
				elif boss.hp[Regent.Part.ASSEMBLY]>0:
					target=safe_target(scene,aim-70.0)
					fire=absf(ship.position.x-(aim-70.0))<15.0
			if boss_target==Regent.Part.ORGAN and part==Regent.Part.ORGAN and scene.selected_core_fit().secondary_path=="A" and fire and paid==0 and scene.run.missile_charges>0:
				var count:int=scene.run.missile_charges
				secondary_input(scene,mouse)
				paid=count-scene.run.missile_charges
				if paid>0 and not scene._missiles.is_empty():paid_rank=scene._missiles.back().firing().rank
		else:
			target=640.0
			fire=false
		if fire:Input.action_press(primary)
		else:Input.action_release(primary)
		steer(scene,target,mouse)
		var before:int=contacts[0]
		scene._physics_process(STEP)
		if wave==3:shed_contacts+=contacts[0]-before
		peak_tier=maxi(peak_tier,scene.run.primary_tier)
	for action in [primary,&"steer_left",&"steer_right"]:Input.action_release(action)
	var boss:=scene._terminal as Regent
	var complete:=boss!=null and boss.outcome in [Terminal.Outcome.OFFER,Terminal.Outcome.VICTORY] and waves.budget.ended and not waves.budget.failed
	var saved:=false
	var salvage:=""
	var save_retry:=false
	if complete and boss.outcome==Terminal.Outcome.OFFER:
		var store:Node=scene._core_record_probe_store
		var path:String=store.save_path
		var before:Dictionary=store.profile.duplicate(true)
		if fail_save:store.save_path=BLOCKED
		boss.confirm_salvage(2)
		salvage=String(boss.confirmed_id)
		if fail_save:
			var pending:=scene._core_record_probe_snapshot
			check(not scene._victory_saved and scene.get_node("%SaveRetry").visible and store.profile==before,"Actual Regent failed save frozen")
			scene.retry()
			check(is_same(scene._core_record_probe_snapshot,pending),"Retry retains actual Regent receipt")
			store.save_path=path
			scene.get_node("%SaveRetry").pressed.emit()
			save_retry=scene._victory_saved and is_same(scene._core_record_probe_snapshot,pending)
		saved=scene._victory_saved
	elif complete:saved=scene._victory_saved
	var trace:Array=scene._manifest_recovery.trace
	var tokens:={}
	for slot in ColonyRecovery.HIVE_SLOTS:tokens[slot[0]]=true
	var seen:={}
	for event in trace:
		check(tokens.has(event.id),"Actual named Hive token")
		if event.has("outcome"):
			check(not seen.has(event.id),"No token duplication for withdrawing actor or fallback")
			seen[event.id]=true
			if event.sample>=0:check(event.sample==Drop.sample_uint32(scene.normal_campaign_attempt().seed.loot,event.id),"Independent actual loot stream")
	waves.linked_announced.disconnect(on_announce)
	waves.linked_fired.disconnect(on_fired)
	waves.pickup_spawned.disconnect(on_pickup)
	waves.authored_enemy_defeated.disconnect(on_defeat)
	waves.authored_enemy_hit.disconnect(on_withdrawn_hit)
	var row:={"diagnostic":diagnostic,"seed_root":scene.normal_campaign_attempt().seed.root,"shape":shape,"mouse":mouse,"reduced":reduced,"primary":scene._cannon.module_id,"tier":tier,"finish_tier":scene.run.primary_tier,"boss_entry":boss_entry,"peak_tier":peak_tier,"boss_target":boss_target,"dodge_first":dodge_first,"alternate":alternate,"complete":complete,"banked":saved,"alive":scene.run.is_alive(),"salvage":salvage,"save_retry":save_retry,"boss_hp":[] if boss==null else boss.final_hp,"boss_fired":boss_fired,"boss_marks":marks.keys(),"contacts":contacts[0],"absorbed":contacts[1],"shed_contacts":shed_contacts,"shed_overlap":shed_overlap,"active_diver":active_diver,"starts":wraith_start,"withdrawals":withdrawals,"defeated":defeated,"firings":firings,"announcements":announcements,"raw_rewards":raw_rewards,"offered":trace.filter(func(r):return r.get("outcome")==Drop.Outcome.OFFERED).size(),"collected":trace.filter(func(r):return r.get("removed")==&"collected").size(),"ledger":waves.budget.events().size(),"resolved_q":waves.budget.resolved_q,"seconds":snappedf(scene.run.elapsed_time,0.001),"preboss_seconds":snappedf(preboss,0.001),"quiet":snappedf(max_quiet*STEP,0.001),"quiet_sources":worst,"peak":peak,"gates":gates,"paid":paid,"paid_rank":paid_rank,"secondary_rank":scene._ledger.rank(),"utility_rank":scene._utility.rank,"bad_tail":bad_tail}
	if complete:
		for withdrawal in withdrawals:
			for id in withdrawal.own:
				check(id.begins_with(String(withdrawal.source).trim_suffix("signal")) and (not defeated.has([1,id]) or withdrawn_hit_ids.has(id)),"Withdrawal is not a phantom kill: any optional kill requires actual later physical contact from its own group")
		check(scene.run.pending_unlocks.is_empty() if salvage.is_empty() else scene.run.pending_unlocks.keys()==[StringName("relay_pod")],"Original Hive has no fabricated required module carrier; only actual Regent salvage")
		check(saved and waves.budget.resolved_q==235 and waves.budget.events().size()==12 and not raw_weapon and raw_rewards.get(Run.Pickup.WEAPON,0)==1,"Actual 235q all packets and one adaptive-owned clear payout")
		check(wraith_start.get(&"shedding_first")== (452.0 if shape=="mirror" else 268.0) and wraith_start.get(&"shedding_second")== (268.0 if shape=="mirror" else 452.0) and wraith_start.get(&"diver")== (455.0 if shape=="mirror" else 265.0),"Actual mirrored group geometry")
		check(not bad_tail,"Actual safe boundary waits committed hostile tails")
	print("C28r trace ",JSON.stringify(row))
	hive_rows.append(row)
	return row

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var seeds:=hive_roots()
	var count:=0
	for shape in ["original","mirror"]:
		for mouse in [false,true]:
			live.profile.settings["Reduced flash"]=mouse!=(shape=="mirror")
			live.profile.settings["Reduced shake"]=mouse!=(shape=="mirror")
			for selected in [false,true]:
				for boss_target in [0,1,2]:
					var store:=hive_store("user://c16-probe/c28-%d.save"%count,selected)
					var scene:=mount_hive(store,seeds[shape],selected)
					if scene==null:quit(1);return
					var row:=fly_hive(scene,mouse,8,boss_target,boss_target==1)
					if row.banked: check(store.profile.core_mode_records.modes.normal.standalone[Fit.HIVE].qualification==Session.LIVE_RECORD_CLASS and not store.profile.has(Session.PROGRESS_KEY),"Standalone prior-access S4 cannot grant S5")
					count+=1
					scene.queue_free()
					await process_frame
					store.free()
			for tier in [1,6,10]:
				var store:=hive_store("user://c16-probe/c28-%d.save"%count)
				var scene:=mount_hive(store,seeds[shape])
				if scene==null:quit(1);return
				fly_hive(scene,mouse,tier,0)
				count+=1
				scene.queue_free()
				await process_frame
				store.free()
	for shape in ["original","mirror"]:
		for mouse in [false,true]:
			live.profile.settings["Reduced flash"]=mouse!=(shape=="mirror")
			live.profile.settings["Reduced shake"]=mouse!=(shape=="mirror")
			var store:=hive_store("user://c16-probe/c28-alt-%d.save"%count,true)
			var alt_scene:=mount_hive(store,seeds[shape],true)
			if alt_scene==null:quit(1);return
			fly_hive(alt_scene,mouse,8,1,true,false,true,true)
			count+=1
			alt_scene.queue_free()
			await process_frame
			store.free()

	live.profile.settings=untouched.settings.duplicate(true)
	var diagnostic_rows:=hive_rows.duplicate()
	# Actual full authenticated title chain, with no manufactured predecessor.
	var auth_store:=fresh("user://c16-probe/c28-auth.save")
	Route.open_normal_title(self,auth_store)
	await scene_changed
	current_scene.options.get_node("StartNormalRouteQualification").pressed.emit()
	await scene_changed
	var auth:Session=current_scene._normal_campaign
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
	current_scene.options.get_node("LaunchLiveRoute").pressed.emit()
	await scene_changed
	scene=current_scene as Sortie
	await quiet(scene)
	var third:=fly_crimson(scene,true,8,false,false,false)
	check(third.banked and Session.unlocked(auth_store,Fit.HIVE) and third.salvage=="flare_cannon","Real S3 bank grants Hive and actual Flare")
	if not third.banked:quit(1);return
	scene.get_node("%NextSector").pressed.emit()
	await scene_changed
	check(current_scene._core_campaign_route==Fit.HIVE and current_scene._normal_campaign==auth and current_scene.options.has_node("LaunchLiveRoute"),"Actual carried same-origin Hive briefing")
	var utility:OptionButton=current_scene.options.get_node("FitUtility")
	for i in utility.item_count:
		if utility.get_item_metadata(i)=="engine_accelerator":
			utility.select(i)
			utility.item_selected.emit(i)
	var sp:OptionButton=current_scene.options.get_node("FitSecondaryPath")
	var up:OptionButton=current_scene.options.get_node("FitUtilityPath")
	sp.select(1);sp.item_selected.emit(1)
	up.select(1);up.item_selected.emit(1)
	current_scene._fit_launch.pressed.emit()
	await scene_changed
	scene=current_scene as Sortie
	await quiet(scene)
	var initial:=scene.normal_campaign_attempt()
	check(initial.origin==origin and scene.run.primary_tier==8 and scene.run.passive_shields==0 and initial.entry.gear.utility=="engine_accelerator","Actual distinct Hive profile and owned fit")
	scene.run.primary_tier=1
	scene._launch_terminal_bolt(scene._ship.position,Vector2.DOWN)
	scene._physics_process(STEP)
	check(not scene.run.is_alive() and scene._waves.budget.failed and not Session.unlocked(auth_store,Session.CHAIN[4]),"Actual fatal Hive cannot grant Horizon")
	scene.get_node("%RetryButton").pressed.emit()
	await quiet(scene)
	var retry:=scene.normal_campaign_attempt()
	check(retry.origin==origin and retry.entry==initial.entry and retry.seed.root!=initial.seed.root and retry.seed.enemy!=initial.seed.enemy and retry.seed.loot!=initial.seed.loot and scene.run.primary_tier==8,"Actual fresh Hive reroll with frozen origin/fit")
	var actual:=fly_hive(scene,true,8,0,false,true,false)
	check(actual.banked and actual.save_retry and actual.salvage=="relay_pod" and Session.unlocked(auth_store,Session.CHAIN[4]) and auth_store.profile[Records.KEY].access_prefix_evidence.size()==4 and not Records.publicly_eligible(auth_store.profile),"Actual contiguous four sector bank, atomic Relay Pod salvage")
	if actual.banked:
		var reopened:=Store.new()
		reopened.save_path=auth_store.save_path
		check(reopened.load_profile()==OK and reopened.profile==auth_store.profile and reopened.profile[Records.KEY].access_prefix_evidence.size()==4,"Actual Hive bank cold reopen")
		reopened.free()
		scene.get_node("%NextSector").pressed.emit()
		await scene_changed
		check(current_scene._core_campaign_route==Session.CHAIN[4] and current_scene._normal_campaign==auth and (current_scene.options.get_node_or_null("LaunchLiveRoute")!=null)==auth.live_route_supported(Session.CHAIN[4]),"Next real supported briefing only")
	check(live.profile==untouched,"Public profile not mutated")
	var result:Dictionary={"rows":count,"clears":diagnostic_rows.filter(func(r):return r.banked).size(),"ordinary_finish":diagnostic_rows.filter(func(r):return r.tier==8 and not r.alternate).map(func(r):return r.finish_tier),"public_hold":true}
	var stock:=diagnostic_rows.filter(func(r):return r.tier==8 and r.primary=="pulse_cannon")
	var selected:=diagnostic_rows.filter(func(r):return r.tier==8 and r.primary=="plasma_spreader" and not r.alternate)
	var alt:=diagnostic_rows.filter(func(r):return r.alternate)
	var taught:=diagnostic_rows.filter(func(r):return r.dodge_first)
	result["stock_three_choices"]=stock.filter(func(r):return (r.boss_target==0 and r.boss_hp==[0,4,5] and r.salvage=="relay_pod") or (r.boss_target==1 and r.boss_hp==[0,0,5] and r.salvage=="relay_pod" and r.boss_fired==[258.0,462.0,462.0]) or (r.boss_target==2 and r.boss_hp==[0,4,0] and r.salvage=="" and r.boss_fired.is_empty())).size()
	result["selected_preserve"]=selected.filter(func(r):return r.boss_target==0 and r.salvage=="relay_pod").size()
	result["selected_direct_assembly_preserve"]=selected.filter(func(r):return r.boss_target==1 and r.salvage=="relay_pod").size()
	result["alternate_assembly_preserve"]=alt.filter(func(r):return r.salvage=="relay_pod" and r.boss_hp==[0,0,5] and r.paid==1 and r.paid_rank==5).size()
	result["teaching_overlap"]=taught.filter(func(r):return r.shed_overlap and r.active_diver and r.shed_contacts==0 and r.raw_rewards.get(Run.Pickup.SHIELD,0)==1).size()
	result["stock_tail_witness"]=stock.filter(func(r):return r.dodge_first and r.withdrawals[0].pending_bolts>0 and r.withdrawals[0].foreign_active.has("right_signal") and r.withdrawals[0].own.has("left_first") and not r.bad_tail).size()
	result["stock_interrupt_witness"]=stock.filter(func(r):return not r.dodge_first and r.firings.filter(func(f):return f[0]==1).is_empty() and r.withdrawals[0].own.has("left_first")).size()
	result["worst_quiet"]=diagnostic_rows.map(func(r):return r.quiet).max()
	result["high_offers"]=diagnostic_rows.filter(func(r):return r.tier==10).map(func(r):return r.offered)
	check(count==40 and result.clears==40 and result.stock_three_choices==12 and result.selected_preserve==4 and result.selected_direct_assembly_preserve==0 and result.alternate_assembly_preserve==4,"Actual stock and selected target choices with distinct paid alternative and high/low full clears")
	check(result.teaching_overlap==12 and result.stock_tail_witness==4 and result.stock_interrupt_witness==8 and result.worst_quiet<=3.0 and result.high_offers==[0,0,0,0],"Actual taught group/diver overlap without shed contacts, independent retained tails/withdrawals and bounded measured quiet")
	for row in taught:
		var shots:Array=row.firings.filter(func(f):return f[0]==3)
		check(shots.size()>=2 and shots[0][1]=="shedding_first" and shots[1][1]=="shedding_second" and shots[0][3]==(452.0 if row.shape=="mirror" else 268.0) and shots[1][3]==(268.0 if row.shape=="mirror" else 452.0),"Actual ordered Shedding volley swaps lanes, not member identities")
	print("C28r decision ",JSON.stringify(result))
	current_scene.queue_free()
	await process_frame
	auth_store.free()
	print("C28r Hive qualification rows=",count," failures=",failures)
	quit(int(failures>0))
