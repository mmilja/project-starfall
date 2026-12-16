extends "x07_expert_crossline_smoke.gd"

const Stage := preload("res://profile/expert_stage_session.gd")
const StageLibrary := preload("res://combat/pressure/expert_orbital_library.gd")
const StageRecovery := preload("res://combat/expert_orbital_recovery.gd")
const Commander := preload("res://combat/expert_orbital_command.gd")
var stage_rows:Array[Dictionary]=[]


func stage_roots()->Dictionary:
	var result:={}
	for i in 4096:
		var root_id:="%032x"%i
		var seed:=Seed.derive(root_id,Seed.EXPERT)
		var manifest:=StageLibrary.compile("%016x"%seed.enemy)
		check(manifest.ok and StageLibrary.verify(manifest) and manifest.total_q==419 and manifest.receipts[3].start_q==102 and manifest.receipts[6].start_q==170,"Exact new source prices and unchanged gates")
		if not manifest.ok:return {}
		var key:String=manifest.choice
		if not result.has(key):result[key]=root_id
		if result.size()==2:break
	return result


func mount_stage(store:Node,auth:Session,fit:Dictionary,root_id:String)->Sortie:
	var session:=Stage.start_orbital(store,auth,fit,root_id) as Stage
	if session==null:
		check(false,"Exact same-store stage admission")
		return null
	var scene:=Fit.scene_for(fit).instantiate() as Sortie
	scene.sector_id=Fit.ROUTE;scene.encounter=Library.Source
	check(not scene.configure_expert_foundation_control(store,session,fit),"Expanded stage cannot substitute existing diagnostic control")
	check(scene.configure_expert_stage_control(store,session,fit),"Actual guarded expanded stage bound")
	for audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stream=null
	root.add_child(scene);await quiet(scene)
	var manifest:=scene.expert_stage_manifest()
	check(StageLibrary.verify(manifest) and scene._waves.budget!=null and scene.run.primary_tier==StageRecovery.ENTRY and scene.run.primary_tier_cap==15 and scene.run.passive_shields==0 and scene.run.passive_shield_cap==3 and scene._adaptive_pickup is StageRecovery and scene.expert_foundation_attempt().origin.qualification==Stage.QUAL_STAGE,"Actual expanded stage starts approved candidate entry and exact recovery/seed")
	return scene


func aimed(scene:Sortie,point:Vector2)->float:
	match scene._cannon.module_id:
		"flare_cannon":return flare_aim(scene,point)
		"crossline_cannon":return crossline_aim(scene,point)
	return clampf(point.x,LEFT,RIGHT)


