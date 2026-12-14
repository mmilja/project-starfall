extends "x11_expert_hive_stage_smoke.gd"

const HorizonStage:=preload("res://profile/expert_horizon_session.gd")
const XHorizon:=preload("res://combat/pressure/expert_horizon_library.gd")
const HorizonWarden:=preload("res://combat/expert_horizon_warden.gd")
const BendX12:=preload("res://combat/encounters/gravity_curve.gd")
var expert_horizon_rows:Array[Dictionary]=[]


func expert_horizon_roots()->Dictionary:
	var shapes:={};var roots:={}
	for i in 128:
		var root_id:="%032x"%(4000+i)
		var seed:=Seed.derive(root_id,Seed.EXPERT)
		var m:=XHorizon.compile("%016x"%seed.enemy)
		check(m.ok and XHorizon.verify(m) and m.total_q==174 and m.receipts[2].start_q==39 and m.receipts[4].start_q==89 and m.receipts[5].debit_q==43 and m.receipts[6].debit_q==25,"Actual exact C29 prefix and new source cost")
		if not m.ok:return {}
		shapes[m.base.choice+"/"+m.choice]=true
		var match_shape:bool=(m.choice=="left_first" and m.base.choice=="original") or (m.choice=="right_first" and m.base.choice=="mirror")
		if match_shape and not roots.has(m.choice):roots[m.choice]=root_id
		if i>=31 and roots.size()==2 and shapes.size()==4:break
	check(roots.size()==2 and shapes.size()==4,"All four exact mirrored shapes")
	var valid:=XHorizon.compile("%016x"%0)
	var altered:=valid.duplicate();var changed:CombatEncounter=valid.encounter.duplicate(false)
	changed.waves=valid.encounter.waves.duplicate()
	var wave:=changed.waves[5].duplicate(false) as WaveDefinition;wave.curves=wave.curves.duplicate()
	var curve:=wave.curves[0].duplicate(false) as XHorizon.CurveEvent;curve.mirrored=not curve.mirrored;wave.curves[0]=curve
	changed.waves[5]=wave;altered.encounter=changed;altered.make_read_only()
	check(not XHorizon.verify(altered),"Forged alternate curve exact source signature denied")
	return roots


func mount_horizon_warden(store:Node,auth:Session,prior_fit:Dictionary,colony_fit:Dictionary,crimson_fit:Dictionary,hive_fit:Dictionary,fit:Dictionary,prior_root:String,colony_root:String,crimson_root:String,hive_root:String,root_id:String,mouse:bool)->Sortie:
	var previous:=await mount_sovereign(store,auth,prior_fit,colony_fit,crimson_fit,hive_fit,prior_root,colony_root,crimson_root,hive_root,mouse)
	if previous==null:return null
	check(HorizonStage.from_previous(store,previous._expert_foundation,previous,fit,root_id)==null,"Incomplete X11 cannot authorize X12")
	var prev:=guide_sovereign(previous,mouse,ColonyRecovery.EXPERT_HIVE_ENTRY,"interrupt")
	if not prev.accepted:return null
	var previous_session:Stage=previous._expert_foundation
	var prior_receipt:=previous_session.stage_receipt()
	check(prior_receipt.is_read_only() and prior_receipt.core.route==Fit.HIVE and prior_receipt.resolved_q==315,"Actual X11 prerequisite receipt")
	var session:=HorizonStage.from_previous(store,previous_session,previous,fit,root_id) as HorizonStage
	if session==null:
		check(false,"Actual same-store stage continuation denied");return null
	check(HorizonStage.from_previous(store,previous_session,previous,fit,root_id)==null,"Consumed actual predecessor cannot authorize twice")
	var previous_origin:=previous_session.origin()
	if previous._core_bindings!=null:previous._core_bindings.release();previous._core_bindings=null
	previous.queue_free();await process_frame
	var scene:=Fit.scene_for(fit).instantiate() as Sortie
	scene.sector_id=Fit.HORIZON;scene.encounter=XHorizon.Source
	check(scene.configure_expert_stage_control(store,session,fit),"Actual guarded stage S5 bound")
	for audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stream=null
	root.add_child(scene);await quiet(scene)
	var manifest:=scene.expert_stage_manifest();var attempt:=scene.expert_foundation_attempt()
	check(XHorizon.verify(manifest) and scene.run.primary_tier==ColonyRecovery.EXPERT_HORIZON_ENTRY and scene.run.primary_tier_cap==15 and scene.run.passive_shields==0 and scene._manifest_recovery!=null and scene._ledger!=null and attempt.origin==previous_origin and attempt.revision==4 and session._prior_stages.size()==4 and is_same(session._prior_stages[3],prior_receipt),"Actual X12 reset and exact four-stage prefix")
	return scene


