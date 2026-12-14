extends "x14_expert_campaign_cohesion_smoke.gd"

const BulletProbe:=preload("res://profile/bullet_pressure_session.gd")
const BP:=preload("res://combat/pressure/bullet_hell_pressure_library.gd")

func roots_bullet()->Dictionary:
	var roots:={}
	for i in 128:
		var id:="%032x"%(6000+i)
		var seed:=Seed.derive(id,Seed.BULLET)
		var base:=BP.compile("%016x"%seed.enemy,1)
		check(BP.verify(base),"Exact admitted 93q control")
		if not base.ok:return {}
		if not roots.has(base.base.choice):roots[base.base.choice]=id
		if roots.size()==2:break
	return roots

func mount_bullet(store:Node,auth:Session,fit:Dictionary,multiple:int,root_id:String)->Sortie:
	var session:=BulletProbe.start(store,auth,fit,multiple,root_id) as BulletProbe
	if session==null:check(false,"Actual bounded pressure admitted");return null
	var scene:=Fit.scene_for(fit).instantiate() as Sortie
	scene.sector_id=Fit.ARMADA;scene.encounter=BP.Source
	check(scene.configure_expert_stage_control(store,session,fit),"Explicit isolated pressure fixture")
	for audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stream=null
	root.add_child(scene);await quiet(scene)
	check(BP.verify(scene.expert_stage_manifest()) and scene.run.primary_tier==9 and scene.run.primary_tier_cap==10 and scene.run.passive_shields==0 and scene.run.passive_shield_cap==3 and scene.expert_foundation_attempt().origin.mode=="bullet_hell" and scene.expert_foundation_attempt().seed.director==Seed.BULLET,"Independent pressure mode, actual cap10, zero shields")
	if scene._waves.budget==null:scene.queue_free();return null
	return scene