func guide_stage(scene:Sortie,mouse:bool,start_tier:int,choice:String,focus_escape_rook:=false,journey_flow:=false)->Dictionary:
	var waves:=scene._waves;var ship:=scene._ship
	var manifest:=scene.expert_stage_manifest()
	var right:bool=manifest.choice=="right_first"
	var primary:=scene.control_action(&"primary_fire")
	var old_profile:Dictionary=scene._core_record_probe_store.profile.duplicate(true)
	scene.run.primary_tier=start_tier
	var peak_tier:=start_tier
	var contact_rows:Array=[]
	var kills:={}
	var bolt_seen:={}
	var support_shots:=0
	var rail_active_ticks:=0
	var rail_safe_ticks:=0
	var rail_gap_margin:=INF
	var quiet:=0;var worst_quiet:=0
	var new_quiet:=0;var worst_new_quiet:=0
	var before_boss:=0.0;var last_wave:=-1
	var gates:={}
	var commit_crosses:=0
	var commit_lane_start:float=INF
	var pending_commit:=false
	var observed_commits:=0
	var actual_boss_bolts:=0
	var late_persist:=false
	var last_late:=0
	var seen_boss_bolts:={}
	var target_aim:=360.0
	var prefire_frames:=0
	var on_damage:=func(row:Dictionary):contact_rows.append(row.duplicate(true))
	var on_defeat:=func(wave:int,id:StringName,_position:Vector2):
		if wave>=9:kills[String(id)]=snappedf(scene.run.elapsed_time-waves._wave_started_at,0.001)
	scene.run.core_damage_accepted.connect(on_damage)
	waves.authored_enemy_defeated.connect(on_defeat)
	for tick in 45000:
		if not scene.run.is_alive() or (scene._terminal!=null and scene._terminal.outcome!=Terminal.Outcome.FIGHTING):break
		var wave:int=waves.wave_index
		var age:float=scene.run.elapsed_time-waves._wave_started_at
		if wave!=last_wave:
			gates[str(wave)]=snappedf(scene.run.elapsed_time,0.001);last_wave=wave
			if wave==11:before_boss=scene.run.elapsed_time
		var target:=360.0;var fire:=true
		if wave<11:
			var cost:=INF
			for enemy in waves.live_enemies:
				if not waves.can_damage(enemy):continue
				var speed:=465.0 if scene._cannon.module_id=="plasma_spreader" else 800.0
				var travel:=0.0 if scene._cannon.module_id=="threadbeam" else maxf(0.0,ship.position.y-enemy.position.y)/speed
				var future:Vector2=enemy.route.position_at(scene.run.elapsed_time-enemy.started_at+travel)
				var distance:=absf(ship.position.x-future.x)-(720.0 if enemy.required else 0.0)
				if wave==9 and choice=="interrupt" and enemy.spawn.id==&"x08_flank_relay":distance-=1200.0
				if wave==10 and focus_escape_rook and age>5.3 and enemy.spawn.id==&"x08_cross_rook":distance-=1200.0
				if distance<cost:cost=distance;target=aimed(scene,future)
			var nearest:=INF
			for item in scene._range._pickups:
				if item.position.y<ship.position.y-235.0 or item.position.y>ship.position.y+30.0:continue
				var useful:bool=(item.kind==Run.Pickup.WEAPON and scene.run.primary_tier<15) or (item.kind==Run.Pickup.SHIELD and scene.run.passive_shields<3) or (item.kind==Run.Pickup.MISSILE and scene.run.missile_charges<scene.run.missile_capacity)
				if useful and absf(ship.position.x-item.position.x)<nearest:nearest=absf(ship.position.x-item.position.x);target=item.position.x
			if wave==9 and choice=="interrupt" and age<3.2:
				for enemy in waves.live_enemies:
					if enemy.spawn.id==&"x08_flank_relay":target=aimed(scene,enemy.route.position_at(age-enemy.spawn.at_seconds+0.65));break
			if wave==9 and choice=="cross" and age<3.40:
				target=120.0 if right else 600.0;fire=false
			for enemy in waves.live_enemies:
				if enemy.definition.behavior!=EnemyDefinition.Behavior.WRAITH:continue
				var sweep_age:float=scene.run.elapsed_time-enemy.started_at
				if sweep_age<3.0 and enemy.position.y>690.0 and not (wave==10 and focus_escape_rook and age>5.3):
					target=575.0 if enemy.route.points[0].x<360.0 else 145.0
					break
			# Use actual source warning/active geometry, not a shield.
			if wave==10:
				var rail:=waves.current_rail()
				if rail!=null:
					target=rail.escape_x
					if waves.rail_active(rail):
						rail_active_ticks+=1
						var margin:float=maxf(rail.left-ship.position.x,ship.position.x-rail.right)-Vanguard.CONTACT_RADIUS
						rail_gap_margin=minf(rail_gap_margin,margin)
						if margin>0:rail_safe_ticks+=1
				elif age<3.4:
					target=600.0 if right else 120.0;fire=false
			target=safe_target(scene,target)
			var threats:=int(not scene._bolts.is_empty())+int(waves.current_rail()!=null)
			for enemy in waves.live_enemies:
				if enemy.visibility>=1.0 and enemy.position.y>=0.0 and enemy.position.y<=ship.position.y:threats+=1
			if threats==0:
				quiet+=1;worst_quiet=maxi(worst_quiet,quiet)
				if wave>=9:new_quiet+=1;worst_new_quiet=maxi(worst_new_quiet,new_quiet)
			else:quiet=0;new_quiet=0
			if wave==9:
				for bolt in scene._bolts:
					if not bolt_seen.has(bolt.serial):bolt_seen[bolt.serial]=true;support_shots+=1
		elif scene._terminal!=null:
			var boss:=scene._terminal as Commander
			var side_x:float=boss.target_center(boss.active_side+1).x
			var prefire_role:bool=scene._cannon.module_id in ["plasma_spreader","flare_cannon","crossline_cannon"]
			var travel:=maxf(0.0,(scene.global_transform.affine_inverse()*scene._muzzle.global_transform).origin.y-boss.target_center(0).y)/(480.0 if scene._cannon.module_id=="plasma_spreader" else 800.0)
			if boss.late_interrupts>last_late:
				last_late=boss.late_interrupts
				late_persist=late_persist or scene._bolts.any(func(b):return seen_boss_bolts.has(b.serial))
			if boss.committed_volleys>observed_commits:
				observed_commits=boss.committed_volleys
				commit_lane_start=ship.position.x
				pending_commit=absf(commit_lane_start-side_x)<48.0
			if pending_commit and absf(ship.position.x-side_x)>70.0:
				commit_crosses+=1;pending_commit=false
			fire=false
			match boss.phase:
				Commander.Phase.TELL:
					target=aimed(scene,boss.target_center(boss.active_side+1)) if choice=="interrupt" else side_x
					fire=choice=="interrupt" and boss.exposed(boss.active_side+1) and absf(target-ship.position.x)<24.0
				Commander.Phase.COMMITTED:
					if choice=="cross" and boss.elapsed<0.18 and boss.exposed(boss.active_side+1):
						target=aimed(scene,boss.target_center(boss.active_side+1));fire=absf(target-ship.position.x)<24.0
					else:
						target=aimed(scene,boss.target_center(0))
						fire=prefire_role and Commander.COMMITTED_OPEN-boss.elapsed<=travel+0.06 and absf(target-ship.position.x)<22.0
				Commander.Phase.EARLY_APPROACH:
					target=aimed(scene,boss.target_center(0))
					fire=prefire_role and Commander.EARLY_OPEN-boss.elapsed<=travel+0.06 and absf(target-ship.position.x)<22.0
				Commander.Phase.OPEN:
					target=aimed(scene,boss.target_center(0))
					fire=absf(target-ship.position.x)<22.0
			target_aim=target
			target=safe_target(scene,target)
			if absf(target-target_aim)>24:fire=false
			if fire and prefire_role and boss.phase in [Commander.Phase.COMMITTED,Commander.Phase.EARLY_APPROACH]:prefire_frames+=1
			for bolt in scene._bolts:
				if not seen_boss_bolts.has(bolt.serial):seen_boss_bolts[bolt.serial]=true;actual_boss_bolts+=1
		else:target=640.0;fire=false
		if fire:Input.action_press(primary)
		else:Input.action_release(primary)
		steer(scene,target,mouse);scene._physics_process(STEP)
		peak_tier=maxi(peak_tier,scene.run.primary_tier)
	for action in [primary,&"steer_left",&"steer_right"]:Input.action_release(action)
	scene.run.core_damage_accepted.disconnect(on_damage);waves.authored_enemy_defeated.disconnect(on_defeat)
	var boss:=scene._terminal as Commander
	var complete:=boss!=null and boss.outcome==Terminal.Outcome.VICTORY and waves.budget.ended and not waves.budget.failed
	var trace:Array=scene._adaptive_pickup.trace
	var unique:={}
	var tokens:Dictionary={}
	for slot in StageRecovery.SLOTS+StageRecovery.EXTRA_SLOTS:tokens[slot[0]]=slot
	for event in trace:
		check(tokens.has(event.id),"Actual stage retained canonical finite opportunity "+String(event.id))
		if event.has("outcome"):
			check(not unique.has(event.id),"No duplicate Expert opportunity")
			unique[event.id]=true
			if event.sample>=0:check(event.sample==Drop.sample_uint32(scene.expert_foundation_attempt().seed.loot,event.id),"Actual independent stage loot sample")
	var accepted:=scene.expert_diagnostic_completed()
	var stage_session:Stage=scene._expert_foundation
	var row:={"choice":choice,"shape":manifest.choice,"normal_shape":manifest.normal_choice,"mouse":mouse,"primary":scene._cannon.module_id,"entry":start_tier,"finish":scene.run.primary_tier,"peak_tier":peak_tier,"actual_seconds":snappedf(scene.run.elapsed_time,0.001),"preboss_seconds":snappedf(before_boss,0.001),"gates":gates,"quiet_seconds":snappedf(worst_quiet*STEP,0.001),"extra_quiet_seconds":snappedf(worst_new_quiet*STEP,0.001),"kills":kills,"support_bolts":support_shots,"rail_active_ticks":rail_active_ticks,"rail_safe_ticks":rail_safe_ticks,"rail_margin":snappedf(rail_gap_margin,0.001) if rail_active_ticks>0 else null,"contacts":contact_rows.size(),"absorbed":contact_rows.filter(func(r):return r.absorbed).size(),"rail_contacts":contact_rows.filter(func(r):return "rail" in String(r.get("cause","")).to_lower()).size(),"commit_crosses":commit_crosses,"boss_bolts":actual_boss_bolts,"late_persist":late_persist,"prefire_frames":prefire_frames,"focus_escape_rook":focus_escape_rook,"boss":boss.proof() if boss!=null else {},"offered":trace.filter(func(r):return r.get("outcome")==Drop.Outcome.OFFERED).size(),"collected":trace.filter(func(r):return r.get("removed")==&"collected").size(),"extra_offered":trace.filter(func(r):return String(r.id).begins_with("expert.") and r.get("outcome")==Drop.Outcome.OFFERED).size(),"extra_events":trace.filter(func(r):return String(r.id).begins_with("expert.")),"complete":complete,"accepted":accepted,"banked":scene._victory_saved,"resolved_q":waves.budget.resolved_q,"seed_root":scene.expert_foundation_attempt().seed.root}
	print("X08 trace ",JSON.stringify(row))
	if complete:
		check(accepted and stage_session.stage_receipt().resolved_q==419 and not stage_session.stage_receipt().public_eligible and not scene._victory_saved and scene._core_record_probe_store.profile==old_profile and (scene.get_node("%SaveRetry").visible==journey_flow and scene.get_node("%NextSector").visible==false if journey_flow and scene._expert_journey.origin().kind=="standalone" else not scene.get_node("%SaveRetry").visible and scene.get_node("%NextSector").visible==journey_flow),"Actual stage receipt only, no persistent bank or successor")
		check(row.rail_active_ticks>0 and row.rail_active_ticks==row.rail_safe_ticks and row.rail_contacts==0,"Actual preboss rail safe corridor all active ticks")
		check(row.boss_bolts>0 and row.boss.openings>0 and row.boss.hp[0]==0,"Actual new boss emitted real attacks and reached actual core opening/victory")
		check(row.extra_quiet_seconds<=3.0,"Actual extra packet quiet interval stays within three seconds")
		if scene._cannon.module_id=="pulse_cannon":
			if choice=="interrupt":check(row.boss.early_interrupts>0 and row.boss.early_volleys>0 and row.boss.committed_volleys==0 and row.kills.get("x08_flank_relay",999.0)<3.2,"Actual early support branch interrupts and preserves opposite attack")
			else:check(row.boss.committed_volleys>0 and row.commit_crosses>0 and row.boss.late_interrupts>0 and row.late_persist and row.support_bolts>0,"Actual committed lane crossing and late support destruction leave live bolts")
		check(scene._core_record_probe_store.bank_expert_foundation(stage_session.stage_receipt(),stage_session)==ERR_INVALID_DATA and scene._core_record_probe_snapshot.is_empty(),"Stage-local receipt cannot authorize persisted old Expert control bank")
	else:check(false,"Actual expanded stage clear")
	return row


