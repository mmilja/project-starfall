extends "x12_expert_horizon_stage_smoke.gd"

const ArmadaStage:=preload("res://profile/expert_armada_session.gd")
const XArmada:=preload("res://combat/pressure/expert_armada_library.gd")
const Admiral:=preload("res://combat/expert_armada_admiral.gd")
var expert_armada_rows:Array[Dictionary]=[]


func expert_armada_roots()->Dictionary:
	var roots:={};var shapes:={}
	for i in 128:
		var root_id:="%032x"%(5000+i);var seed:=Seed.derive(root_id,Seed.EXPERT)
		var m:=XArmada.compile("%016x"%seed.enemy)
		check(m.ok and XArmada.verify(m) and m.total_q==180 and m.receipts[1].start_q==19 and m.receipts[2].start_q==62 and m.receipts[3].debit_q==52 and m.receipts[4].debit_q==35,"Exact C30 source prefix and reserved possible call")
		if not m.ok:return {}
		shapes[m.base.choice+"/"+m.choice]=true
		var match_shape:bool=(m.choice=="left_first" and m.base.choice=="original") or (m.choice=="right_first" and m.base.choice=="mirror")
		if match_shape and not roots.has(m.choice):roots[m.choice]=root_id
		if i>=31 and roots.size()==2 and shapes.size()==4:break
	check(roots.size()==2 and shapes.size()==4,"Actual four combined original/mirror plans")
	var valid:=XArmada.compile("%016x"%0);var altered:=valid.duplicate()
	var changed:CombatEncounter=valid.encounter.duplicate(false);changed.waves=valid.encounter.waves.duplicate()
	var wave:=changed.waves[3].duplicate(false) as WaveDefinition;wave.spawns=wave.spawns.duplicate()
	var actor:=wave.spawns[1].duplicate(false) as SpawnEvent;actor.reinforcement_ids=[];wave.spawns[1]=actor;changed.waves[3]=wave;altered.encounter=changed;altered.make_read_only()
	check(not XArmada.verify(altered) and not XArmada.Catalog.new(changed,XArmada.Field.CLASSIC).errors.is_empty(),"Forged reserve pair denied")
	return roots


func mount_admiral(store:Node,auth:Session,prior_fit:Dictionary,colony_fit:Dictionary,crimson_fit:Dictionary,hive_fit:Dictionary,horizon_fit:Dictionary,fit:Dictionary,prior_root:String,colony_root:String,crimson_root:String,hive_root:String,horizon_root:String,root_id:String,mouse:bool)->Sortie:
	var previous:=await mount_horizon_warden(store,auth,prior_fit,colony_fit,crimson_fit,hive_fit,horizon_fit,prior_root,colony_root,crimson_root,hive_root,horizon_root,mouse)
	if previous==null:return null
	check(ArmadaStage.from_previous(store,previous._expert_foundation,previous,fit,root_id)==null,"Incomplete X12 cannot authorize X13")
	var prev:=guide_horizon_warden(previous,mouse,ColonyRecovery.EXPERT_HORIZON_ENTRY,"interrupt")
	if not prev.accepted:return null
	var previous_session:Stage=previous._expert_foundation
	var prior_receipt:=previous_session.stage_receipt()
	check(prior_receipt.is_read_only() and prior_receipt.core.route==Fit.HORIZON and prior_receipt.resolved_q==174,"Actual X12 prerequisite receipt")
	var session:=ArmadaStage.from_previous(store,previous_session,previous,fit,root_id) as ArmadaStage
	if session==null:
		check(false,"Actual same-store stage continuation denied");return null
	check(ArmadaStage.from_previous(store,previous_session,previous,fit,root_id)==null,"Consumed actual precursor cannot authorize twice")
	var previous_origin:=previous_session.origin()
	if previous._core_bindings!=null:previous._core_bindings.release();previous._core_bindings=null
	previous.queue_free();await process_frame
	var scene:=Fit.scene_for(fit).instantiate() as Sortie
	scene.sector_id=Fit.ARMADA;scene.encounter=XArmada.Source
	check(scene.configure_expert_stage_control(store,session,fit),"Actual guarded final expanded stage bound")
	for audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stream=null
	root.add_child(scene);await quiet(scene)
	var manifest:=scene.expert_stage_manifest();var attempt:=scene.expert_foundation_attempt()
	check(XArmada.verify(manifest) and scene.run.primary_tier==ColonyRecovery.EXPERT_ARMADA_ENTRY and scene.run.primary_tier_cap==15 and scene.run.passive_shields==0 and scene._manifest_recovery!=null and scene._ledger!=null and attempt.origin==previous_origin and attempt.revision==5 and session._prior_stages.size()==5 and is_same(session._prior_stages[4],prior_receipt),"Actual final reset and exact five-stage prefix")
	return scene


