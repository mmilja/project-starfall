extends "rc7_combat_feedback_capture.gd"
## Opt-in read-only measurement of actual co-present projectile readability.
## Reuses verified campaign entry/pilot and frozen-frame capture helpers;
## no game scene, spawn, shot, source, geometry or progression mutation.
const FRIENDLY_DENSE := 8
const HOSTILE_DENSE := 6
const WITNESS_STEPS := 14400 # search horizon only, never a sector cap
const SAMPLE_INTERVAL := 6 # 100 ms sampled observations, not exact maxima
const DRAW_SAMPLES := 30
var dense_rows:Array[Dictionary]=[]
var pressure_rows:Array[Dictionary]=[]

func open_bullet_final()->Sortie:
	Route.open_normal_title(self,store)
	await scene_changed;await frames(3)
	var menu:Node=current_scene
	if not press(menu.options,"Campaign"):return null
	await frames(3)
	var tabs:Node=menu.campaign_tabs_control() if menu.has_method("campaign_tabs_control") else menu.options.get_node_or_null("CampaignModeTabs")
	if not check(tabs!=null,"Actual campaign mode tabs"):return null
	if not press(tabs,"CampaignTabBulletCampaign"):return null
	await frames(3)
	if not press(menu.options,"BulletCampaignReplayFinalArmada"):return null
	await frames(3)
	var panel:Node=menu.get_node_or_null("FullBulletBriefing")
	if not check(panel!=null,"Actual Bullet Hell fitting"):return null
	if not press(panel,"LaunchFullBulletStage"):return null
	await scene_changed
	var scene:Sortie=current_scene as Sortie
	if not check(scene!=null and scene.sector_id=="final_armada" and scene._range.physical_drop_origins and scene.run.is_alive(),"Actual admitted physical Bullet Hell Final Armada"):return null
	scene.set_physics_process(false);scene._ship.set_physics_process(false)
	var manifest:Dictionary=scene.private_strategy_manifest()
	var attempt:Dictionary=scene.qualification_attempt()
	if not check(not manifest.is_empty() and not attempt.is_empty() and scene.encounter==manifest.encounter and scene._waves.budget._receipts==manifest.receipts,"Actual Bullet source and immutable receipts"):return null
	if Scope.cyclic_active() and not check(Bank.rows().any(func(row):return row.root==attempt.seed.root and row.source_signature==manifest.source_signature and row.total_q==manifest.total_q),"Exact cyclic bank root"):return null
	sources.append({"route":"final_armada","root":attempt.seed.root,"source":manifest.source_signature,"total_q":manifest.total_q,"entry_tier":scene.run.primary_tier})
	for player in scene.find_children("*","AudioStreamPlayer",true,false):player.stop()
	await frames(3);OS.delay_msec(75);await frames(2)
	for player in scene.find_children("*","AudioStreamPlayer",true,false):player.stream=null
	return scene

func projectile_state(scene:Sortie)->Dictionary:
	# Use game-owned launch metadata, never sprite size as collision.
	# Includes off-field projectiles for frozen-state parity; visible ones
	# are counted separately for readability observations.
	var friendly:Array=[]
	for shot in scene._cannon.pulses:
		friendly.append({"at":str(shot.position),"heading":str(shot.direction),
			"launch_tier":shot.launch_tier,"range":shot.profile_range,
			"split_remaining":shot.split_remaining,"fork_child":shot.drawn_as_fork_child})
	var hostile:Array=[]
	for bolt in scene._bolts:
		var owner:Dictionary={}
		if bolt.threat_source!=null:
			var source:Variant=bolt.threat_source
			owner={"kind":source.kind,"id":source.authored_id,"serial":source.instance_serial,
				"anchor":str(source.launch_anchor),"committed_at":source.committed_at}
		hostile.append({"serial":bolt.serial,"at":str(bolt.position),"velocity":str(bolt.velocity),
			"age":bolt.age,"radius":bolt.radius,"shieldable":bolt.shieldable,"source":owner})
	return {"game":snapshot(scene),"friendly":friendly,"hostile":hostile,"primary":scene._cannon.module_id}