func guide_horizon_warden(scene:Sortie,mouse:bool,tier:int,choice:String,intentional_curve:=false)->Dictionary:
	var waves:=scene._waves;var ship:=scene._ship;var manifest:=scene.expert_stage_manifest()
	var primary:=scene.control_action(&"primary_fire");var untouched:Dictionary=scene._core_record_probe_store.profile.duplicate(true)
	scene.run.primary_tier=tier
	var peak:=tier;var last_wave:=-1;var quiet_ticks:=0;var max_quiet:=0;var extra_quiet:=0;var max_extra:=0
	var gates:={};var kills:={};var exits:={};var contacts:Array[Dictionary]=[]
	var guides:={};var emissions:Array[Array]=[];var samples:={};var boss_emissions:Array[Array]=[];var boss_samples:={}
	var support_tail:Array[BendX12]=[];var boss_tail:Array[BendX12]=[]
	var boss_hooked:=false;var support_persist:=false;var boss_persist:=false;var last_boss_late:=0
	var rail_ticks:={};var reached_shift:=false;var shift_tick:=-1.0
	var bad_tail:=false;var controlled:=false;var actual_hit:=false;var hit_rank:=[-1,-1]
	var on_damage:=func(row:Dictionary):contacts.append(row.duplicate(true))
	var on_curve:=func(curve:BendX12):
		check(guides.has(curve) and guides[curve]==curve.preview(),"Actual announced curve object and path committed unmodified")
		emissions.append([waves.wave_index,curve.mirrored,snappedf(scene.run.elapsed_time-waves._wave_started_at,0.001)])
		if waves.wave_index==5 and curve.mirrored==(manifest.choice=="right_first"):support_tail.append(curve)
	var on_kill:=func(wave:int,id:StringName,_pos:Vector2):
		if wave>=5:kills[String(id)]=snappedf(scene.run.elapsed_time-waves._wave_started_at,0.001)
	var on_exit:=func(wave:int,id:StringName,_pos:Vector2):
		if wave>=5:exits[String(id)]=snappedf(scene.run.elapsed_time-waves._wave_started_at,0.001)
	scene.run.core_damage_accepted.connect(on_damage);waves.curve_launched.connect(on_curve);waves.authored_enemy_defeated.connect(on_kill);waves.authored_enemy_exited.connect(on_exit)
	for tick in 45000:
		if not scene.run.is_alive() or (scene._terminal!=null and scene._terminal.outcome!=Terminal.Outcome.FIGHTING):break
		var wave:int=waves.wave_index;var age:float=scene.run.elapsed_time-waves._wave_started_at
		if wave!=last_wave:
			if last_wave>=0 and not scene._bolts.is_empty():bad_tail=true
			last_wave=wave;gates[str(wave)]=snappedf(scene.run.elapsed_time,0.001)
		var target:=360.0;var fire:=false
		var cue:BendX12=waves.warning_curve
		if wave<7:
			if wave in [1,2,3,5]:
				var cost:=INF
				for enemy in waves.live_enemies:
					if not waves.can_damage(enemy):continue
					var travel:=0.0 if scene._cannon.module_id=="threadbeam" else maxf(0.0,ship.position.y-enemy.position.y)/(465.0 if scene._cannon.module_id=="plasma_spreader" else 800.0)
					var future:Vector2=enemy.route.position_at(scene.run.elapsed_time-enemy.started_at+travel)
					var distance:=absf(ship.position.x-future.x)
					if distance<cost:cost=distance;target=aimed(scene,future)
				fire=cost<INF
			var nearest:=INF
			for item in scene._range._pickups:
				if item.position.y<ship.position.y-235.0 or item.position.y>ship.position.y+30.0:continue
				var useful:bool=(item.kind==Run.Pickup.WEAPON and scene.run.primary_tier<15) or (item.kind==Run.Pickup.SHIELD and scene.run.passive_shields<3) or (item.kind==Run.Pickup.MISSILE and scene.run.missile_charges<scene.run.missile_capacity)
				if useful and absf(ship.position.x-item.position.x)<nearest:nearest=absf(ship.position.x-item.position.x);target=item.position.x
			if wave==5:
				var lens:=_by_id(waves,&"x12_support_lens")
				if lens!=null:
					target=aimed(scene,lens.position)
					var late_fire:=2.1 if scene._cannon.module_id=="plasma_spreader" else 2.8
					fire=(choice=="interrupt" or age>=late_fire) and absf(target-ship.position.x)<20.0
				elif kills.has("x12_support_lens"):
					if scene._bolts.any(func(b):return b.curve in support_tail):support_persist=true
			if wave==6:
				var shift_rail=scene.encounter.waves[6].rails[0]
				var first:float=shift_rail.escape_x
				var other:=720.0-first
				if intentional_curve and not controlled:
					scene.run.passive_shields=0;scene.run.invulnerability_remaining=0;hit_rank[0]=scene.run.primary_tier;controlled=true
				if intentional_curve and not actual_hit and contacts.any(func(r):return String(r.cause)=="Curved shot" and r.source==Run.ContactSource.BOLT):
					actual_hit=true;hit_rank[1]=scene.run.primary_tier
				target=first if age<=2.65 or (intentional_curve and not actual_hit) else other
				fire=false
				if age>2.65 and absf(ship.position.x-other)<12 and not reached_shift:reached_shift=true;shift_tick=age
			var rail:=waves.current_rail()
			if rail!=null:
				var key:=str(wave)
				if not rail_ticks.has(key):rail_ticks[key]={"active":0,"safe":0}
				target=rail.escape_x
				if waves.rail_active(rail):
					rail_ticks[key].active+=1
					var left:=minf(ship.position.x,scene._previous_ship_position.x)-Vanguard.CONTACT_RADIUS;var right:=maxf(ship.position.x,scene._previous_ship_position.x)+Vanguard.CONTACT_RADIUS
					if right<rail.left or left>rail.right:rail_ticks[key].safe+=1
			if not (intentional_curve and wave==6 and not actual_hit):target=curve_safe_target(scene,target)
			var threats:=int(not scene._bolts.is_empty() or cue!=null or rail!=null)
			for enemy in waves.live_enemies:
				if enemy.position.y>=0.0 and enemy.position.y<=ship.position.y:threats+=1
			if threats==0:
				quiet_ticks+=1;max_quiet=maxi(max_quiet,quiet_ticks)
				if wave>=5:extra_quiet+=1;max_extra=maxi(max_extra,extra_quiet)
			else:quiet_ticks=0;extra_quiet=0
		elif scene._terminal!=null:
			var boss:=scene._terminal as HorizonWarden
			cue=boss.preview
			if not boss_hooked:
				boss_hooked=true
				boss.curve_launched.connect(func(curve:BendX12):
					check(guides.has(curve) and guides[curve]==curve.preview(),"Actual moving support preview freezes exactly at commit")
					boss_emissions.append([String(curve.emitter_id),curve.mirrored,str(curve.position_at(0))])
					if curve.emitter_id==&"warden_support":boss_tail.append(curve))
			if boss.late_interrupts>last_boss_late and scene._bolts.any(func(b):return b.curve in boss_tail):boss_persist=true
			last_boss_late=boss.late_interrupts
			var aim_part:=0
			if boss.hp[1]>0 and boss.phase in [HorizonWarden.Phase.SUPPORT,HorizonWarden.Phase.INDEPENDENT,HorizonWarden.Phase.TRANSIT]:aim_part=1
			elif choice=="interrupt" and boss.hp[2]>0 and boss.phase==HorizonWarden.Phase.OPEN:aim_part=2
			var at:=boss.target_center(aim_part);var travel:=0.0 if scene._cannon.module_id=="threadbeam" else maxf(0.0,ship.position.y-at.y)/(480.0 if scene._cannon.module_id=="plasma_spreader" else 800.0)
			if aim_part==1 and boss.phase==HorizonWarden.Phase.SUPPORT:
				at.x=lerpf(180.0,250.0,clampf((boss.elapsed+travel)/0.9,0.0,1.0))
				if boss.side==1:at.x=720.0-at.x
			elif aim_part==0 and boss.phase==HorizonWarden.Phase.OPEN:
				at.x+=54.0*minf(travel,maxf(0.0,boss._window()-boss.elapsed))/boss._window()*(1.0 if boss.side==0 else -1.0)
			target=aimed(scene,at)
			if boss.exposed(aim_part):
				fire=absf(target-ship.position.x)<24.0
				if aim_part==1 and boss.phase==HorizonWarden.Phase.SUPPORT and choice=="cross":fire=false
			elif aim_part==0 and scene._cannon.module_id in ["plasma_spreader","crossline_cannon","flare_cannon"] and boss.seconds_until_open()<=travel+0.06:
				fire=absf(target-ship.position.x)<24.0
			target=curve_safe_target(scene,target)
		if cue!=null:guides[cue]=cue.preview()
		if fire:Input.action_press(primary)
		else:Input.action_release(primary)
		steer(scene,target,mouse);scene._physics_process(STEP)
		for bolt in scene._bolts:
			if bolt.curve==null:continue
			var sample:=roundi(bolt.age/STEP)
			if sample in [30,60,89]:
				check(guides.has(bolt.curve) and bolt.position.distance_to(guides[bolt.curve][sample])<0.02,"Actual live curve remains on committed path")
				var key:="%d:%s:%d"%[wave,str(bolt.curve.mirrored),sample]
				if wave>=7:boss_samples[key]=true
				elif wave>=5:samples[key]=true
		peak=maxi(peak,scene.run.primary_tier)
	for action in [primary,&"steer_left",&"steer_right"]:Input.action_release(action)
	scene.run.core_damage_accepted.disconnect(on_damage);waves.curve_launched.disconnect(on_curve);waves.authored_enemy_defeated.disconnect(on_kill);waves.authored_enemy_exited.disconnect(on_exit)
	var boss:=scene._terminal as HorizonWarden
	var complete:=boss!=null and boss.outcome==Terminal.Outcome.VICTORY and waves.budget.ended and not waves.budget.failed
	var receipt:Dictionary=scene._expert_foundation.stage_receipt()
	var trace:Array=scene._manifest_recovery.trace;var tokens:={};var unique:={}
	for slot in ColonyRecovery.HORIZON_SLOTS+ColonyRecovery.EXPERT_HORIZON_EXTRA:tokens[slot[0]]=slot
	for item in trace:
		check(tokens.has(item.id),"Actual exact Horizon adaptive source")
		if item.has("outcome"):
			check(not unique.has(item.id),"No duplicate slot");unique[item.id]=true
			if item.sample>=0:check(item.sample==Drop.sample_uint32(scene.expert_foundation_attempt().seed.loot,item.id),"Actual independent keyed adaptive rate")
	var timed:=trace.filter(func(r):return r.id==&"horizon.flyby.timed" and r.get("proof")==&"timed" and r.has("outcome"))
	var row:={"choice":choice,"shape":manifest.choice,"base_shape":manifest.base.choice,"entry":tier,"mouse":mouse,"primary":scene._cannon.module_id,"broad_comparison_hold":scene._cannon.module_id=="plasma_spreader","finish":scene.run.primary_tier,"peak_tier":peak,"seconds":snappedf(scene.run.elapsed_time,0.001),"gates":gates,"quiet_seconds":snappedf(max_quiet*STEP,0.001),"extra_quiet_seconds":snappedf(max_extra*STEP,0.001),"kills":kills,"exits":exits,"emissions":emissions,"samples":samples,"boss_emissions":boss_emissions,"boss_samples":boss_samples,"support_persist":support_persist,"boss_persist":boss_persist,"rail_ticks":rail_ticks,"reached_shift":reached_shift,"shift_tick":snappedf(shift_tick,0.001),"intentional_curve":intentional_curve,"actual_curve_hit":actual_hit,"hit_rank":hit_rank,"bad_tail":bad_tail,"contacts":contacts.size(),"boss":boss.proof() if boss else {},"timed_offer":timed.size(),"offered":trace.filter(func(r):return r.get("outcome")==Drop.Outcome.OFFERED).size(),"collected":trace.filter(func(r):return r.get("removed")==&"collected").size(),"extra_events":trace.filter(func(r):return String(r.id).begins_with("expert.")),"complete":complete,"accepted":scene.expert_diagnostic_completed(),"banked":scene._victory_saved,"resolved_q":waves.budget.resolved_q,"seed_root":scene.expert_foundation_attempt().seed.root}
	print("X12 trace ",JSON.stringify(row))
	check(complete and row.accepted and not row.banked and row.resolved_q==174 and receipt.core.route==Fit.HORIZON and not receipt.public_eligible and scene._core_record_probe_store.profile==untouched and not row.bad_tail,"Actual local X12 complete without public bank or skipped committed tail")
	check(rail_ticks.size()==2 and rail_ticks.values().all(func(r):return r.active>0 and r.active==r.safe) and row.timed_offer==1,"Actual both full legal rails and original timed Flyby slot")
	check(row.extra_quiet_seconds<=3.0 and row.samples.size()>0 and row.boss_samples.size()>0,"Actual new pressure and live curve geometry")
	var support_count:=emissions.filter(func(e):return e[0]==5).size()
	if choice=="interrupt":
		check(support_count==1 and row.kills.has("x12_support_lens") and row.boss.early_interrupts>0 and row.boss.independent_curves>0 and row.boss.regulator_destroyed,"Actual early cancellation, independent curve and regulator opening")
	elif not row.broad_comparison_hold:check(support_count==2 and row.support_persist and row.boss.late_interrupts>0 and row.boss_persist,"Actual late support loss leaves immutable committed curve")
	else:check(support_count>=1 and row.boss.independent_curves>=1,"Actual broad comparison crosses independent curve; late role is separately measured")
	if intentional_curve:check(row.actual_curve_hit and row.hit_rank==[15,14],"Actual curve contact at old safe band removes one rank")
	else:
		check(row.reached_shift and row.shift_tick<4.9,"Actual rail-to-opposite-band shift before curve landing")
		if row.primary=="pulse_cannon":check(row.contacts==0,"Actual starter no accepted contact")
	if complete:check(scene._core_record_probe_store.bank_expert_foundation(receipt,scene._expert_foundation)==ERR_INVALID_DATA,"No persistent local stage bank")
	return row