func earn_stage_gear(path:String)->Node:
	# Earn both moved primaries by actual physical current Core drops. Keep
	# this expanded-stage diagnostic on its original source, not the RC2
	# paced recipe. Copy the exact banked profile through the real save API;
	# never manufacture ownership, a clear, or an Expert witness.
	var earned:=await earn_core_module("threadbeam")
	if earned==null:return null
	check(earned.profile.owned_modules.count("crossline_cannon")==1 and earned.profile.owned_modules.count("threadbeam")==1,"Both real Core primary capsules banked")
	var store:=fresh(path)
	# Only the genuinely earned fitting inventory carries into this separate
	# baseline diagnostic. A previous RC2 campaign completion would otherwise
	# outrank the independent baseline completion in the record ledger.
	# No copied route receipt, progress, clear or entitlement is allowed.
	var owned:Dictionary=store.fresh_profile()
	owned.owned_modules=earned.profile.owned_modules.duplicate(true)
	owned.owned_styles=earned.profile.owned_styles.duplicate(true)
	check(store.save_profile(owned)==OK,"Copy exact real earned ownership into fresh isolated baseline diagnostic")
	check(store.load_profile()==OK and store.profile==owned and store.profile.owned_modules==earned.profile.owned_modules and not store.profile.has("core_mode_records") and Session.isolated(store),"Exact cold actual six-role acquisition, no old campaign authority")
	# Dispose the finished acquisition scene before its private profile.
	# The independent baseline scene starts only after all borrowed audio,
	# source resources and the prior session have been released.
	var finished:=current_scene as Sortie
	if finished!=null:
		if finished._core_sfx!=null:finished._core_sfx.reset()
		for audio in finished.find_children("*","AudioStreamPlayer",true,false):audio.stop();audio.stream=null
		finished.queue_free()
		await process_frame
		await process_frame
	acquired_normal=null
	earned.free()
	await process_frame
	return store