# Separate run-local instance allocator order from the exact authored
# actor and projectile state. Raw state and frozen-state checks remain.
# Every captured hostile must link to its actual unique live source.
func semantic_state(raw:Dictionary)->Dictionary:
	var canonical:Dictionary=raw.duplicate(true)
	var actor_ids:Dictionary={}
	var actor_serials:Dictionary={}
	var canonical_actors:Array=[]
	for actor:Array in raw.game.actors:
		var serial:int=actor[0]
		var authored_id:String=actor[1]
		check(not authored_id.is_empty() and not actor_ids.has(authored_id) and not actor_serials.has(serial),"Unique authored actor and run-local serial bijection")
		actor_ids[authored_id]=serial
		actor_serials[serial]=authored_id
		canonical_actors.append(actor.slice(1))
	canonical_actors.sort_custom(func(a:Array,b:Array)->bool:return JSON.stringify(a)<JSON.stringify(b))
	canonical.game.actors=canonical_actors
	var bolt_serials:Dictionary={}
	var canonical_bolts:Array=[]
	for bolt:Dictionary in raw.hostile:
		var serial:int=bolt.serial
		check(not bolt_serials.has(serial),"Unique actual hostile projectile serial")
		bolt_serials[serial]=true
		var owner:Dictionary=bolt.source
		check(not owner.is_empty() and actor_serials.has(owner.get("serial",-1)) and actor_serials.get(owner.get("serial",-1),"")==owner.get("id",""),"Actual hostile authored source agrees with unique live actor serial")
		var stable:Dictionary=bolt.duplicate(true)
		stable.erase("serial")
		stable.source.erase("serial")
		canonical_bolts.append(stable)
	canonical_bolts.sort_custom(func(a:Dictionary,b:Dictionary)->bool:return JSON.stringify(a)<JSON.stringify(b))
	canonical.hostile=canonical_bolts
	# Projectile serial values are observed separately: a paired run must
	# still carry the same serial set, even if simultaneous owners swap.
	var serial_set:Array=bolt_serials.keys()
	serial_set.sort()
	canonical.hostile_serial_set=serial_set
	return canonical

func active_points(scene:Sortie)->Dictionary:
	var friendly:Array[Vector2]=[]
	var hostile:Array[Vector2]=[]
	var unowned:=0
	for shot in scene._cannon.pulses:
		if scene.field_rect.has_point(shot.position):friendly.append(shot.position)
	for bolt in scene._bolts:
		if scene.field_rect.has_point(bolt.position):
			hostile.append(bolt.position)
			if bolt.threat_source==null or not bolt.threat_source.is_valid():unowned+=1
	return {"friendly":friendly,"hostile":hostile,"unowned":unowned}

func draw_sample(scene:Sortie)->Dictionary:
	# Frozen scene redraws, matching actual rendering backend. This is
	# draw-call workload and not a physical GPU performance measurement.
	var calls:Array[int]=[]
	for _i in DRAW_SAMPLES:
		scene.queue_redraw()
		await RenderingServer.frame_post_draw
		calls.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	calls.sort()
	return {"samples":calls.size(),"p50":calls[floori((calls.size()-1)*.5)],
		"p95":calls[floori((calls.size()-1)*.95)],"max":calls.back()}