func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	var prior_roots:=stage_roots();var colony_roots:=foundry_roots();var crimson_shapes:=crimson_roots();var hive_shapes:=expert_hive_roots();var roots:=expert_horizon_roots()
	var store:=fresh("user://c16-probe/x12-auth.save");var auth:=await normal_warden_chain(store)
	if auth==null:quit(1);return
	var prior:=Fit.inspect(store,Fit.ROUTE,Fit.current_draft(store),true)
	var colony:=Fit.inspect(store,Fit.COLONY,Fit.current_draft(store),true)
	var crimson:=Fit.inspect(store,Fit.CRIMSON,Fit.current_draft(store),true)
	var hive:=Fit.inspect(store,Fit.HIVE,Fit.current_draft(store),true)
	var selected:=Fit.inspect(store,Fit.HORIZON,Fit.current_draft(store),true)
	check(prior.ok and colony.ok and crimson.ok and hive.ok and selected.ok,"Actual guarded fitting across five Expert stages")
	var normal_scene:=current_scene as Sortie
	normal_scene.set_physics_process(false);normal_scene._ship.set_physics_process(false)
	if normal_scene._core_bindings!=null:normal_scene._core_bindings.release();normal_scene._core_bindings=null
	for tier in [1,14,15]:
		for mouse in [false,true]:
			for choice in ["interrupt","cross"]:
				var scene:=await mount_horizon_warden(store,auth,prior.fit,colony.fit,crimson.fit,hive.fit,selected.fit,prior_roots.left_first,colony_roots.left_first,crimson_shapes.left_first,hive_shapes.left_first,roots["right_first" if mouse else "left_first"],mouse)
				if scene==null:quit(1);return
				expert_horizon_rows.append(guide_horizon_warden(scene,mouse,tier,choice));scene.queue_free();await process_frame
	for module in ["warden_plasma_cannon","plasma_spreader"]:
		var draft:=Fit.current_draft(store);draft.gear.primary=module;draft.gear.utility="engine_accelerator";draft.secondary_path="A";draft.utility_path="A"
		var chosen:=Fit.inspect(store,Fit.HORIZON,draft,true)
		check(chosen.ok,"Actual owned heavy/broad Horizon fit")
		if not chosen.ok:continue
		for mouse in [false,true]:
			var scene:=await mount_horizon_warden(store,auth,prior.fit,colony.fit,crimson.fit,hive.fit,chosen.fit,prior_roots.left_first,colony_roots.left_first,crimson_shapes.left_first,hive_shapes.left_first,roots["right_first" if mouse else "left_first"],mouse)
			if scene==null:quit(1);return
			expert_horizon_rows.append(guide_horizon_warden(scene,mouse,15,"cross"));scene.queue_free();await process_frame
	var hit_scene:=await mount_horizon_warden(store,auth,prior.fit,colony.fit,crimson.fit,hive.fit,selected.fit,prior_roots.left_first,colony_roots.left_first,crimson_shapes.left_first,hive_shapes.left_first,roots.left_first,false)
	if hit_scene==null:quit(1);return
	expert_horizon_rows.append(guide_horizon_warden(hit_scene,false,15,"cross",true));hit_scene.queue_free();await process_frame
	var failed:=await mount_horizon_warden(store,auth,prior.fit,colony.fit,crimson.fit,hive.fit,selected.fit,prior_roots.left_first,colony_roots.left_first,crimson_shapes.left_first,hive_shapes.left_first,roots.left_first,false)
	if failed==null:quit(1);return
	var prior_chain:Array=failed._expert_foundation._prior_stages
	var old_attempt:=failed.expert_foundation_attempt()
	failed.run.primary_tier=1;failed.run.passive_shields=0;failed.run.invulnerability_remaining=0
	failed._launch_terminal_bolt(failed._ship.position,Vector2.DOWN);failed._physics_process(STEP)
	check(not failed.run.is_alive() and failed._waves.budget.failed and failed._expert_foundation.stage_receipt().is_empty(),"Actual fatal X12 cannot mint local result")
	failed.get_node("%RetryButton").pressed.emit();await quiet(failed)
	var next_attempt:=failed.expert_foundation_attempt()
	check(next_attempt.origin==old_attempt.origin and next_attempt.revision==4 and next_attempt.receipt!=old_attempt.receipt and next_attempt.seed.enemy!=old_attempt.seed.enemy and next_attempt.seed.loot!=old_attempt.seed.loot and failed.run.primary_tier==ColonyRecovery.EXPERT_HORIZON_ENTRY and failed.run.passive_shields==0 and is_same(prior_chain,failed._expert_foundation._prior_stages) and XHorizon.verify(failed.expert_stage_manifest()),"Actual Retry fresh independent seeds and exact four-stage prefix")
	failed.queue_free();await process_frame
	check(live.profile==untouched,"No public profile mutation")
	normal_scene.queue_free();await process_frame;store.free()
	print("X12 actual stages ",JSON.stringify(expert_horizon_rows))
	print("X12 Expert Horizon stage rows=",expert_horizon_rows.size()," failures=",failures)
	quit(int(failures>0))
