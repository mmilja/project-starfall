extends "x10_expert_crimson_stage_smoke.gd"

const HiveStage:=preload("res://profile/expert_hive_session.gd")
const XHive:=preload("res://combat/pressure/expert_hive_library.gd")
const Sovereign:=preload("res://combat/expert_hive_sovereign.gd")
var expert_hive_rows:Array[Dictionary]=[]


func expert_hive_roots()->Dictionary:
	var shapes:={};var roots:={}
	for i in 128:
		var root_id:="%032x"%(3000+i)
		var seed:=Seed.derive(root_id,Seed.EXPERT)
		var m:=XHive.compile("%016x"%seed.enemy)
		check(m.ok and XHive.verify(m) and m.total_q==315 and m.receipts[2].start_q==89 and m.receipts[4].start_q==170 and m.receipts[5].debit_q==42 and m.receipts[6].debit_q==38,"Actual C28 prefix and new source price")
		if not m.ok:return {}
		shapes[m.base.choice+"/"+m.choice]=true
		var match_shape:bool=(m.choice=="left_first" and m.base.choice=="original") or (m.choice=="right_first" and m.base.choice=="mirror")
		if match_shape and not roots.has(m.choice):roots[m.choice]=root_id
		if i>=31 and roots.size()==2 and shapes.size()==4:break
	check(roots.size()==2 and shapes.size()==4,"All four exact original/mirrored stage shapes")
	var valid:=XHive.compile("%016x"%0)
	var altered:=valid.duplicate();var changed:CombatEncounter=valid.encounter.duplicate(false)
	changed.waves=valid.encounter.waves.duplicate()
	var wave:=changed.waves[5].duplicate(false) as WaveDefinition;wave.groups=wave.groups.duplicate()
	var group:=wave.groups[0].duplicate(false) as ConductorGroup
	group.withdraw_on_coordinator_loss=group.withdraw_on_coordinator_loss.duplicate();group.withdraw_on_coordinator_loss.append(&"x11_required_brood")
	wave.groups[0]=group;changed.waves[5]=wave;altered.encounter=changed;altered.make_read_only()
	check(not XHive.verify(altered) and not XHive.Catalog.new(changed,XHive.Field.CLASSIC).errors.is_empty(),"Required carrier cannot be forged into group withdrawal")
	return roots


func mount_sovereign(store:Node,auth:Session,prior_fit:Dictionary,colony_fit:Dictionary,crimson_fit:Dictionary,fit:Dictionary,prior_root:String,colony_root:String,crimson_root:String,root_id:String,mouse:bool)->Sortie:
	var previous:=await mount_marshal(store,auth,prior_fit,colony_fit,crimson_fit,prior_root,colony_root,crimson_root,mouse)
	if previous==null:return null
	check(HiveStage.from_previous(store,previous._expert_foundation,previous,fit,root_id)==null,"Incomplete X10 cannot authorize X11")
	var prev:=guide_marshal(previous,mouse,ColonyRecovery.EXPERT_CRIMSON_ENTRY,"interrupt")
	if not prev.accepted:return null
	var previous_session:Stage=previous._expert_foundation
	var prior_receipt:=previous_session.stage_receipt()
	check(prior_receipt.is_read_only() and prior_receipt.core.route==Fit.CRIMSON and prior_receipt.resolved_q==160,"Actual X10 prerequisite receipt")
	var session:=HiveStage.from_previous(store,previous_session,previous,fit,root_id) as HiveStage
	if session==null:
		check(false,"Actual same-store stage continuation denied");return null
	check(HiveStage.from_previous(store,previous_session,previous,fit,root_id)==null,"Consumed actual predecessor cannot authorize twice")
	var previous_origin:=previous_session.origin()
	if previous._core_bindings!=null:previous._core_bindings.release();previous._core_bindings=null
	previous.queue_free();await process_frame
	var scene:=Fit.scene_for(fit).instantiate() as Sortie
	scene.sector_id=Fit.HIVE;scene.encounter=XHive.Source
	check(scene.configure_expert_stage_control(store,session,fit),"Actual guarded stage S4 bound")
	for audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stream=null
	root.add_child(scene);await quiet(scene)
	var manifest:=scene.expert_stage_manifest();var attempt:=scene.expert_foundation_attempt()
	check(XHive.verify(manifest) and scene.run.primary_tier==ColonyRecovery.EXPERT_HIVE_ENTRY and scene.run.primary_tier_cap==15 and scene.run.passive_shields==0 and scene._manifest_recovery!=null and scene._ledger!=null and attempt.origin==previous_origin and attempt.revision==3 and session._prior_stages.size()==3 and is_same(session._prior_stages[2],prior_receipt),"Actual X11 fresh entry and exact preceding three-stage chain")
	return scene


