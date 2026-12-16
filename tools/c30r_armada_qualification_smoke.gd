extends "c29r_horizon_qualification_smoke.gd"

const ArmadaLibrary := preload("res://combat/pressure/armada_trial_library.gd")
const Command := preload("res://combat/command_bastion.gd")
var armada_rows:Array[Dictionary]=[]

func armada_roots()->Dictionary:
	var result:={}
	for i in 1024:
		var root_id:="%032x"%i
		var seed:=Seed.derive(root_id,Seed.NORMAL)
		var choice:=ArmadaLibrary.select("%016x"%seed.enemy)
		if not result.has(choice):result[choice]=root_id
	check(result.size()==2,"Two actual seeded Armada shapes")
	for choice in result:
		var manifest:=ArmadaLibrary.compile("%016x"%Seed.derive(result[choice],Seed.NORMAL).enemy)
		check(ArmadaLibrary.verify(manifest) and manifest.receipts[1].start_q==19 and manifest.receipts[2].start_q==62 and manifest.receipts[-1].start_q==93 and manifest.receipts[-1].debit_q==0,"Exact Armada fixed gates and terminal")
		check(ArmadaLibrary.Source.requires_terminal and manifest.encounter.waves[-1].terminal_encounter==ArmadaLibrary.Source.waves[-1].terminal_encounter and Fit.armada_proofs(manifest).ok and ColonyRecovery.create_armada(manifest,654)!=null,"Actual source terminal and named fitting/recovery proof")
	return result

func armada_store(path:String,selected:=false)->Node:
	var store:=horizon_store(path,selected)
	var prior:Dictionary=store.profile.duplicate(true)
	prior.sector_records[Session.CHAIN[4]]={"best_score":100}
	check(store.save_profile(prior)==OK,"Isolated prior Horizon access")
	return store

func mount_armada(store:Node,seed_root:String,selected:=false)->Sortie:
	var draft:=Fit.current_draft(store)
	if selected:
		draft.gear.primary="plasma_spreader"
		draft.gear.utility="engine_accelerator"
		draft.secondary_path="A"
		draft.utility_path="A"
	var value:=Fit.inspect(store,Fit.ARMADA,draft,true)
	var session:=Session.from_title(store,Fit.ARMADA,false,false,true,seed_root)
	if not value.ok or session==null:
		check(false,"Actual Armada explicit selected fit and isolated diagnostic")
		return null
	var scene:=Fit.scene_for(value.fit).instantiate() as Sortie
	scene.sector_id=Fit.ARMADA
	scene.encounter=ArmadaLibrary.Source
	check(scene.configure_core_campaign_sortie(store,"",{},session,value.fit),"Actual guarded Armada route")
	for audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stream=null
	root.add_child(scene)
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	check(scene._waves.budget!=null and ArmadaLibrary.verify(scene.armada_qualification_manifest()) and scene._manifest_recovery!=null and scene._ledger!=null and scene.run.primary_tier==9 and scene.run.passive_shields==0 and scene.run.primary_tier_cap==10 and not scene.has_method("_finale_fixture_enabled"),"Actual Armada T9 entry without GF06 scripted floor/credits")
	return scene

