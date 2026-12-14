extends "x09_expert_colony_stage_smoke.gd"

const CrimsonStage:=preload("res://profile/expert_crimson_session.gd")
const WaveDirectorX10:=preload("res://combat/wave_director.gd")
const XCrimson:=preload("res://combat/pressure/expert_crimson_library.gd")
const Marshal:=preload("res://combat/expert_veil_marshal.gd")
const Threats:=preload("res://combat/enemy_threats.gd")
var expert_crimson_rows:Array[Dictionary]=[]


func crimson_roots()->Dictionary:
	var shapes:={}
	var roots:={}
	for i in 128:
		var root_id:="%032x"%(2000+i)
		var seed:=Seed.derive(root_id,Seed.EXPERT)
		var m:=XCrimson.compile("%016x"%seed.enemy)
		check(m.ok and XCrimson.verify(m) and m.total_q==160 and m.receipts[2].start_q==51 and m.receipts[4].start_q==90 and m.receipts[5].debit_q==23 and m.receipts[6].debit_q==31,"Actual exact C27 prefix and new source pricing")
		if not m.ok:return {}
		shapes[m.base.choice+"/"+m.choice]=true
		var match_shape:bool=(m.choice=="left_first" and m.base.choice=="original") or (m.choice=="right_first" and m.base.choice=="mirror")
		if match_shape and not roots.has(m.choice):roots[m.choice]=root_id
		if i>=31 and shapes.size()==4 and roots.size()==2:break
	check(shapes.size()==4 and roots.size()==2,"Actual all four combined mirror shapes")
	var valid:=XCrimson.compile("%016x"%0)
	var altered:=valid.duplicate()
	var changed:CombatEncounter=valid.encounter.duplicate(false);changed.waves=valid.encounter.waves.duplicate()
	var wave:=changed.waves[5].duplicate(false) as WaveDefinition
	wave.spawns=wave.spawns.duplicate()
	var rook:=wave.spawns[1].duplicate(false) as SpawnEvent;rook.jammer_source_id=&"";wave.spawns[1]=rook;changed.waves[5]=wave
	altered.encounter=changed;altered.make_read_only()
	check(not XCrimson.verify(altered),"Forged jammer ownership denied by exact resource signature")
	return roots


func mount_marshal(store:Node,auth:Session,prior_fit:Dictionary,colony_fit:Dictionary,fit:Dictionary,prior_root:String,colony_root:String,root_id:String,mouse:bool)->Sortie:
	var previous:=await mount_foundry(store,auth,prior_fit,colony_fit,prior_root,colony_root,mouse)
	if previous==null:return null
	check(CrimsonStage.from_previous(store,previous._expert_foundation,previous,fit,root_id)==null,"Incomplete X09 cannot authorize X10")
	var prev:=guide_foundry(previous,mouse,ColonyRecovery.EXPERT_COLONY_ENTRY,"interrupt")
	if not prev.accepted:return null
	var previous_session:Stage=previous._expert_foundation
	var prior_receipt:=previous_session.stage_receipt()
	check(prior_receipt.is_read_only() and prior_receipt.core.route==Fit.COLONY and prior_receipt.resolved_q==324,"Actual X09 prerequisite receipt")
	var session:=CrimsonStage.from_previous(store,previous_session,previous,fit,root_id) as CrimsonStage
	if session==null:
		check(false,"Actual X09 same-store stage continuation denied");return null
	check(CrimsonStage.from_previous(store,previous_session,previous,fit,root_id)==null,"Consumed actual predecessor cannot authorize twice")
	var previous_origin:=previous_session.origin()
	if previous._core_bindings!=null:previous._core_bindings.release();previous._core_bindings=null
	previous.queue_free();await process_frame
	var scene:=Fit.scene_for(fit).instantiate() as Sortie
	scene.sector_id=Fit.CRIMSON;scene.encounter=XCrimson.Source
	check(scene.configure_expert_stage_control(store,session,fit),"Actual guarded stage S3 bound")
	for audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stream=null
	root.add_child(scene);await quiet(scene)
	var manifest:=scene.expert_stage_manifest();var attempt:=scene.expert_foundation_attempt()
	check(XCrimson.verify(manifest) and scene.run.primary_tier==ColonyRecovery.EXPERT_CRIMSON_ENTRY and scene.run.primary_tier_cap==15 and scene.run.passive_shields==0 and scene._manifest_recovery!=null and scene._ledger!=null and attempt.origin==previous_origin and attempt.revision==2 and session._prior_stages.size()==2 and is_same(session._prior_stages[1],prior_receipt),"Actual same-origin X10 reset and exact two-stage prefix")
	return scene


