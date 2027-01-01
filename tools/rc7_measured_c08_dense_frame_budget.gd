extends "rc7_measured_c07_actual_frame_budget.gd"
## Optional heavy real route CPU sampling; separate actual authored boss-only
## mode witness (not full Bullet Hell boss pressure). No gameplay mutation.
const LabAPI:=preload("res://rc/test_lab.gd")
const FitAPI:=preload("res://profile/core_fit_contract.gd")
const SeedAPI:=preload("res://combat/core_attempt_seed.gd")
const PacingAPI:=preload("res://combat/pressure/hardening_pacing.gd")

class DenseDrawProbe extends Node2D:
	var scene:Sortie
	var visual:Dictionary
	var recorded:Array=[]
	func _draw()->void:
		if not is_instance_valid(scene):return
		var t:=Time.get_ticks_usec()
		scene._range.draw(self,visual)
		var a:=Time.get_ticks_usec()
		scene._cannon.draw(self,visual)
		var b:=Time.get_ticks_usec()
		recorded.append([a-t,b-a])

func open_dense(mode:String)->Sortie:
	Route.open_normal_title(self,store)
	await scene_changed;await frames(3)
	var menu:Node=current_scene
	if not press(menu.options,"Campaign"):return null
	await frames(3)
	var tabs:Node=menu.campaign_tabs_control()
	if not press(tabs,"CampaignTab"+mode):return null
	await frames(3)
	if not press(menu.options,mode+"ReplayFinalArmada"):return null
	await frames(3)
	var panel:Node=menu.get_node_or_null("FullBulletBriefing")
	if not check(panel!=null,"Actual dense mode fitting"):return null
	if not press(panel,"LaunchFullBulletStage"):return null
	await scene_changed
	var scene:=current_scene as Sortie
	if not check(scene!=null and scene.sector_id=="final_armada" and scene._range.physical_drop_origins and scene.run.is_alive(),"Actual admitted physical dense Final Armada"):return null
	var manifest:Dictionary=scene.private_strategy_manifest()
	var attempt:Dictionary=scene.qualification_attempt()
	if not check(not manifest.is_empty() and not attempt.is_empty() and scene.encounter==manifest.encounter and scene._waves.budget._receipts==manifest.receipts,"Actual mode source and immutable receipts"):return null
	if not check(Bank.rows().any(func(row):return row.root==attempt.seed.root and row.source_signature==manifest.source_signature and row.total_q==manifest.total_q),"Exact certified cyclic bank root"):return null
	if not check(scene.run.primary_tier_cap==(30 if mode=="ExpertBulletCampaign" else 20) and not scene.full_bullet_manifest().is_empty(),"Exact dense mode and rank domain"):return null
	sources.append({"mode":mode,"route":scene.sector_id,"root":attempt.seed.root,"source":manifest.source_signature,"total_q":manifest.total_q,"entry_tier":scene.run.primary_tier})
	await freeze_controls(scene)
	return scene

func freeze_controls(scene:Sortie)->void:
	scene.set_physics_process(false);scene._ship.set_physics_process(false);scene._fittings.set_process(false)
	for player in scene.find_children("*","AudioStreamPlayer",true,false):player.stop()
	await frames(3);OS.delay_msec(75);await frames(2)
	for player in scene.find_children("*","AudioStreamPlayer",true,false):player.stream=null

