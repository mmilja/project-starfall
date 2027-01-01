extends "rc7_lifecycle_probe.gd"
## Actual certified lifecycle plus independent exact-artifact phase diagnosis.
## The detached probe never changes the real certified registry or game state.
const Sig:=preload("res://combat/pressure/hardening_pacing.gd")
const FIXTURE_SHA:="183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b"
const Registry:=preload("res://rc/certified_source_registry.gd")
const Codec:=preload("res://rc/certified_source_graph.gd")
const Cache:=preload("res://shared/verification_reference_cache.gd")
var diagnostic:Array=[]
var failures:Array[String]=[]
var profile_before:Dictionary
var save_before:=""
var scope_mode:=""
func check(ok:bool,what:String)->bool:
	if not ok:failures.append(what);printerr("C12 FAIL "+what)
	return ok
func start_stage()->int:return Time.get_ticks_usec()
func phase_row(label:String,t:int,callback:float)->Dictionary:
	return {"stage":label,"elapsed_us":Time.get_ticks_usec()-t,"callback_ms":callback}
func independent_phases(scene:Node)->Dictionary:
	var t:=Time.get_ticks_usec()
	var index:=Registry._index()
	var index_us:=Time.get_ticks_usec()-t
	var live:Dictionary=scene.private_strategy_manifest()
	var attempt:Dictionary=scene.qualification_attempt()
	var matches:Array=index.get("entries",[]).filter(func(r):return r.root==attempt.seed.root and r.route==attempt.route and String(r.director)==String(attempt.seed.director))
	if not check(matches.size()==1,"Exact actual index row"):return {}
	var expected:Dictionary=matches[0]
	t=Time.get_ticks_usec()
	var bytes:=Registry._read_exact(Registry.ROOT+expected.file,Codec.MAX_FILE_BYTES,expected.sha256)
	var read_us:=Time.get_ticks_usec()-t
	if not check(bytes.size()==int(expected.bytes),"Actual graph byte size"):return {}
	t=Time.get_ticks_usec()
	var decoder:=Codec.new();var graph:=decoder.decode(bytes,expected.sha256);decoder=null
	var decode_us:=Time.get_ticks_usec()-t
	if not check(not graph.is_empty() and graph.is_read_only(),"Authenticated original detached graph"):return {}
	t=Time.get_ticks_usec()
	var signature:=Sig.signature(graph)
	var manifest_us:=Time.get_ticks_usec()-t
	# Separately time the exact existing recursive fact projection and JSON
	# serialization, not as overlapping or additive to the signature call.
	t=Time.get_ticks_usec()
	var facts:Variant=Sig._facts(graph,true)
	var facts_us:=Time.get_ticks_usec()-t
	t=Time.get_ticks_usec()
	var encoded:=JSON.stringify(facts,"",true)
	var serialize_us:=Time.get_ticks_usec()-t
	t=Time.get_ticks_usec()
	var digest:=encoded.sha256_text()
	var hash_us:=Time.get_ticks_usec()-t
	check(digest==signature,"Original signature equals exact split canonical facts bytes")
	facts=null
	var dynamic:Dictionary=graph.dynamic;var density:Dictionary=graph.density;var strategy:Dictionary=graph.strategy
	if not check(signature==expected.manifest_signature and strategy.source_signature==live.source_signature and strategy.receipts==live.receipts and strategy.total_q==live.total_q and not is_same(strategy,live),"Actual detached graph manifest matches live source and receipt"):return {}
	var caches=[Cache.new(),Cache.new(),Cache.new()]
	t=Time.get_ticks_usec()
	var ok:=Registry._expect(caches[0],dynamic,"dynamic")
	if not density.is_empty():ok=ok and Registry._expect(caches[0],density.base,"dynamic") and Registry._expect(caches[1],density,"density")
	ok=ok and Registry._expect(caches[2],strategy,"strategy")
	var snapshots_us:=Time.get_ticks_usec()-t
	var kinds=["dynamic","density","strategy"]
	for i in 3:
		if i==1 and density.is_empty():continue
		ok=ok and caches[i].get_reference(graph[kinds[i]])==Registry.certified_reference(scene.private_rc2_manifest() if i==0 else (scene.full_bullet_manifest() if i==1 else live),kinds[i])
	if not check(ok and caches[2].get_reference(strategy).is_read_only() and caches[2].get_reference(live).is_empty(),"Detached reference matches live, immutable and candidate identity distinct"):return {}
	t=Time.get_ticks_usec()
	var bases=[Sig.signature(dynamic.base)]
	if not density.is_empty():bases.append(Sig.signature(density.base.base))
	var base_us:=Time.get_ticks_usec()-t
	var corrupt:=bytes.duplicate();corrupt[corrupt.size()-1]^=1
	var wrong_sha:="0".repeat(64)
	var bad:=Codec.new()
	check(bad.decode(corrupt,expected.sha256).is_empty() and bad.error=="Artifact bytes","Corrupt bytes rejected")
	bad=Codec.new()
	check(bad.decode(bytes,wrong_sha).is_empty() and bad.error=="Artifact bytes","Wrong digest rejected")
	bad=Codec.new()
	check(bad.decode(PackedByteArray([0,0,0,0]),wrong_sha).is_empty(),"Too-short artifact rejected")
	var witness={"root":attempt.seed.root,"bytes":bytes.size(),"source_signature":strategy.source_signature,"manifest_signature":signature,"base_signatures":bases,"index_us":index_us,"read_digest_us":read_us,"decode_us":decode_us,"manifest_signature_us":manifest_us,"signature_facts_us":facts_us,"signature_serialize_us":serialize_us,"signature_hash_us":hash_us,"canonical_chars":encoded.length(),"snapshot_us":snapshots_us,"base_signature_us":base_us}
	return witness
