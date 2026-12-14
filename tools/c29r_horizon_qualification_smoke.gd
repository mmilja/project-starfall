extends "c28r_hive_qualification_smoke.gd"

const HorizonLibrary := preload("res://combat/pressure/horizon_trial_library.gd")
const Custodian := preload("res://combat/gravity_custodian.gd")
const Gravity := preload("res://combat/encounters/gravity_curve.gd")
var horizon_rows:Array[Dictionary]=[]

func horizon_roots()->Dictionary:
	var result:={}
	for i in 1024:
		var root_id:="%032x"%i
		var seed:=Seed.derive(root_id,Seed.NORMAL)
		var choice:=HorizonLibrary.select("%016x"%seed.enemy)
		if not result.has(choice):result[choice]=root_id
	check(result.size()==2,"Two actual seeded Horizon shapes")
	for choice in result:
		var manifest:=HorizonLibrary.compile("%016x"%Seed.derive(result[choice],Seed.NORMAL).enemy)
		check(HorizonLibrary.verify(manifest) and manifest.receipts[2].start_q==39 and manifest.receipts[4].start_q==89 and manifest.receipts[-1].start_q==106 and manifest.receipts[-1].debit_q==0,"Exact authored Horizon fixed gate receipts")
		check(HorizonLibrary.Source.requires_terminal and manifest.encounter.waves[-1].terminal_encounter==HorizonLibrary.Source.waves[-1].terminal_encounter and Fit.horizon_proofs(manifest).ok and ColonyRecovery.create_horizon(manifest,654)!=null,"Actual original terminal and verified source slots")
		check(manifest.encounter.waves[2]==HorizonLibrary.Source.waves[2] and manifest.encounter.waves[3]==HorizonLibrary.Source.waves[3] and manifest.encounter.waves[4]==HorizonLibrary.Source.waves[4],"Unchanged fixed gate and owner-specific Lens Array")
	return result

func horizon_store(path:String,selected:=false)->Node:
	var store:=hive_store(path,selected)
	var prior:Dictionary=store.profile.duplicate(true)
	prior.sector_records[Session.CHAIN[3]]={"best_score":100}
	check(store.save_profile(prior)==OK,"Isolated prior Hive access")
	return store

func mount_horizon(store:Node,seed_root:String,selected:=false)->Sortie:
	var draft:=Fit.current_draft(store)
	if selected:
		draft.gear.primary="plasma_spreader"
		draft.gear.utility="engine_accelerator"
		draft.secondary_path="A"
		draft.utility_path="A"
	var value:=Fit.inspect(store,Fit.HORIZON,draft,true)
	var session:=Session.from_title(store,Fit.HORIZON,false,false,true,seed_root)
	if not value.ok or session==null:
		check(false,"Actual Horizon selected fit and isolated diagnostic")
		return null
	var scene:=Fit.scene_for(value.fit).instantiate() as Sortie
	scene.sector_id=Fit.HORIZON
	scene.encounter=HorizonLibrary.Source
	check(scene.configure_core_campaign_sortie(store,"",{},session,value.fit),"Actual guarded Horizon route")
	for audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stream=null
	root.add_child(scene)
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	check(scene._waves.budget!=null and HorizonLibrary.verify(scene.horizon_qualification_manifest()) and scene._manifest_recovery!=null and scene._ledger!=null and scene.run.primary_tier==9 and scene.run.primary_tier_cap==10 and scene.run.passive_shields==0,"Actual T9 entry and independently verified seeded route")
	return scene

func curve_safe_target(scene:Sortie,desired:float)->float:
	var target:=safe_target(scene,desired)
	for bolt in scene._bolts:
		if bolt.curve==null or bolt.age<0.7:continue
		var landing:Vector2=bolt.curve.preview()[-1]
		if absf(target-landing.x)<45.0:
			target=landing.x+(60.0 if landing.x<360.0 else -60.0)
	return clampf(target,LEFT,RIGHT)