func guide_sovereign(scene:Sortie,mouse:bool,tier:int,choice:String,intentional_low:=false,flank_strategy:=false,prefire_strategy:=false,flank_offset:=50.0,allow_timeout:=false)->Dictionary:
	var waves:=scene._waves;var ship:=scene._ship;var manifest:=scene.expert_stage_manifest()
	var primary:=scene.control_action(&"primary_fire");var untouched:Dictionary=scene._core_record_probe_store.profile.duplicate(true)
	scene.run.primary_tier=tier
	var peak:=tier;var last_wave:=-1;var quiet_ticks:=0;var max_quiet:=0;var extra_quiet:=0;var max_extra:=0
	var gates:={};var kills:={};var exits:={};var contacts:Array[Dictionary]=[]
	var linked:Array[Array]=[];var announcements:Array[Array]=[];var withdrawals:Array[Dictionary]=[];var committed:Array[int]=[]
	var carrier_safe:=false;var persisted:=false;var low_active:=0;var boss_persist:=false;var boss_late:=0;var boss_bolts:={}
	var bad_tail:=false;var deliberate_started:=false;var deliberate_hit:=false;var hit_rank:=[-1,-1]
	var phase_contacts:Array[Dictionary]=[]
	var on_damage:=func(row:Dictionary):
		contacts.append(row.duplicate(true));phase_contacts.append({"wave":waves.wave_index,"cause":row.cause})
	var on_announce:=func(id:StringName,time:float):
		if waves.wave_index>=5:announcements.append([waves.wave_index,String(id),snappedf(time-waves._wave_started_at,0.001)])
	var on_fired:=func(id:StringName,at:Vector2,time:float):
		if waves.wave_index>=5:linked.append([waves.wave_index,String(id),snappedf(time-waves._wave_started_at,0.001),snappedf(at.x,0.001)])
	var on_kill:=func(wave:int,id:StringName,_pos:Vector2):
		if wave<5:return
		kills[String(id)]=snappedf(scene.run.elapsed_time-waves._wave_started_at,0.001)
		if id in [&"x11_withdraw_signal",&"x11_stagger_signal"]:
			var own:Array[String]=[]
			for enemy in waves.live_enemies:
				if enemy.withdrawing():own.append(String(enemy.spawn.id))
			var carrier:=_by_id(waves,&"x11_required_brood")
			var retained:=carrier!=null and carrier.required and not carrier.withdrawing()
			var live_serials:Array[int]=[]
			for bolt in scene._bolts:
				if bolt.linked_at>=0.0:live_serials.append(bolt.serial)
			withdrawals.append({"source":String(id),"withdrawing":own,"required_retained":retained,"live_linked":live_serials})
	var on_exit:=func(wave:int,id:StringName,_pos:Vector2):
		if wave>=5:exits[String(id)]=snappedf(scene.run.elapsed_time-waves._wave_started_at,0.001)
	scene.run.core_damage_accepted.connect(on_damage);waves.linked_announced.connect(on_announce);waves.linked_fired.connect(on_fired);waves.authored_enemy_defeated.connect(on_kill);waves.authored_enemy_exited.connect(on_exit)
	for tick in 45000:
		if not scene.run.is_alive() or (scene._terminal!=null and scene._terminal.outcome!=Terminal.Outcome.FIGHTING):break
		var wave:int=waves.wave_index;var age:float=scene.run.elapsed_time-waves._wave_started_at
		if wave!=last_wave:
			if last_wave>=0 and not scene._bolts.is_empty():bad_tail=true
			last_wave=wave;gates[str(wave)]=snappedf(scene.run.elapsed_time,0.001)
		var target:=360.0;var fire:=true
		if wave<7:
			var cost:=INF
			for enemy in waves.live_enemies:
				if enemy.withdrawing() or not waves.can_damage(enemy):continue
				var travel:=0.0 if scene._cannon.module_id=="threadbeam" else maxf(0.0,ship.position.y-enemy.position.y)/(465.0 if scene._cannon.module_id=="plasma_spreader" else 800.0)
				var route_age:=scene.run.elapsed_time-enemy.started_at+travel
				var future:Vector2=enemy.route.position_at(route_age)
				if enemy.route.exits_on_completion and route_age>=enemy.route.travel_seconds:continue
				var distance:=absf(ship.position.x-future.x)-(900.0 if enemy.definition.id==&"signal" else 0.0)-(200.0 if enemy.required else 0.0)
				if distance<cost:cost=distance;target=aimed(scene,future)
			var nearest:=INF
			for item in scene._range._pickups:
				if item.position.y<ship.position.y-235.0 or item.position.y>ship.position.y+30.0:continue
				var useful:bool=(item.kind==Run.Pickup.WEAPON and scene.run.primary_tier<15) or (item.kind==Run.Pickup.SHIELD and scene.run.passive_shields<3) or (item.kind==Run.Pickup.MISSILE and scene.run.missile_charges<scene.run.missile_capacity)
				if useful and absf(ship.position.x-item.position.x)<nearest:nearest=absf(ship.position.x-item.position.x);target=item.position.x
			if wave==5:
				var coordinator:=_by_id(waves,&"x11_withdraw_signal")
				var carrier:=_by_id(waves,&"x11_required_brood")
				if coordinator!=null:
					target=aimed(scene,coordinator.position)
					var timing:=2.95 if scene._cannon.module_id=="plasma_spreader" else 3.5
					fire=(choice=="interrupt" or age>=timing) and absf(target-ship.position.x)<24.0
				elif carrier!=null:
					target=aimed(scene,carrier.position);fire=absf(target-ship.position.x)<25.0
					if carrier.required and not carrier.withdrawing():carrier_safe=true
				if not withdrawals.is_empty() and withdrawals[0].source=="x11_withdraw_signal":
					for bolt in scene._bolts:
						if bolt.serial in withdrawals[0].live_linked:persisted=true
			if wave==6:
				var sig2:=_by_id(waves,&"x11_stagger_signal")
				if age<3.7:fire=false;target=360.0
				elif sig2!=null:target=aimed(scene,sig2.position);fire=absf(target-ship.position.x)<24.0
				var needle:=_by_id(waves,&"x11_stagger_dive")
				if needle!=null and needle.position.y>790:
					target=360.0
					if needle.position.y>840 and scene.run.elapsed_time>=needle.started_at+needle.spawn.attack_at_seconds:low_active+=1
				if intentional_low:
					if not deliberate_started:
						scene.run.passive_shields=0;scene.run.invulnerability_remaining=0;hit_rank[0]=scene.run.primary_tier;deliberate_started=true
					if not deliberate_hit and contacts.any(func(r):return r.source==Run.ContactSource.DIVE):
						deliberate_hit=true;hit_rank[1]=scene.run.primary_tier
					if not deliberate_hit and needle!=null and age>=3.6:
						target=needle.position.x;fire=false
			target=safe_target(scene,target)
			var threats:=int(not scene._bolts.is_empty())
			for enemy in waves.live_enemies:
				if not enemy.withdrawing() and enemy.position.y>=0.0 and enemy.position.y<=ship.position.y:threats+=1
			if threats==0:
				quiet_ticks+=1;max_quiet=maxi(max_quiet,quiet_ticks)
				if wave>=5:extra_quiet+=1;max_extra=maxi(max_extra,extra_quiet)
			else:quiet_ticks=0;extra_quiet=0
		elif scene._terminal!=null:
			var boss:=scene._terminal as Sovereign
			var core:=boss.target_center(0)
			for bolt in scene._bolts:
				if not boss_bolts.has(str(bolt.serial)):boss_bolts[str(bolt.serial)]=snappedf(bolt.position.x,0.001)
				else:check(is_equal_approx(float(boss_bolts[str(bolt.serial)]),snappedf(bolt.position.x,0.001)),"Actual committed node bolt retains origin")
			if boss.late_interrupts>boss_late and not scene._bolts.is_empty():boss_persist=true
			boss_late=boss.late_interrupts
			var travel:=maxf(0.0,ship.position.y-core.y)/(480.0 if scene._cannon.module_id=="plasma_spreader" else 800.0)
			if scene._cannon.module_id=="threadbeam":travel=0.0
			fire=false
			match boss.phase:
				Sovereign.Phase.FIRST,Sovereign.Phase.SECOND:
					var part:=boss.active_side+1
					target=aimed(scene,boss.target_center(part))
					var allow:=choice=="interrupt" and boss.phase==Sovereign.Phase.FIRST
					fire=boss.exposed(part) and (allow or boss.elapsed>=0.88) and absf(target-ship.position.x)<22.0
					if not boss.exposed(part):target=360.0
				Sovereign.Phase.TRANSIT:
					target=aimed(scene,core)
					fire=scene._cannon.module_id in ["plasma_spreader","flare_cannon","crossline_cannon"] and boss.seconds_until_core()<=travel+0.05 and absf(target-ship.position.x)<24.0
				Sovereign.Phase.OPEN:
					target=aimed(scene,core);fire=absf(target-ship.position.x)<24.0
				# Dedicated broad-role diagnostic, not source balance. After
			# nodes are destroyed, avoid repeated marked center fallback and
			# deliberately use the broad gun's off-axis landing geometry.
			if flank_strategy and scene._cannon.module_id=="plasma_spreader" and boss.hp[1]==0 and boss.hp[2]==0:
				target=core.x-flank_offset
				fire=(boss.phase==Sovereign.Phase.OPEN or (boss.phase==Sovereign.Phase.TRANSIT and boss.seconds_until_core()<=travel+0.05) or (prefire_strategy and boss.seconds_until_core()<=travel+0.05)) and absf(target-ship.position.x)<24.0
		target=safe_target(scene,target)
		if fire:Input.action_press(primary)
		else:Input.action_release(primary)
		steer(scene,target,mouse);scene._physics_process(STEP);peak=maxi(peak,scene.run.primary_tier)
	for action in [primary,&"steer_left",&"steer_right"]:Input.action_release(action)
	scene.run.core_damage_accepted.disconnect(on_damage);waves.linked_announced.disconnect(on_announce);waves.linked_fired.disconnect(on_fired);waves.authored_enemy_defeated.disconnect(on_kill);waves.authored_enemy_exited.disconnect(on_exit)
	var boss:=scene._terminal as Sovereign
	var complete:=boss!=null and boss.outcome==Terminal.Outcome.VICTORY and waves.budget.ended and not waves.budget.failed
	var receipt:Dictionary=scene._expert_foundation.stage_receipt()
	var trace:Array=scene._manifest_recovery.trace;var tokens:={};var unique:={}
	for slot in ColonyRecovery.HIVE_SLOTS+ColonyRecovery.EXPERT_HIVE_EXTRA:tokens[slot[0]]=slot
	for item in trace:
		check(tokens.has(item.id),"Actual exact Hive adaptive source")
		if item.has("outcome"):
			check(not unique.has(item.id),"No duplicate slot");unique[item.id]=true
			if item.sample>=0:check(item.sample==Drop.sample_uint32(scene.expert_foundation_attempt().seed.loot,item.id),"Actual independent keyed adaptive rate")
	var row:={"choice":choice,"shape":manifest.choice,"base_shape":manifest.base.choice,"entry":tier,"mouse":mouse,"primary":scene._cannon.module_id,"broad_comparison_hold":scene._cannon.module_id=="plasma_spreader","finish":scene.run.primary_tier,"peak_tier":peak,"seconds":snappedf(scene.run.elapsed_time,0.001),"gates":gates,"quiet_seconds":snappedf(max_quiet*STEP,0.001),"extra_quiet_seconds":snappedf(max_extra*STEP,0.001),"kills":kills,"exits":exits,"announcements":announcements,"linked":linked,"withdrawals":withdrawals,"required_retained":carrier_safe,"persisted":persisted,"active_low_ticks":low_active,"intentional_low":intentional_low,"actual_low_hit":deliberate_hit,"hit_rank":hit_rank,"boss_bolts":boss_bolts.size(),"boss_persist":boss_persist,"bad_tail":bad_tail,"contacts":contacts.size(),"boss":boss.proof() if boss else {},"offered":trace.filter(func(r):return r.get("outcome")==Drop.Outcome.OFFERED).size(),"collected":trace.filter(func(r):return r.get("removed")==&"collected").size(),"extra_events":trace.filter(func(r):return String(r.id).begins_with("expert.")),"complete":complete,"accepted":scene.expert_diagnostic_completed(),"banked":scene._victory_saved,"resolved_q":waves.budget.resolved_q,"seed_root":scene.expert_foundation_attempt().seed.root}
	if flank_strategy:row["phase_contacts"]=phase_contacts
	print("X11 trace ",JSON.stringify(row))
	if allow_timeout and not complete:
		check(scene.run.is_alive() and not row.accepted and not row.banked and receipt.is_empty() and row.seconds>=749.0 and scene._core_record_probe_store.profile==untouched,"Rejected bounded strategy has no terminal authority")
	else:
		check(complete and row.accepted and not row.banked and row.resolved_q==315 and receipt.core.route==Fit.HIVE and not receipt.public_eligible and scene._core_record_probe_store.profile==untouched and not row.bad_tail,"Actual local X11 complete without public bank or skipped committed tail")
	check(row.required_retained and row.kills.has("x11_required_brood") and row.withdrawals.size()==2 and row.withdrawals[0].required_retained,"Independent required carrier remains active until actual defeat")
	if not row.broad_comparison_hold:check(row.withdrawals[0].withdrawing.size()==2,"Actual living eligible escorts disengage")
	check(row.active_low_ticks>0 and row.extra_quiet_seconds<=3.0,"Actual independent reachable low dive and new packet pacing")
	if not row.broad_comparison_hold:check(row.linked.filter(func(r):return r[0]==6).size()>=2,"Actual staggered brood ordered shots")
	if choice=="interrupt":
		check(row.linked.filter(func(r):return r[0]==5).is_empty() and row.boss.early_interrupts>0 and row.boss.committed_volleys>0,"Actual before-commit cancellation with independent node still firing")
	elif not row.broad_comparison_hold:
		check(row.linked.filter(func(r):return r[0]==5).size()>=2 and row.persisted and row.boss.late_interrupts>0 and row.boss_persist,"Actual late coordinator and node kills preserve committed volleys")
	else:check(row.linked.size()>0 and row.boss.fallback_volleys>0,"Broad diagnostic actual fallback, separate late-choice hold")
	if intentional_low:check(deliberate_hit and hit_rank==[15,14],"Actual physical Needle dive accepted one unshielded rank loss")
	if complete:check(scene._core_record_probe_store.bank_expert_foundation(receipt,scene._expert_foundation)==ERR_INVALID_DATA,"No persistent local stage bank")
	return row


