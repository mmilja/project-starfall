extends SceneTree
const Store:=preload("res://profile/local_profile.gd")
const Scope:=preload("res://rc/private_scope.gd")
const Route:=preload("res://profile/campaign_route_contract.gd")
const HULL_DIR:="res://rc/art/flagships/"
const HULLS:=["iron_warden","veil_frigate","command_bastion","expert_orbital_command","expert_veil_marshal","expert_armada_admiral"]
const ROUTES:=["orbital_defense","crimson_nebula","final_armada"]
var checks:=0
var failures:=0
func _initialize()->void:call_deferred("measure")
func check(ok:bool,label:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("LAZY FLAGSHIP FAIL ",label)
	return ok
func frames(n:int)->void:
	for i in n:await process_frame
func cached()->Array:
	var paths:Array=[]
	for name:String in HULLS:
		if ResourceLoader.has_cached(HULL_DIR+name+".webp"):paths.append(name)
	return paths
func counters()->Dictionary:
	return {"static_bytes":Performance.get_monitor(Performance.MEMORY_STATIC),"resources":Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),"objects":Performance.get_monitor(Performance.OBJECT_COUNT)}
func disk(live:Node,lab:Node=null)->Dictionary:
	var facts:Dictionary={}
	var paths:Array=[live.save_path,Scope.settings_path(),Scope.campaign_path()]
	if lab!=null:paths.append(lab.save_path)
	for p:String in paths:
		for path:String in [p,p+".bak"]:facts[path]=FileAccess.get_sha256(path) if FileAccess.file_exists(path) else "absent"
	return facts
func geometry(terminal:Node)->Dictionary:
	var parts:Array=[]
	for i in terminal.hp.size():
		var at:Vector2=terminal.target_center(i)
		parts.append({"hp":terminal.hp[i],"center":[at.x,at.y],"radius":terminal.target_radius(i),"exposed":terminal.exposed(i)})
	var facts:Dictionary={"parts":parts,"elapsed":terminal.elapsed,"contacts":terminal.contacts,"visible":terminal.is_visible_in_tree(),"outcome":terminal.outcome,"redesign":terminal.rc2_redesign,"core_threat_sources":terminal.core_threat_sources}
	for property:Dictionary in terminal.get_property_list():
		if property.name in ["phase","beat","cycle","cycles","_completed_cycles","exit_index","side","active_side"]:facts[property.name]=terminal.get(property.name)
	return facts
func source(scene:Node,pacing:Script)->Dictionary:
	var seed:Dictionary=scene.internal_attempt_seed().duplicate(true)
	var budget:Variant=scene._waves.budget
	var terminal:PackedScene=scene._waves.terminal_scene()
	var manifest:Dictionary=scene.private_strategy_manifest()
	return {"seed":seed,"seed_hash":pacing.signature(seed),"source":str(manifest.get("source_signature","")),"encounter_signature":pacing.signature(scene.encounter),"receipt_hash":pacing.signature(budget._receipts) if budget!=null else "","total_q":budget._total_q if budget!=null else -1,"terminal_scene":terminal.resource_path if terminal!=null else "","wave_index":scene._waves.wave_index,"rank":scene.run.primary_tier}
func texture_facts(texture:Texture2D)->Dictionary:
	if texture==null:return {}
	var image:Image=texture.get_image()
	if image==null or image.is_empty():return {}
	if image.is_compressed() and image.decompress()!=OK:return {}
	image.convert(Image.FORMAT_RGBA8)
	var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(image.get_data())
	return {"path":texture.resource_path,"width":image.get_width(),"height":image.get_height(),"bytes":image.get_data().size(),"rgba_sha256":h.finish().hex_encode()}