func capture_dense_state(scene:Sortie,mode:String,kind:String,points:Dictionary)->void:
	var before:Dictionary=projectile_state(scene)
	var semantic:Dictionary=semantic_state(before)
	var friendly:Array=points.friendly
	var hostile:Array=points.hostile
	var near_pairs:=0
	var min_separation:float=INF
	for a:Vector2 in friendly:
		for b:Vector2 in hostile:
			var separation:float=a.distance_to(b)
			min_separation=minf(min_separation,separation)
			if separation<=24.0:near_pairs+=1 # visual proximity only
	var row:Dictionary={"mode":mode,"kind":kind,"time":scene.run.elapsed_time,
		"friendly":friendly.size(),"hostile":hostile.size(),"near_pairs_24px":near_pairs,
		"minimum_center_distance":min_separation,"unowned_visible_hostile":points.unowned,
		"source":scene.private_strategy_manifest().source_signature,
		"receipts_sha256":before.game.receipts_sha256,"state_sha256":JSON.stringify(before).sha256_text(),
		"actual_state":before,"semantic_state":semantic,"semantic_state_sha256":JSON.stringify(semantic).sha256_text(),"styles":[]}
	if logic_only:
		dense_rows.append(row);return
	var was_processing:bool=scene._fittings.is_processing()
	scene._fittings.set_process(false)
	set_style(scene,"standard")
	var standard:Image=await rendered(scene)
	if not check(standard!=null and not standard.is_empty(),"Actual frozen standard projectile image"):scene._fittings.set_process(was_processing);return
	var full:Rect2i=Rect2i(Vector2i.ZERO,standard.get_size())
	var standard_sha:String=region_hash(standard,full)
	var prefix:String=mode+"-"+kind
	save_png(standard,prefix+"-standard")
	row.styles.append({"style":"standard","draw_calls":await draw_sample(scene),"full_sha256":standard_sha,"restored":true})
	for style in ["contrast","reduced","low"]:
		set_style(scene,style)
		var view:Image=await rendered(scene)
		if not check(view!=null and not view.is_empty(),"Actual frozen "+style+" projectile image"):break
		save_png(view,prefix+"-"+style)
		var calls:Dictionary=await draw_sample(scene)
		var roi_changes:=0
		var roi_count:=0
		# This is a summed per-shot visual ROI delta, NOT unique screen
		# pixels, a hit radius, or an automated readability/safety score.
		for point:Vector2 in (friendly+hostile):
			var region:Rect2i=roi(scene,view,point,16.0)
			if region.has_area():
				roi_changes+=count_changed(standard,view,region)
				roi_count+=1
		set_style(scene,"standard")
		var restored:Image=await rendered(scene)
		if not check(restored!=null and not restored.is_empty(),"Actual restored Standard image"):break
		var equal:bool=region_hash(restored,full)==standard_sha
		check(equal,"Full-frame frozen Standard restoration after "+style)
		save_png(restored,prefix+"-restored-"+style)
		row.styles.append({"style":style,"draw_calls":calls,"full_sha256":region_hash(view,full),
			"summed_shot_roi_changed_pixels":roi_changes,"shot_roi_count":roi_count,"restored":equal})
	set_style(scene,"standard")
	scene._fittings.set_process(was_processing)
	check(projectile_state(scene)==before,"Frozen actual projectiles, actors, profile/run values and source receipts unchanged")
	check(row.styles.size()==4,"Four real graphical effects styles")
	dense_rows.append(row)

