extends "x08_expert_orbital_stage_smoke.gd"

const ColonyStage:=preload("res://profile/expert_colony_session.gd")
const XColony:=preload("res://combat/pressure/expert_colony_library.gd")
const Overseer:=preload("res://combat/expert_foundry_overseer.gd")
var foundry_rows:Array[Dictionary]=[]


func foundry_roots()->Dictionary:
	var shapes:={}
	var roots:={}
	for i in 512:
		var root_id:="%032x"%(i+1000)
		var seed:=Seed.derive(root_id,Seed.EXPERT)
		var m:=XColony.compile("%016x"%seed.enemy)
		check(m.ok and XColony.verify(m) and m.total_q==324 and m.receipts[2].start_q==98 and m.receipts[4].start_q==156 and m.receipts[6].debit_q==40 and m.receipts[7].debit_q==18,"Actual exact C26 prefix and new source pricing")
		if not m.ok:return {}
		shapes["/".join(m.base.trial_variants)+"/"+m.choice]=true
		var wanted:bool=(m.choice=="left_first" and m.base.trial_variants==["original","original","original"]) or (m.choice=="right_first" and m.base.trial_variants==["mirror","eastbound_pass","mirror"])
		if wanted and not roots.has(m.choice):roots[m.choice]=root_id
		if shapes.size()==24 and roots.size()==2:break
	check(roots.size()==2 and shapes.size()>=20,"Actual combined variants and both Expert mirror choices")
	var valid:=XColony.compile("%016x"%0)
	var altered:=valid.duplicate()
	var changed:CombatEncounter=valid.encounter.duplicate(false);changed.waves=valid.encounter.waves.duplicate()
	var bad_wave:=changed.waves[7].duplicate(false) as WaveDefinition;bad_wave.rails=changed.waves[7].rails.duplicate()
	var bad_rail=bad_wave.rails[0].duplicate(false);bad_rail.warning_seconds-=0.1;bad_wave.rails[0]=bad_rail;changed.waves[7]=bad_wave
	altered.encounter=changed;altered.make_read_only()
	check(not XColony.verify(altered),"Forged same-label rail timing rejected")
	return roots


func mount_foundry(store:Node,auth:Session,prior_fit:Dictionary,fit:Dictionary,prior_root:String,root_id:String,mouse:bool)->Sortie:
	var previous:=await mount_stage(store,auth,prior_fit,prior_root)
	if previous==null:return null
	check(ColonyStage.from_previous(store,previous._expert_foundation,previous,fit,root_id)==null,"Incomplete X08 cannot authorize X09")
	var prev:=guide_stage(previous,mouse,StageRecovery.ENTRY,"interrupt")
	if not prev.accepted:return null
	var previous_session:Stage=previous._expert_foundation
	var prior_receipt:=previous_session.stage_receipt()
	check(prior_receipt.is_read_only() and prior_receipt.core.route==Fit.ROUTE and prior_receipt.resolved_q==419,"Actual X08 prerequisite receipt")
	var session:=ColonyStage.from_previous(store,previous_session,previous,fit,root_id) as ColonyStage
	if session==null:
		check(false,"Actual X08 same-store stage continuation denied")
		return null
	check(ColonyStage.from_previous(store,previous_session,previous,fit,root_id)==null,"Consumed actual predecessor cannot mint another continuation")
	var previous_origin:=previous_session.origin()
	if previous._core_bindings!=null:previous._core_bindings.release();previous._core_bindings=null
	previous.queue_free();await process_frame
	var scene:=Fit.scene_for(fit).instantiate() as Sortie
	scene.sector_id=Fit.COLONY;scene.encounter=XColony.Source
	check(scene.configure_expert_stage_control(store,session,fit),"Actual guarded stage S2 bound")
	for audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stream=null
	root.add_child(scene);await quiet(scene)
	var manifest:=scene.expert_stage_manifest()
	var attempt:=scene.expert_foundation_attempt()
	check(XColony.verify(manifest) and scene._waves.budget!=null and scene._manifest_recovery!=null and scene._ledger!=null and scene.run.primary_tier==ColonyRecovery.EXPERT_COLONY_ENTRY and scene.run.primary_tier_cap==15 and scene.run.passive_shields==0 and attempt.origin==previous_origin and attempt.revision==1 and attempt.route==Fit.COLONY and attempt.receipt!=prior_receipt.core.receipt,"Actual same-origin X09 reset and prefix")
	return scene