func source_witness(scene:Node)->Dictionary:
	var strategy:Dictionary=scene.private_strategy_manifest()
	var dynamic:Dictionary=scene.private_rc2_manifest()
	var density:Dictionary=scene.full_bullet_manifest()
	var attempt:Dictionary=scene.qualification_attempt()
	var signature:=Sig.signature(scene.encounter)
	check(not strategy.is_empty() and not attempt.is_empty() and scene.encounter==strategy.encounter and scene._waves.budget._receipts==strategy.receipts and scene._waves.validation_errors.is_empty(),"Actual source install and receipt equality")
	check(not Registry.certified_reference(dynamic,"dynamic").is_empty() and not Registry.certified_reference(strategy,"strategy").is_empty() and (density.is_empty() or not Registry.certified_reference(density,"density").is_empty()),"Actual live certified references active in every source transition")
	var alias_ok:=is_same(strategy.base,dynamic if density.is_empty() else density) and (density.is_empty() or (not is_same(density.base,dynamic) and not is_same(density.base.encounter,dynamic.encounter)))
	check(alias_ok and strategy.source_signature==signature and Bank.rows().any(func(row):return row.root==attempt.seed.root and row.source_signature==signature and int(row.total_q)==strategy.total_q),"Actual source alias, live signature and exact bank root")
	return {"root":attempt.seed.root,"source":signature,"receipts":JSON.stringify(strategy.receipts).sha256_text(),"q":strategy.total_q,"rank":scene.run.primary_tier,"alias_ok":alias_ok,"certified_active":true,"graph_id":scene.encounter.get_instance_id(),"dynamic_id":dynamic.encounter.get_instance_id()}
func cache_rows()->Array:
	var rows:Array=[]
	for path in ["res://combat/pressure/rc2_dynamic_library.gd","res://combat/pressure/bullet_campaign_library.gd","res://combat/strategy/strategy_grammar.gd"]:
		rows.append(load(path)._reference_cache._rows.size() if ResourceLoader.has_cached(path) else 0)
	return rows
func measure()->void:
	var fixture:=OS.get_environment("PERF_FIXTURE")
	if not check(Scope.cyclic_active() and OS.has_feature("starfall_rc7_certified_sources") and FileAccess.get_sha256(fixture)==FIXTURE_SHA,"Exact isolated certified export and generated fixture"):quit(2);return
	var args:=OS.get_cmdline_user_args()
	if not check(args.size()==1 and args[0] in ["normal","expert_bullet_campaign"],"Choose exact mode"):quit(2);return
	scope_mode=args[0]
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
	check(not Registry.certified_reference(scene.private_strategy_manifest(),"strategy").is_empty(),"Actual certified entry registry active")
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
	for repetition in 3:diagnostic.append(independent_phases(scene))
	var old:=weakref(scene) as WeakRef
	prior=scene_id();t=start_stage();begin=Time.get_ticks_usec()
	check(scene.leave_normal_campaign(),"Actual nonbanking title return")
	callback=(Time.get_ticks_usec()-begin)/1000.0
	if not await wait_new_scene(prior,"Actual title after return"):return
	await frames(5)
	var return_row:=phase_row("return",t,callback)
	check(not is_instance_valid(old.get_ref()) and cache_rows()==[0,0,0] and Registry._active.is_empty(),"Actual departure clears detached references and old scene")
	var unchanged:bool=store.profile==profile_before and live.profile==live_before and (FileAccess.get_sha256(store.save_path) if FileAccess.file_exists(store.save_path) else "")==save_before and FileAccess.get_sha256(fixture)==FIXTURE_SHA
	check(unchanged,"Exact generated/profile/settings unchanged")
	print("C12 SOURCE "+JSON.stringify({"mode":scope_mode,"independent_phases":diagnostic,"stages":[fit_row,launch_row,retry_row,warm_row,return_row],"sources":[launch_source,retry_source,warm_source],"title_before":title_before,"fit_counts":fit_counts,"live_counts":live_counts,"title_after":counters(),"launch_cache":launch_cache,"return_cache":cache_rows(),"profile_unchanged":unchanged,"failures":failures}))
	current_scene.queue_free();await frames(5);OS.delay_msec(350);await frames(4);store.free();quit(int(not failures.is_empty()))