func _by_id(waves:WaveDirectorX10,id:StringName)->WaveDirectorX10.LiveEnemy:
	for enemy in waves.live_enemies:
		if enemy.spawn.id==id:return enemy
	return null


func guide_marshal(scene:Sortie,mouse:bool,tier:int,choice:String,probe_decoy:=false)->Dictionary:
	var waves:=scene._waves;var ship:=scene._ship;var manifest:=scene.expert_stage_manifest()
	var primary:=scene.control_action(&"primary_fire")
	var untouched:Dictionary=scene._core_record_probe_store.profile.duplicate(true)
	scene.run.primary_tier=tier
	var peak:=tier;var last_wave:=-1;var quiet_ticks:=0;var max_quiet:=0;var extra_quiet:=0;var max_extra:=0
	var gates:={};var kills:={};var exits:={};var contacts:Array[Dictionary]=[]
	var jam_ticks:=0;var restored_ticks:=0;var jam_attack:=-1.0;var restore_attack:=-1.0
	var committed:Array[int]=[];var persistent:=false;var jammer_dead_at:=-1.0
	var split_bolts:={};var split_markers:={};var low_active_ticks:=0;var dangerous_low_ticks:=0;var boss_bolts:={};var boss_late:=0;var boss_persist:=false;var movement:=0.0;var previous_core:=Vector2.ZERO
	var decoy_proved:=false;var decoy_passes:=0
	var on_damage:=func(row:Dictionary):contacts.append(row.duplicate(true))
	var on_kill:=func(wave:int,id:StringName,_pos:Vector2):
		if wave>=5:kills[String(id)]=snappedf(scene.run.elapsed_time-waves._wave_started_at,0.001)
	var on_exit:=func(wave:int,id:StringName,_pos:Vector2):
		if wave>=5:exits[String(id)]=snappedf(scene.run.elapsed_time-waves._wave_started_at,0.001)
	scene.run.core_damage_accepted.connect(on_damage);waves.authored_enemy_defeated.connect(on_kill);waves.authored_enemy_exited.connect(on_exit)
	for tick in 45000:
		if not scene.run.is_alive() or (scene._terminal!=null and scene._terminal.outcome!=Terminal.Outcome.FIGHTING):break
		var wave:int=waves.wave_index;var age:float=scene.run.elapsed_time-waves._wave_started_at
		if wave!=last_wave:last_wave=wave;gates[str(wave)]=snappedf(scene.run.elapsed_time,0.001)
		var target:=360.0;var fire:=true
		if wave<7:
			var cost:=INF
			for enemy in waves.live_enemies:
				if not waves.can_damage(enemy):continue
				var speed:=465.0 if scene._cannon.module_id=="plasma_spreader" else 800.0
				var travel:=0.0 if scene._cannon.module_id=="threadbeam" else maxf(0.0,ship.position.y-enemy.position.y)/speed
				var route_age:=scene.run.elapsed_time-enemy.started_at+travel-(enemy.ambush.reveal_start if enemy.ambush else 0.0)
				var future:Vector2=enemy.route.position_at(route_age)
				if enemy.route.exits_on_completion and route_age>=enemy.route.travel_seconds:continue
				var distance:=absf(ship.position.x-future.x)-(720.0 if enemy.required else 0.0)
				if distance<cost:cost=distance;target=aimed(scene,future)
			var nearest:=INF
			for item in scene._range._pickups:
				if item.position.y<ship.position.y-235.0 or item.position.y>ship.position.y+30.0:continue
				var useful:bool=(item.kind==Run.Pickup.WEAPON and scene.run.primary_tier<15) or (item.kind==Run.Pickup.SHIELD and scene.run.passive_shields<3) or (item.kind==Run.Pickup.MISSILE and scene.run.missile_charges<scene.run.missile_capacity)
				if useful and absf(ship.position.x-item.position.x)<nearest:nearest=absf(ship.position.x-item.position.x);target=item.position.x
			if wave==5:
				var rook:=_by_id(waves,&"x10_jammed_rook")
				var jammer:=_by_id(waves,&"x10_jammer")
				if rook!=null and rook.visibility>=1.0:
					var until:=rook.next_attack_at-scene.run.elapsed_time
					if until>0.0 and until<=Threats.ROOK_WARNING:
						if WaveDirectorX10.intent_jammed(rook,waves.live_enemies):
							jam_ticks+=1;jam_attack=rook.next_attack_at
						elif kills.has("x10_jammer"):
							restored_ticks+=1;restore_attack=rook.next_attack_at
				if age>=3.6 and committed.is_empty():
					for bolt in scene._bolts:committed.append(bolt.serial)
				if jammer!=null:
					var when:=2.65 if scene._cannon.module_id=="plasma_spreader" else (3.17 if choice=="interrupt" else 3.68)
					target=aimed(scene,jammer.position);fire=age>=when
				elif age<6.05:
					if jammer_dead_at<0.0 and kills.has("x10_jammer"):jammer_dead_at=age
					if not committed.is_empty() and scene._bolts.any(func(b):return b.serial in committed):persistent=true
					fire=false;target=360.0
				# Remaining Rook may leave naturally; never force-clear it.
			if wave==6:
				for enemy in waves.live_enemies:
					if enemy.ambush!=null and enemy.visibility<1.0:split_markers[String(enemy.spawn.id)]=enemy.ambush.side
				for bolt in scene._bolts:split_bolts[str(bolt.serial)]=true
				var low:=_by_id(waves,&"x10_split_low")
				if choice=="cross" and age<5.7:
					fire=false;target=360.0
				if low!=null and low.position.y>815:
					target=360.0
					if low.visibility>=1.0 and scene.run.elapsed_time>=low.started_at+low.ambush.first_attack:
						low_active_ticks+=1
						if absf(low.position.y-ship.position.y)<low.radius+Vanguard.CONTACT_RADIUS and low.position.x>=72.0 and low.position.x<=648.0:dangerous_low_ticks+=1
			target=safe_target(scene,target)
			var threats:=int(not scene._bolts.is_empty())
			for enemy in waves.live_enemies:
				if enemy.visibility>0.0 and enemy.position.y>=0.0 and enemy.position.y<=ship.position.y:threats+=1
			if threats==0:
				quiet_ticks+=1;max_quiet=maxi(max_quiet,quiet_ticks)
				if wave>=5:extra_quiet+=1;max_extra=maxi(max_extra,extra_quiet)
			else:quiet_ticks=0;extra_quiet=0
		elif scene._terminal!=null:
			var boss:=scene._terminal as Marshal
			var core:=boss.target_center(0)
			if previous_core!=Vector2.ZERO and boss.phase==Marshal.Phase.OPEN:movement+=absf(core.x-previous_core.x)
			previous_core=core
			if not decoy_proved:
				var decoy:=boss.decoy_center()
				decoy_proved=boss.first_contact(decoy-Vector2(0,16),decoy+Vector2(0,16)).x<0
			if boss.phase==Marshal.Phase.COMMITTED:
				for bolt in scene._bolts:
					if not boss_bolts.has(str(bolt.serial)):boss_bolts[str(bolt.serial)]=snappedf(bolt.position.x,0.001)
					else:check(is_equal_approx(float(boss_bolts[str(bolt.serial)]),snappedf(bolt.position.x,0.001)),"Committed actual terminal bolt retains its lane")
				if boss.late_interrupts>boss_late and not scene._bolts.is_empty():boss_persist=true
			boss_late=boss.late_interrupts
			var travel:=maxf(0.0,ship.position.y-core.y)/(480.0 if scene._cannon.module_id=="plasma_spreader" else 800.0)
			if scene._cannon.module_id=="threadbeam":travel=0.0
			var predicted:=Vector2(360.0 if boss.phase==Marshal.Phase.COMMITTED else core.x,core.y)
			var emitter:=1 if boss.side==0 else 2
			if boss.hp[emitter]<=0:emitter=3-emitter
			fire=false
			match boss.phase:
				Marshal.Phase.REVEAL:
					var ep:=boss.target_center(emitter)
					var expected:=ep+Vector2((138.0 if boss.side==0 else -138.0)*minf(travel,Marshal.WINDUP-boss.elapsed)/Marshal.WINDUP,0)
					target=aimed(scene,expected)
					fire=boss.hp[emitter]>0 and (choice=="interrupt" or boss.elapsed>=1.15) and absf(target-ship.position.x)<26.0
				Marshal.Phase.COMMITTED:
					target=aimed(scene,predicted)
					fire=scene._cannon.module_id in ["plasma_spreader","crossline_cannon","flare_cannon"] and boss.seconds_until_core()<=travel+0.08 and absf(target-ship.position.x)<25
				Marshal.Phase.OPEN:
					var next:=core+Vector2((42.0 if boss.side==0 else -42.0)*minf(travel,Marshal.WINDOW-boss.elapsed)/Marshal.WINDOW,0)
					target=aimed(scene,next);fire=absf(target-ship.position.x)<25.0
			if probe_decoy and boss.cycles==0 and boss.phase==Marshal.Phase.REVEAL and boss.elapsed<0.95:
				var decoy:=boss.decoy_center()
				var flight:=maxf(0.0,ship.position.y-decoy.y)/800.0
				var anticipated:=decoy+Vector2((-138.0 if boss.side==0 else 138.0)*minf(flight,Marshal.WINDUP-boss.elapsed)/Marshal.WINDUP,0)
				target=anticipated.x;fire=absf(target-ship.position.x)<18.0
			target=safe_target(scene,target)
		var decoy_old:=Vector2.ZERO
		var decoy_shots:={}
		if probe_decoy and scene._terminal is Marshal:
			decoy_old=scene._terminal.decoy_center()
			for pulse in scene._cannon.pulses:decoy_shots[pulse]=pulse.position
		if fire:Input.action_press(primary)
		else:Input.action_release(primary)
		steer(scene,target,mouse);scene._physics_process(STEP)
		peak=maxi(peak,scene.run.primary_tier)
		if probe_decoy and decoy_old!=Vector2.ZERO and scene._terminal is Marshal:
			var now:Vector2=scene._terminal.decoy_center()
			for pulse in scene._cannon.pulses:
				if not decoy_shots.has(pulse):continue
				var a:Vector2=decoy_shots[pulse]-decoy_old
				var b:Vector2=pulse.position-now
				if a.y>0.0 and b.y<=0.0 and Geometry2D.get_closest_point_to_segment(Vector2.ZERO,a,b).length()<18.0:decoy_passes+=1
	for action in [primary,&"steer_left",&"steer_right"]:Input.action_release(action)
	scene.run.core_damage_accepted.disconnect(on_damage);waves.authored_enemy_defeated.disconnect(on_kill);waves.authored_enemy_exited.disconnect(on_exit)
	var boss:=scene._terminal as Marshal
	var complete:=boss!=null and boss.outcome==Terminal.Outcome.VICTORY and waves.budget.ended and not waves.budget.failed
	var receipt:Dictionary=scene._expert_foundation.stage_receipt()
	var trace:Array=scene._manifest_recovery.trace
	var tokens:={}
	for slot in ColonyRecovery.CRIMSON_SLOTS+ColonyRecovery.EXPERT_CRIMSON_EXTRA:tokens[slot[0]]=slot
	var unique:={}
	for event in trace:
		check(tokens.has(event.id),"Actual exact Crimson adaptive source")
		if event.has("outcome"):
			check(not unique.has(event.id),"No duplicate slot");unique[event.id]=true
			if event.sample>=0:check(event.sample==Drop.sample_uint32(scene.expert_foundation_attempt().seed.loot,event.id),"Actual independent keyed adaptive rate")
	var row:={"choice":choice,"shape":manifest.choice,"base_shape":manifest.base.choice,"entry":tier,"mouse":mouse,"primary":scene._cannon.module_id,"finish":scene.run.primary_tier,"peak_tier":peak,"seconds":snappedf(scene.run.elapsed_time,0.001),"gates":gates,"quiet_seconds":snappedf(max_quiet*STEP,0.001),"extra_quiet_seconds":snappedf(max_extra*STEP,0.001),"kills":kills,"exits":exits,"jam_ticks":jam_ticks,"restored_ticks":restored_ticks,"jam_attack":snappedf(jam_attack,0.001),"restored_attack":snappedf(restore_attack,0.001),"jammer_dead_at":snappedf(jammer_dead_at,0.001),"committed":committed.size(),"persisted":persistent,"split_bolts":split_bolts.size(),"split_markers":split_markers,"low_active_ticks":low_active_ticks,"low_reachable_ticks":dangerous_low_ticks,"boss_bolts":boss_bolts.size(),"boss_persist":boss_persist,"moving_open_core":snappedf(movement,0.001),"decoy_non_target":decoy_proved,"decoy_probe":probe_decoy,"actual_decoy_passes":decoy_passes,"contacts":contacts.size(),"boss":boss.proof() if boss else {},"offered":trace.filter(func(r):return r.get("outcome")==Drop.Outcome.OFFERED).size(),"collected":trace.filter(func(r):return r.get("removed")==&"collected").size(),"extra_events":trace.filter(func(r):return String(r.id).begins_with("expert.")),"complete":complete,"accepted":scene.expert_diagnostic_completed(),"banked":scene._victory_saved,"resolved_q":waves.budget.resolved_q,"seed_root":scene.expert_foundation_attempt().seed.root}
	print("X10 trace ",JSON.stringify(row))
	check(complete and row.accepted and not row.banked and row.resolved_q==160 and receipt.core.route==Fit.CRIMSON and not receipt.public_eligible and scene._core_record_probe_store.profile==untouched,"Actual local complete X10 not bankable")
	check(row.jam_ticks>0 and row.restored_ticks>0 and row.committed>0 and row.persisted and row.kills.has("x10_jammer") and absf(row.restored_attack-row.jam_attack-2.4)<0.002,"Actual jammed first warning, restored second prediction and committed real bolts")
	check(row.extra_quiet_seconds<=3.0 and row.moving_open_core>0 and row.decoy_non_target and row.boss_bolts>0,"Actual new packet pressure and visible moving terminal")
	if probe_decoy:check(decoy_passes>0,"Actual fired projectile passes through the drawn decoy without contact")
	if complete:
		check(scene._core_record_probe_store.bank_expert_foundation(receipt,scene._expert_foundation)==ERR_INVALID_DATA,"No persistent stage-local bank")
		if choice=="interrupt":check(row.boss.early_interrupts>0 and row.boss_persist,"Actual emitter disabled before commitment, another committed bolt persists")
		else:
			check(row.boss.committed_volleys>0 and row.split_bolts>=4,"Actual two opposite marked split volleys")
			if row.primary!="plasma_spreader":check(row.boss.late_interrupts>0 and row.boss_persist,"Actual committed emitter late without removing bolts")
		check(row.split_markers.size()==3 and row.split_markers.x10_split_first!=row.split_markers.x10_split_second and row.low_reachable_ticks>0,"Actual marked opposite approach and reachable visible low sweep")
	return row


