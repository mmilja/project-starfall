extends SceneTree
## Optional diagnostic of lazy presentation art with actual current menu paths.
## Generated historical profile only; no simulated career or saved mutations.
const Store:=preload("res://profile/local_profile.gd")
const Scope:=preload("res://rc/private_scope.gd")
const Route:=preload("res://profile/campaign_route_contract.gd")
const PATHS:=["res://art/dead_colony/foundry.svg","res://art/vanguard/fittings.tscn","res://art/vanguard/mount_bed.svg"]
var failures:=0
var checks:=0
var store:Node
func _initialize()->void:call_deferred("measure")
func check(ok:bool,detail:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("TITLE ART FAIL ",detail)
func frames(n:=2)->void:
	for i in n:await process_frame
func residency()->Array:
	return PATHS.map(func(path):return ResourceLoader.has_cached(path))
func facts(texture:Texture2D)->Dictionary:
	if texture==null:return {}
	var image:=texture.get_image()
	if image==null or image.is_empty():return {}
	image.convert(Image.FORMAT_RGBA8)
	var bytes:=image.get_data();var ctx:=HashingContext.new();ctx.start(HashingContext.HASH_SHA256);ctx.update(bytes)
	return {"path":texture.resource_path,"width":image.get_width(),"height":image.get_height(),"rgba_bytes":bytes.size(),"sha256":ctx.finish().hex_encode()}
func enter(button:Button)->void:
	check(button!=null and button.is_visible_in_tree() and not button.disabled,"Visible enabled actual action")
	if button!=null:button.pressed.emit()
	await frames()
func measure()->void:
	if not Scope.cyclic_active():printerr("Isolated cyclic export required");quit(2);return
	root.size=Vector2i(720,960)
	store=Store.new();store.save_path=Scope.campaign_path()
	for k in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(k,true)
	store.profile=store._read_valid(OS.get_environment("PERF_FIXTURE"))
	if store.profile.is_empty():printerr("Generated fixture required");quit(2);return
	var before:Dictionary=store.profile.duplicate(true)
	var live:=root.get_node("LocalProfile")
	var settings_before:Dictionary=live.profile.duplicate(true)
	Route.open_normal_title(self,store);await scene_changed;await frames()
	var title:=current_scene
	var at_title:=residency();var static_bytes:=Performance.get_monitor(Performance.MEMORY_STATIC)
	# Optional next-phase check. Preserve the prior C1 diagnostic and its 19
	# assertions when neither argument is supplied.
	var args:=OS.get_cmdline_user_args()
	var expect_deferred:=args.has("--check-default-hull-lazy")
	var expect_eager:=args.has("--check-default-hull-eager")
	if expect_deferred and expect_eager:printerr("Select one hull residency arm");quit(2);return
	var check_hull_residency:=expect_deferred or expect_eager
	var hull_path:="res://art/orbital/sprites/ships/vanguard.png"
	var hull_cached:=ResourceLoader.has_cached(hull_path)
	if check_hull_residency:check(hull_cached!=expect_deferred,"Default hull residency at actual title")
	var expect_lazy:=not OS.get_cmdline_user_args().has("--baseline")
	check(at_title==([false,false,false] if expect_lazy else [true,true,true]),"Correct unused art residency at actual title")
	await enter(title.options.get_node_or_null("Settings") as Button)
	await enter(title.options.find_child("OptionsPageAccessibility",true,false) as Button)
	var preview:=title.options.find_child("RailPreview",true,false) as Control
	check(preview!=null and not preview.is_visible_in_tree(),"Actual sample constructed and initially collapsed")
	check(residency()==([true,false,false] if expect_lazy else [true,true,true]),"Accessibility loads the real warning preview only")
	await enter(title.options.find_child("WarningSampleToggle",true,false) as Button)
	check(preview!=null and preview.is_visible_in_tree(),"Actual warning sample expands")
	var warning_texture:Texture2D=null
	if preview!=null:
		warning_texture=preview.get("_scenery") if expect_lazy else preview.get_script().get_script_constant_map().get("Scenery")
	var warning:=facts(warning_texture)
	check(warning.get("path")==PATHS[0] and warning.get("width")==720 and warning.get("height")==960,"Actual sample authentic background dimensions")
	check(warning.get("sha256")=="dbdaff5a5310eb68096da7f610e6e96310e6e7703e43874d4cf60e0bd74f8a27","Actual warning art decoded hash unchanged")
	warning_texture=null
	await enter(title.options.find_child("Back",true,false) as Button)
	await frames(3)
	var after_settings:=residency()
	check(after_settings==([false,false,false] if expect_lazy else [true,true,true]),"Unused actual warning art releases on Settings exit")
	var menu_at:=Time.get_ticks_usec()
	await enter(title.options.get_node_or_null("Campaign") as Button)
	var menu_ms:float=(Time.get_ticks_usec()-menu_at)/1000.0
	if check_hull_residency:check(ResourceLoader.has_cached(hull_path)!=expect_deferred,"Campaign overview still does not need the default fitted hull")
	var open_at:=Time.get_ticks_usec()
	await enter(title.options.get_node_or_null("StartNormalRouteQualification") as Button)
	var hangar_ms:float=(Time.get_ticks_usec()-open_at)/1000.0
	await frames(2)
	var hangar:=current_scene
	var fitted:=hangar.options.find_child("FitPreview",true,false) as Control
	check(fitted!=null and fitted.is_visible_in_tree(),"Actual Normal Hangar fitted ship present")
	var bed:=fitted.find_child("MountBed",true,false) as Sprite2D if fitted!=null else null
	var hull:=fitted.find_child("Hull",true,false) as Sprite2D if fitted!=null else null
	check(bed!=null and bed.texture!=null and bed.visible and hull!=null and hull.texture!=null,"Actual mounted hull and art present")
	var mount:=facts(bed.texture) if bed!=null else {}
	var hull_art:=facts(hull.texture) if hull!=null else {}
	check(mount.get("path")==PATHS[2] and int(mount.get("rgba_bytes",0))>0,"Actual decoded mount bed")
	check(mount.get("sha256")=="3acf7970b61f4245b65df70642b45a35aab0e7a4552a3ed58739d1d789fa15ee","Actual mount decoded hash unchanged")
	if check_hull_residency:check(ResourceLoader.has_cached(hull_path),"Fitted scene acquires exact default texture")
	check(hull_art.get("sha256")=="2d4fe5fb084505bfd67f11d632052f9e56013bb1509ac104896089d9aef37689","Actual decoded fitted standard hull exact")
	check(store.profile==before and live.profile==settings_before,"No profile/gear changes during title/settings/Hangar inspection")
	print("TITLE ART RESIDENCY ",JSON.stringify({"title":at_title,"title_static_bytes":static_bytes,"default_hull_cached_at_title":hull_cached,"campaign_ms_including_frames":menu_ms,"after_settings":after_settings,"warning":warning,"mount":mount,"hull":hull_art,"hangar_ms_including_frames":hangar_ms,"checks":checks,"failures":failures}))
	current_scene.queue_free();await frames();store.free();await frames()
	print("TITLE ART checks=",checks," failures=",failures)
	quit(int(failures>0))