func guide_admiral(scene:Sortie,mouse:bool,tier:int,choice:String,intentional_heavy:=false,journey_flow:=false)->Dictionary:
	var waves:=scene._waves;var ship:=scene._ship;var manifest:=scene.expert_stage_manifest()
	var primary:=scene.control_action(&"primary_fire");var untouched:Dictionary=scene._core_record_probe_store.profile.duplicate(true)
	scene.run.primary_tier=tier
	var peak:=tier;var last_wave:=-1;var quiet_ticks:=0;var max_quiet:=0;var extra_quiet:=0;var max_extra:=0;var gates:={};var kills:={};var exits:={};var contacts:Array[Dictionary]=[]
	var guard_hits:Array[Dictionary]=[];var courier_priority:=false;var pair_seen:={};var pair_bolts:={};var plate_open_ticks:=0;var required_seen:=false;var pair_key:={}
	var heavy_bolts:={};var heavy_lanes:={};var rail_ticks:={};var rail_entry:={};var boss_bolts:={};var boss_persist:=false;var boss_late:=0;var flank_damage:=0
	var boss_hooked:=false;var bad_tail:=false;var deliberate_started:=false;var deliberate_hit:=false;var hit_rank:=[-1,-1];var original_curve_samples:={};var guides:={}
	var on_damage:=func(row:Dictionary):contacts.append(row.duplicate(true))
	var on_hit:=func(wave:int,id:StringName,_serial:int):
		if wave==3 and id==&"x13_guard_cargo":
			var guard:=_by_id(waves,id)
			if guard!=null:guard_hits.append({"age":snappedf(scene.run.elapsed_time-waves._wave_started_at,0.001),"open":guard.plate_normal.is_zero_approx(),"ship_x":snappedf(ship.position.x,0.001)})
	var on_priority:=func(wave_id:StringName,id:StringName,before:bool):
		if wave_id==XArmada.PRIORITY and id==&"x13_priority_courier":pair_key["courier_before"]=before
	var on_kill:=func(wave:int,id:StringName,_pos:Vector2):
		if wave>=3:kills[String(id)]=snappedf(scene.run.elapsed_time-waves._wave_started_at,0.001)
	var on_exit:=func(wave:int,id:StringName,_pos:Vector2):
		if wave>=3:exits[String(id)]=snappedf(scene.run.elapsed_time-waves._wave_started_at,0.001)
	var on_curve:=func(curve:BendX12):
		check(guides.has(curve) and guides[curve]==curve.preview(),"Actual original committed Armada curve unchanged")
	scene.run.core_damage_accepted.connect(on_damage);waves.authored_enemy_hit.connect(on_hit);waves.priority_defeated.connect(on_priority);waves.authored_enemy_defeated.connect(on_kill);waves.authored_enemy_exited.connect(on_exit);waves.curve_launched.connect(on_curve)
	for tick in 45000:
		if not scene.run.is_alive() or (scene._terminal!=null and scene._terminal.outcome!=Terminal.Outcome.FIGHTING):break
		var wave:int=waves.wave_index;var age:float=scene.run.elapsed_time-waves._wave_started_at
		if wave!=last_wave:
			if last_wave>=0 and not scene._bolts.is_empty():bad_tail=true
			last_wave=wave;gates[str(wave)]=snappedf(scene.run.elapsed_time,0.001)
		var target:=360.0;var fire:=false
		var cue:BendX12=waves.warning_curve
		if wave<5:
			if wave==0:
				target=280.0 if manifest.base.choice=="original" else 440.0
				for enemy in waves.live_enemies:
					if enemy.visibility>=1.0 and waves.can_damage(enemy) and age>=2.0:
						target=aimed(scene,enemy.position);fire=true
			elif wave==1:
				var ordered:=[&"outer_signal",&"beacon_bastion",&"outer_first",&"outer_second"]
				for id in ordered:
					var enemy:=_by_id(waves,id)
					if enemy==null or enemy.withdrawing():continue
					target=aimed(scene,enemy.position);fire=waves.can_damage(enemy) and absf(ship.position.x-target)<24.0
					break
			elif wave==2:
				var lens:=_by_id(waves,&"west_lens")
				if lens!=null and age>3.75:
					target=aimed(scene,lens.position);fire=absf(ship.position.x-target)<24.0
			elif wave==3:
				var guard:=_by_id(waves,&"x13_guard_cargo");var courier:=_by_id(waves,&"x13_priority_courier")
				if guard!=null:
					required_seen=required_seen or guard.required
					if guard.plate_normal.is_zero_approx():plate_open_ticks+=1
				for enemy in waves.live_enemies:
					if enemy.spawn.id in [&"x13_reinforcement_first",&"x13_reinforcement_second"]:
						pair_seen[String(enemy.spawn.id)]=enemy.ambush.side
				for bolt in scene._bolts:
					if bolt.curve==null:pair_bolts[str(bolt.serial)]=true
				if choice=="interrupt" and not kills.has("x13_priority_courier") and age<3.5:
					if courier!=null:
						var travel:=maxf(0.0,ship.position.y-courier.position.y)/(480.0 if scene._cannon.module_id=="plasma_spreader" else 800.0)
						target=aimed(scene,courier.route.position_at(scene.run.elapsed_time-courier.started_at+travel));fire=absf(ship.position.x-target)<22.0
					else:target=210.0 if manifest.choice=="right_first" else 510.0;fire=false
				elif guard!=null:
					var x:=guard.position.x-(signf(guard.plate_normal.x)*15.0 if not guard.plate_normal.is_zero_approx() else 0.0)
					target=x;fire=absf(ship.position.x-target)<20.0
				elif courier!=null:
					target=aimed(scene,courier.position);fire=age>=3.55 and absf(ship.position.x-target)<24.0
				elif not pair_seen.is_empty() and age<7.7:
					fire=false;target=360.0
				else:
					for enemy in waves.live_enemies:
						if waves.can_damage(enemy):target=aimed(scene,enemy.position);fire=true;break
				# A committed cross path keeps the two paired threats alive
				# until actual first attack eligibility, not just marker spawn.
				if choice=="cross" and age>=4.1 and age<7.7 and guard==null:fire=false;target=360.0
			elif wave==4:
				var first:=_by_id(waves,&"x13_pivot_first")
				var second:=_by_id(waves,&"x13_pivot_second")
				for actor in [first,second]:
					if actor!=null and actor.core_open_until>scene.run.elapsed_time:heavy_lanes[String(actor.spawn.id)]=true
				for bolt in scene._bolts:
					if not bolt.shieldable:heavy_bolts[str(bolt.serial)]=true
				for actor in [first,second]:
					if actor!=null:
						target=aimed(scene,actor.position);fire=waves.can_damage(actor) and absf(target-ship.position.x)<22.0;break
				if intentional_heavy:
					if not deliberate_started:
						scene.run.passive_shields=0;scene.run.invulnerability_remaining=0;hit_rank[0]=scene.run.primary_tier;deliberate_started=true
					if not deliberate_hit and age>5.2 and contacts.any(func(r):return r.source==Run.ContactSource.BOLT and String(r.cause)=="Unblockable shot"):
						deliberate_hit=true;hit_rank[1]=scene.run.primary_tier
					if not deliberate_hit and age>=4.8 and second!=null:target=second.position.x;fire=false
			var nearest:=INF
			for item in scene._range._pickups:
				if item.position.y<ship.position.y-235.0 or item.position.y>ship.position.y+30.0:continue
				var useful:bool=(item.kind==Run.Pickup.WEAPON and scene.run.primary_tier<15) or (item.kind==Run.Pickup.SHIELD and scene.run.passive_shields<3) or (item.kind==Run.Pickup.MISSILE and scene.run.missile_charges<scene.run.missile_capacity)
				if useful and absf(ship.position.x-item.position.x)<nearest:nearest=absf(ship.position.x-item.position.x);target=item.position.x
			var rail:=waves.current_rail()
			if rail!=null:
				var key:=str(wave)
				if not rail_ticks.has(key):rail_ticks[key]={"active":0,"safe":0};rail_entry[key]=snappedf(ship.position.x,0.001)
				target=rail.escape_x
				if waves.rail_active(rail):
					rail_ticks[key].active+=1
					var left:=minf(ship.position.x,scene._previous_ship_position.x)-Vanguard.CONTACT_RADIUS;var right:=maxf(ship.position.x,scene._previous_ship_position.x)+Vanguard.CONTACT_RADIUS
					if right<rail.left or left>rail.right:rail_ticks[key].safe+=1
			if intentional_heavy and wave==4 and age>=4.8 and not deliberate_hit:
				var late_actor:=_by_id(waves,&"x13_pivot_second")
				if late_actor!=null:target=late_actor.position.x;fire=false
			else:target=curve_safe_target(scene,target)
			var threats:=int(not scene._bolts.is_empty() or cue!=null or rail!=null)
			for enemy in waves.live_enemies:
				if enemy.visibility>=1.0 and enemy.position.y>=0.0 and enemy.position.y<=ship.position.y:threats+=1
			if threats==0:
				quiet_ticks+=1;max_quiet=maxi(max_quiet,quiet_ticks)
				if wave>=3:extra_quiet+=1;max_extra=maxi(max_extra,extra_quiet)
			else:quiet_ticks=0;extra_quiet=0
		elif scene._terminal!=null:
			var boss:=scene._terminal as Admiral
			if not boss_hooked:
				boss_hooked=true
				boss.actual_part_damage.connect(func(part:int,_destroyed:bool):
					if part==0 and boss.phase==Admiral.Phase.RELAY:pair_key["flank_hits"]=pair_key.get("flank_hits",0)+1)
			for bolt in scene._bolts:
				if not boss_bolts.has(str(bolt.serial)):boss_bolts[str(bolt.serial)]=snappedf(bolt.position.x,0.001)
				else:check(is_equal_approx(float(boss_bolts[str(bolt.serial)]),snappedf(bolt.position.x,0.001)),"Actual emitted command bolt immutable")
			if boss.late_interrupts>boss_late and not scene._bolts.is_empty():boss_persist=true
			boss_late=boss.late_interrupts
			var core:=boss.target_center(0);var travel:=maxf(0.0,ship.position.y-core.y)/(480.0 if scene._cannon.module_id=="plasma_spreader" else 800.0)
			if scene._cannon.module_id=="threadbeam":travel=0.0
			fire=false
			match boss.phase:
				Admiral.Phase.COMMAND:
					var part:=boss.side+1
					var at:=boss.target_center(part)
					at.x=lerpf(180.0,245.0,clampf((boss.elapsed+travel)/0.95,0.0,1.0))
					if boss.side==1:at.x=720.0-at.x
					target=aimed(scene,at)
					fire=boss.exposed(part) and (choice=="interrupt" or boss.elapsed>=1.0) and absf(target-ship.position.x)<22.0
				Admiral.Phase.RELAY:
					if boss._interrupted and choice=="interrupt":
						target=aimed(scene,core)
						fire=boss.elapsed>=0.12 and boss.elapsed<=0.42 and absf(target-ship.position.x)<22.0
					else:
						var part:=2-boss.side
						target=aimed(scene,boss.target_center(part))
						fire=boss.exposed(part) and boss.elapsed>=0.85 and absf(target-ship.position.x)<22.0
				Admiral.Phase.TRANSIT:
					target=aimed(scene,core)
					fire=scene._cannon.module_id in ["plasma_spreader","crossline_cannon","flare_cannon"] and boss.seconds_until_center()<=travel+0.06 and absf(target-ship.position.x)<24.0
				Admiral.Phase.OPEN:
					var next:=core+Vector2((48.0 if boss.side==0 else -48.0)*minf(travel,Admiral.CORE_WINDOW-boss.elapsed)/Admiral.CORE_WINDOW,0)
					target=aimed(scene,next);fire=absf(target-ship.position.x)<24.0
			target=safe_target(scene,target)
		if cue!=null:guides[cue]=cue.preview()
		if fire:Input.action_press(primary)
		else:Input.action_release(primary)
		steer(scene,target,mouse);scene._physics_process(STEP)
		for bolt in scene._bolts:
			if bolt.curve==null:continue
			var sample:=roundi(bolt.age/STEP)
			if sample in [30,60,89]:
				check(guides.has(bolt.curve) and bolt.position.distance_to(guides[bolt.curve][sample])<0.02,"Actual previous gate curve unchanged");original_curve_samples["%d:%d"%[wave,sample]]=true
		peak=maxi(peak,scene.run.primary_tier)
	for action in [primary,&"steer_left",&"steer_right"]:Input.action_release(action)
	scene.run.core_damage_accepted.disconnect(on_damage);waves.authored_enemy_hit.disconnect(on_hit);waves.priority_defeated.disconnect(on_priority);waves.authored_enemy_defeated.disconnect(on_kill);waves.authored_enemy_exited.disconnect(on_exit);waves.curve_launched.disconnect(on_curve)
	var boss:=scene._terminal as Admiral
	var complete:=boss!=null and boss.outcome==Terminal.Outcome.VICTORY and waves.budget.ended and not waves.budget.failed
	var receipt:Dictionary=scene._expert_foundation.stage_receipt()
	var trace:Array=scene._manifest_recovery.trace;var tokens:={};var unique:={}
	for slot in ColonyRecovery.ARMADA_SLOTS+ColonyRecovery.EXPERT_ARMADA_EXTRA:tokens[slot[0]]=slot
	for item in trace:
		check(tokens.has(item.id),"Actual exact Armada adaptive source")
		if item.has("outcome"):
			check(not unique.has(item.id),"No duplicate slot");unique[item.id]=true
			if item.sample>=0:check(item.sample==Drop.sample_uint32(scene.expert_foundation_attempt().seed.loot,item.id),"Actual independent keyed adaptive rate")
	var row:={"choice":choice,"shape":manifest.choice,"base_shape":manifest.base.choice,"entry":tier,"mouse":mouse,"primary":scene._cannon.module_id,"broad_comparison_hold":scene._cannon.module_id=="plasma_spreader","intentional_heavy":intentional_heavy,"actual_heavy_hit":deliberate_hit,"hit_rank":hit_rank,"finish":scene.run.primary_tier,"peak_tier":peak,"seconds":snappedf(scene.run.elapsed_time,0.001),"gates":gates,"quiet_seconds":snappedf(max_quiet*STEP,0.001),"extra_quiet_seconds":snappedf(max_extra*STEP,0.001),"kills":kills,"exits":exits,"guard_hits":guard_hits,"required_seen":required_seen,"plate_open_ticks":plate_open_ticks,"courier_before":pair_key.get("courier_before",false),"pair_seen":pair_seen,"pair_bolts":pair_bolts.size(),"pivot_heavy_bolts":heavy_bolts.size(),"pivot_lanes":heavy_lanes,"rail_ticks":rail_ticks,"rail_entry":rail_entry,"boss_bolts":boss_bolts.size(),"boss_persist":boss_persist,"flank_hits":pair_key.get("flank_hits",0),"original_curve_samples":original_curve_samples,"bad_tail":bad_tail,"contacts":contacts.size(),"boss":boss.proof() if boss else {},"offered":trace.filter(func(r):return r.get("outcome")==Drop.Outcome.OFFERED).size(),"collected":trace.filter(func(r):return r.get("removed")==&"collected").size(),"extra_events":trace.filter(func(r):return String(r.id).begins_with("expert.")),"complete":complete,"accepted":scene.expert_diagnostic_completed(),"banked":scene._victory_saved,"resolved_q":waves.budget.resolved_q,"seed_root":scene.expert_foundation_attempt().seed.root}
	print("X13 trace ",JSON.stringify(row))
	check(complete and row.accepted and not row.banked and row.resolved_q==180 and receipt.core.route==Fit.ARMADA and not receipt.public_eligible and scene._core_record_probe_store.profile==untouched and not row.bad_tail and scene._expert_foundation._prior_stages.size()==5,"Actual local final six-stage clear candidate with every same-origin predecessor")
	check(row.required_seen and row.kills.has("x13_guard_cargo") and not row.guard_hits.is_empty() and row.guard_hits.any(func(r):return not r.open),"Actual directional Guard required and actual flank hit through plate-side gap")
	check(row.pivot_lanes.size()==2 and row.pivot_heavy_bolts>=2 and rail_ticks.size()==2 and rail_ticks.values().all(func(r):return r.active>0 and r.active==r.safe) and row.extra_quiet_seconds<=3.0,"Actual alternating heavy origins, both full safe rails and pressure")
	if choice=="interrupt":
		check(row.courier_before and row.kills.get("x13_priority_courier",INF)<row.kills.get("x13_guard_cargo",INF) and row.pair_seen.is_empty() and row.boss.early_interrupts>0 and row.boss.flank_openings>0 and row.boss.relay_volleys>0 and row.flank_hits>0,"Actual early Courier and command interruption with independent relay and flank hits")
	elif not row.broad_comparison_hold:
		check(not row.courier_before and row.kills.get("x13_guard_cargo",INF)<row.kills.get("x13_priority_courier",INF) and row.pair_seen.size()==2 and row.pair_bolts>=4 and row.boss.command_volleys>0 and row.boss.relay_volleys>0 and row.boss.late_interrupts>0 and row.boss_persist,"Actual delayed called pair and committed command/relay bolts survive destruction")
	else:check(row.boss_bolts>0,"Actual separate broad comparison with real pressure")
	if intentional_heavy:check(row.actual_heavy_hit and row.hit_rank==[15,14],"Actual physical heavy bolt accepted one rank loss")
	if complete:
		check(scene._core_record_probe_store.bank_expert_foundation(receipt,scene._expert_foundation)==ERR_INVALID_DATA,"No persistent final stage-local bank")
		check(scene.get_node("%ResultTitle").text=="Armada Admiral defeated · Expert ending" and ("Exact result pending" in scene._final_score.text if journey_flow else "Six-stage Expert campaign clear candidate" in scene._final_score.text) and not scene.get_node("%NextSector").visible and scene.get_node("%SaveRetry").visible==journey_flow,"Distinct actual final ending only after exact authenticated clear")
	return row