func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	var prev_roots:=stage_roots();var colony_roots:=foundry_roots();var roots:=crimson_roots()
	var store:=fresh("user://c16-probe/x10-auth.save");var auth:=await normal_warden_chain(store)
	if auth==null:quit(1);return
	var prior:=Fit.inspect(store,Fit.ROUTE,Fit.current_draft(store),true)
	var colony:=Fit.inspect(store,Fit.COLONY,Fit.current_draft(store),true)
	var selected:=Fit.inspect(store,Fit.CRIMSON,Fit.current_draft(store),true)
	check(prior.ok and colony.ok and selected.ok,"Actual guarded fitting across three Expert stages")
	var normal_scene:=current_scene as Sortie
	normal_scene.set_physics_process(false);normal_scene._ship.set_physics_process(false)
	if normal_scene._core_bindings!=null:normal_scene._core_bindings.release();normal_scene._core_bindings=null
	for tier in [1,13,15]:
		for mouse in [false,true]:
			for choice in ["interrupt","cross"]:
				var scene:=await mount_marshal(store,auth,prior.fit,colony.fit,selected.fit,prev_roots.left_first,colony_roots.left_first,roots["right_first" if mouse else "left_first"],mouse)
				if scene==null:quit(1);return
				expert_crimson_rows.append(guide_marshal(scene,mouse,tier,choice));scene.queue_free();await process_frame
	for module in ["warden_plasma_cannon","plasma_spreader"]:
		var draft:=Fit.current_draft(store);draft.gear.primary=module;draft.gear.utility="engine_accelerator";draft.secondary_path="A";draft.utility_path="A"
		var chosen:=Fit.inspect(store,Fit.CRIMSON,draft,true)
		check(chosen.ok,"Actual owned heavy/broad Crimson fit")
		if not chosen.ok:continue
		for mouse in [false,true]:
			var scene:=await mount_marshal(store,auth,prior.fit,colony.fit,chosen.fit,prev_roots.left_first,colony_roots.left_first,roots["right_first" if mouse else "left_first"],mouse)
			if scene==null:quit(1);return
			expert_crimson_rows.append(guide_marshal(scene,mouse,15,"cross"));scene.queue_free();await process_frame
	var decoy_scene:=await mount_marshal(store,auth,prior.fit,colony.fit,selected.fit,prev_roots.left_first,colony_roots.left_first,roots.left_first,false)
	if decoy_scene==null:quit(1);return
	expert_crimson_rows.append(guide_marshal(decoy_scene,false,15,"cross",true));decoy_scene.queue_free();await process_frame
	var failed:=await mount_marshal(store,auth,prior.fit,colony.fit,selected.fit,prev_roots.left_first,colony_roots.left_first,roots.left_first,false)
	if failed==null:quit(1);return
	var prior_chain:Array=failed._expert_foundation._prior_stages
	var old_attempt:=failed.expert_foundation_attempt()
	failed.run.primary_tier=1;failed.run.passive_shields=0;failed.run.invulnerability_remaining=0
	failed._launch_terminal_bolt(failed._ship.position,Vector2.DOWN);failed._physics_process(STEP)
	check(not failed.run.is_alive() and failed._waves.budget.failed and failed._expert_foundation.stage_receipt().is_empty(),"Actual fatal X10 cannot mint local result")
	failed.get_node("%RetryButton").pressed.emit();await quiet(failed)
	var next_attempt:=failed.expert_foundation_attempt()
	check(next_attempt.origin==old_attempt.origin and next_attempt.revision==2 and next_attempt.receipt!=old_attempt.receipt and next_attempt.seed.enemy!=old_attempt.seed.enemy and next_attempt.seed.loot!=old_attempt.seed.loot and failed.run.primary_tier==ColonyRecovery.EXPERT_CRIMSON_ENTRY and failed.run.passive_shields==0 and is_same(prior_chain,failed._expert_foundation._prior_stages) and XCrimson.verify(failed.expert_stage_manifest()),"Actual fatal Retry fresh independent seeds and exact two-stage prefix")
	failed.queue_free();await process_frame
	check(live.profile==untouched,"No public profile mutation")
	normal_scene.queue_free();await process_frame;store.free()
	print("X10 actual stages ",JSON.stringify(expert_crimson_rows))
	print("X10 Expert Crimson stage rows=",expert_crimson_rows.size()," failures=",failures)
	quit(int(failures>0))
