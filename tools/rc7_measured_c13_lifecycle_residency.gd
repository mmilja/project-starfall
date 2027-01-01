extends "rc7_measured_c12_certified_phase_probe.gd"
## Optional repeated actual certified route lifecycle and settled memory proof.
## No production cache manipulation, synthetic gameplay or native renderer claim.
var inventory:Array[String]=[]
func list_paths(path:String)->void:
	for child in ResourceLoader.list_directory(path):
		var next:=path.path_join(child)
		if child.ends_with("/"):list_paths(next)
		elif child.get_extension() in ["gd","tres","tscn","png","svg","ogg","wav","mp3","jpg","webp"]:inventory.append(next)
func page_controls(n:Node,out:Array[String])->void:
	# Godot assigns a new numeric suffix to unnamed dynamic children on every
	# legitimate reconstruction. Retain the exact class prefix, tree order,
	# visible text and enabled state, plus every explicitly assigned name.
	var label:=String(n.name);var pieces:=label.split("@")
	if pieces.size()==3 and pieces[0].is_empty() and not pieces[1].is_empty() and pieces[2].is_valid_int():label="@"+pieces[1]+"@"
	if n is Button and n.is_visible_in_tree():out.append("button:%s:%s:%s"%[label,n.text,n.disabled])
	elif n is Label and n.is_visible_in_tree():out.append("label:%s:%s"%[label,n.text])
	for child in n.get_children():page_controls(child,out)
func page_witness(menu:Node)->Dictionary:
	var controls:Array[String]=[];page_controls(menu,controls)
	var focus:Control=root.gui_get_focus_owner()
	return {"page":menu._private_page,"visible_controls":controls.size(),"control_projection":controls,"control_sha256":JSON.stringify(controls).sha256_text(),"focused":String(focus.name) if focus!=null else ""}
func residency()->Dictionary:
	var m:=counters();var paths:Array[String]=[]
	for p in inventory:
		if ResourceLoader.has_cached(p):paths.append(p)
	paths.sort()
	m.cached_paths=paths
	var textures:Array[Dictionary]=[]
	if ResourceLoader.has_method("get_cached_ref"):
		for path in paths:
			if path.get_extension() not in ["png","svg","jpg","webp"]:continue
			var resource:Resource=ResourceLoader.call("get_cached_ref",path)
			if resource is Texture2D:textures.append({"path":path,"width":resource.get_width(),"height":resource.get_height(),"class":resource.get_class()})
	m.cached_textures=textures
	m.static_caches=static_census()
	var proc:=FileAccess.get_file_as_string("/proc/self/status")
	if proc.is_empty():
		var file:=FileAccess.open("/proc/self/status",FileAccess.READ)
		if file!=null:proc=file.get_buffer(16384).get_string_from_utf8()
	for line in proc.split("\n"):
		if line.begins_with("VmRSS:") or line.begins_with("RssAnon:") or line.begins_with("RssFile:"):
			m[line.get_slice(":",0)]=line.get_slice(":",1).strip_edges().get_slice(" ",0).to_int()*1024
	return m
func static_census()->Dictionary:
	var specs={
		"res://combat/pressure/rc2_dynamic_library.gd":["_ingress_sample_cache","_ingress_distance_cache"],
		"res://combat/pressure/static_legality.gd":["_witness_cache"],
		"res://rc/core_sfx.gd":["_shared_streams","_shared_variant_streams","_shared_secondary_streams"],
		"res://rc/core_warning_audio.gd":["_shared_streams"],
		"res://rc/console_theme.gd":["_glyph_cache"],
		"res://combat/enemy_presentation.gd":["_role_texture_cache","_hull_half_extent_cache"],
		"res://rc/campaign_fit_view.gd":["_equipment_icons"],
		"res://ui/navigation.gd":["_sector_portrait_cache"],
		"res://rc/foundry_fittings.gd":["_hardware_textures"],
		"res://rc/horizon_fittings.gd":["_hulls"],
		"res://art/vanguard/fittings.gd":["_hardware_cache"],
		"res://art/vanguard/tier_visual.gd":["_model_cache"],
		"res://combat/pressure/hardening_pacing.gd":["_static_property_schemas"]
	}
	var result:Dictionary={}
	for path in specs:
		if not ResourceLoader.has_cached(path):continue
		var script:Script=ResourceLoader.get_cached_ref(path)
		for field in specs[path]:
			var cache:Variant=script.get(field)
			if not cache is Dictionary:continue
			var wave_bytes:=0;var rgba_bytes:=0
			for value in cache.values():
				if value is AudioStreamWAV:wave_bytes+=value.data.size()
				elif value is Texture2D:rgba_bytes+=value.get_width()*value.get_height()*4
			result[path.get_file()+":"+field]={"rows":cache.size(),"direct_wav_payload_bytes":wave_bytes,"direct_texture_rgba_equivalent_bytes":rgba_bytes}
	return result
func settle()->void:
	# Two independent real monitor intervals, then additional process frames.
	await create_timer(2.2).timeout
	await frames(5)
func restore_campaign(menu:Node)->bool:
	if menu._private_page!="campaign":
		button_press(menu.options,"Campaign");await frames(3)
	var target:="CampaignTabNormal" if scope_mode=="normal" else "CampaignTabExpertBulletCampaign"
	var tabs:Node=menu.campaign_tabs_control()
	var tab:Button=tabs.find_child(target,true,false) as Button
	if not check(tab!=null and tab.is_visible_in_tree(),"Visible actual campaign mode"):return false
	button_press(tabs,target);await frames(3)
	var name:="StartNormalRouteQualification" if scope_mode=="normal" else "ExpertBulletCampaignReplayFinalArmada"
	var start:Button=menu.options.find_child(name,true,false) as Button
	return check(start!=null and start.is_visible_in_tree() and not start.disabled,"Actual same campaign route visible")