func open_boss(mode:String,lab:Node)->Sortie:
	var rank:=14 if mode=="Expert" else 8
	var scene:=LabAPI.mount_current(lab,mode,"final_armada",rank,FitAPI.current_draft(lab),true) as Sortie
	if not check(scene!=null,"Actual nonbanking Lab boss mount"):return null
	var seed:=SeedAPI.derive("%032x"%31231,SeedAPI.EXPERT if mode=="Expert" else SeedAPI.NORMAL)
	if mode=="Expert":scene._expert_foundation._diagnostic_seed=seed
	else:scene._normal_campaign._diagnostic_seed=seed
	if not check(change_scene_to_node(scene)==OK,"Actual authored boss practice entry"):return null
	await scene_changed
	if not check(scene.is_private_lab() and scene._waves.private_lab_terminal_only and scene._private_lab_boss_only and scene._waves.validation_errors.is_empty() and scene.run.primary_tier==rank,"Exact nonbanking boss mode and rank"):return null
	var expected: String = "res://combat/expert_armada_admiral.tscn" if mode=="Expert" else "res://combat/command_bastion.tscn"
	var terminal:PackedScene=scene._waves.terminal_scene()
	if not check(terminal!=null and terminal.resource_path==expected,"Exact authored boss source"):return null
	sources.append({"mode":mode+" boss-only Lab","route":scene.sector_id,"seed":PacingAPI.signature(scene.internal_attempt_seed()),"source":PacingAPI.signature(scene.encounter),"receipts":PacingAPI.signature(scene._waves.budget._receipts),"terminal_scene":expected,"total_q":scene._waves.budget._total_q,"entry_tier":scene.run.primary_tier})
	await freeze_controls(scene)
	return scene

func state(scene:Sortie)->Dictionary:
	var actors:Array=[];var pickups:Array=[];var friendly:Array=[];var hostile:Array=[];var boss:Array=[]
	for actor in scene._waves.live_enemies:
		actors.append([actor.serial,actor.spawn.id,actor.health,actor.position,actor.visibility])
	for item in scene._range._pickups:pickups.append([item.kind,item.position,item.origin_id,item.provenance])
	for shot in scene._cannon.pulses:
		friendly.append([shot.position,shot.direction,shot.launch_tier,shot.profile_range,shot.split_remaining,shot.drawn_as_fork_child])
	for bolt in scene._bolts:
		var source:Array=[]
		if bolt.threat_source!=null:source=[bolt.threat_source.kind,bolt.threat_source.authored_id,bolt.threat_source.instance_serial,bolt.threat_source.launch_anchor,bolt.threat_source.committed_at]
		hostile.append([bolt.serial,bolt.position,bolt.velocity,bolt.radius,bolt.age,bolt.shieldable,source])
	if scene._terminal!=null:
		for i in scene._terminal.hp.size():boss.append([scene._terminal.hp[i],scene._terminal.target_center(i),scene._terminal.target_radius(i),scene._terminal.exposed(i)])
	return {"time":scene.run.elapsed_time,"wave":scene._waves.wave_index,"actors":actors,"pickups":pickups,"friendly":friendly,"hostile":hostile,"boss":boss,"values":scene.run.pickup_values(),"pending":scene.run.pending_unlocks.duplicate(true),"debit":scene._waves.budget.resolved_q,"receipts":JSON.stringify(scene._waves.budget._receipts).sha256_text()}

# Linux diagnostic only: current main thread's own runtime counters.
# The OS may update these in coarse accounting ticks. Do not infer
# individual slow-step CPU or wait from a quantized counter delta.
func scheduler_now()->Array:
	var f:=FileAccess.open("/proc/thread-self/schedstat",FileAccess.READ)
	if f==null:return []
	var fields:=f.get_line().split(" ",false);f.close()
	if fields.size()!=3:return []
	return [int(fields[0]),int(fields[1]),int(fields[2])]