func fly_horizon(scene:Sortie,mouse:bool,tier:int,destroy:bool,lens_mode:String,probe:="",fail_save:=false,diagnostic:=true,alternate:=false)->Dictionary:
	var waves:=scene._waves
	var ship:=scene._ship
	var primary:=scene.control_action(&"primary_fire")
	var shape:String=scene.horizon_qualification_manifest().choice
	scene.run.primary_tier=tier
	var reduced:bool=root.get_node("LocalProfile").profile.settings.get("Reduced flash",false)
	check(ship.get_node("PortPlume").visible != reduced,"Actual selected effects mode")
	var contacts:=[0,0]
	var causes:={}
	var rim_contacts:=[0]
	var rail_contacts:=[0]
	var on_damage:=func(row:Dictionary):
		contacts[0]+=1
		if row.absorbed:contacts[1]+=1
		var cause:=String(row.cause)
		causes[cause]=causes.get(cause,0)+1
		if waves.wave_index==0:rim_contacts[0]+=1
		if row.source==Run.ContactSource.RAIL:rail_contacts[0]+=1
	scene.run.core_damage_accepted.connect(on_damage)
	var guides:={}
	var launched:=[]
	var boss_shots:=[]
	var samples:={}
	var actual_flyby_x:=-1.0
	var lens_kill:=[]
	var west_tail:=[]
	var raw_rewards:={}
	var on_curve:=func(curve:Gravity):
		launched.append([waves.wave_index,curve.mirrored])
		check(guides.has(curve),"Actual preannounced curve object commits unmodified")
	waves.curve_launched.connect(on_curve)
	var on_pickup:=func(kind:int,_pos:Vector2):
		raw_rewards[kind]=raw_rewards.get(kind,0)+1
	waves.pickup_spawned.connect(on_pickup)
	var on_kill:=func(wave:int,id:StringName,_pos:Vector2):
		if wave==3 and id==&"west_lens":
			var tail:=false
			for bolt in scene._bolts:
				if bolt.curve!=null and not bolt.curve.mirrored:
					tail=true
					west_tail.append(bolt.curve)
			lens_kill.append({"age":snappedf(scene.run.elapsed_time-waves._wave_started_at,0.001),"tail":tail})
	waves.authored_enemy_defeated.connect(on_kill)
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
	var bridge_start:=-1.0
	var bridge_margin:=-1.0
	var bridge_overlap:=false
	var probe_x:=-1.0
	var probe_y:=-1.0
	var raw_weapon:=false
	var paid:=0
	var paid_rank:=0
	var hooked:=false
	var regulator_destroyed:={}
	for tick in 24000:
		if not scene.run.is_alive() or (scene._terminal!=null and scene._terminal.outcome!=Terminal.Outcome.FIGHTING):break
		var wave:int=waves.wave_index
		if wave!=prior:
			if prior>=0 and not scene._bolts.is_empty():bad_tail=true
			gates[str(wave)]=snappedf(scene.run.elapsed_time,0.001)
			if wave==4:bridge_start=ship.position.x
			if wave==5:
				boss_entry=scene.run.primary_tier
				preboss=scene.run.elapsed_time
			prior=wave
		var target:=360.0
		var fire:=true
		var age:float=scene.run.elapsed_time-waves._wave_started_at
		var cue=waves.warning_curve
		if wave<5:
			if wave==0:fire=false
			elif wave in [1,2]:
				for enemy in waves.live_enemies:
					if wave==1 and enemy.spawn.id==&"flyby_rook":actual_flyby_x=enemy.route.points[0].x
					if waves.can_damage(enemy):target=enemy.position.x
				# The wide gun's carried shot can kill west on its first
				# live frame. Late-choice trials intentionally let the
				# existing Pocket Rook exit (real recovery proof) so the
				# west emitter genuinely survives to its own commitment.
				if wave==2 and lens_mode=="late" and scene._cannon.module_id=="plasma_spreader":fire=false
				for item in scene._range._pickups:
					if item.kind==Run.Pickup.WEAPON and item.adaptive_id.is_empty():raw_weapon=true
					if item.position.y>ship.position.y-235.0 and item.position.y<ship.position.y+30.0:
						target=item.position.x
			elif wave==3:
				# Real early west interruption or actual post-commit kill;
				# keep east independently alive for its marked curve and exit.
				fire=false
				var west=waves._member(&"west_lens",scene.run.elapsed_time)
				if west!=null and (lens_mode=="interrupt" or (lens_mode=="late" and age>=2.3)):
					target=216.0
					fire=absf(ship.position.x-target)<15.0
				if age>=8.0:target=648.0
			elif wave==4:
				fire=false
				var rail=waves.current_rail()
				if rail!=null:
					if bridge_margin<0.0 and absf(ship.position.x-rail.escape_x)<12.0:bridge_margin=rail.active_at()-age
					if waves.rail_active(rail) and not scene._bolts.is_empty():bridge_overlap=true
			target=curve_safe_target(scene,target)
			if wave==0 and not probe.is_empty():
				var left:=probe.ends_with("left")
				var requested:=216.0 if left else 504.0
				var desired:=requested+(30.0 if left else -30.0) if probe.begins_with("near") else requested
				if (left and age>=3.0) or (not left and age<2.8):
					target=desired
					probe_x=ship.position.x
					probe_y=ship.position.y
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
			var boss:=scene._terminal as Custodian
			cue=boss.preview
			if not hooked:
				hooked=true
				boss.curve_launched.connect(func(curve:Gravity):
					check(guides.has(curve),"Actual boss preview object commits unmodified")
					boss_shots.append(curve.mirrored))
			var part:=1 if destroy and boss.hp[1]>0 else 0
			var aim:=boss.target_center(part).x - (70.0 if alternate and part==0 else 0.0)
			# Demonstrate alternating real curves in both role choices;
			# then destroy Regulator or preserve it and take core openings.
			target=curve_safe_target(scene,aim)
			fire=boss.cycle>=2 and boss.exposed(part) and absf(ship.position.x-aim)<15.0 and absf(target-aim)<15.0
			if destroy and boss.hp[1]==0 and boss.cycle<4:fire=false
			if scene.selected_core_fit().secondary_path=="A" and destroy and part==1 and fire and paid==0 and scene.run.missile_charges>0:
				var count:int=scene.run.missile_charges
				secondary_input(scene,mouse)
				paid=count-scene.run.missile_charges
				if paid>0 and not scene._missiles.is_empty():paid_rank=scene._missiles.back().firing().rank
		else:
			target=360.0
			fire=false
		if cue!=null and not guides.has(cue):guides[cue]=cue.preview()
		if fire:Input.action_press(primary)
		else:Input.action_release(primary)
		steer(scene,target,mouse)
		scene._physics_process(STEP)
		if scene._terminal!=null and scene._terminal.hp[1]==0 and regulator_destroyed.is_empty():
			var live_boss:=scene._terminal as Custodian
			regulator_destroyed={"cycle":live_boss.cycle,"preview_pending":live_boss.preview!=null,"emitted":boss_shots.size()}
		for bolt in scene._bolts:
			if bolt.curve==null:continue
			var sample:=roundi(bolt.age/STEP)
			if sample in [30,60,89]:
				check(guides.has(bolt.curve) and bolt.position.distance_to(guides[bolt.curve][sample])<0.02,"Actual live curve matches the same committed preview")
				var key:=str(wave)+":"+str(bolt.curve.mirrored)+":"+str(sample)
				samples[key]=true
				if bolt.curve in west_tail:tail_samples+=1
		peak_tier=maxi(peak_tier,scene.run.primary_tier)
	for action in [primary,&"steer_left",&"steer_right"]:Input.action_release(action)
	var boss:=scene._terminal as Custodian
	var complete:=boss!=null and boss.outcome in [Terminal.Outcome.OFFER,Terminal.Outcome.VICTORY] and waves.budget.ended and not waves.budget.failed
	var saved:=false
	var salvage:=""
	var save_retry:=false
	if complete and boss.outcome==Terminal.Outcome.OFFER:
		var store:Node=scene._core_record_probe_store
		var path:String=store.save_path
		var before:Dictionary=store.profile.duplicate(true)
		if fail_save:store.save_path=BLOCKED
		boss.confirm_salvage(1)
		salvage=String(boss.confirmed_id)
		if fail_save:
			var pending:=scene._core_record_probe_snapshot
			check(not scene._victory_saved and scene.get_node("%SaveRetry").visible and store.profile==before,"Actual Custodian failed bank frozen")
			scene.retry()
			check(is_same(scene._core_record_probe_snapshot,pending),"Retry preserves actual Custodian receipt")
			store.save_path=path
			scene.get_node("%SaveRetry").pressed.emit()
			save_retry=scene._victory_saved and is_same(scene._core_record_probe_snapshot,pending)
		saved=scene._victory_saved
	elif complete:saved=scene._victory_saved
	var trace:Array=scene._manifest_recovery.trace
	var tokens:={}
	for slot in ColonyRecovery.HORIZON_SLOTS:tokens[slot[0]]=true
	var seen:={}
	for event in trace:
		check(tokens.has(event.id),"Actual Horizon token source")
		if event.has("outcome"):
			check(not seen.has(event.id),"No duplicate actual Horizon token")
			seen[event.id]=true
			if event.sample>=0:check(event.sample==Drop.sample_uint32(scene.normal_campaign_attempt().seed.loot,event.id),"Independent actual loot stream")
			if event.id==&"horizon.flyby.timed":check(event.proof==&"timed" and event.position==Vector2(360,700),"Actual timed Flyby replacement retains original position and proof")
	waves.curve_launched.disconnect(on_curve)
	waves.pickup_spawned.disconnect(on_pickup)
	waves.authored_enemy_defeated.disconnect(on_kill)
	scene.run.core_damage_accepted.disconnect(on_damage)
	var row:={"diagnostic":diagnostic,"seed_root":scene.normal_campaign_attempt().seed.root,"shape":shape,"mouse":mouse,"reduced":reduced,"primary":scene._cannon.module_id,"tier":tier,"finish_tier":scene.run.primary_tier,"boss_entry":boss_entry,"peak_tier":peak_tier,"destroy":destroy,"lens_mode":lens_mode,"probe":probe,"alternate":alternate,"probe_x":snappedf(probe_x,0.001),"probe_y":snappedf(probe_y,0.001),"rim_contacts":rim_contacts[0],"contacts":contacts[0],"absorbed":contacts[1],"contact_causes":causes,"rail_contacts":rail_contacts[0],"bridge_start":snappedf(bridge_start,0.001),"bridge_margin":snappedf(bridge_margin,0.001),"bridge_overlap":bridge_overlap,"actual_flyby_x":actual_flyby_x,"lens_kill":lens_kill,"tail_samples":tail_samples,"launched":launched,"samples":samples.keys(),"boss_shots":boss_shots,"regulator_destroyed":regulator_destroyed,"boss_hp":[] if boss==null else boss.final_hp,"alive":scene.run.is_alive(),"complete":complete,"banked":saved,"salvage":salvage,"save_retry":save_retry,"raw_rewards":raw_rewards,"offered":trace.filter(func(r):return r.get("outcome")==Drop.Outcome.OFFERED).size(),"collected":trace.filter(func(r):return r.get("removed")==&"collected").size(),"ledger":waves.budget.events().size(),"resolved_q":waves.budget.resolved_q,"seconds":snappedf(scene.run.elapsed_time,0.001),"preboss_seconds":snappedf(preboss,0.001),"quiet":snappedf(longest_quiet*STEP,0.001),"quiet_sources":worst,"peak":peak,"gates":gates,"paid":paid,"paid_rank":paid_rank,"secondary_rank":scene._ledger.rank(),"utility_rank":scene._utility.rank,"bad_tail":bad_tail}
	if complete:
		check(scene.run.pending_unlocks.is_empty() if salvage.is_empty() else scene.run.pending_unlocks.keys()==[StringName("flux_regulator")],"Original Horizon has only actual Custodian salvage, no fabricated module carrier")
		check(saved and waves.budget.resolved_q==106 and waves.budget.events().size()==12 and not raw_weapon and raw_rewards.get(Run.Pickup.WEAPON,0)==1 and raw_rewards.get(Run.Pickup.SHIELD,0)==1,"Actual full 106q route and exact original finite reward replacement")
		check(actual_flyby_x==(445.0 if shape=="mirror" else 275.0) and bridge_start>600.0 and bridge_margin>0.0 and not bad_tail,"Actual mirrored Flyby, Bridge adverse start/escape and resolved tails")
		check(boss_shots.slice(0,2)==[false,true],"Actual two alternating boss previews and live curves")
		if not regulator_destroyed.is_empty():
			check(boss_shots.size()==regulator_destroyed.emitted+(1 if regulator_destroyed.preview_pending else 0),"Only already prepared boss curve can fire after actual Regulator destruction")
	print("C29r trace ",JSON.stringify(row))
	horizon_rows.append(row)
	return row

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var seeds:=horizon_roots()
	var count:=0
	for shape in ["original","mirror"]:
		for mouse in [false,true]:
			live.profile.settings["Reduced flash"]=mouse!=(shape=="mirror")
			live.profile.settings["Reduced shake"]=mouse!=(shape=="mirror")
			for selected in [false,true]:
				for destroy in [false,true]:
					for mode in ["interrupt","late"]:
						var store:=horizon_store("user://c16-probe/c29-%d.save"%count,selected)
						var scene:=mount_horizon(store,seeds[shape],selected)
						if scene==null:quit(1);return
						var row:=fly_horizon(scene,mouse,9,destroy,mode)
						if row.banked:check(store.profile.core_mode_records.modes.normal.standalone[Fit.HORIZON].qualification==Session.LIVE_RECORD_CLASS and not store.profile.has(Session.PROGRESS_KEY),"Standalone prior-access S5 cannot unlock S6")
						count+=1
						scene.queue_free()
						await process_frame
						store.free()
			for tier in [1,8,10]:
				var store:=horizon_store("user://c16-probe/c29-%d.save"%count)
				var scene:=mount_horizon(store,seeds[shape])
				if scene==null:quit(1);return
				fly_horizon(scene,mouse,tier,false,"interrupt")
				count+=1
				scene.queue_free()
				await process_frame
				store.free()
			for probe in (["hit_right","near_left"] if shape=="original" else ["hit_left","near_right"]):
				var store:=horizon_store("user://c16-probe/c29-probe-%d.save"%count)
				var scene:=mount_horizon(store,seeds[shape])
				if scene==null:quit(1);return
				var row:=fly_horizon(scene,mouse,9,false,"interrupt",probe)
				check(row.rim_contacts==(1 if probe.begins_with("hit") else 0),"Actual Flat contact versus adjacent safe landing lane")
				count+=1
				scene.queue_free()
				await process_frame
				store.free()
	for shape in ["original","mirror"]:
		for mouse in [false,true]:
			live.profile.settings["Reduced flash"]=mouse!=(shape=="mirror")
			live.profile.settings["Reduced shake"]=mouse!=(shape=="mirror")
			var store:=horizon_store("user://c16-probe/c29-alt-%d.save"%count,true)
			var alt_scene:=mount_horizon(store,seeds[shape],true)
			if alt_scene==null:quit(1);return
			fly_horizon(alt_scene,mouse,9,false,"late","",false,true,true)
			count+=1
			alt_scene.queue_free()
			await process_frame
			store.free()

	live.profile.settings=untouched.settings.duplicate(true)
	var diagnostic_rows:=horizon_rows.duplicate()
	# Genuine actual authenticated five-sector sequence with frozen attempts.
	var auth_store:=fresh("user://c16-probe/c29-auth.save")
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
	check(third.banked and Session.unlocked(auth_store,Fit.HIVE),"Real S3 bank grants S4")
	if not third.banked:quit(1);return
	scene.get_node("%NextSector").pressed.emit()
	await scene_changed
	current_scene.options.get_node("LaunchLiveRoute").pressed.emit()
	await scene_changed
	scene=current_scene as Sortie
	await quiet(scene)
	var fourth:=fly_hive(scene,true,8,0,false,false,false)
	check(fourth.banked and fourth.salvage=="relay_pod" and Session.unlocked(auth_store,Fit.HORIZON),"Real S4 bank and Relay Pod grant S5")
	if not fourth.banked:quit(1);return
	scene.get_node("%NextSector").pressed.emit()
	await scene_changed
	check(current_scene._core_campaign_route==Fit.HORIZON and current_scene._normal_campaign==auth and current_scene.options.has_node("LaunchLiveRoute"),"Actual carried same-origin Horizon briefing")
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
	check(initial.origin==origin and scene.run.primary_tier==9 and scene.run.passive_shields==0 and initial.entry.gear.utility=="engine_accelerator","Actual distinct Horizon profile and owned fit")
	scene.run.primary_tier=1
	scene._launch_terminal_bolt(scene._ship.position,Vector2.DOWN)
	scene._physics_process(STEP)
	check(not scene.run.is_alive() and scene._waves.budget.failed and not Session.unlocked(auth_store,Session.CHAIN[5]),"Actual fatal S5 cannot grant Armada")
	scene.get_node("%RetryButton").pressed.emit()
	await quiet(scene)
	var retry:=scene.normal_campaign_attempt()
	check(retry.origin==origin and retry.entry==initial.entry and retry.seed.root!=initial.seed.root and retry.seed.enemy!=initial.seed.enemy and retry.seed.loot!=initial.seed.loot and scene.run.primary_tier==9,"Actual fresh Horizon reroll and frozen origin")
	var actual:=fly_horizon(scene,true,9,false,"interrupt","",true,false)
	check(actual.banked and actual.save_retry and actual.salvage=="flux_regulator" and Session.unlocked(auth_store,Session.CHAIN[5]) and auth_store.profile[Records.KEY].access_prefix_evidence.size()==5 and not Records.publicly_eligible(auth_store.profile),"Actual contiguous five-sector bank and atomic Flux")
	if actual.banked:
		var reopened:=Store.new()
		reopened.save_path=auth_store.save_path
		check(reopened.load_profile()==OK and reopened.profile==auth_store.profile and reopened.profile[Records.KEY].access_prefix_evidence.size()==5,"Actual Horizon bank survives cold reopen")
		reopened.free()
		scene.get_node("%NextSector").pressed.emit()
		await scene_changed
		check(current_scene._core_campaign_route==Session.CHAIN[5] and current_scene._normal_campaign==auth and (current_scene.options.get_node_or_null("LaunchLiveRoute")!=null)==auth.live_route_supported(Session.CHAIN[5]),"Next real supported briefing only")
	check(live.profile==untouched,"Public profile not mutated")
	var result:Dictionary={"rows":count,"clears":diagnostic_rows.filter(func(r):return r.banked).size(),"ordinary_finish":diagnostic_rows.filter(func(r):return r.tier==9 and r.probe=="" and not r.alternate).map(func(r):return r.finish_tier),"public_hold":true}
	var stock:=diagnostic_rows.filter(func(r):return r.tier==9 and r.primary=="pulse_cannon" and r.probe=="")
	var selected:=diagnostic_rows.filter(func(r):return r.tier==9 and r.primary=="plasma_spreader" and not r.alternate)
	var alt:=diagnostic_rows.filter(func(r):return r.alternate)
	var probes:=diagnostic_rows.filter(func(r):return r.probe!="")
	var early:=diagnostic_rows.filter(func(r):return r.lens_mode=="interrupt")
	var late:=diagnostic_rows.filter(func(r):return r.lens_mode=="late")
	result["stock_preserve"]=stock.filter(func(r):return not r.destroy and r.salvage=="flux_regulator").size()
	result["stock_destroy"]=stock.filter(func(r):return r.destroy and r.boss_hp==[0,0] and r.salvage=="").size()
	result["selected_preserve"]=selected.filter(func(r):return not r.destroy and r.salvage=="flux_regulator").size()
	result["selected_paid"]=selected.filter(func(r):return r.destroy and r.paid==1 and r.paid_rank==4).size()
	result["alternate_preserve"]=alt.filter(func(r):return r.salvage=="flux_regulator").size()
	result["curve_hit_probes"]=probes.filter(func(r):return r.probe.begins_with("hit") and r.rim_contacts==1 and r.contact_causes.get("Curved shot")==1 and r.probe_y==864.0).size()
	result["curve_near_probes"]=probes.filter(func(r):return r.probe.begins_with("near") and r.rim_contacts==0 and r.probe_y==864.0).size()
	result["early"]=early.filter(func(r):return r.lens_kill.size()==1 and r.lens_kill[0].age<2.25 and not r.lens_kill[0].tail and not r.launched.has([3,false]) and r.launched.has([3,true])).size()
	result["late"]=late.filter(func(r):return r.lens_kill.size()==1 and r.lens_kill[0].age>2.25 and r.lens_kill[0].tail and r.tail_samples>0 and r.launched.has([3,false]) and r.launched.has([3,true])).size()
	result["bridge"]=diagnostic_rows.filter(func(r):return r.bridge_start>=600.0 and r.bridge_overlap and r.bridge_margin>2.8 and r.rail_contacts==0 and not r.bad_tail).size()
	result["worst_quiet"]=diagnostic_rows.map(func(r):return r.quiet).max()
	result["high_offers"]=diagnostic_rows.filter(func(r):return r.tier==10).map(func(r):return r.offered)
	check(count==56 and result.clears==56 and result.stock_preserve==8 and result.stock_destroy==8 and result.selected_preserve==4 and result.selected_paid==8 and result.alternate_preserve==0,"Actual measured complete role comparisons and remaining fit parity hold")
	check(result.curve_hit_probes==4 and result.curve_near_probes==4 and result.early==36 and result.late==20 and result.bridge==56 and result.high_offers==[0,0,0,0],"Actual physical curve contacts/near-misses, canceled and committed Lens tails, both-input Bridge and cap10")
	for row in diagnostic_rows:
		var fly:Array=row.launched.filter(func(c):return c[0]==1)
		check(fly==([[1,false],[1,true]] if row.shape=="mirror" else [[1,true],[1,false]]) and row.samples.has("1:false:89") and row.samples.has("1:true:89"),"Actual mirrored live Flyby curve order and in-flight preview samples")
	print("C29r decision ",JSON.stringify(result))
	current_scene.queue_free()
	await process_frame
	auth_store.free()
	print("C29r Horizon qualification rows=",count," failures=",failures)
	quit(int(failures>0))