func measure()->void:
	var fixture:=OS.get_environment("PERF_FIXTURE");var args:=OS.get_cmdline_user_args()
	if not check(Scope.cyclic_active() and OS.has_feature("starfall_rc7_certified_sources") and FileAccess.get_sha256(fixture)==FIXTURE_SHA and args.size()==1 and args[0] in ["normal","expert_bullet_campaign"],"Exact match certified isolated fixture and mode"):quit(2);return
	scope_mode=args[0];root.size=Vector2i(720,960)
	list_paths("res://");inventory.sort()
	if not check(inventory.size()>300,"Actual logical resource inventory without loading paths"):quit(2);return
	store=Store.new();store.save_path=Scope.campaign_path()
	for key in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(key,true)
	store.profile=store._read_valid(fixture);profile_before=store.profile.duplicate(true)
	var live:=root.get_node("LocalProfile");var live_before:Dictionary=live.profile.duplicate(true)
	save_before=FileAccess.get_sha256(store.save_path) if FileAccess.file_exists(store.save_path) else ""
	if not check(not profile_before.is_empty(),"Valid generated profile"):quit(2);return
	Route.open_normal_title(self,store);await scene_changed;await frames(4)
	var menu:=current_scene
	if not await restore_campaign(menu):quit(1);return
	await settle()
	var baseline:=residency();var page:=page_witness(menu)
	var completed:=0
	var witness_reference:Dictionary={}
	var return_reference:Dictionary={}
	for i in 4:
		var old_menu:=weakref(menu) as WeakRef
		var prior:=scene_id()
		var t:=Time.get_ticks_usec()
		var fitting_callback:=button_press(menu.options,"StartNormalRouteQualification" if scope_mode=="normal" else "ExpertBulletCampaignReplayFinalArmada")
		var panel:Node
		if scope_mode=="normal":
			if not await wait_new_scene(prior,"Actual Normal fitting"):return
			await frames(2);panel=current_scene.options
		else:
			await frames(2);panel=menu.get_node_or_null("FullBulletBriefing")
		if not check(panel!=null,"Actual real fitting"):quit(1);return
		var fit_us:=Time.get_ticks_usec()-t
		await settle()
		var fitting:=residency()
		prior=scene_id();t=Time.get_ticks_usec()
		var launch_callback:=button_press(panel,"LaunchLiveRoute" if scope_mode=="normal" else "LaunchFullBulletStage")
		if not await wait_new_scene(prior,"Actual certified live entry"):return
		await frames(2)
		var launch_us:=Time.get_ticks_usec()-t
		var scene:=current_scene
		check(not is_instance_valid(old_menu.get_ref()),"Previous title actually retired")
		var graph_ref:=weakref(scene.encounter) as WeakRef
		var dynamic_ref:=weakref(scene.private_rc2_manifest().encounter) as WeakRef
		check(is_instance_valid(graph_ref.get_ref()) and is_instance_valid(dynamic_ref.get_ref()),"Actual live fresh source graph weak witnesses")
		await settle();var live_settled:=residency()
		var source:=source_witness(scene)
		if i==0:witness_reference=source.duplicate(true)
		else:check([source.root,source.source,source.receipts,source.q,source.rank]==[witness_reference.root,witness_reference.source,witness_reference.receipts,witness_reference.q,witness_reference.rank],"Same actual fresh campaign root and receipt after nonbanking return")
		var old_scene:=weakref(scene) as WeakRef
		prior=scene_id();t=Time.get_ticks_usec()
		check(scene.leave_normal_campaign(),"Actual nonbanking return")
		if not await wait_new_scene(prior,"Actual campaign return"):return
		await frames(5)
		var return_us:=Time.get_ticks_usec()-t
		var immediate:=residency()
		menu=current_scene
		if not await restore_campaign(menu):quit(1);return
		await settle()
		var settled:=residency();var returned_page:=page_witness(menu)
		check(returned_page.page==page.page,"Same campaign page after actual return")
		if i==0:return_reference=returned_page.duplicate(true)
		else:check(returned_page.control_sha256==return_reference.control_sha256,"Exact same actual returned-page controls")
		var retired:=not is_instance_valid(old_scene.get_ref()) and not is_instance_valid(graph_ref.get_ref()) and not is_instance_valid(dynamic_ref.get_ref()) and Registry._active.is_empty() and cache_rows()==[0,0,0]
		check(retired,"Actual scene and both detached generated graphs retired; no registry/cache rows")
		print("C13 ROUND "+JSON.stringify({"round":i,"fitting_us":fit_us,"fitting_callback_ms":fitting_callback,"launch_us":launch_us,"launch_callback_ms":launch_callback,"return_us":return_us,"fitting":fitting,"live":live_settled,"return_immediate":immediate,"return_settled":settled,"returned_page":returned_page,"source":source,"retired":retired}))
		completed+=1
		print("C13 STAGE "+str(i)+" retired="+str(retired)+" static="+str(settled.static_bytes)+" objects="+str(settled.objects))
	var unchanged:bool=store.profile==profile_before and live.profile==live_before and (FileAccess.get_sha256(store.save_path) if FileAccess.file_exists(store.save_path) else "")==save_before and FileAccess.get_sha256(fixture)==FIXTURE_SHA
	check(unchanged,"Exact fixture/save/live profile untouched")
	print("C13 RESIDENCY "+JSON.stringify({"mode":scope_mode,"logical_inventory":inventory.size(),"baseline":baseline,"baseline_page":page,"completed_rounds":completed,"profile_unchanged":unchanged,"failures":failures}))
	current_scene.queue_free();await frames(5);store.free();quit(int(not failures.is_empty()))
