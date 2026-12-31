extends "rc7_lifecycle_probe.gd"
## Optional actual fallback lifecycle witness. Observe only, never manually
## clear a production cache or change a source. No banking/forged result.
const CACHE_PATHS:=["res://combat/pressure/rc2_dynamic_library.gd","res://combat/pressure/bullet_campaign_library.gd","res://combat/strategy/strategy_grammar.gd"]
var checks:=0
var failures:=0
func check(ok:bool,detail:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("DEPARTED REFERENCE FAIL ",detail)
func cache_rows()->Array:
	var rows:Array=[]
	for path in CACHE_PATHS:
		rows.append(load(path)._reference_cache._rows.size() if ResourceLoader.has_cached(path) else 0)
	return rows
func open_sortie(mode:String,route:String)->Node:
	var menu:=current_scene
	if menu.options.has_node("Campaign"):
		button_press(menu.options,"Campaign");await frames(2)
	var tabs:Node=menu.campaign_tabs_control()
	if mode!="normal":button_press(tabs,"CampaignTab"+mode.to_pascal_case());await frames(2)
	var title_case:="Replay" if mode=="normal" else ("ExpertReplay" if mode=="expert" else mode.to_pascal_case()+"Replay")
	var launch_source:=title_case+("FinalArmada" if route=="final_armada" else "OrbitalDefense")
	var panel:Node
	var prior:=scene_id();button_press(menu.options,launch_source)
	if mode=="normal":
		if not await wait_new_scene(prior,"Actual replay Hangar"):return null
		panel=current_scene.options
	else:
		await frames(2);panel=menu.get_node_or_null("ExpertJourneyBriefing" if mode=="expert" else "FullBulletBriefing")
	if not require(panel!=null,"Actual alternate fitting"):return null
	prior=scene_id()
	button_press(panel,"LaunchLiveRoute" if mode=="normal" else ("LaunchExpertStage" if mode=="expert" else "LaunchFullBulletStage"))
	if not await wait_new_scene(prior,"Actual replay entry"):return null
	await frames(2)
	var scene:=current_scene
	check(scene.sector_id==route and not scene.is_private_lab(),"Actual requested campaign replay")
	return scene
func witness(scene:Node)->Dictionary:
	var strategy:Dictionary=scene.private_strategy_manifest()
	var dynamic:Dictionary=scene.private_rc2_manifest()
	var density:Dictionary=scene.full_bullet_manifest()
	var attempt:Dictionary=scene.qualification_attempt()
	var source_sig:String=load("res://combat/pressure/hardening_pacing.gd").signature(scene.encounter)
	var root_seed:String=attempt.seed.root
	var alias_ok:=is_same(strategy.base,dynamic if density.is_empty() else density) and (density.is_empty() or (not is_same(density.base,dynamic) and not is_same(density.base.encounter,dynamic.encounter)))
	check(alias_ok and scene.encounter==strategy.encounter and scene._waves.budget._receipts==strategy.receipts and scene._waves.validation_errors.is_empty(),"Actual install identity and exact live budget receipts")
	check(source_sig==strategy.source_signature and Bank.rows().any(func(row):return row.root==root_seed and row.source_signature==source_sig and int(row.total_q)==strategy.total_q),"Exact bank root/source signature/price")
	return {"root":root_seed,"signature":source_sig,"receipts":JSON.stringify(strategy.receipts).sha256_text(),"q":strategy.total_q,"rank":scene.run.primary_tier,"dynamic_id":dynamic.encounter.get_instance_id(),"strategy_id":scene.encounter.get_instance_id(),"alias_ok":alias_ok}
func return_title(scene:Node,baseline:bool)->Dictionary:
	var old:WeakRef=weakref(scene);var before_rows:=cache_rows()
	check(before_rows.any(func(n):return n>0),"Fallback actual live source has independently reconstructed references")
	var before:=counters();var prior:=scene_id()
	check(scene.leave_normal_campaign(),"Actual source return")
	if not await wait_new_scene(prior,"Actual title after source departure"):return {}
	await frames(5)
	check(not is_instance_valid(old.get_ref()),"Actual old Sortie destroyed")
	var rows:=cache_rows()
	check(rows==before_rows if baseline else rows==[0,0,0],"Detached reference rows retained only in predecessor")
	return {"before_rows":before_rows,"after_rows":rows,"before":before,"after":counters()}
func measure()->void:
	if not require(Scope.cyclic_active() and not OS.has_feature("starfall_rc7_certified_sources"),"Actual isolated fallback cyclic export required"):return
	root.size=Vector2i(720,960)
	var args:=OS.get_cmdline_user_args()
	if args.size()<2 or args[0] not in MODES or args[1] not in ["orbital_defense","final_armada"]:quit(2);return
	var mode:String=args[0];var route:String=args[1];var baseline:=args.has("--baseline")
	store=Store.new();store.save_path=Scope.campaign_path()
	for k in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(k,true)
	var fixture:=OS.get_environment("PERF_FIXTURE");var fixture_sha:=FileAccess.get_sha256(fixture)
	store.profile=store._read_valid(fixture)
	if not require(not store.profile.is_empty(),"Exact generated profile"):return
	var initial:Dictionary=store.profile.duplicate(true);var live:=root.get_node("LocalProfile");var settings:Dictionary=live.profile.duplicate(true)
	var save_existed:=FileAccess.file_exists(store.save_path);var save_sha:=FileAccess.get_sha256(store.save_path) if save_existed else ""
	Route.open_normal_title(self,store);await scene_changed;await frames(2)
	var scene:=await open_sortie(mode,route)
	if scene==null:quit(1);return
	var original:=witness(scene);var initial_rows:=cache_rows()
	check(initial_rows.any(func(n):return n>0),"Original live fallback retains references")
	scene.retry();await frames(2)
	var retry:=witness(scene)
	check(original.root!=retry.root and original.dynamic_id!=retry.dynamic_id and original.strategy_id!=retry.strategy_id,"Actual Retry uses different root and fresh graph without invalidating active proof")
	var first_return:=await return_title(scene,baseline)
	var replay:=await open_sortie(mode,route)
	if replay==null:quit(1);return
	var next:=witness(replay)
	var previous:Dictionary=original if next.root==original.root else retry
	check(next.root==previous.root and next.signature==previous.signature and next.receipts==previous.receipts and next.q==previous.q and next.rank==previous.rank and next.dynamic_id!=previous.dynamic_id and next.strategy_id!=previous.strategy_id,"Fresh replay reproduces exact prior bank root and receipts with fresh graph")
	var next_return:=await return_title(replay,baseline)
	check(store.profile==initial and live.profile==settings and FileAccess.get_sha256(fixture)==fixture_sha and FileAccess.file_exists(store.save_path)==save_existed and (not save_existed or FileAccess.get_sha256(store.save_path)==save_sha),"Exact generated career/settings/profile fixture/save bytes unchanged")
	print("DEPARTED REFERENCE RESULT ",JSON.stringify({"mode":mode,"route":route,"baseline":baseline,"initial":original,"retry":retry,"replay":next,"initial_rows":initial_rows,"first_return":first_return,"next_return":next_return,"checks":checks,"failures":failures}))
	await frames(2);current_scene.queue_free();await frames(2);store.free();await frames(2)
	print("DEPARTED REFERENCE checks=",checks," failures=",failures)
	quit(int(failures>0))