func guide_foundry(scene:Sortie,mouse:bool,tier:int,choice:String,intentional_rail_hit:=false,journey_flow:=false)->Dictionary:
	var waves:=scene._waves;var ship:=scene._ship
	var manifest:=scene.expert_stage_manifest()
	var mirror:bool=manifest.choice=="right_first"
	var primary:=scene.control_action(&"primary_fire")
	var old_profile:Dictionary=scene._core_record_probe_store.profile.duplicate(true)
	scene.run.primary_tier=tier
	var max_rank:=tier
	var before_boss:=0.0;var last_wave:=-1
	var gates:={}
	var contacts:Array[Dictionary]=[]
	var quiet:=0;var worst_quiet:=0;var extra_quiet:=0;var worst_extra:=0
	var kills:={}
	var exits:={}
	var crossings:={}
	var boss_rail_ticks:=0;var boss_rail_safe:=0
	var boss_commits:={}
	var late_persist:=false;var observed_late:=0
	var actual_early_cancel:=false
	var boss_prefire:=0
	var controlled_at_boss:=false
	var real_hit:=false
	var hit_rank:=[-1,-1]
	var on_damage:=func(row:Dictionary):contacts.append(row.duplicate(true))
	var on_defeat:=func(wave:int,id:StringName,_position:Vector2):
		if wave>=6:kills[String(id)]=snappedf(scene.run.elapsed_time-waves._wave_started_at,0.001)
	var on_exit:=func(wave:int,id:StringName,_position:Vector2):
		if wave>=6:exits[String(id)]=snappedf(scene.run.elapsed_time-waves._wave_started_at,0.001)
	scene.run.core_damage_accepted.connect(on_damage)
	waves.authored_enemy_defeated.connect(on_defeat);waves.authored_enemy_exited.connect(on_exit)
	for tick in 45000:
		if not scene.run.is_alive() or (scene._terminal!=null and scene._terminal.outcome!=Terminal.Outcome.FIGHTING):break
		var wave:int=waves.wave_index
		var age:float=scene.run.elapsed_time-waves._wave_started_at
		if wave!=last_wave:
			gates[str(wave)]=snappedf(scene.run.elapsed_time,0.001);last_wave=wave
			if wave==8:before_boss=scene.run.elapsed_time
		var target:=570.0;var fire:=true
		if wave<8:
			var cost:=INF
			for enemy in waves.live_enemies:
				if not waves.can_damage(enemy):continue
				var speed:=465.0 if scene._cannon.module_id=="plasma_spreader" else 800.0
				var travel:=0.0 if scene._cannon.module_id=="threadbeam" else maxf(0.0,ship.position.y-enemy.position.y)/speed
				var future:Vector2=enemy.route.position_at(scene.run.elapsed_time-enemy.started_at+travel)
				var distance:=absf(ship.position.x-future.x)-(720.0 if enemy.required else 0.0)
				if wave==6 and choice=="interrupt" and enemy.spawn.id==&"x09_forge_support":distance-=1200.0
				if distance<cost:cost=distance;target=aimed(scene,future)
			var nearest:=INF
			for item in scene._range._pickups:
				if item.position.y<ship.position.y-235.0 or item.position.y>ship.position.y+30.0:continue
				var useful:bool=(item.kind==Run.Pickup.WEAPON and scene.run.primary_tier<15) or (item.kind==Run.Pickup.SHIELD and scene.run.passive_shields<3) or (item.kind==Run.Pickup.MISSILE and scene.run.missile_charges<scene.run.missile_capacity)
				if useful and absf(ship.position.x-item.position.x)<nearest:nearest=absf(ship.position.x-item.position.x);target=item.position.x
			if wave==6 and choice=="cross" and age<3.05:
				target=120.0 if mirror else 600.0;fire=false
			if wave==7 and age<3.0 and age>=2.65:
				target=120.0 if mirror else 600.0;fire=false
			for enemy in waves.live_enemies:
				if enemy.definition.behavior==EnemyDefinition.Behavior.WRAITH and scene.run.elapsed_time-enemy.started_at<3.0 and enemy.position.y>690.0:
					target=575.0 if enemy.route.points[0].x<360.0 else 145.0;break
			var rail:=waves.current_rail()
			if rail!=null:
				var key:="%d:%d"%[wave,scene.encounter.waves[wave].rails.find(rail)]
				if not crossings.has(key):crossings[key]={"active":0,"safe":0,"entry":snappedf(ship.position.x,0.001)}
				target=rail.escape_x
				if waves.rail_active(rail):
					crossings[key].active+=1
					var left:=minf(ship.position.x,scene._previous_ship_position.x)-Vanguard.CONTACT_RADIUS
					var right:=maxf(ship.position.x,scene._previous_ship_position.x)+Vanguard.CONTACT_RADIUS
					if right<rail.left or left>rail.right:crossings[key].safe+=1
			else:target=safe_target(scene,target)
			var threats:=int(rail!=null)+int(not scene._bolts.is_empty())
			for enemy in waves.live_enemies:
				if enemy.visibility>=1.0 and enemy.position.y>=0.0 and enemy.position.y<=ship.position.y:threats+=1
			if threats==0:
				quiet+=1;worst_quiet=maxi(worst_quiet,quiet)
				if wave>=6:extra_quiet+=1;worst_extra=maxi(worst_extra,extra_quiet)
			else:quiet=0;extra_quiet=0
		elif scene._terminal!=null:
			var boss:=scene._terminal as Overseer
			var active:=boss.active_pressure_rail()
			var side_target:=boss.target_center(boss.side+1)
			var core_target:=boss.target_center(0)
			if intentional_rail_hit and not controlled_at_boss:
				# Explicit high-rank no-shield contact control, not ordinary
				# slot/drop behavior. Remain in a real locked rail to
				# verify that it actually participates in Core collision.
				scene.run.passive_shields=0;scene.run.invulnerability_remaining=0
				hit_rank[0]=scene.run.primary_tier;controlled_at_boss=true
			if intentional_rail_hit and not real_hit and contacts.any(func(r):return r.source==Run.ContactSource.RAIL and String(r.get("cause",""))=="Forge rail"):
				real_hit=true;hit_rank[1]=scene.run.primary_tier
			var heat_or_commit:bool=boss.phase in [Overseer.Phase.COMMITTED,Overseer.Phase.HEAT_PULSE]
			if active!=null:
				boss_rail_ticks+=1
				var left:=minf(ship.position.x,scene._previous_ship_position.x)-Vanguard.CONTACT_RADIUS
				var right:=maxf(ship.position.x,scene._previous_ship_position.x)+Vanguard.CONTACT_RADIUS
				if right<active.left or left>active.right:boss_rail_safe+=1
				var serial:=boss.pressure_rail_serial()
				if not boss_commits.has(serial):boss_commits[serial]={"left":active.left,"right":active.right,"id":String(active.attack_id),"ticks":0,"safe_ticks":0}
				var recorded:Dictionary=boss_commits[serial]
				check(recorded.left==active.left and recorded.right==active.right and recorded.id==String(active.attack_id),"Actual committed boss rail remains immutable")
				recorded.ticks+=1
				if right<active.left or left>active.right:recorded.safe_ticks+=1
				if boss.late_interrupts>observed_late and boss.phase==Overseer.Phase.COMMITTED:late_persist=true
			observed_late=boss.late_interrupts
			if boss.early_interrupts>0 and boss._cancelled!=null and boss._rail!=boss._cancelled:actual_early_cancel=true
			var travel:=maxf(0.0,(scene.global_transform.affine_inverse()*scene._muzzle.global_transform).origin.y-core_target.y)/(480.0 if scene._cannon.module_id=="plasma_spreader" else 800.0)
			if scene._cannon.module_id=="threadbeam":travel=0.0
			var prefire_role:bool=scene._cannon.module_id in ["plasma_spreader","flare_cannon","crossline_cannon"]
			fire=false
			match boss.phase:
				Overseer.Phase.WARNING:
					if intentional_rail_hit and not real_hit:
						target=side_target.x;fire=false
					elif choice=="interrupt":
						target=aimed(scene,side_target);fire=boss.exposed(boss.side+1) and absf(target-ship.position.x)<22.0
					elif boss.elapsed<1.07:
						target=aimed(scene,side_target)
						fire=boss.elapsed>=1.025 and absf(target-ship.position.x)<18.0
					else:target=boss._rail.escape_x
				Overseer.Phase.COMMITTED,Overseer.Phase.HEAT_WARNING,Overseer.Phase.HEAT_PULSE:
					target=aimed(scene,core_target)
					# Keep the actual current lane safe, including angled
					# weapon pilot aim; rail is immutable after commitment.
					var guard=active if active!=null else boss._rail
					if target>=guard.left-Vanguard.CONTACT_RADIUS-18 and target<=guard.right+Vanguard.CONTACT_RADIUS+18:target=guard.escape_x
					fire=prefire_role and boss.seconds_until_vent()<=travel+0.06 and absf(target-aimed(scene,core_target))<20.0 and absf(target-ship.position.x)<22.0
				Overseer.Phase.COOLDOWN:
					target=aimed(scene,core_target);fire=prefire_role and boss.seconds_until_vent()<=travel+0.06 and absf(target-ship.position.x)<22.0
				Overseer.Phase.OPEN:
					target=aimed(scene,core_target);fire=absf(target-ship.position.x)<22.0
			if intentional_rail_hit and not real_hit and boss.phase==Overseer.Phase.COMMITTED:target=side_target.x;fire=false
			if fire and prefire_role and boss.phase!=Overseer.Phase.OPEN:boss_prefire+=1
		else:target=218.0;fire=false
		if fire:Input.action_press(primary)
		else:Input.action_release(primary)
		steer(scene,target,mouse);scene._physics_process(STEP)
		max_rank=maxi(max_rank,scene.run.primary_tier)
	for action in [primary,&"steer_left",&"steer_right"]:Input.action_release(action)
	scene.run.core_damage_accepted.disconnect(on_damage);waves.authored_enemy_defeated.disconnect(on_defeat);waves.authored_enemy_exited.disconnect(on_exit)
	var boss:=scene._terminal as Overseer
	var complete:=boss!=null and boss.outcome==Terminal.Outcome.VICTORY and waves.budget.ended and not waves.budget.failed
	var receipt:Dictionary=scene._expert_foundation.stage_receipt()
	var trace:Array=scene._manifest_recovery.trace
	var tokens:Dictionary={}
	for slot in ColonyRecovery.SLOTS+ColonyRecovery.EXPERT_COLONY_EXTRA:tokens[slot[0]]=slot
	var unique:={}
	for event in trace:
		check(tokens.has(event.id),"Actual exact Colony adaptive source")
		if event.has("outcome"):
			check(not unique.has(event.id),"No duplicate source slot")
			unique[event.id]=true
			if event.sample>=0:check(event.sample==Drop.sample_uint32(scene.expert_foundation_attempt().seed.loot,event.id),"Actual same independent adaptive rate and keyed RNG")
	var carrier:=scene.run.pending_unlocks.has(&"rail_capacitor")
	var row:={"choice":choice,"shape":manifest.choice,"base_shape":"/".join(manifest.base.trial_variants),"entry":tier,"mouse":mouse,"primary":scene._cannon.module_id,"finish":scene.run.primary_tier,"peak_tier":max_rank,"actual_seconds":snappedf(scene.run.elapsed_time,0.001),"preboss_seconds":snappedf(before_boss,0.001),"gates":gates,"quiet_seconds":snappedf(worst_quiet*STEP,0.001),"extra_quiet_seconds":snappedf(worst_extra*STEP,0.001),"kills":kills,"exits":exits,"carrier":carrier,"crossings":crossings,"boss_rail_ticks":boss_rail_ticks,"boss_rail_safe":boss_rail_safe,"boss_commits":boss_commits,"late_persist":late_persist,"early_cancel":actual_early_cancel,"boss_prefire":boss_prefire,"intentional_rail_hit":intentional_rail_hit,"actual_hit":real_hit,"hit_rank":hit_rank,"contacts":contacts.size(),"absorbed":contacts.filter(func(r):return r.absorbed).size(),"rail_contacts":contacts.filter(func(r):return r.source==Run.ContactSource.RAIL).size(),"boss":boss.proof() if boss!=null else {},"offered":trace.filter(func(r):return r.get("outcome")==Drop.Outcome.OFFERED).size(),"collected":trace.filter(func(r):return r.get("removed")==&"collected").size(),"extra_events":trace.filter(func(r):return String(r.id).begins_with("expert.")),"complete":complete,"accepted":scene.expert_diagnostic_completed(),"banked":scene._victory_saved,"resolved_q":waves.budget.resolved_q,"seed_root":scene.expert_foundation_attempt().seed.root}
	print("X09 trace ",JSON.stringify(row))
	if complete:
		check(row.accepted and receipt.core.route==Fit.COLONY and receipt.resolved_q==324 and not receipt.public_eligible and row.carrier and row.kills.has("x09_forge_carrier") and not row.banked and scene._core_record_probe_store.profile==old_profile and not scene.get_node("%SaveRetry").visible and scene.get_node("%NextSector").visible==journey_flow,"Actual X09 complete requires original marked carrier and logistics role, local receipt only")
		check(crossings.size()==7 and crossings.values().all(func(c):return c.active>0 and c.active==c.safe),"Actual seven preboss safe rail passages")
		if intentional_rail_hit:
			check(real_hit and hit_rank[0]==15 and hit_rank[1]==14 and row.rail_contacts>=1 and boss_rail_ticks>boss_rail_safe,"Actual deliberate locked boss rail accepts physical unshielded one-rank contact, then clear")
		else:check(boss_rail_ticks>0 and boss_rail_safe==boss_rail_ticks and row.rail_contacts==0,"Actual all boss rails traversed safely")
		check(row.extra_quiet_seconds<=3.0,"Actual new packet quiet stays within diagnostic target")
		if choice=="interrupt":check(row.boss.early_interrupts>0 and row.early_cancel and row.boss.early_heat_rails>0,"Actual distinct eligible emitter interrupt suppresses its original rail")
		else:check(row.boss.committed_rails>0,"Actual real committed wide rail remains live until cooldown")
		check(scene._core_record_probe_store.bank_expert_foundation(receipt,scene._expert_foundation)==ERR_INVALID_DATA,"No persistent Expert bank from stage-local receipt")
	else:check(false,"Actual expanded Colony clear")
	return row