func guide_bullet(scene:Sortie,mouse:bool,entry:int,style:String)->Dictionary:
	var waves:=scene._waves;var ship:=scene._ship;var manifest:=scene.expert_stage_manifest()
	var primary:=scene.control_action(&"primary_fire");var untouched:Dictionary=scene._core_record_probe_store.profile.duplicate(true)
	scene.run.primary_tier=entry
	var peak_rank:=entry;var prior:=-1;var gates:={};var preboss:=-1.0;var actual_emitted:=0
	var peak_live:=0;var peak_threats:=0;var occupied_ticks:=0;var quiet_ticks:=0;var max_quiet:=0;var preboss_contacts:=0
	var bad_tail:=false;var contact_rows:Array[Dictionary]=[];var curve_samples:={};var guides:={};var rail_ticks:={};var killed:={};var exits:={};var was_open:=false;var openings:=0
	var on_damage:=func(row:Dictionary):contact_rows.append(row.duplicate(true))
	var on_curve:=func(curve:Gravity):
		if waves.wave_index<3:check(guides.has(curve) and guides[curve]==curve.preview(),"Real preannounced curve commits unchanged")
	var on_kill:=func(wave:int,id:StringName,_pos:Vector2):
		if wave<3:killed[String(id)]=snappedf(scene.run.elapsed_time-waves._wave_started_at,0.001)
	var on_exit:=func(wave:int,id:StringName,_pos:Vector2):
		if wave<3:exits[String(id)]=snappedf(scene.run.elapsed_time-waves._wave_started_at,0.001)
	scene.run.core_damage_accepted.connect(on_damage);waves.curve_launched.connect(on_curve);waves.authored_enemy_defeated.connect(on_kill);waves.authored_enemy_exited.connect(on_exit)
	for tick in 24000:
		if not scene.run.is_alive() or (scene._terminal!=null and scene._terminal.outcome!=Terminal.Outcome.FIGHTING):break
		var wave:int=waves.wave_index;var age:float=scene.run.elapsed_time-waves._wave_started_at
		if wave!=prior:
			if prior>=0 and not scene._bolts.is_empty():bad_tail=true
			prior=wave;gates[str(wave)]=snappedf(scene.run.elapsed_time,0.001)
			if wave==3:preboss=scene.run.elapsed_time;actual_emitted=scene._next_bolt_serial;preboss_contacts=contact_rows.size()
		var target:=360.0;var fire:=false;var cue:Gravity=waves.warning_curve
		if wave<3:
			if wave==0:
				target=280.0 if manifest.base.choice=="original" else 440.0
				if age>=2.0:
					for enemy in waves.live_enemies:
						if enemy.spawn.id in [&"signal_rook",&"signal_wing"] and enemy.visibility>=1.0 and waves.can_damage(enemy):
							target=enemy.position.x;fire=absf(target-ship.position.x)<35.0;break
			elif wave==1:
				var first:=&"outer_signal" if style=="fast" else &"beacon_bastion"
				for id in [first,&"outer_signal",&"beacon_bastion",&"outer_first",&"outer_second"]:
					var enemy=waves._member(id,scene.run.elapsed_time)
					if enemy==null:continue
					target=enemy.route.points[-1].x
					fire=waves.can_damage(enemy) and absf(ship.position.x-target)<18.0
					break
			else:
				if age<0.9:target=360.0
				elif age<1.7:target=72.0
				var rail=waves.current_rail()
				if rail!=null and waves.rail_active(rail):target=rail.escape_x
				var west=waves._member(&"west_lens",scene.run.elapsed_time)
				if west!=null and age>=(4.45 if style=="fast" else 6.3):
					target=216.0;fire=absf(ship.position.x-target)<15.0
				if age>=7.8:target=360.0
			for item in scene._range._pickups:
				if item.position.y>ship.position.y-235.0 and item.position.y<ship.position.y+30.0 and ((item.kind==Run.Pickup.WEAPON and scene.run.primary_tier<10) or (item.kind==Run.Pickup.MISSILE and scene.run.missile_charges<scene.run.missile_capacity)):
					if wave!=2 or age<0.9 or age>=1.8:target=item.position.x
			target=curve_safe_target(scene,target)
			var rail=waves.current_rail()
			if rail!=null and waves.rail_active(rail):
				target=rail.escape_x;fire=false
			var threats:=int(not scene._bolts.is_empty() or cue!=null or rail!=null)
			for enemy in waves.live_enemies:
				if enemy.visibility>=1.0 and enemy.position.y>=0.0 and enemy.position.y<=ship.position.y:threats+=1
			peak_threats=maxi(peak_threats,threats)
			if threats>0:occupied_ticks+=1;quiet_ticks=0
			else:quiet_ticks+=1;max_quiet=maxi(max_quiet,quiet_ticks)
		elif scene._terminal!=null:
			var boss:=scene._terminal as Command
			if boss.cycle==Command.Cycle.CURVE and boss.elapsed<Command.LEAD and boss.hp[3]>0:cue=boss.curve
			var open:=boss.exposed(0)
			if open and not was_open:openings+=1
			was_open=open
			var aim:=boss.target_center(0).x;target=curve_safe_target(scene,aim);fire=open and absf(ship.position.x-aim)<18.0 and absf(target-aim)<18.0
		if cue!=null and not guides.has(cue):guides[cue]=cue.preview()
		if fire:Input.action_press(primary)
		else:Input.action_release(primary)
		var prev_x:=ship.position.x
		steer(scene,target,mouse)
		var rail=waves.current_rail()
		if wave<3 and rail!=null and waves.rail_active(rail):
			var key:=str(wave)+":"+str(rail.warning_at)
			var row:Dictionary=rail_ticks.get(key,{"active":0,"safe":0})
			row.active+=1
			if maxf(prev_x,ship.position.x)+Vanguard.CONTACT_RADIUS<rail.left or minf(prev_x,ship.position.x)-Vanguard.CONTACT_RADIUS>rail.right:row.safe+=1
			rail_ticks[key]=row
		scene._physics_process(STEP)
		if wave<3:peak_live=maxi(peak_live,scene._bolts.size())
		for bolt in scene._bolts:
			if bolt.curve==null:continue
			var sample:=roundi(bolt.age/STEP)
			if sample in [30,60,89]:
				check(guides.has(bolt.curve) and bolt.position.distance_to(guides[bolt.curve][sample])<0.02,"Actual live curve sample unchanged")
				curve_samples[str(wave)+":"+str(bolt.curve.mirrored)+":"+str(sample)]=true
		peak_rank=maxi(peak_rank,scene.run.primary_tier)
	for action in [primary,&"steer_left",&"steer_right"]:Input.action_release(action)
	scene.run.core_damage_accepted.disconnect(on_damage);waves.curve_launched.disconnect(on_curve);waves.authored_enemy_defeated.disconnect(on_kill);waves.authored_enemy_exited.disconnect(on_exit)
	var boss:=scene._terminal as Command
	var complete:=boss!=null and boss.outcome==Terminal.Outcome.VICTORY and waves.budget.ended and not waves.budget.failed
	var trace:Array=scene._manifest_recovery.trace;var ids:={};var unique:={}
	for slot in ColonyRecovery.ARMADA_SLOTS:ids[slot[0]]=true
	for event in trace:
		check(ids.has(event.id),"Extra source cannot award an adaptive token")
		if event.has("outcome"):
			check(not unique.has(event.id),"No repeated source token");unique[event.id]=true
			if event.sample>=0:check(event.sample==Drop.sample_uint32(scene.expert_foundation_attempt().seed.loot,event.id),"Same independent keyed sample")
	var row:={"nominal":manifest.nominal,"actual_q":manifest.total_q,"target_q":manifest.target_q,"seed_root":scene.expert_foundation_attempt().seed.root,"enemy_seed":manifest.seed,"loot_seed":scene.expert_foundation_attempt().seed.loot,"shape":manifest.base.choice,"mouse":mouse,"entry":entry,"primary":scene._cannon.module_id,"style":style,"preboss_seconds":snappedf(preboss,0.001),"gates":gates,"seconds":snappedf(scene.run.elapsed_time,0.001),"emitted_preboss":actual_emitted,"peak_inflight":peak_live,"inflight_upper":manifest.legality.inflight_upper,"source_emission_reserve":manifest.legality.emission_reserve,"peak_pressure_proxy":peak_threats,"occupied_seconds":snappedf(occupied_ticks*STEP,0.001),"quiet_seconds":snappedf(max_quiet*STEP,0.001),"preboss_contacts":preboss_contacts,"contacts":contact_rows.size(),"rail_ticks":rail_ticks,"curve_samples":curve_samples,"bounds_ok":peak_live<=manifest.legality.inflight_upper,"bad_tail":bad_tail,"killed":killed,"exits":exits,"peak_rank":peak_rank,"finish":scene.run.primary_tier,"offered":trace.filter(func(r):return r.get("outcome")==Drop.Outcome.OFFERED).size(),"collected":trace.filter(func(r):return r.get("removed")==&"collected").size(),"complete":complete,"accepted":scene.expert_diagnostic_completed(),"banked":scene._victory_saved,"resolved_q":waves.budget.resolved_q,"terminal_same":boss!=null and boss.scene_file_path==BP.Source.waves.back().terminal_encounter.resource_path,"boss_openings":openings}
	print("B01 actual ",JSON.stringify(row))
	check(not row.banked and scene._core_record_probe_store.profile==untouched,"Private pressure never banks")
	if complete:check(row.accepted and row.resolved_q==row.actual_q and row.bounds_ok and row.terminal_same and not row.bad_tail,"Actual complete exact source, budget and finite pressure proof")
	return row

