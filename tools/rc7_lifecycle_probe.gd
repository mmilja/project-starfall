extends SceneTree
## Actual exported RC7, paired lifecycle and rendering evidence. No banking.
## Frame intervals are wall-clock samples, not input-to-display or GPU time.
## RenderingServer counters are meaningful only on a graphical renderer.
const Store:=preload("res://profile/local_profile.gd")
const Scope:=preload("res://rc/private_scope.gd")
const Route:=preload("res://profile/campaign_route_contract.gd")
const Bank:=preload("res://rc/rc7_cyclic_seed_bank.gd")
const MODES:={"normal":"StartNormalRouteQualification","expert":"ExpertCampaign","bullet_campaign":"BulletHellCampaign","expert_bullet_campaign":"ExpertBulletHellCampaign"}
var store:Node
var measurements:Dictionary={}
func _initialize()->void:call_deferred("measure")
func elapsed(start:int)->float:return (Time.get_ticks_usec()-start)/1000.0
func require(ok:bool,what:String)->bool:
	if not ok:printerr("LIFECYCLE FAIL ",what);quit(1)
	return ok
func button_press(parent:Node,name:String)->float:
	var button:=parent.find_child(name,true,false) as Button
	if not require(button!=null and button.is_visible_in_tree() and not button.disabled,"Visible enabled "+name):return -1
	button.grab_focus();var t:=Time.get_ticks_usec();button.pressed.emit();return elapsed(t)
func frames(n:int)->void:
	for i in n:await process_frame
func scene_id()->int:
	return current_scene.get_instance_id() if is_instance_valid(current_scene) else 0
func wait_new_scene(prior:int,label:String)->bool:
	# Diagnostic frame witness, not a sector or CI timeout. Count frames
	# only after the actual callback returns. Synchronous source compilation
	# may take arbitrarily long without spending this witness window.
	for frame in 600:
		if scene_id()!=0 and scene_id()!=prior:return true
		await process_frame
	return require(false,"No new scene after callback: "+label)
func stats(vals:Array[float])->Dictionary:
	vals.sort();var n:=vals.size()
	return {"p50_ms":vals[floori((n-1)*.50)],"p95_ms":vals[floori((n-1)*.95)],"p99_ms":vals[floori((n-1)*.99)],"max_ms":vals.back()}
func counters()->Dictionary:
	return {"objects":Performance.get_monitor(Performance.OBJECT_COUNT),"nodes":Performance.get_monitor(Performance.OBJECT_NODE_COUNT),"resources":Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),"orphan_nodes":Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),"static_bytes":Performance.get_monitor(Performance.MEMORY_STATIC)}
func capture(label:String)->void:
	var folder:=OS.get_environment("PERF_CAPTURE_DIR")
	if folder.is_empty() or DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	if not require(not image.is_empty() and image.save_png(folder.path_join(label+".png"))==OK,"Graphical capture "+label):return
