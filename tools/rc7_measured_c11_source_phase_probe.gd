extends "rc7_lifecycle_probe.gd"
## Optional matched actual fallback source-preparation phase attribution.
## The temporary observer pack retains every original body/return value.
const Sig:=preload("res://combat/pressure/hardening_pacing.gd")
const FIXTURE_SHA:="183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b"
const OBSERVER_PATH:="res://rc/c11_local_timing_observer.gd"
var observer:Script
var failures:Array[String]=[]
var profile_before:Dictionary
var save_before:=""
var scope_mode:=""
func check(ok:bool,what:String)->bool:
	if not ok:failures.append(what);printerr("C11 FAIL "+what)
	return ok
func start_stage()->int:
	if observer!=null:observer.start()
	return Time.get_ticks_usec()
func phase_row(label:String,t:int,callback:float)->Dictionary:
	var row:Dictionary={"stage":label,"elapsed_us":Time.get_ticks_usec()-t,"callback_ms":callback}
	if observer!=null:
		var measured:Dictionary=observer.take()
		check(measured.balanced,"Nested observer stack balanced")
		row["observed"]=measured.rows
		var self_total:=0
		for entry:Dictionary in measured.rows.values():
			self_total+=int(entry.self_us)
			check(int(entry.calls)>0 and int(entry.inclusive_us)>=int(entry.self_us),"Valid measured nested phase")
		row["tracked_self_us"]=self_total
		check(self_total<=int(row.elapsed_us),"Disjoint tracked scopes within measured wall window")
	return row
func source_witness(scene:Node)->Dictionary:
	var strategy:Dictionary=scene.private_strategy_manifest()
	var dynamic:Dictionary=scene.private_rc2_manifest()
	var density:Dictionary=scene.full_bullet_manifest()
	var attempt:Dictionary=scene.qualification_attempt()
	var signature:=Sig.signature(scene.encounter)
	check(not strategy.is_empty() and not attempt.is_empty() and scene.encounter==strategy.encounter and scene._waves.budget._receipts==strategy.receipts and scene._waves.validation_errors.is_empty(),"Actual source install and receipt equality")
	var alias_ok:=is_same(strategy.base,dynamic if density.is_empty() else density) and (density.is_empty() or (not is_same(density.base,dynamic) and not is_same(density.base.encounter,dynamic.encounter)))
	check(alias_ok and strategy.source_signature==signature and Bank.rows().any(func(row):return row.root==attempt.seed.root and row.source_signature==signature and int(row.total_q)==strategy.total_q),"Actual source alias, live signature and exact bank root")
	return {"root":attempt.seed.root,"source":signature,"receipts":JSON.stringify(strategy.receipts).sha256_text(),"q":strategy.total_q,"rank":scene.run.primary_tier,"alias_ok":alias_ok,"graph_id":scene.encounter.get_instance_id(),"dynamic_id":dynamic.encounter.get_instance_id()}
func cache_rows()->Array:
	var rows:Array=[]
	for path in ["res://combat/pressure/rc2_dynamic_library.gd","res://combat/pressure/bullet_campaign_library.gd","res://combat/strategy/strategy_grammar.gd"]:
		rows.append(load(path)._reference_cache._rows.size() if ResourceLoader.has_cached(path) else 0)
	return rows