func measure_route(scene:Sortie,label:String,is_boss:bool,draw_samples:bool)->Dictionary:
	var combined:Array=[];var ship_times:Array=[];var sortie_times:Array=[];var fittings_times:Array=[]
	var fight:Array=[];var samples:Array=[];var slow:Array=[];var range_standard:Array=[];var range_contrast:Array=[];var primary_standard:Array=[];var primary_contrast:Array=[]
	var peak_friendly:=0;var peak_hostile:=0;var peak_enemies:=0;var peak_total:=0;var terminal_tick:=-1;var terminal_source:=""
	var probe:=DenseDrawProbe.new()
	var sched_enabled:bool="--scheduler-sample" in OS.get_cmdline_user_args()
	var sched_cpu:Array=[];var sched_wait:Array=[];var sched_slow:Array=[];var sched_missing:=0
	if sched_enabled:
		var c0:=scheduler_now();var t0:=Time.get_ticks_usec()
		var z:=0
		while Time.get_ticks_usec()-t0<20000:z+=1
		var c1:=scheduler_now()
		check(c0.size()==3 and c1.size()==3 and c1[0]-c0[0]>10000000 and z>0,"Self-only scheduler clock positive busy control")
	if draw_samples:
		root.add_child(probe);await process_frame
		probe.scene=scene;probe.visual=live.profile.settings.duplicate()
		probe.visual["Core threat sources"]=true;probe.visual["High contrast"]=false
	for i in (3600 if is_boss else 14400):
		if not scene.run.is_alive() or (scene._terminal!=null and (not is_boss or scene._terminal.outcome!=0)):break
		var before_clock:Array=scheduler_now() if sched_enabled else []
		var durations:=timed_pilot(scene,false)
		var after_clock:Array=scheduler_now() if sched_enabled else []
		var total:int=durations[0]+durations[1]+durations[2]
		if sched_enabled:
			if before_clock.size()!=3 or after_clock.size()!=3 or after_clock[0]<before_clock[0] or after_clock[1]<before_clock[1]:sched_missing+=1
			else:
				var cpu_ns:int=after_clock[0]-before_clock[0]
				var wait_ns:int=after_clock[1]-before_clock[1]
				sched_cpu.append(cpu_ns);sched_wait.append(wait_ns)
				if total>=4000:sched_slow.append([i,total,cpu_ns,wait_ns,after_clock[2]-before_clock[2]])
		combined.append(total);ship_times.append(durations[0]);sortie_times.append(durations[1]);fittings_times.append(durations[2])
		var fr:=scene._cannon.pulses.size();var ho:=scene._bolts.size()
		peak_friendly=maxi(peak_friendly,fr);peak_hostile=maxi(peak_hostile,ho);peak_total=maxi(peak_total,fr+ho);peak_enemies=maxi(peak_enemies,scene._waves.live_enemies.size())
		if scene._terminal!=null:
			if terminal_tick<0:terminal_tick=i;terminal_source=scene._terminal.scene_file_path
			fight.append(total)
		if total>=4000:slow.append([i,total,durations,scene._waves.wave_index,fr,ho,scene._terminal!=null])
		if i%120==119:
			var prior:=state(scene);samples.append(prior)
			if draw_samples:
				for high:bool in ([false,true] if i%240==119 else [true,false]):
					probe.visual["High contrast"]=high
					probe.recorded.clear();probe.queue_redraw();await process_frame
					check(probe.recorded.size()==1,"Exact real range/primary draw callback")
					if probe.recorded.size()==1:
						if high:range_contrast.append(probe.recorded[0][0]);primary_contrast.append(probe.recorded[0][1])
						else:range_standard.append(probe.recorded[0][0]);primary_standard.append(probe.recorded[0][1])
				check(state(scene)==prior,"Both actual visual callbacks leave authoritative state intact")
	if draw_samples:probe.scene=null;probe.queue_free();await process_frame
	else:probe.free()
	release_controls(scene)
	check(not combined.is_empty() and scene._waves.validation_errors.is_empty() and not scene._victory_saved,"Real nonbanking valid sample")
	if is_boss:check(terminal_tick>=0 and terminal_source==sources.back().terminal_scene and fight.size()>0,"Natural actual boss mount and sampled fight")
	var row:Dictionary={"label":label,"ticks":combined.size(),"seconds":scene.run.elapsed_time,"wave":scene._waves.wave_index,"end_alive":scene.run.is_alive(),"peak_enemies":peak_enemies,"peak_friendly":peak_friendly,"peak_hostile":peak_hostile,"peak_total":peak_total,"terminal_tick":terminal_tick,"terminal_source":terminal_source,"terminal_steps":fight.size(),"ship":stats(ship_times),"sortie":stats(sortie_times),"fittings":stats(fittings_times),"combined":stats(combined),"slow_over_4ms":slow,"state_sha":JSON.stringify(samples).sha256_text(),"samples":samples.size()}
	if not fight.is_empty():row["terminal_combined"]=stats(fight)
	if sched_enabled:
		check(sched_missing==0 and sched_cpu.size()==combined.size(),"Every own-main-thread scheduler sample valid")
		row["scheduler"]={"cpu_ns":stats(sched_cpu),"wait_ns":stats(sched_wait),"slow":sched_slow,"missing":sched_missing}
	if draw_samples and not range_standard.is_empty():
		row.merge({"draw_pairs":range_standard.size(),"range_standard":stats(range_standard),"range_contrast":stats(range_contrast),"primary_standard":stats(primary_standard),"primary_contrast":stats(primary_contrast)})
	return row