func measure()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()<2 or args[0] not in ["Normal","Expert"] or args[1] not in ROUTES:quit(2);return
	var baseline:=args.has("--baseline")
	var logic:=args.has("--logic-only")
	var legacy:=args.has("--legacy")
	if not check(Scope.cyclic_active() and (logic or DisplayServer.get_name()!="headless"),"Isolated actual cyclic export; headless only explicitly"):quit(1);return
	root.size=Vector2i(720,960)
	var mode:String=args[0];var route:String=args[1]
	var name:String=HULLS[ROUTES.find(route)+(3 if mode=="Expert" else 0)]
	var expected:String=HULL_DIR+name+".webp"
	var store:Node=Store.new();store.save_path=Scope.campaign_path()
	for k in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(k,true)
	var fixture:=OS.get_environment("PERF_FIXTURE");var fixture_sha:=FileAccess.get_sha256(fixture)
	store.profile=store._read_valid(fixture)
	if not check(not store.profile.is_empty(),"Pinned valid generated title fixture"):quit(1);return
	var live:Node=root.get_node("LocalProfile");var initial:Dictionary=store.profile.duplicate(true);var settings:Dictionary=live.profile.duplicate(true)
	Route.open_normal_title(self,store);await scene_changed;await frames(120)
	check(current_scene!=null and current_scene.scene_file_path=="res://ui/title.tscn","Actual normal title entry")
	var title_cache:=cached();var title_counts:=counters();var before:=disk(live)
	check(baseline or title_cache.is_empty(),"Candidate never preloads these six hulls at actual title")
	var lab_api:Script=load("res://rc/test_lab.gd");var fit:Script=load("res://profile/core_fit_contract.gd")
	var seed_api:Script=load("res://combat/core_attempt_seed.gd");var pacing:Script=load("res://combat/pressure/hardening_pacing.gd")
	var lab:Node=lab_api.fresh();var profile:Dictionary=lab.profile.duplicate(true);var lab_before:=disk(live,lab)
	var rank:=14 if mode=="Expert" else 8
	var scene:Node=lab_api.mount(lab,mode,route,rank,fit.current_draft(lab),true) if legacy else lab_api.mount_current(lab,mode,route,rank,fit.current_draft(lab),true)
	if not check(scene!=null,"Actual "+mode+" Test Lab boss selection"):quit(1);return
	var seed:Dictionary=seed_api.derive("%032x"%31231,seed_api.EXPERT if mode=="Expert" else seed_api.NORMAL)
	if mode=="Expert":scene._expert_foundation._diagnostic_seed=seed
	else:scene._normal_campaign._diagnostic_seed=seed
	if not check(change_scene_to_node(scene)==OK,"Actual boss practice entry"):quit(1);return
	await scene_changed
	var entered:=cached()
	check(baseline or entered.is_empty(),"No selected hull loaded before actual terminal mount")
	check(scene.is_private_lab() and scene._waves.private_lab_terminal_only and scene._waves.validation_errors.is_empty() and String(scene.sector_id)==route and scene.run.primary_tier==rank,"Admitted actual nonbanking terminal route/rank")
	var src_before:=source(scene,pacing)
	check(not src_before.seed.is_empty() and src_before.total_q>=0 and not src_before.receipt_hash.is_empty() and not src_before.terminal_scene.is_empty(),"Actual seed, receipts, admitted terminal scene")
	var deadline:=Time.get_ticks_msec()+30000
	while not is_instance_valid(scene._terminal) and Time.get_ticks_msec()<deadline:
		await process_frame
	if not check(is_instance_valid(scene._terminal),"Natural actual boss mount"):quit(1);return
	var terminal:Node=scene._terminal
	var mounted_at:float=scene.run.elapsed_time
	var mounted:=cached()
	check(mounted.has(name) and (baseline or mounted==[name]),"Actual mount loads selected original hull only")
	while scene.run.is_alive() and is_instance_valid(terminal) and scene.run.elapsed_time<mounted_at+3.2-0.00001 and Time.get_ticks_msec()<deadline:
		await process_frame
	if not check(is_instance_valid(terminal) and scene.run.is_alive(),"Natural actual boss remains live"):quit(1);return
	paused=true
	var state:=geometry(terminal)
	var src_after:=source(scene,pacing)
	check(src_after.seed==src_before.seed and src_after.encounter_signature==src_before.encounter_signature and src_after.source==src_before.source and src_after.total_q==src_before.total_q and src_after.terminal_scene==src_before.terminal_scene and scene._waves.validation_errors.is_empty(),"Actual live source identity and admitted budget unchanged; natural rank and spent receipts recorded separately")
	check(terminal.is_visible_in_tree() and terminal.scene_file_path==src_before.terminal_scene,"Actual visible terminal")
	if not legacy and mode=="Normal":check(terminal.rc2_redesign,"Actual authored current Normal boss art branch")
	var tex:Texture2D=load(expected) as Texture2D
	if not baseline:check(is_same(tex,terminal.get("_ceramic_hull")),"Mounted node uses exact resident texture")
	var texture:=texture_facts(tex)
	check(texture.get("path","")==expected and int(texture.get("bytes",0))==int(texture.get("width",0))*int(texture.get("height",0))*4 and int(texture.get("bytes",0))>0,"Actual decoded original RGBA bytes")
	var capture:Dictionary={}
	if not logic:
		await RenderingServer.frame_post_draw
		var image:=root.get_texture().get_image()
		var size:=image.get_size();var rect:=Rect2i(0,roundi(size.y*150.0/960.0),size.x,roundi(size.y*370.0/960.0))
		var roi:=image.get_region(rect);var folder:=OS.get_environment("PERF_CAPTURE_DIR")
		check(not folder.is_empty() and image.save_png(folder.path_join("frame.png"))==OK and roi.save_png(folder.path_join("boss.png"))==OK,"Actual frozen graphical PNGs")
		capture={"viewport":[size.x,size.y],"roi":str(rect),"roi_sha256":roi.get_data().hex_encode().sha256_text()}
	check(geometry(terminal)==state,"Freeze preserves actual naturally reached state")
	tex=null
	var old:WeakRef=weakref(scene);var weak_terminal:WeakRef=weakref(terminal)
	terminal=null;scene=null;paused=false
	Route.open_normal_title(self,store);await scene_changed;await frames(120)
	check(not is_instance_valid(old.get_ref()) and not is_instance_valid(weak_terminal.get_ref()),"Actual departure frees old boss and sortie")
	var returned:=cached();var return_counts:=counters()
	check(baseline or returned.is_empty(),"Candidate title releases selected departed hull")
	check(store.profile==initial and live.profile==settings and lab.profile==profile and FileAccess.get_sha256(fixture)==fixture_sha and disk(live)==before and disk(live,lab)==lab_before,"Exact isolated profile, generated fixture and save bytes unchanged")
	print("LAZY FLAGSHIP RESULT ",JSON.stringify({"mode":mode,"route":route,"baseline":baseline,"logic_only":logic,"legacy":legacy,"title_cache":title_cache,"title_counts":title_counts,"entered_cache":entered,"mounted_cache":mounted,"returned_cache":returned,"return_counts":return_counts,"mounted_at":mounted_at,"source_before":src_before,"source_after":src_after,"geometry":state,"texture":texture,"capture":capture,"checks":checks,"failures":failures}))
	current_scene.queue_free();await frames(2);lab.free();store.free();await frames(2)
	print("LAZY FLAGSHIP checks=",checks," failures=",failures)
	quit(int(failures>0))