## Preserve established GF03 semantics in the actual Core route too:
## a visual withdrawal does not itself count as a kill, but a real
## physical projectile may optionally hit the still-visible actor.
func verify_withdrawal_contact(root_id:String)->void:
	var store:=hive_store("user://c16-probe/x13-withdrawal-contact.save")
	var scene:=mount_hive(store,root_id)
	if scene==null:return
	await quiet(scene)
	var primary:=scene.control_action(&"primary_fire")
	for tick in 5000:
		if scene._waves.wave_index==1:break
		var target:=360.0
		for enemy in scene._waves.live_enemies:
			if scene._waves.can_damage(enemy) and not enemy.withdrawing():target=enemy.position.x;break
		Input.action_press(primary);steer(scene,target,false);scene._physics_process(STEP)
	Input.action_release(primary)
	check(scene._waves.wave_index==1,"Actual live Core Split Brood reached")
	# Fresh real first group, before any optional departure. Direct
	# projectile contact resolver is used for this controlled check only.
	var signal_actor:=_by_id(scene._waves,&"left_signal")
	if signal_actor==null:scene._physics_process(STEP);signal_actor=_by_id(scene._waves,&"left_signal")
	if signal_actor==null:check(false,"Actual live left coordinator");scene.queue_free();await process_frame;store.free();return
	var origin:Vector2=signal_actor.position
	var score_before:int=scene.run.score
	check(scene._range.hit_target(origin+Vector2.DOWN*(signal_actor.radius+3.0),origin+Vector2.UP*(signal_actor.radius+3.0),signal_actor.health),"Actual coordinator physical kill")
	var escort:=_by_id(scene._waves,&"left_first")
	if escort==null:escort=_by_id(scene._waves,&"left_second")
	if escort==null:check(false,"Living visible withdrawal escort");scene.queue_free();await process_frame;store.free();return
	check(escort.withdrawing() and scene._waves.can_damage(escort) and scene.run.score>score_before,"Withdrawal itself is neither removal nor independent lethal reward")
	var normal_reward_count:=scene.run.pending_unlocks.size()
	var tokens_before:=scene._manifest_recovery.trace.size()
	var contact:=[]
	var matched_id:=escort.spawn.id
	var watcher:=func(_wave:int,id:StringName,serial:int):
		if id==matched_id and serial==escort.serial and escort.withdrawing():contact.append(serial)
	scene._waves.authored_enemy_hit.connect(watcher)
	var pos:=escort.position;var score_after:=scene.run.score
	var hit:=scene._range.hit_target(pos+Vector2.DOWN*(escort.radius+3.0),pos+Vector2.UP*(escort.radius+3.0),escort.health)
	scene._waves.authored_enemy_hit.disconnect(watcher)
	check(hit and contact.size()==1 and not scene._waves.live_enemies.has(escort) and scene.run.score>score_after and scene.run.pending_unlocks.size()==normal_reward_count and scene._manifest_recovery.trace.size()==tokens_before,"Actual optional lethal contact, not phantom withdrawal or extra permanent/adaptive payout")
	print("X13 withdrawal contact ",JSON.stringify({"actual_hit":hit,"accepted_hit":contact.size()==1,"no_extra_reward":scene.run.pending_unlocks.size()==normal_reward_count,"no_extra_token":scene._manifest_recovery.trace.size()==tokens_before}))
	scene.queue_free();await process_frame;store.free()