func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var roots:=stage_roots()
	var layouts:={}
	for i in 32:
		var manifest:=StageLibrary.compile("%016x"%i)
		check(manifest.ok and StageLibrary.verify(manifest) and manifest.receipts[9].debit_q==36 and manifest.receipts[10].debit_q==25 and manifest.receipts[-1].debit_q==0,"Actual repriced added packets for each seed")
		if manifest.ok:layouts[manifest.normal_choice+"/"+manifest.choice]=true
	check(layouts.size()==4,"Actual independently mirrored four authored combinations")
	var valid:=StageLibrary.compile("%016x"%0)
	var altered:=valid.duplicate()
	var changed:CombatEncounter=valid.encounter.duplicate(false);changed.waves=valid.encounter.waves.duplicate()
	var bad_wave:=changed.waves[9].duplicate(false) as WaveDefinition;bad_wave.spawns=changed.waves[9].spawns.duplicate()
	var bad_spawn:=bad_wave.spawns[0].duplicate(false) as SpawnEvent;bad_spawn.at_seconds+=0.1;bad_wave.spawns[0]=bad_spawn;changed.waves[9]=bad_wave
	altered.encounter=changed;altered.make_read_only()
	check(not StageLibrary.verify(altered),"Forged same-label same-receipt source mutation denied")
	var store:=await earn_stage_gear("user://c16-probe/x08-acquired.save")
	if store==null:quit(1);return
	# Actual S1 plasma salvage and S3 emitter via independent live Normal.
	var auth:=await normal_warden_chain(store)
	if auth==null:quit(1);return
	var draft:=Fit.current_draft(store)
	var selected:=Fit.inspect(store,Fit.ROUTE,draft,true)
	check(selected.ok and draft.gear==store.STARTERS,"Actual stock starter stage fit")
	check(Stage.start_orbital(store,null,selected.fit)==null,"No live origin cannot admit stage")
	var copy_store:=Store.new();copy_store.save_path=store.save_path
	check(copy_store.load_profile()==OK and Stage.start_orbital(copy_store,auth,selected.fit)==null,"Cold copied exact banked Normal profile cannot replace live same-store authority")
	copy_store.free()
	var witness:=auth.attest_live_completion(store)
	var owned:Array=store.profile.owned_modules.duplicate();owned.sort()
	print("X08 authority ",JSON.stringify({"owned":owned,"normal_routes":witness.ordered_receipts.map(func(r):return r.route),"normal_revisions":witness.ordered_receipts.map(func(r):return r.revision),"public_eligible":witness.public_eligible,"legacy_originals":store.profile.sector_records.keys(),"legacy_remixes":store.profile.remix_records.keys()}))
	var normal_scene:=current_scene as Sortie
	normal_scene.set_physics_process(false);normal_scene._ship.set_physics_process(false)
	if normal_scene._core_bindings!=null:
		normal_scene._core_bindings.release();normal_scene._core_bindings=null
	for tier in [1,8,15]:
		for mouse in [false,true]:
			for choice in ["interrupt","cross"]:
				var scene:=await mount_stage(store,auth,selected.fit,roots["right_first" if mouse else "left_first"])
				if scene==null:quit(1);return
				var row:=guide_stage(scene,mouse,tier,choice,tier==8 and choice=="interrupt")
				stage_rows.append(row)
				scene.queue_free();await process_frame
	# Match both devices on each same layout at the expected entry rank.
	for mouse in [false,true]:
		for choice in ["interrupt","cross"]:
			var scene:=await mount_stage(store,auth,selected.fit,roots["left_first" if mouse else "right_first"])
			if scene==null:quit(1);return
			var row:=guide_stage(scene,mouse,8,choice,choice=="interrupt")
			stage_rows.append(row)
			scene.queue_free();await process_frame
	for module in ["pulse_cannon","plasma_spreader","warden_plasma_cannon","flare_cannon","threadbeam","crossline_cannon"]:
		check(module in store.profile.owned_modules,"Actually acquired stable primary "+module)
		var fit_draft:=Fit.current_draft(store)
		fit_draft.gear.primary=module;fit_draft.gear.utility="engine_accelerator";fit_draft.secondary_path="A";fit_draft.utility_path="A"
		var inspected:=Fit.inspect(store,Fit.ROUTE,fit_draft,true)
		check(inspected.ok,"Actual owned approved stage fit "+module)
		if not inspected.ok:continue
		for mouse in [false,true]:
			var scene:=await mount_stage(store,auth,inspected.fit,roots["right_first" if mouse else "left_first"])
			if scene==null:quit(1);return
			var row:=guide_stage(scene,mouse,15,"cross")
			row["selected_fit"]=true
			stage_rows.append(row)
			scene.queue_free();await process_frame
	var failed:=await mount_stage(store,auth,selected.fit,roots.left_first)
	var old_attempt:=failed.expert_foundation_attempt()
	failed.run.primary_tier=1;failed.run.passive_shields=0;failed.run.invulnerability_remaining=0
	failed._launch_terminal_bolt(failed._ship.position,Vector2.DOWN);failed._physics_process(STEP)
	check(not failed.run.is_alive() and failed._waves.budget.failed and failed._expert_foundation.stage_receipt().is_empty(),"Actual fatal stage cannot mint local result")
	failed.get_node("%RetryButton").pressed.emit();await quiet(failed)
	var next_attempt:=failed.expert_foundation_attempt()
	check(next_attempt.origin==old_attempt.origin and next_attempt.receipt!=old_attempt.receipt and next_attempt.seed.enemy!=old_attempt.seed.enemy and next_attempt.seed.loot!=old_attempt.seed.loot and failed.run.primary_tier==StageRecovery.ENTRY and failed.run.passive_shields==0 and StageLibrary.verify(failed.expert_stage_manifest()),"Actual stage Retry fresh independent seeds, entry and same origin")
	failed.queue_free();await process_frame
	check(stage_rows.any(func(r):return r.kills.has("x08_cross_rook") and r.extra_events.any(func(e):return e.id==&"expert.orbital.escape.rook" and e.has("outcome"))) and stage_rows.any(func(r):return r.extra_offered>0),"Actual extra recovery source resolved and at least one physical offer")
	check(live.profile==untouched,"No public autoload mutation")
	normal_scene.queue_free();await process_frame;store.free()
	print("X08 actual stages ",JSON.stringify(stage_rows))
	print("X08 Expert Orbital stage rows=",stage_rows.size()," failures=",failures)
	quit(int(failures>0))