func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var prev_roots:=stage_roots();var roots:=foundry_roots()
	var store:=fresh("user://c16-probe/x09-auth.save")
	var auth:=await normal_warden_chain(store)
	if auth==null:quit(1);return
	var prior:=Fit.inspect(store,Fit.ROUTE,Fit.current_draft(store),true)
	var selected:=Fit.inspect(store,Fit.COLONY,Fit.current_draft(store),true)
	check(prior.ok and selected.ok,"Actual guarded starter fitting in both stages")
	var normal_scene:=current_scene as Sortie
	normal_scene.set_physics_process(false);normal_scene._ship.set_physics_process(false)
	if normal_scene._core_bindings!=null:
		normal_scene._core_bindings.release();normal_scene._core_bindings=null
	for tier in [1,11,15]:
		for mouse in [false,true]:
			for choice in ["interrupt","cross"]:
				var scene:=await mount_foundry(store,auth,prior.fit,selected.fit,prev_roots.left_first,roots["right_first" if mouse else "left_first"],mouse)
				if scene==null:quit(1);return
				var row:=guide_foundry(scene,mouse,tier,choice);foundry_rows.append(row)
				scene.queue_free();await process_frame
	# Matched same-layout device comparisons at actual expected entry.
	for mouse in [false,true]:
		for choice in ["interrupt","cross"]:
			var scene:=await mount_foundry(store,auth,prior.fit,selected.fit,prev_roots.left_first,roots["left_first" if mouse else "right_first"],mouse)
			if scene==null:quit(1);return
			var row:=guide_foundry(scene,mouse,11,choice);foundry_rows.append(row)
			scene.queue_free();await process_frame
	for module in ["warden_plasma_cannon","plasma_spreader"]:
		var fit_draft:=Fit.current_draft(store);fit_draft.gear.primary=module;fit_draft.gear.utility="engine_accelerator";fit_draft.secondary_path="A";fit_draft.utility_path="A"
		var chosen:=Fit.inspect(store,Fit.COLONY,fit_draft,true);check(chosen.ok,"Actual owned heavy/broad stage fit")
		if not chosen.ok:continue
		for mouse in [false,true]:
			var scene:=await mount_foundry(store,auth,prior.fit,chosen.fit,prev_roots.left_first,roots["right_first" if mouse else "left_first"],mouse)
			if scene==null:quit(1);return
			var row:=guide_foundry(scene,mouse,15,"cross");row["selected_fit"]=true;foundry_rows.append(row)
			scene.queue_free();await process_frame
	check(foundry_rows.any(func(r):return r.boss.late_interrupts>0 and r.late_persist),"Actual late emitter destruction preserves committed rail")
	var hit_scene:=await mount_foundry(store,auth,prior.fit,selected.fit,prev_roots.left_first,roots.left_first,false)
	if hit_scene==null:quit(1);return
	var hit_row:=guide_foundry(hit_scene,false,15,"cross",true);foundry_rows.append(hit_row)
	hit_scene.queue_free();await process_frame
	var failed:=await mount_foundry(store,auth,prior.fit,selected.fit,prev_roots.left_first,roots.left_first,false)
	var old_attempt:=failed.expert_foundation_attempt();var prior_stage:Dictionary=failed._expert_foundation._prior_stages[0]
	failed.run.primary_tier=1;failed.run.passive_shields=0;failed.run.invulnerability_remaining=0
	failed._launch_terminal_bolt(failed._ship.position,Vector2.DOWN);failed._physics_process(STEP)
	check(not failed.run.is_alive() and failed._waves.budget.failed and failed._expert_foundation.stage_receipt().is_empty(),"Actual fatal X09 cannot mint local result")
	failed.get_node("%RetryButton").pressed.emit();await quiet(failed)
	var next_attempt:=failed.expert_foundation_attempt()
	check(next_attempt.origin==old_attempt.origin and next_attempt.revision==1 and next_attempt.receipt!=old_attempt.receipt and next_attempt.seed.enemy!=old_attempt.seed.enemy and next_attempt.seed.loot!=old_attempt.seed.loot and failed.run.primary_tier==ColonyRecovery.EXPERT_COLONY_ENTRY and failed.run.passive_shields==0 and is_same(prior_stage,failed._expert_foundation._prior_stages[0]) and XColony.verify(failed.expert_stage_manifest()),"Actual stage Retry fresh independent seeds, entry and retained exact prefix")
	failed.queue_free();await process_frame
	check(live.profile==untouched,"No public profile mutation")
	normal_scene.queue_free();await process_frame;store.free()
	print("X09 actual stages ",JSON.stringify(foundry_rows))
	print("X09 Expert Colony stage rows=",foundry_rows.size()," failures=",failures)
	quit(int(failures>0))