func verify()->void:
	var fixture:=OS.get_environment("PERF_FIXTURE")
	if not check(Scope.cyclic_active() and FileAccess.get_sha256(fixture)==FIXTURE_SHA,"Exact export and fixture"):quit(2);return
	root.size=Vector2i(720,960)
	live=root.get_node("LocalProfile");live_before=live.profile.duplicate(true)
	store=Store.new();store.save_path=Scope.campaign_path()
	for key in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(key,true)
	store.profile=store._read_valid(fixture);profile_before=store.profile.duplicate(true)
	if not check(not profile_before.is_empty(),"Actual generated profile"):await finish();quit(2);return
	save_existed=FileAccess.file_exists(store.save_path);save_sha=FileAccess.get_sha256(store.save_path) if save_existed else ""
	var rows:Array=[];var draw_samples:= "--draw-samples" in OS.get_cmdline_user_args()
	for mode in ["BulletCampaign","ExpertBulletCampaign"]:
		var scene:=await open_dense(mode)
		if scene==null:break
		var row:=await measure_route(scene,mode,false,draw_samples)
		rows.append(row);print("DENSE FRAME "+JSON.stringify(row));await leave(scene)
	var lab:=LabAPI.fresh();var before:Dictionary=lab.profile.duplicate(true)
	var lab_path:String=lab.save_path;var lab_sha:=FileAccess.get_sha256(lab_path) if FileAccess.file_exists(lab_path) else ""
	for mode in ["Normal","Expert"]:
		var scene:=await open_boss(mode,lab)
		if scene==null:break
		var row:=await measure_route(scene,mode+" boss-only Lab",true,draw_samples)
		rows.append(row);print("DENSE FRAME "+JSON.stringify(row))
		# Explicit fresh actual title entry frees transient nonbanking Lab scene.
		var old:WeakRef=weakref(scene)
		Route.open_normal_title(self,store);await scene_changed;await frames(4)
		check(not is_instance_valid(old.get_ref()),"Previous actual boss-only sortie freed")
	var unchanged:bool=store.profile==profile_before and live.profile==live_before and FileAccess.file_exists(store.save_path)==save_existed and (not save_existed or FileAccess.get_sha256(store.save_path)==save_sha) and FileAccess.get_sha256(fixture)==FIXTURE_SHA and lab.profile==before and (FileAccess.get_sha256(lab_path) if FileAccess.file_exists(lab_path) else "")==lab_sha
	check(unchanged and sources.size()==4 and rows.size()==4,"Four real sources, generated and user profiles unchanged")
	print("DENSE FRAME RESULT "+JSON.stringify({"sources":sources,"rows":rows.size(),"profile_unchanged":unchanged,"failures":failures}))
	await finish();lab.free();quit(int(not failures.is_empty()))
