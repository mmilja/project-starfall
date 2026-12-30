extends SceneTree
## Optional native rendering diagnosis only. Operates actual exported current
## Expert/Bullet Hangar, existing generated fixture, no game source edits.
## Hiding the exact opaque underlay root is isolated to this process.
const Store:=preload("res://profile/local_profile.gd")
const Scope:=preload("res://rc/private_scope.gd")
const Route:=preload("res://profile/campaign_route_contract.gd")
const FIXTURE_SHA:="183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b"
var store:Node
var live:Node
var live_before:Dictionary
var panel:ColorRect
var original_visible:=false
var failures:Array[String]=[]
func _initialize()->void:call_deferred("measure")
func check(ok:bool,what:String)->bool:
	if not ok:failures.append(what)
	return ok
func frames(n:int)->void:
	for i in n:await process_frame
func stats(vals:Array[float])->Dictionary:
	vals.sort();var n:=vals.size()
	return {"n":n,"p50":vals[ceili(n*.5)-1],"p95":vals[ceili(n*.95)-1],"p99":vals[ceili(n*.99)-1],"max":vals.back()}
func frame_sample()->Dictionary:
	await frames(120)
	var wall:Array[float]=[];var draws:Array[float]=[];var ticks:=Time.get_ticks_usec()
	for i in 240:
		await process_frame
		var now:=Time.get_ticks_usec();wall.append((now-ticks)/1000.0);ticks=now
		draws.append(float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
	return {"frame_ms":stats(wall),"draw_calls":stats(draws)}
func pixel_hash()->String:
	await frames(4)
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	if image==null or image.is_empty():return ""
	var hash:=HashingContext.new();hash.start(HashingContext.HASH_SHA256);hash.update(image.get_data());return "%dx%d:%s"%[image.get_width(),image.get_height(),hash.finish().hex_encode()]
func button(parent:Node,name:String)->Button:
	if parent==null:return null
	var control:=parent.find_child(name,true,false) as Button
	if control!=null and control.is_visible_in_tree() and not control.disabled:return control
	return null
func press(control:Button)->bool:
	if control==null:return false
	control.grab_focus();control.pressed.emit();return true
func restore()->void:
	if is_instance_valid(panel):panel.visible=original_visible
	panel=null
func fixture_unchanged(path:String,before:Dictionary,existed:bool,sha:String)->bool:
	return FileAccess.get_sha256(path)==FIXTURE_SHA and before==store.profile and FileAccess.file_exists(store.save_path)==existed and (not existed or FileAccess.get_sha256(store.save_path)==sha)
func overlay_sample(scale:int,mode:String)->Dictionary:
	live.profile.settings["UI scale"]=scale
	var prior:=current_scene
	Route.open_normal_title(self,store);await scene_changed;await frames(8)
	var menu:=current_scene
	if not check(menu!=prior and menu.has_method("campaign_tabs_control"),"Actual fresh title"):return {}
	if not check(press(button(menu.options,"Campaign")),"Actual Campaign"):return {}
	await frames(6)
	var tabs:Control=menu.campaign_tabs_control()
	if not check(press(button(tabs,"CampaignTab"+mode.to_pascal_case())),"Actual mode tab"):return {}
	await frames(6)
	var replay:="ExpertReplayFinalArmada" if mode=="expert" else "BulletCampaignReplayFinalArmada"
	var opener:=button(menu.options,replay)
	if not check(press(opener),"Actual enabled Final Armada replay"):return {}
	await frames(6)
	var overlay_name:="ExpertJourneyBriefing" if mode=="expert" else "FullBulletBriefing"
	var launch_name:="LaunchExpertStage" if mode=="expert" else "LaunchFullBulletStage"
	var overlay:=menu.get_node_or_null(overlay_name) as CanvasLayer
	if not check(overlay!=null and overlay.visible and overlay.layer==20,"Actual current opaque briefing overlay"):return {}
	var surface:=overlay.get_node_or_null("HangarSurface") as ColorRect
	if not check(surface!=null and surface.visible and surface.color.a==1.0,"Actual opaque surface"):return {}
	# Only the known visible navigation root. Never hide the menu's CanvasLayer,
	# an ancestor of the overlay, or mutate scene/input/process ownership.
	panel=menu.panel as ColorRect
	var expect_hidden:=OS.get_environment("PERF_UNDERLAY_EXPECT_HIDDEN")=="1"
	if not check(is_instance_valid(panel) and panel.get_parent()==menu and panel.visible!=expect_hidden and panel.is_visible_in_tree()!=expect_hidden and not panel.is_ancestor_of(overlay),"Known isolated underlay root and expected production visibility"):panel=null;return {}
	original_visible=panel.visible
	var launch:=button(overlay,launch_name);var back:=button(overlay,"Back")
	if not check(launch!=null and back!=null,"Actual visible actions"):restore();return {}
	launch.grab_focus();await frames(4)
	if not check(root.gui_get_focus_owner()==launch,"Actual focused Launch"):restore();return {}
	var samples:Array=[];var hashes:Array[String]=[];var focus_unchanged:=true
	for visible in [true,false,false,true]:
		panel.visible=visible
		var sample:=await frame_sample()
		var signature:=await pixel_hash()
		hashes.append(signature)
		focus_unchanged=focus_unchanged and root.gui_get_focus_owner()==launch and launch.is_visible_in_tree() and not launch.disabled and back.is_visible_in_tree() and overlay.visible and panel.visible==visible
		samples.append({"underlay_visible":visible,"metrics":sample,"pixels":signature})
	restore();await frames(4)
	var restored:bool=menu.panel.visible!=expect_hidden and menu.panel.is_visible_in_tree()!=expect_hidden
	var stable:=hashes.size()==4 and not hashes[0].is_empty() and hashes.all(func(value):return value==hashes[0])
	# Regardless of A/B outcome, exercise the actual Back callback after restoring.
	var closed:=press(back);await frames(6)
	var back_ok:bool=closed and not is_instance_valid(overlay) and menu.panel.visible and menu.panel.is_visible_in_tree() and is_instance_valid(opener) and root.gui_get_focus_owner()==opener
	check(restored and back_ok,"Original production visibility restored after A/B, then actual Back shows menu and restores focus")
	return {"scale":scale,"mode":mode,"production_hidden":expect_hidden,"samples":samples,"identical_pixels":stable,"focus_unchanged":focus_unchanged,"restored":restored,"back_focus_ok":back_ok}
func finish()->void:
	restore()
	if is_instance_valid(live) and not live_before.is_empty():live.profile.settings=live_before.settings
	if is_instance_valid(current_scene):current_scene.queue_free();await frames(8)
	if is_instance_valid(store):store.free()
func measure()->void:
	if not Scope.cyclic_active() or DisplayServer.get_name()=="headless":printerr("UNDERLAY unavailable: expected actual native isolated graphical pack");quit(2);return
	root.size=Vector2i(720,960)
	var fixture:=OS.get_environment("PERF_FIXTURE")
	if not check(FileAccess.get_sha256(fixture)==FIXTURE_SHA,"Pinned generated fixture"):quit(2);return
	live=root.get_node("LocalProfile");live_before=live.profile.duplicate(true)
	store=Store.new();store.save_path=Scope.campaign_path()
	for key in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(key,true)
	store.profile=store._read_valid(fixture)
	if not check(not store.profile.is_empty(),"Valid generated profile"):await finish();quit(2);return
	var before:Dictionary=store.profile.duplicate(true)
	var existed:=FileAccess.file_exists(store.save_path);var sha:=FileAccess.get_sha256(store.save_path) if existed else ""
	var cases:Array=[]
	for scale in [100,175]:
		for mode in ["expert","bullet_campaign"]:
			var result:=await overlay_sample(scale,mode)
			if result.is_empty():break
			cases.append(result)
			print("UNDERLAY CASE "+JSON.stringify(result))
		if not failures.is_empty():break
	live.profile.settings=live_before.settings
	var unchanged:bool=fixture_unchanged(fixture,before,existed,sha) and live.profile==live_before
	check(unchanged,"Generated fixture, save bytes and memory unchanged")
	var parity:=cases.size()==4 and cases.all(func(row):return row.identical_pixels and row.focus_unchanged and row.restored and row.back_focus_ok)
	print("UNDERLAY RESULT "+JSON.stringify({"engine":Engine.get_version_info().string,"display":DisplayServer.get_name(),"adapter":RenderingServer.get_video_adapter_name(),"api":RenderingServer.get_video_adapter_api_version(),"cases":cases,"profile_unchanged":unchanged,"parity":parity,"failures":failures}))
	await finish();quit(int(not failures.is_empty()))