func measure()->void:
	var fixture:=OS.get_environment("PERF_FIXTURE")
	if not check(Scope.cyclic_active() and not OS.has_feature("starfall_rc7_certified_sources") and FileAccess.get_sha256(fixture)==FIXTURE_SHA,"Exact isolated fallback export and generated fixture"):quit(2);return
	var args:=OS.get_cmdline_user_args()
	if not check(args.size()==1 and args[0] in ["normal","expert_bullet_campaign"],"Choose exact mode"):quit(2);return
	scope_mode=args[0]
	if ResourceLoader.exists(OBSERVER_PATH):observer=load(OBSERVER_PATH) as Script
	var observed:=OS.get_environment("C11_OBSERVER")=="1"
	if not check((observer!=null)==observed,"Expected original vs explicit instrumented pack"):quit(2);return
	root.size=Vector2i(720,960)
	store=Store.new();store.save_path=Scope.campaign_path()
	for key in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(key,true)
	store.profile=store._read_valid(fixture);profile_before=store.profile.duplicate(true)
	var live:=root.get_node("LocalProfile");var live_before:Dictionary=live.profile.duplicate(true)
	save_before=FileAccess.get_sha256(store.save_path) if FileAccess.file_exists(store.save_path) else ""
	if not check(not profile_before.is_empty(),"Actual historical generated profile"):quit(2);return
	Route.open_normal_title(self,store);await scene_changed;await frames(3)
	var menu:=current_scene
	var title_before:=counters()
	button_press(menu.options,"Campaign");await frames(3)
	if scope_mode!="normal":
		button_press(menu.campaign_tabs_control(),"CampaignTabExpertBulletCampaign");await frames(3)
	var prior:=scene_id()
	var t:=start_stage()
	var callback:=button_press(menu.options,"StartNormalRouteQualification" if scope_mode=="normal" else "ExpertBulletCampaignReplayFinalArmada")
	var panel:Node
	if scope_mode=="normal":
		if not await wait_new_scene(prior,"Actual Normal fitting"):return
		await frames(2);panel=current_scene.options
	else:
		await frames(2);panel=menu.get_node_or_null("FullBulletBriefing")
	if not check(panel!=null,"Actual fitting opened"):quit(1);return
	var fit_row:=phase_row("fitting",t,callback)
	var fit_counts:=counters()
	prior=scene_id();t=start_stage()
	callback=button_press(panel,"LaunchLiveRoute" if scope_mode=="normal" else "LaunchFullBulletStage")
	if not await wait_new_scene(prior,"Actual live entry"):return
	await frames(2)
	var scene:=current_scene
	var launch_row:=phase_row("launch",t,callback)
	check(scene.sector_id==("orbital_defense" if scope_mode=="normal" else "final_armada"),"Actual requested route")
	var launch_source:=source_witness(scene);var live_counts:=counters()
	var launch_cache:=cache_rows()
	check(launch_cache.any(func(n):return n>0),"Real fallback has reconstructed detached references")
	# The actual existing retry is admissible while this new sortie lives.
	# No ineligible completed-run retry case or gameplay policy altered.
	t=start_stage();var begin:=Time.get_ticks_usec();scene.retry();callback=(Time.get_ticks_usec()-begin)/1000.0
	await frames(2)
	var retry_row:=phase_row("retry",t,callback)
	var retry_source:=source_witness(scene)
	check(retry_source.root!=launch_source.root and retry_source.graph_id!=launch_source.graph_id and retry_source.dynamic_id!=launch_source.dynamic_id,"Actual distinct Retry allocation and other root")
	# Capture the repeated warm root separately with matched receipt.
	t=start_stage();begin=Time.get_ticks_usec();scene.retry();callback=(Time.get_ticks_usec()-begin)/1000.0
	await frames(2)
	var warm_row:=phase_row("warm_prior_root",t,callback)
	var warm_source:=source_witness(scene)
	check([warm_source.root,warm_source.source,warm_source.receipts,warm_source.q,warm_source.rank]==[launch_source.root,launch_source.source,launch_source.receipts,launch_source.q,launch_source.rank] and warm_source.graph_id!=launch_source.graph_id and warm_source.graph_id!=retry_source.graph_id,"Actual repeated root reinstalled fresh exact graph")
	var old:=weakref(scene) as WeakRef
	prior=scene_id();t=start_stage();begin=Time.get_ticks_usec()
	check(scene.leave_normal_campaign(),"Actual nonbanking title return")
	callback=(Time.get_ticks_usec()-begin)/1000.0
	if not await wait_new_scene(prior,"Actual title after return"):return
	await frames(5)
	var return_row:=phase_row("return",t,callback)
	check(not is_instance_valid(old.get_ref()) and cache_rows()==[0,0,0],"Actual departure clears detached references and old scene")
	var unchanged:bool=store.profile==profile_before and live.profile==live_before and (FileAccess.get_sha256(store.save_path) if FileAccess.file_exists(store.save_path) else "")==save_before and FileAccess.get_sha256(fixture)==FIXTURE_SHA
	check(unchanged,"Exact generated/profile/settings unchanged")
	print("C11 SOURCE "+JSON.stringify({"mode":scope_mode,"observed":observed,"stages":[fit_row,launch_row,retry_row,warm_row,return_row],"sources":[launch_source,retry_source,warm_source],"title_before":title_before,"fit_counts":fit_counts,"live_counts":live_counts,"title_after":counters(),"launch_cache":launch_cache,"return_cache":cache_rows(),"profile_unchanged":unchanged,"failures":failures}))
	current_scene.queue_free();await frames(5);OS.delay_msec(350);await frames(4);store.free();quit(int(not failures.is_empty()))