func fly_armada(scene:Sortie,mouse:bool,tier:int,relay_mode:String,lens_mode:String,boss_mode:String,fail_save:=false,diagnostic:=true)->Dictionary:
	var waves:=scene._waves
	var ship:=scene._ship
	var primary:=scene.control_action(&"primary_fire")
	var shape:String=scene.armada_qualification_manifest().choice
	scene.run.primary_tier=tier
	var reduced:bool=root.get_node("LocalProfile").profile.settings.get("Reduced flash",false)
	check(ship.get_node("PortPlume").visible != reduced,"Actual selected effects mode")
	var contacts:=[0,0]
	var causes:={}
	var rail_contacts:=[0]
	var on_damage:=func(row:Dictionary):
		contacts[0]+=1
		if row.absorbed:contacts[1]+=1
		var cause:=String(row.cause)
		causes[cause]=causes.get(cause,0)+1
		if row.source==Run.ContactSource.RAIL:rail_contacts[0]+=1
	scene.run.core_damage_accepted.connect(on_damage)
	var guides:={}
	var launched:=[]
	var linked:=[]
	var boss_bolts:=[]
	var boss_curves:=[]
	var part_damage:=[]
	var samples:={}
	var picket:={}
	var defeats:=[]
	var lens_kill:=[]
	var tail_curves:=[]
	var raw_rewards:={}
	var store:Node=scene._core_record_probe_store
	var saved_path:String=store.save_path
	var profile_before:Dictionary=store.profile.duplicate(true)
	var on_curve:=func(curve:Gravity):
		check(guides.has(curve),"Actual committed source curve matches prior preview")
		launched.append([waves.wave_index,curve.mirrored])
	waves.curve_launched.connect(on_curve)
	var on_link:=func(id:StringName,at:Vector2,_time:float):
		linked.append([String(id),snappedf(at.x,0.001)])
	waves.linked_fired.connect(on_link)
	var on_pickup:=func(kind:int,_pos:Vector2):raw_rewards[kind]=raw_rewards.get(kind,0)+1
	waves.pickup_spawned.connect(on_pickup)
	var on_defeat:=func(wave:int,id:StringName,_pos:Vector2):
		defeats.append([wave,String(id)])
		if wave==2 and id==&"west_lens":
			var tail:=false
			for bolt in scene._bolts:
				if bolt.curve!=null and not bolt.curve.mirrored:
					tail=true
					tail_curves.append(bolt.curve)
			lens_kill.append({"age":snappedf(scene.run.elapsed_time-waves._wave_started_at,0.001),"tail":tail})
	waves.authored_enemy_defeated.connect(on_defeat)
	var tail_samples:=0
	var bad_tail:=false
	var peak_tier:=tier
	var boss_entry:=0
	var preboss:=0.0
	var quiet_ticks:=0
	var longest_quiet:=0
	var quiet_sources:={}
	var worst:={}
	var peak:=0
	var gates:={}
	var prior:=-1
	var adverse_x:=-1.0
	var gap_margin:=-1.0
	var paid:=0
	var paid_rank:=0
	var collected_ammo:=false
	var missile_seen:=false
	var hook:=false
	var was_open:=false
	var openings:=0
	var boss_cycles:=0
	var save_blocked:=false
	var first_opening_hp:=[]
	for tick in 24000:
		if not scene.run.is_alive() or (scene._terminal!=null and scene._terminal.outcome!=Terminal.Outcome.FIGHTING):break
		var wave:int=waves.wave_index
		if wave!=prior:
			if prior>=0 and not scene._bolts.is_empty():bad_tail=true
			gates[str(wave)]=snappedf(scene.run.elapsed_time,0.001)
			if wave==3:
				boss_entry=scene.run.primary_tier
				preboss=scene.run.elapsed_time
			prior=wave
		var target:=360.0
		var fire:=true
		var age:float=scene.run.elapsed_time-waves._wave_started_at
		var cue=waves.warning_curve
		if wave<3:
			if wave==0:
				fire=false
				target=280.0 if shape=="original" else 440.0
				for enemy in waves.live_enemies:
					if enemy.spawn.id==&"signal_rook" and not picket.has("side"):
						picket={"side":enemy.ambush.side,"start":enemy.route.points[0].x,"end":enemy.route.points[-1].x,"visibility":enemy.visibility}
					if relay_mode=="signal" and enemy.visibility>=1.0 and age>=2.0 and waves.can_damage(enemy):
						target=enemy.position.x
						fire=true
			elif wave==1:
				var chosen:=[]
				var first:=&"outer_signal" if relay_mode=="signal" else &"beacon_bastion"
				for id in [first,&"outer_signal",&"beacon_bastion",&"outer_first",&"outer_second"]:
					if id not in chosen:chosen.append(id)
				fire=false
				for id in chosen:
					var enemy=waves._member(id,scene.run.elapsed_time)
					if enemy==null:continue
					var aim:float=enemy.route.points[-1].x
					target=aim
					fire=waves.can_damage(enemy) and absf(ship.position.x-aim)<18.0
					# After the actual intended first target falls, pay
					# for a fitting shot and collect the authored clear ammo.
					if paid==0 and defeats.has([1,String(first)]) and fire and scene.run.missile_charges>0:
						var count:int=scene.run.missile_charges
						secondary_input(scene,mouse)
						paid=count-scene.run.missile_charges
						if paid>0 and not scene._missiles.is_empty() and scene._missiles.back().has_method("firing"):paid_rank=scene._missiles.back().firing().rank
					break
			elif wave==2:
				fire=false
				# Actual adverse left lane and an actual return before the
				# rail, then wait until rail ends to target the west owner.
				if age<0.9:target=360.0
				elif age<1.7:target=72.0
				elif age<1.8:adverse_x=ship.position.x
				var rail=waves.current_rail()
				if rail!=null and age>=1.8 and gap_margin<0.0 and absf(ship.position.x-rail.escape_x)<12.0:gap_margin=rail.active_at()-age
				var west=waves._member(&"west_lens",scene.run.elapsed_time)
				if west!=null and ((lens_mode=="interrupt" and age>=4.45) or (lens_mode=="late" and age>=6.3)):
					target=216.0
					fire=absf(ship.position.x-target)<15.0
				if age>=7.8:target=360.0
			for item in scene._range._pickups:
				if item.kind==Run.Pickup.MISSILE:missile_seen=true
				if item.position.y>ship.position.y-235.0 and item.position.y<ship.position.y+30.0 and ((item.kind==Run.Pickup.WEAPON and scene.run.primary_tier<10) or (item.kind==Run.Pickup.MISSILE and scene.run.missile_charges<scene.run.missile_capacity)):
					if wave!=2 or age<0.9 or age>=1.8:target=item.position.x
			target=curve_safe_target(scene,target)
			var threats:=int(not scene._bolts.is_empty() or cue!=null or waves.current_rail()!=null)
			for enemy in waves.live_enemies:
				if enemy.visibility>=1.0 and enemy.position.y>=0.0 and enemy.position.y<=ship.position.y:threats+=1
			peak=maxi(peak,threats)
			if threats==0:
				if quiet_ticks==0:quiet_sources={}
				quiet_ticks+=1
				var why:=String(scene.encounter.waves[wave].id)+":boundary_or_pending_hazard"
				if waves._next_spawn<waves._spawns.size():why=String(scene.encounter.waves[wave].id)+":pending:"+String(waves._spawns[waves._next_spawn].id)
				quiet_sources[why]=quiet_sources.get(why,0)+1
				if quiet_ticks>longest_quiet:
					longest_quiet=quiet_ticks
					worst=quiet_sources.duplicate()
			else:quiet_ticks=0
		elif scene._terminal!=null:
			var boss:=scene._terminal as Command
			if not hook:
				hook=true
				boss.bolt_launched.connect(func(at:Vector2,_dir:Vector2):boss_bolts.append(snappedf(at.x,0.001)))
				boss.curve_launched.connect(func(curve:Gravity):
					check(guides.has(curve),"Actual Command curve preview commits unmodified")
					boss_curves.append(curve.mirrored))
				boss.actual_part_damage.connect(func(part:int,destroyed:bool):
					if destroyed:part_damage.append(part))
			if fail_save and not save_blocked:
				store.save_path=BLOCKED
				save_blocked=true
			boss_cycles=boss._completed_cycles
			if boss.cycle==Command.Cycle.CURVE and boss.elapsed<Command.LEAD and boss.hp[3]>0:cue=boss.curve
			var open:=boss.exposed(0)
			if open and not was_open:
				openings+=1
				if openings==1:first_opening_hp=boss.hp.duplicate()
			was_open=open
			var part:=0
			if boss_mode=="disable" and boss.hp[2]>0 and boss._completed_cycles<2:part=2
			var aim:=boss.target_center(part).x
			target=curve_safe_target(scene,aim)
			fire=boss.exposed(part) and absf(ship.position.x-aim)<18.0 and absf(target-aim)<18.0
			if boss_mode=="risk" and boss._completed_cycles==0 and boss.elapsed<2.6:
				# Actual initial ambush lane, not injected damage. Then leave
				# the committed attack and take the ordinary core opening.
				target=300.0
				fire=false
			if boss_mode=="teach" and boss._completed_cycles<2:fire=false
			if boss_mode=="disable" and part==0 and boss._completed_cycles<2:fire=false
		else:
			target=360.0
			fire=false
		if cue!=null and not guides.has(cue):guides[cue]=cue.preview()
		if fire:Input.action_press(primary)
		else:Input.action_release(primary)
		steer(scene,target,mouse)
		var old_charges:int=scene.run.missile_charges
		scene._physics_process(STEP)
		if scene.run.missile_charges>old_charges:collected_ammo=true
		for bolt in scene._bolts:
			if bolt.curve==null:continue
			var sample:=roundi(bolt.age/STEP)
			if sample in [30,60,89]:
				check(guides.has(bolt.curve) and bolt.position.distance_to(guides[bolt.curve][sample])<0.02,"Actual live Armada curve equals committed preview")
				samples[str(wave)+":"+str(bolt.curve.mirrored)+":"+str(sample)]=true
				if bolt.curve in tail_curves:tail_samples+=1
		peak_tier=maxi(peak_tier,scene.run.primary_tier)
	for action in [primary,&"steer_left",&"steer_right"]:Input.action_release(action)
	var boss:=scene._terminal as Command
	var complete:=boss!=null and boss.outcome==Terminal.Outcome.VICTORY and waves.budget.ended and not waves.budget.failed
	var saved:=scene._victory_saved
	var save_retry:=false
	if fail_save:
		var pending:=scene._core_record_probe_snapshot
		check(save_blocked and complete and not scene._victory_saved and scene.get_node("%SaveRetry").visible and store.profile==profile_before and not Records.live_candidate_completed(store.profile),"Actual final failed bank cannot create live six-route witness")
		scene.retry()
		check(is_same(scene._core_record_probe_snapshot,pending),"Retry preserves actual final receipt")
		store.save_path=saved_path
		scene.get_node("%SaveRetry").pressed.emit()
		save_retry=scene._victory_saved and is_same(scene._core_record_probe_snapshot,pending)
		saved=scene._victory_saved
	var trace:Array=scene._manifest_recovery.trace
	var tokens:={}
	for slot in ColonyRecovery.ARMADA_SLOTS:tokens[slot[0]]=true
	var seen:={}
	for event in trace:
		check(tokens.has(event.id),"Actual named Armada opportunity")
		if event.has("outcome"):
			check(not seen.has(event.id),"Actual single source token")
			seen[event.id]=true
			if event.sample>=0:check(event.sample==Drop.sample_uint32(scene.normal_campaign_attempt().seed.loot,event.id),"Independent actual loot stream")
	waves.curve_launched.disconnect(on_curve)
	waves.linked_fired.disconnect(on_link)
	waves.pickup_spawned.disconnect(on_pickup)
	waves.authored_enemy_defeated.disconnect(on_defeat)
	scene.run.core_damage_accepted.disconnect(on_damage)
	var row:={"diagnostic":diagnostic,"seed_root":scene.normal_campaign_attempt().seed.root,"shape":shape,"mouse":mouse,"reduced":reduced,"primary":scene._cannon.module_id,"tier":tier,"finish_tier":scene.run.primary_tier,"boss_entry":boss_entry,"peak_tier":peak_tier,"relay_mode":relay_mode,"lens_mode":lens_mode,"boss_mode":boss_mode,"complete":complete,"banked":saved,"save_retry":save_retry,"alive":scene.run.is_alive(),"salvage":"" if boss==null else String(boss.confirmed_id),"boss_hp":[] if boss==null else boss.final_hp,"boss_bolts":boss_bolts,"boss_curves":boss_curves,"part_damage":part_damage,"openings":openings,"boss_cycles":boss_cycles,"first_opening_hp":first_opening_hp,"contacts":contacts[0],"absorbed":contacts[1],"contact_causes":causes,"rail_contacts":rail_contacts[0],"adverse_x":snappedf(adverse_x,0.001),"gap_margin":snappedf(gap_margin,0.001),"picket":picket,"defeats":defeats,"linked":linked,"lens_kill":lens_kill,"tail_samples":tail_samples,"launched":launched,"samples":samples.keys(),"offered":trace.filter(func(r):return r.get("outcome")==Drop.Outcome.OFFERED).size(),"collected":trace.filter(func(r):return r.get("removed")==&"collected").size(),"raw_rewards":raw_rewards,"missile_seen":missile_seen,"collected_ammo":collected_ammo,"paid":paid,"paid_rank":paid_rank,"ledger":waves.budget.events().size(),"resolved_q":waves.budget.resolved_q,"seconds":snappedf(scene.run.elapsed_time,0.001),"preboss_seconds":snappedf(preboss,0.001),"quiet":snappedf(longest_quiet*STEP,0.001),"quiet_sources":worst,"peak":peak,"gates":gates,"secondary_rank":scene._ledger.rank(),"utility_rank":scene._utility.rank,"bad_tail":bad_tail}
	if complete:
		check(saved and waves.budget.resolved_q==93 and waves.budget.events().size()==8 and scene.run.pending_unlocks.is_empty() and boss.salvage_ids().is_empty() and not bad_tail,"Actual full original 93q and no false module, boss or unresolved-tail reward")
		check(picket.get("side")== (0 if shape=="mirror" else 1) and picket.get("start")== (45.0 if shape=="mirror" else 675.0) and picket.get("end")== (-30.0 if shape=="mirror" else 750.0),"Actual real Picket cue and reflected off-field actor path")
		check(adverse_x>=40.0 and adverse_x<200.0 and gap_margin>0.0 and rail_contacts[0]==0 and launched.has([2,true]),"Actual Fleet adverse-side escape, independent curve and no rail contact")
		check(raw_rewards.get(Run.Pickup.MISSILE,0)==1,"Actual finite Relay clear ammo exactly once")
		var debit:=waves.budget.events()
		check(debit[2].resolved_q==19 and debit[4].resolved_q==62 and debit[6].resolved_q==93 and debit[7].kind=="terminal","Actual X/Y/terminal runtime budget boundaries")
	print("C30r trace ",JSON.stringify(row))
	armada_rows.append(row)
	return row

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var seeds:=armada_roots()
	var count:=0
	for shape in ["original","mirror"]:
		for mouse in [false,true]:
			live.profile.settings["Reduced flash"]=mouse!=(shape=="mirror")
			live.profile.settings["Reduced shake"]=mouse!=(shape=="mirror")
			for selected in [false,true]:
				for mode in ["natural","teach","disable"]:
					for relay_mode in (["signal","beacon"] if mode!="disable" else ["beacon"]):
						var store:=armada_store("user://c16-probe/c30-%d.save"%count,selected)
						var scene:=mount_armada(store,seeds[shape],selected)
						if scene==null:quit(1);return
						var row:=fly_armada(scene,mouse,9,relay_mode,"interrupt" if relay_mode=="signal" else "late",mode)
						if row.banked:check(store.profile.core_mode_records.modes.normal.standalone[Fit.ARMADA].qualification==Session.LIVE_RECORD_CLASS and not store.profile.has(Session.PROGRESS_KEY) and not Records.live_candidate_completed(store.profile),"Actual standalone Armada cannot manufacture full campaign witness")
						count+=1
						scene.queue_free()
						await process_frame
						store.free()
			for tier in [1,8,10]:
				var store:=armada_store("user://c16-probe/c30-%d.save"%count)
				var scene:=mount_armada(store,seeds[shape])
				if scene==null:quit(1);return
				fly_armada(scene,mouse,tier,"signal","interrupt","natural")
				count+=1
				scene.queue_free()
				await process_frame
				store.free()
	for shape in ["original","mirror"]:
		for mouse in [false,true]:
			live.profile.settings["Reduced flash"]=mouse!=(shape=="mirror")
			live.profile.settings["Reduced shake"]=mouse!=(shape=="mirror")
			var store:=armada_store("user://c16-probe/c30-risk-%d.save"%count)
			var risk_scene:=mount_armada(store,seeds[shape])
			if risk_scene==null:quit(1);return
			fly_armada(risk_scene,mouse,9,"signal","interrupt","risk")
			count+=1
			risk_scene.queue_free()
			await process_frame
			store.free()

	live.profile.settings=untouched.settings.duplicate(true)
	var diagnostic_rows:=armada_rows.duplicate()
	# Entire actual live six-sector authenticated campaign from the title.
	var auth_store:=fresh("user://c16-probe/c30-auth.save")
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
	check(first.banked and Session.unlocked(auth_store,Fit.COLONY),"Actual S1 bank grants S2")
	if not first.banked:quit(1);return
	scene.get_node("%NextSector").pressed.emit()
	await scene_changed
	current_scene.options.get_node("LaunchLiveRoute").pressed.emit()
	await scene_changed
	scene=current_scene as Sortie
	await quiet(scene)
	var second:=fly_colony(scene,true,6,false,false)
	check(second.banked and Session.unlocked(auth_store,Fit.CRIMSON),"Actual S2 bank grants S3")
	if not second.banked:quit(1);return
	scene.get_node("%NextSector").pressed.emit()
	await scene_changed
	current_scene.options.get_node("LaunchLiveRoute").pressed.emit()
	await scene_changed
	scene=current_scene as Sortie
	await quiet(scene)
	var third:=fly_crimson(scene,true,8,false,false,false)
	check(third.banked and Session.unlocked(auth_store,Fit.HIVE),"Actual S3 bank grants S4")
	if not third.banked:quit(1);return
	scene.get_node("%NextSector").pressed.emit()
	await scene_changed
	current_scene.options.get_node("LaunchLiveRoute").pressed.emit()
	await scene_changed
	scene=current_scene as Sortie
	await quiet(scene)
	var fourth:=fly_hive(scene,true,8,0,false,false,false)
	check(fourth.banked and fourth.salvage=="relay_pod" and Session.unlocked(auth_store,Fit.HORIZON),"Actual S4 bank grants S5")
	if not fourth.banked:quit(1);return
	scene.get_node("%NextSector").pressed.emit()
	await scene_changed
	current_scene.options.get_node("LaunchLiveRoute").pressed.emit()
	await scene_changed
	scene=current_scene as Sortie
	await quiet(scene)
	var fifth:=fly_horizon(scene,true,9,false,"interrupt","",false,false)
	check(fifth.banked and fifth.salvage=="flux_regulator" and Session.unlocked(auth_store,Fit.ARMADA) and not Records.live_candidate_completed(auth_store.profile),"Actual five live banks grant S6, not completion")
	if not fifth.banked:quit(1);return
	scene.get_node("%NextSector").pressed.emit()
	await scene_changed
	check(current_scene._core_campaign_route==Fit.ARMADA and current_scene._normal_campaign==auth and current_scene.options.has_node("LaunchLiveRoute"),"Actual carried same-origin final briefing")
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
	check(initial.origin==origin and scene.run.primary_tier==9 and scene.run.passive_shields==0 and initial.entry.gear.utility=="engine_accelerator","Actual distinct Armada entry and owned compatible fit")
	scene.run.primary_tier=1
	scene._launch_terminal_bolt(scene._ship.position,Vector2.DOWN)
	scene._physics_process(STEP)
	check(not scene.run.is_alive() and scene._waves.budget.failed and not Records.live_candidate_completed(auth_store.profile),"Actual fatal S6 cannot create completion")
	scene.get_node("%RetryButton").pressed.emit()
	await quiet(scene)
	var retry:=scene.normal_campaign_attempt()
	check(retry.origin==origin and retry.entry==initial.entry and retry.seed.root!=initial.seed.root and retry.seed.enemy!=initial.seed.enemy and retry.seed.loot!=initial.seed.loot and scene.run.primary_tier==9,"Actual final Retry new independent streams and same frozen entry")
	var actual:=fly_armada(scene,true,9,"signal","interrupt","natural",true,false)
	check(actual.banked and actual.save_retry and actual.salvage=="" and auth_store.profile[Session.PROGRESS_KEY].cleared_prefix==6 and auth_store.profile[Records.KEY].access_prefix_evidence.size()==6 and Records.live_candidate_completed(auth_store.profile) and not Records.publicly_eligible(auth_store.profile),"Actual fully live six-sector technical witness; no public certificate")
	if actual.banked:
		var reopened:=Store.new()
		reopened.save_path=auth_store.save_path
		check(reopened.load_profile()==OK and reopened.profile==auth_store.profile and Records.live_candidate_completed(reopened.profile) and not Records.publicly_eligible(reopened.profile),"Actual six-sector witness survives cold reopen")
		var witness:Dictionary=reopened.profile[Records.KEY].internal_completion
		check(witness.ordered_receipts.size()==6 and witness.qualification==Session.LIVE_RECORD_CLASS and witness.origin_id==origin.id and witness.ordered_receipts[5].receipt==retry.receipt and not witness.public_eligible,"Actual six exact same-origin contiguous receipt facts")
		var forged:Dictionary=reopened.profile.duplicate(true)
		forged[Records.KEY].internal_completion.ordered_receipts[0].qualification=Session.RECORD_CLASS
		check(not Records.live_candidate_completed(forged),"Mixed terminal-only/live technical witness rejected")
		forged[Records.KEY]="invalid"
		check(not Records.live_candidate_completed(forged),"Malformed sidecar cannot become technical completion")
		print("C30r internal witness ",JSON.stringify(witness))
		reopened.free()
		check(not scene.get_node("%NextSector").visible and scene.get_node("%ResultTitle").text.contains("Internal Normal route complete") and not Records.publicly_eligible(auth_store.profile),"Technical completion label; no fabricated successor or public certificate")
	check(live.profile==untouched,"Public profile not mutated")
	var result:Dictionary={"rows":count,"clears":diagnostic_rows.filter(func(r):return r.banked).size(),"ordinary_finish":diagnostic_rows.filter(func(r):return r.tier==9 and r.boss_mode!="risk").map(func(r):return r.finish_tier),"public_hold":true}
	var stock:=diagnostic_rows.filter(func(r):return r.tier==9 and r.primary=="pulse_cannon" and r.boss_mode!="risk")
	var selected:=diagnostic_rows.filter(func(r):return r.tier==9 and r.primary=="plasma_spreader")
	var risks:=diagnostic_rows.filter(func(r):return r.boss_mode=="risk")
	var early:=diagnostic_rows.filter(func(r):return r.lens_mode=="interrupt")
	var late:=diagnostic_rows.filter(func(r):return r.lens_mode=="late")
	result["stock_relay_signal"]=stock.filter(func(r):return r.relay_mode=="signal" and r.defeats.filter(func(e):return e[0]==1)[0][1]=="outer_signal" and r.linked.is_empty()).size()
	result["stock_relay_beacon"]=stock.filter(func(r):return r.relay_mode=="beacon" and r.defeats.filter(func(e):return e[0]==1)[0][1]=="beacon_bastion" and r.linked.size()>=2).size()
	result["selected_relay_beacon"]=selected.filter(func(r):return r.relay_mode=="beacon" and r.defeats.filter(func(e):return e[0]==1)[0][1]=="beacon_bastion").size()
	result["stock_first_opening"]=stock.filter(func(r):return r.boss_mode=="natural" and r.openings==1 and r.boss_hp==[0,3,3,3]).size()
	result["stock_teach"]=stock.filter(func(r):return r.boss_mode=="teach" and r.boss_bolts==[300.0,452.0,510.0] and r.boss_curves==[false]).size()
	result["stock_disable_link"]=stock.filter(func(r):return r.boss_mode=="disable" and r.boss_hp==[0,3,0,3] and r.boss_bolts==[300.0] and r.boss_curves==[false]).size()
	result["actual_risk_hit"]=risks.filter(func(r):return r.contacts==1 and r.contact_causes.get("Incoming shot")==1 and r.finish_tier==r.boss_entry-1).size()
	result["early"]=early.filter(func(r):return r.lens_kill.size()==1 and r.lens_kill[0].age<6.25 and not r.lens_kill[0].tail and not r.launched.has([2,false]) and r.launched.has([2,true])).size()
	result["late"]=late.filter(func(r):return r.lens_kill.size()==1 and r.lens_kill[0].age>6.25 and r.lens_kill[0].tail and r.tail_samples>0 and r.launched.has([2,false]) and r.launched.has([2,true])).size()
	result["bridge"]=diagnostic_rows.filter(func(r):return r.adverse_x>=40.0 and r.adverse_x<200.0 and r.gap_margin>=1.0 and r.rail_contacts==0 and not r.bad_tail).size()
	result["paid_and_refilled"]=diagnostic_rows.filter(func(r):return r.paid==1 and r.collected_ammo and r.missile_seen).size()
	result["worst_quiet"]=diagnostic_rows.map(func(r):return r.quiet).max()
	result["high_offers"]=diagnostic_rows.filter(func(r):return r.tier==10).map(func(r):return r.offered)
	check(count==56 and result.clears==56 and result.stock_relay_signal==8 and result.stock_relay_beacon==12 and result.selected_relay_beacon==0 and result.stock_first_opening==8 and result.stock_teach==8 and result.stock_disable_link==4 and result.actual_risk_hit==4,"Actual original target choices, deliberate boss families and measured role/first-opening hold")
	check(result.early==32 and result.late==24 and result.bridge==56 and result.paid_and_refilled==56 and result.high_offers==[0,0,0,0] and result.worst_quiet<=3.0,"Actual Fleet cancellation/committed safety, paid finite ammo and measured bounded quiet")
	print("C30r decision ",JSON.stringify(result))
	current_scene.queue_free()
	await process_frame
	auth_store.free()
	print("C30r Armada qualification rows=",count," failures=",failures)
	quit(int(failures>0))