func pair(store:Node,auth:Session,fit:Dictionary,root_id:String,mouse:bool,entry:int,style:String)->Dictionary:
	var s:=await mount_bullet(store,auth,fit,1,root_id)
	if s==null:return {}
	var base:=guide_bullet(s,mouse,entry,style);s.queue_free();await process_frame
	s=await mount_bullet(store,auth,fit,2,root_id)
	if s==null:return {}
	var candidate:=guide_bullet(s,mouse,entry,style);s.queue_free();await process_frame
	var delta:=snappedf(candidate.preboss_seconds-base.preboss_seconds,0.001)
	var tolerance:=snappedf(maxf(0.5,base.preboss_seconds*0.05),0.001)
	var near:=absf(delta)<=tolerance
	var safe:bool=candidate.complete and candidate.accepted and not candidate.rail_ticks.is_empty() and candidate.rail_ticks.values().all(func(r):return r.active>0 and r.active==r.safe) and candidate.bounds_ok and not candidate.bad_tail
	check(base.seed_root==candidate.seed_root and base.enemy_seed==candidate.enemy_seed and base.loot_seed==candidate.loot_seed and base.shape==candidate.shape,"Actual same seed/layout/independent loot")
	var raised:bool=candidate.emitted_preboss>base.emitted_preboss and candidate.occupied_seconds>base.occupied_seconds
	var result:={"base":base,"candidate":candidate,"delta":delta,"tolerance":tolerance,"same_time":near,"safe_technical":safe,"pressure_increased":raised,"matched_qualified":base.complete and safe and near and raised and candidate.preboss_contacts==0 and candidate.quiet_seconds<=3.0}
	print("B01 pair ",JSON.stringify(result));return result

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile");var unchanged:Dictionary=live.profile.duplicate(true)
	var roots:=roots_bullet()
	if roots.size()!=2:quit(1);return
	var static_rows:Array[Dictionary]=[]
	for shape in ["original","mirror"]:
		var seed:=Seed.derive(roots[shape],Seed.BULLET)
		for multiple in BP.TARGETS:
			var m:=BP.compile("%016x"%seed.enemy,multiple)
			static_rows.append({"shape":shape,"nominal":multiple,"target_q":m.target_q,"actual_q":m.total_q,"ok":m.ok,"reason":m.reason,"inflight_upper":m.legality.inflight_upper})
			if multiple in [1,2]:check(BP.verify(m),"Actual verified source density")
			else:check(not m.ok and not m.reason.is_empty(),"Unsafe higher target rejected")
	var store:=fresh("user://c16-probe/b01-auth.save");var auth:=await normal_warden_chain(store)
	if auth==null:quit(1);return
	var normal_scene:=current_scene as Sortie
	normal_scene.set_physics_process(false);normal_scene._ship.set_physics_process(false)
	if normal_scene._core_bindings!=null:normal_scene._core_bindings.release();normal_scene._core_bindings=null
	var stock:=Fit.inspect(store,Fit.ARMADA,Fit.current_draft(store),true)
	var rows:Array[Dictionary]=[]
	for shape in ["original","mirror"]:
		for mouse in [false,true]:
			for style in ["fast","late"]:rows.append(await pair(store,auth,stock.fit,roots[shape],mouse,9,style))
	for tier in [1,10]:
		for mouse in [false,true]:
			for style in ["fast","late"]:rows.append(await pair(store,auth,stock.fit,roots["mirror" if mouse else "original"],mouse,tier,style))
	for module in ["warden_plasma_cannon","plasma_spreader"]:
		var draft:=Fit.current_draft(store);draft.gear.primary=module;draft.gear.utility="engine_accelerator";draft.secondary_path="A";draft.utility_path="A"
		var selected:=Fit.inspect(store,Fit.ARMADA,draft,true)
		check(selected.ok,"Actual owned role same pressure")
		if not selected.ok:continue
		for mouse in [false,true]:
			for style in ["fast","late"]:rows.append(await pair(store,auth,selected.fit,roots["mirror" if mouse else "original"],mouse,9,style))
	for multiple in [4,6,10]:check(BulletProbe.start(store,auth,stock.fit,multiple,roots.original)==null,"No runtime admission of unsafe density")
	var failed:=await mount_bullet(store,auth,stock.fit,2,roots.original)
	if failed==null:quit(1);return
	var before:=failed.expert_foundation_attempt();var profile:Dictionary=store.profile.duplicate(true)
	failed.run.primary_tier=1;failed.run.passive_shields=0;failed.run.invulnerability_remaining=0
	failed._launch_terminal_bolt(failed._ship.position,Vector2.DOWN);failed._physics_process(STEP)
	check(not failed.run.is_alive() and failed._waves.budget.failed and failed._expert_foundation.stage_receipt().is_empty(),"Actual fatal pressure attempt unbanked")
	failed.get_node("%RetryButton").pressed.emit();await quiet(failed)
	var after:=failed.expert_foundation_attempt()
	check(after.origin==before.origin and after.seed.root!=before.seed.root and after.seed.enemy!=before.seed.enemy and after.seed.loot!=before.seed.loot and after.seed.director==Seed.BULLET and failed.run.primary_tier==9 and failed.run.primary_tier_cap==10 and store.profile==profile,"Actual pressure retry fresh independent streams")
	failed.queue_free();await process_frame
	check(live.profile==unchanged,"No public profile mutation")
	normal_scene.queue_free();await process_frame;store.free()
	check(rows.size()==24 and rows.all(func(r):return not r.is_empty() and r.base.complete and r.candidate.complete and r.safe_technical and r.same_time and r.pressure_increased and r.base.actual_q==93 and r.candidate.actual_q==196),"Actual all 24 same-time raised pressure guided pairs")
	check(rows.filter(func(r):return r.matched_qualified).size()==19,"Nineteen strict pairs; five selected-role contact holds")
	check(rows.all(func(r):return r.delta==0.0 and r.candidate.quiet_seconds<=3.0),"Actual exact preboss duration and bounded quiet for all pairs")
	for shape in roots:
		var root_id:String=roots[shape]
		var normal_seed:=Seed.derive(root_id,Seed.NORMAL)
		var expert_seed:=Seed.derive(root_id,Seed.EXPERT)
		var bullet_seed:=Seed.derive(root_id,Seed.BULLET)
		check(normal_seed.enemy!=expert_seed.enemy and normal_seed.enemy!=bullet_seed.enemy and expert_seed.enemy!=bullet_seed.enemy and normal_seed.loot!=expert_seed.loot and normal_seed.loot!=bullet_seed.loot and expert_seed.loot!=bullet_seed.loot,"Distinct mode streams")
	print("B01 static candidates ",JSON.stringify(static_rows))
	print("B01 matched pairs ",JSON.stringify(rows))
	print("B01 matched pressure pairs=",rows.size()," failures=",failures)
	quit(int(failures>0))