func frame_sample(n:int)->Dictionary:
	var wall:Array[float]=[];var calls:Array[float]=[]
	var process_peak:=0.0;var physics_peak:=0.0
	# Warm beyond the engine's monitoring update interval after a transition.
	await frames(180)
	var start:=Time.get_ticks_usec()
	for i in n:
		await process_frame
		wall.append(elapsed(start));start=Time.get_ticks_usec()
		process_peak=maxf(process_peak,Performance.get_monitor(Performance.TIME_PROCESS)*1000.0)
		physics_peak=maxf(physics_peak,Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.0)
		if DisplayServer.get_name()!="headless":calls.append(float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
	var result:Dictionary={"wall":stats(wall),"engine_monitor_process_peak_ms":process_peak,"engine_monitor_physics_peak_ms":physics_peak,"sample_frames":n,"counters":counters()}
	if not calls.is_empty():
		calls.sort()
		result.draw_calls={"p50":calls[floori((calls.size()-1)*.50)],"p95":calls[floori((calls.size()-1)*.95)],"p99":calls[floori((calls.size()-1)*.99)],"max":calls.back()}
	return result
func measure()->void:
	if not require(Scope.cyclic_active(),"Expected isolated export"):return
	root.size=Vector2i(540,720)
	var args:=OS.get_cmdline_user_args()
	var mode:String=args[0] if args.size()>0 else "normal"
	var replay:bool=args.size()>1 and args[1]=="final_armada"
	store=Store.new();store.save_path=Scope.campaign_path()
	for k in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(k,true)
	var t:=Time.get_ticks_usec();store.profile=store._read_valid(OS.get_environment("PERF_FIXTURE"));measurements.profile_validation_ms=elapsed(t)
	if not require(not store.profile.is_empty(),"Pinned historical profile"):return
	var before:Dictionary=store.profile.duplicate(true)
	var prior:=scene_id()
	t=Time.get_ticks_usec();Route.open_normal_title(self,store)
	if not await wait_new_scene(prior,"Title"):return
	await frames(2);measurements.title_creation_ms=elapsed(t)
	print("LIFECYCLE STAGE title ready")
	var menu:=current_scene
	await capture("title")
	measurements.title_cpu=await frame_sample(120)
	t=Time.get_ticks_usec();measurements.campaign_callback_ms=button_press(menu.options,"Campaign");await frames(2);measurements.campaign_ready_ms=elapsed(t)
	if menu.options.has_node("CampaignModeTabs") and mode!="normal":
		t=Time.get_ticks_usec();button_press(menu.options,"CampaignTab"+mode.to_pascal_case());await frames(2);measurements.tab_ready_ms=elapsed(t)
	await capture("campaign")
	measurements.campaign_cpu=await frame_sample(120)
	var start_name:String=MODES[mode]
	if replay:start_name=("Replay" if mode=="normal" else ("ExpertReplay" if mode=="expert" else mode.to_pascal_case()+"Replay"))+"FinalArmada"
	var panel:Node
	prior=scene_id()
	t=Time.get_ticks_usec();measurements.hangar_callback_ms=button_press(menu.options,start_name)
	if mode=="normal":
		if not await wait_new_scene(prior,"Normal Hangar"):return
		await frames(2);panel=current_scene.options
	else:
		await frames(2);panel=menu.get_node_or_null("ExpertJourneyBriefing" if mode=="expert" else "FullBulletBriefing")
	if not require(panel!=null,"Real fitting page"):return
	measurements.hangar_ready_ms=elapsed(t)
	print("LIFECYCLE STAGE hangar ready")
	await capture("hangar")
	measurements.hangar_cpu=await frame_sample(120)
	var launch_name:String="LaunchLiveRoute" if mode=="normal" else ("LaunchExpertStage" if mode=="expert" else "LaunchFullBulletStage")
	prior=scene_id()
	t=Time.get_ticks_usec();measurements.launch_callback_ms=button_press(panel,launch_name)
	if not await wait_new_scene(prior,"Sortie"):return
	await frames(2);measurements.launch_scene_ready_ms=elapsed(t)
	print("LIFECYCLE STAGE launch ready ",measurements.launch_scene_ready_ms)
	var scene:=current_scene
	if not require(scene.has_method("qualification_attempt") and scene.sector_id==("final_armada" if replay else "orbital_defense"),"Actual entry route"):return
	var root_seed:String=scene.qualification_attempt().seed.root
	var signature:String=scene.private_strategy_manifest().source_signature
	if not require(Bank.rows().any(func(row):return row.root==root_seed and row.source_signature==signature),"Exact bank source"):return
	measurements.entry_tier=scene.run.primary_tier
	measurements.source_root=root_seed
	measurements.source_signature=signature
	await capture("early-sector")
	measurements.sector_cpu=await frame_sample(240)
	var nav:=scene.get_node("Navigation")
	t=Time.get_ticks_usec();nav._pause();await frames(2);measurements.pause_ready_ms=elapsed(t)
	await capture("pause")
	t=Time.get_ticks_usec();nav._resume();await frames(2);measurements.resume_ready_ms=elapsed(t)
	t=Time.get_ticks_usec();scene.retry();await frames(2);measurements.retry_ms=elapsed(t)
	print("LIFECYCLE STAGE retry ready ",measurements.retry_ms)
	var retry_seed:String=scene.qualification_attempt().seed.root
	var retry_signature:String=scene.private_strategy_manifest().source_signature
	if not require(root_seed!=retry_seed and Bank.rows().any(func(row):return row.root==retry_seed and row.source_signature==retry_signature),"Retry selects other certified root"):return
	measurements.retry_root=retry_seed
	measurements.retry_signature=retry_signature
	prior=scene_id()
	t=Time.get_ticks_usec();if not require(scene.leave_normal_campaign(),"Actual return"):return
	if not await wait_new_scene(prior,"Return to title"):return
	await frames(2);measurements.return_ready_ms=elapsed(t)
	print("LIFECYCLE STAGE return ready")
	await frames(180)
	measurements.after_return_counters=counters()
	menu=current_scene
	if mode=="normal" and not replay:
		for page in ["Display","Controls","Accessibility","Audio"]:
			t=Time.get_ticks_usec();menu._settings(page);await frames(2);measurements["settings_"+page.to_lower()+"_ready_ms"]=elapsed(t)
			await capture("settings-"+page.to_lower())
		t=Time.get_ticks_usec();menu._private_open("extras");await frames(2);measurements.extras_ready_ms=elapsed(t)
		await capture("extras")
		prior=scene_id()
		t=Time.get_ticks_usec();button_press(menu.options,"OptionalCorePractice")
		if not await wait_new_scene(prior,"Practice briefing"):return
		await frames(2);measurements.practice_briefing_ready_ms=elapsed(t)
		await capture("practice-briefing")
		prior=scene_id()
		t=Time.get_ticks_usec();button_press(current_scene.options,"LearnRulesInPractice")
		if not await wait_new_scene(prior,"Practice sortie"):return
		await frames(2);measurements.practice_ready_ms=elapsed(t)
		if not require(current_scene.has_method("is_core_practice") and current_scene.is_core_practice(),"Actual optional practice opened"):return
		await capture("practice-flight")
	if not require(store.profile==before,"Profile unchanged"):return
	var renderer:Dictionary={"display":DisplayServer.get_name(),"adapter":RenderingServer.get_video_adapter_name(),"api":RenderingServer.get_video_adapter_api_version()}
	print("LIFECYCLE RESULT ",JSON.stringify({"mode":mode,"route":"final_armada" if replay else "orbital_defense","headless":DisplayServer.get_name()=="headless","engine":Engine.get_version_info().string,"renderer":renderer,"measurements":measurements}))
	current_scene.queue_free();await frames(2);store.free();quit()