func observe_pressure(scene:Sortie,mode:String)->void:
	if not check(scene.private_core_ui() and scene._cannon.module_id=="pulse_cannon","Actual current default Pulse presentation"):return
	var co_present:=false
	var dense:=false
	var samples:=0
	var peak_friendly:=0
	var peak_hostile:=0
	var peak_total:=0
	var peak_hostile_when_friendly:=0
	var peak_unowned:=0
	for tick in WITNESS_STEPS:
		if not scene.run.is_alive() or scene._terminal!=null:break
		pilot_step(scene,false)
		if not scene.run.is_alive():break
		if tick%SAMPLE_INTERVAL!=0:continue
		samples+=1
		var points:Dictionary=active_points(scene)
		var f:int=points.friendly.size()
		var h:int=points.hostile.size()
		peak_friendly=maxi(peak_friendly,f);peak_hostile=maxi(peak_hostile,h)
		peak_total=maxi(peak_total,f+h);peak_unowned=maxi(peak_unowned,points.unowned)
		if f>0:peak_hostile_when_friendly=maxi(peak_hostile_when_friendly,h)
		if f>=FRIENDLY_DENSE and h>=HOSTILE_DENSE:
			await capture_dense_state(scene,mode,"dense",points)
			dense=true;break
		if not co_present and f>=3 and h>=1:
			await capture_dense_state(scene,mode,"co-present",points)
			co_present=true
		if not failures.is_empty():break
	release_controls(scene)
	pressure_rows.append({"mode":mode,"samples":samples,"interval_seconds":STEP*SAMPLE_INTERVAL,
		"elapsed":scene.run.elapsed_time,"sampled_peak_friendly":peak_friendly,"sampled_peak_hostile":peak_hostile,
		"sampled_peak_total":peak_total,"sampled_peak_hostile_with_friendly":peak_hostile_when_friendly,
		"sampled_peak_unowned_visible_hostile":peak_unowned,"co_present_witness":co_present,
		"dense_witness":dense,"required_friendly":FRIENDLY_DENSE,"required_hostile":HOSTILE_DENSE,
		"ended_alive":scene.run.is_alive(),"terminal_reached":scene._terminal!=null})
	# A missing threshold is a diagnostic result, not a fictional pass or
	# an instruction to manufacture more projectiles or tune difficulty.

func verify()->void:
	if not check(Scope.cyclic_active() or (logic_only and Scope.editor_requested()),"Expected exact cyclic exported current entry"):quit(2);return
	if not check(logic_only or DisplayServer.get_name()!="headless","Expected graphical renderer for dense witness"):quit(2);return
	var fixture:String=OS.get_environment("PERF_FIXTURE")
	if not check(FileAccess.get_sha256(fixture)==FIXTURE_SHA,"Pinned generated profile"):quit(2);return
	output_dir=OS.get_environment("RC7_DENSE_VFX_CAPTURE_DIR")
	if not logic_only and not check(not output_dir.is_empty() and DirAccess.make_dir_recursive_absolute(output_dir)==OK,"Native evidence output directory"):quit(2);return
	root.size=Vector2i(720,960)
	live=root.get_node("LocalProfile");live_before=live.profile.duplicate(true)
	store=Store.new();store.save_path=Scope.campaign_path()
	for key in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(key,true)
	store.profile=store._read_valid(fixture)
	if not check(not store.profile.is_empty(),"Actual validated historical profile"):await finish();quit(2);return
	profile_before=store.profile.duplicate(true)
	save_existed=FileAccess.file_exists(store.save_path)
	save_sha=FileAccess.get_sha256(store.save_path) if save_existed else ""
	for mode in ["normal","bullet_campaign"]:
		var scene:Sortie
		if mode=="normal":scene=await open_route("final_armada")
		else:scene=await open_bullet_final()
		if scene==null:break
		sources.back()["mode"]=mode
		set_style(scene,"standard")
		await observe_pressure(scene,mode)
		await leave(scene)
		if not failures.is_empty():break
	live.profile.settings=live_before.settings
	var unchanged:bool=store.profile==profile_before and live.profile==live_before and FileAccess.file_exists(store.save_path)==save_existed and (not save_existed or FileAccess.get_sha256(store.save_path)==save_sha) and FileAccess.get_sha256(fixture)==FIXTURE_SHA
	check(unchanged,"Fixture, save bytes and memory unchanged")
	check(sources.size()==2 and pressure_rows.size()==2,"Both actual current modes observed")
	print("DENSE VFX WITNESS "+JSON.stringify({"engine":Engine.get_version_info().string,"display":DisplayServer.get_name(),
		"renderer":RenderingServer.get_video_adapter_name(),"logic_only":logic_only,"sources":sources,
		"pressure":pressure_rows,"witnesses":dense_rows,"profile_unchanged":unchanged,"failures":failures}))
	await finish()
	quit(int(not failures.is_empty()))