func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	var prior_roots:=stage_roots();var colony_roots:=foundry_roots();var crimson_shapes:=crimson_roots();var roots:=expert_hive_roots()
	var store:=fresh("user://c16-probe/x11-auth.save");var auth:=await normal_warden_chain(store)
	if auth==null:quit(1);return
	var prior:=Fit.inspect(store,Fit.ROUTE,Fit.current_draft(store),true)
	var colony:=Fit.inspect(store,Fit.COLONY,Fit.current_draft(store),true)
	var crimson:=Fit.inspect(store,Fit.CRIMSON,Fit.current_draft(store),true)
	var selected:=Fit.inspect(store,Fit.HIVE,Fit.current_draft(store),true)
	check(prior.ok and colony.ok and crimson.ok and selected.ok,"Actual guarded fitting across four Expert stages")
	var normal_scene:=current_scene as Sortie
	normal_scene.set_physics_process(false);normal_scene._ship.set_physics_process(false)
	if normal_scene._core_bindings!=null:normal_scene._core_bindings.release();normal_scene._core_bindings=null
	for tier in [1,14,15]:
		for mouse in [false,true]:
			for choice in ["interrupt","cross"]:
				var scene:=await mount_sovereign(store,auth,prior.fit,colony.fit,crimson.fit,selected.fit,prior_roots.left_first,colony_roots.left_first,crimson_shapes.left_first,roots["right_first" if mouse else "left_first"],mouse)
				if scene==null:quit(1);return
				expert_hive_rows.append(guide_sovereign(scene,mouse,tier,choice));scene.queue_free();await process_frame
	for module in ["warden_plasma_cannon","plasma_spreader"]:
		var draft:=Fit.current_draft(store);draft.gear.primary=module;draft.gear.utility="engine_accelerator";draft.secondary_path="A";draft.utility_path="A"
		var chosen:=Fit.inspect(store,Fit.HIVE,draft,true)
		check(chosen.ok,"Actual owned heavy/broad Hive fit")
		if not chosen.ok:continue
		for mouse in [false,true]:
			var scene:=await mount_sovereign(store,auth,prior.fit,colony.fit,crimson.fit,chosen.fit,prior_roots.left_first,colony_roots.left_first,crimson_shapes.left_first,roots["right_first" if mouse else "left_first"],mouse)
			if scene==null:quit(1);return
			expert_hive_rows.append(guide_sovereign(scene,mouse,15,"cross"));scene.queue_free();await process_frame
	var hit_scene:=await mount_sovereign(store,auth,prior.fit,colony.fit,crimson.fit,selected.fit,prior_roots.left_first,colony_roots.left_first,crimson_shapes.left_first,roots.left_first,false)
	if hit_scene==null:quit(1);return
	expert_hive_rows.append(guide_sovereign(hit_scene,false,15,"cross",true));hit_scene.queue_free();await process_frame
	var failed:=await mount_sovereign(store,auth,prior.fit,colony.fit,crimson.fit,selected.fit,prior_roots.left_first,colony_roots.left_first,crimson_shapes.left_first,roots.left_first,false)
	if failed==null:quit(1);return
	var prior_chain:Array=failed._expert_foundation._prior_stages
	var old_attempt:=failed.expert_foundation_attempt()
	failed.run.primary_tier=1;failed.run.passive_shields=0;failed.run.invulnerability_remaining=0
	failed._launch_terminal_bolt(failed._ship.position,Vector2.DOWN);failed._physics_process(STEP)
	check(not failed.run.is_alive() and failed._waves.budget.failed and failed._expert_foundation.stage_receipt().is_empty(),"Actual fatal X11 cannot mint local result")
	failed.get_node("%RetryButton").pressed.emit();await quiet(failed)
	var next_attempt:=failed.expert_foundation_attempt()
	check(next_attempt.origin==old_attempt.origin and next_attempt.revision==3 and next_attempt.receipt!=old_attempt.receipt and next_attempt.seed.enemy!=old_attempt.seed.enemy and next_attempt.seed.loot!=old_attempt.seed.loot and failed.run.primary_tier==ColonyRecovery.EXPERT_HIVE_ENTRY and failed.run.passive_shields==0 and is_same(prior_chain,failed._expert_foundation._prior_stages) and XHive.verify(failed.expert_stage_manifest()),"Actual Retry fresh independent seeds and exact three-stage prefix")
	failed.queue_free();await process_frame
	check(live.profile==untouched,"No public profile mutation")
	normal_scene.queue_free();await process_frame;store.free()
	print("X11 actual stages ",JSON.stringify(expert_hive_rows))
	print("X11 Expert Hive stage rows=",expert_hive_rows.size()," failures=",failures)
	quit(int(failures>0))