func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	var prior_roots:=stage_roots();var colony_roots:=foundry_roots();var crimson_shapes:=crimson_roots();var hive_shapes:=expert_hive_roots();var horizon_shapes:=expert_horizon_roots();var roots:=expert_armada_roots()
	var roots_hive:=hive_roots();await verify_withdrawal_contact(roots_hive.original)
	var store:=fresh("user://c16-probe/x13-auth.save");var auth:=await normal_warden_chain(store)
	if auth==null:quit(1);return
	var prior:=Fit.inspect(store,Fit.ROUTE,Fit.current_draft(store),true)
	var colony:=Fit.inspect(store,Fit.COLONY,Fit.current_draft(store),true)
	var crimson:=Fit.inspect(store,Fit.CRIMSON,Fit.current_draft(store),true)
	var hive:=Fit.inspect(store,Fit.HIVE,Fit.current_draft(store),true)
	var horizon:=Fit.inspect(store,Fit.HORIZON,Fit.current_draft(store),true)
	var selected:=Fit.inspect(store,Fit.ARMADA,Fit.current_draft(store),true)
	check(prior.ok and colony.ok and crimson.ok and hive.ok and horizon.ok and selected.ok,"Actual guarded fittings across six Expert stages")
	var normal_scene:=current_scene as Sortie
	normal_scene.set_physics_process(false);normal_scene._ship.set_physics_process(false)
	if normal_scene._core_bindings!=null:normal_scene._core_bindings.release();normal_scene._core_bindings=null
	for tier in [1,14,15]:
		for mouse in [false,true]:
			for choice in ["interrupt","cross"]:
				var scene:=await mount_admiral(store,auth,prior.fit,colony.fit,crimson.fit,hive.fit,horizon.fit,selected.fit,prior_roots.left_first,colony_roots.left_first,crimson_shapes.left_first,hive_shapes.left_first,horizon_shapes.left_first,roots["right_first" if mouse else "left_first"],mouse)
				if scene==null:quit(1);return
				expert_armada_rows.append(guide_admiral(scene,mouse,tier,choice));scene.queue_free();await process_frame
	for module in ["warden_plasma_cannon","plasma_spreader"]:
		var draft:=Fit.current_draft(store);draft.gear.primary=module;draft.gear.utility="engine_accelerator";draft.secondary_path="A";draft.utility_path="A"
		var chosen:=Fit.inspect(store,Fit.ARMADA,draft,true)
		check(chosen.ok,"Actual owned heavy/broad Armada fit")
		if not chosen.ok:continue
		for mouse in [false,true]:
			var scene:=await mount_admiral(store,auth,prior.fit,colony.fit,crimson.fit,hive.fit,horizon.fit,chosen.fit,prior_roots.left_first,colony_roots.left_first,crimson_shapes.left_first,hive_shapes.left_first,horizon_shapes.left_first,roots["right_first" if mouse else "left_first"],mouse)
			if scene==null:quit(1);return
			expert_armada_rows.append(guide_admiral(scene,mouse,15,"cross"));scene.queue_free();await process_frame
	var hit_scene:=await mount_admiral(store,auth,prior.fit,colony.fit,crimson.fit,hive.fit,horizon.fit,selected.fit,prior_roots.left_first,colony_roots.left_first,crimson_shapes.left_first,hive_shapes.left_first,horizon_shapes.left_first,roots.left_first,false)
	if hit_scene==null:quit(1);return
	expert_armada_rows.append(guide_admiral(hit_scene,false,15,"cross",true));hit_scene.queue_free();await process_frame
	var failed:=await mount_admiral(store,auth,prior.fit,colony.fit,crimson.fit,hive.fit,horizon.fit,selected.fit,prior_roots.left_first,colony_roots.left_first,crimson_shapes.left_first,hive_shapes.left_first,horizon_shapes.left_first,roots.left_first,false)
	if failed==null:quit(1);return
	var prior_chain:Array=failed._expert_foundation._prior_stages
	var old_attempt:=failed.expert_foundation_attempt()
	failed.run.primary_tier=1;failed.run.passive_shields=0;failed.run.invulnerability_remaining=0
	failed._launch_terminal_bolt(failed._ship.position,Vector2.DOWN);failed._physics_process(STEP)
	check(not failed.run.is_alive() and failed._waves.budget.failed and failed._expert_foundation.stage_receipt().is_empty(),"Actual fatal X13 cannot mint local result")
	failed.get_node("%RetryButton").pressed.emit();await quiet(failed)
	var next_attempt:=failed.expert_foundation_attempt()
	check(next_attempt.origin==old_attempt.origin and next_attempt.revision==5 and next_attempt.receipt!=old_attempt.receipt and next_attempt.seed.enemy!=old_attempt.seed.enemy and next_attempt.seed.loot!=old_attempt.seed.loot and failed.run.primary_tier==ColonyRecovery.EXPERT_ARMADA_ENTRY and failed.run.passive_shields==0 and is_same(prior_chain,failed._expert_foundation._prior_stages) and XArmada.verify(failed.expert_stage_manifest()),"Actual final Retry fresh independent seeds and exact five-stage prefix")
	failed.queue_free();await process_frame
	check(live.profile==untouched,"No public profile mutation")
	normal_scene.queue_free();await process_frame;store.free()
	print("X13 actual stages ",JSON.stringify(expert_armada_rows))
	print("X13 Expert Armada stage rows=",expert_armada_rows.size()," failures=",failures)
	quit(int(failures>0))
