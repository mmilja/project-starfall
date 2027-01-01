extends "rc7_measured_c08_dense_frame_budget.gd"
## Optional matched actual boss entry/outcome/retirement witness.
## Run independently on original and local-only instrumented packs.
const HULL_PATHS:Dictionary={"Normal":"res://rc/art/flagships/command_bastion.webp","Expert":"res://rc/art/flagships/expert_armada_admiral.webp"}

func control_facts(node:Node)->Array:
	var rows:Array=[]
	if node is Control:
		var control:=node as Control
		var nm:=String(control.name)
		if nm.begins_with("@"):nm=""
		var fact:Dictionary={"name":nm,"class":control.get_class(),"visible":control.visible,"visible_tree":control.is_visible_in_tree(),"position":control.position,"size":control.size,"minimum":control.custom_minimum_size,"focus_mode":int(control.focus_mode),"focused":control.has_focus(),"tooltip":control.tooltip_text}
		if control is Label:fact["text"]=control.text
		if control is Button:fact["text"]=control.text;fact["disabled"]=control.disabled
		if OS.has_environment("C09_TRIAL_WITNESS"):
			fact["accessibility"]=[control.accessibility_name,control.accessibility_description]
			fact["flags"]=[control.size_flags_horizontal,control.size_flags_vertical]
			if control is Label or control is Button:
				fact["font_size"]=control.get_theme_font_size("font_size")
				fact["font_color"]=control.get_theme_color("font_color")
			if control is ScrollContainer:
				fact["scroll"]=[control.scroll_horizontal,control.scroll_vertical,control.follow_focus]
		rows.append(fact)
	for child in node.get_children():rows.append(control_facts(child))
	return rows

func texture_facts(t:Texture2D)->Dictionary:
	if t==null:return {}
	var image:=t.get_image()
	if image==null or image.is_empty():return {}
	if image.is_compressed() and image.decompress()!=OK:return {}
	image.convert(Image.FORMAT_RGBA8)
	var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(image.get_data())
	return {"path":t.resource_path,"width":image.get_width(),"height":image.get_height(),"rgba":h.finish().hex_encode()}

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
	if OS.has_environment("C09_TRIAL_WITNESS"):
		var scale:=int(OS.get_environment("C09_UI_SCALE"))
		check(scale in [100,125,150,175],"Known isolated trial UI scale")
		live.profile.settings["UI scale"]=scale
		live.profile.settings["High contrast"]=OS.get_environment("C09_HIGH")=="1"
	Route.open_normal_title(self,store);await scene_changed;await frames(4)
	var lab:=LabAPI.fresh();var before:Dictionary=lab.profile.duplicate(true)
	var lab_path:String=lab.save_path;var lab_sha:=FileAccess.get_sha256(lab_path) if FileAccess.file_exists(lab_path) else ""
	var rows:Array=[]
	var modes:Array=["Expert"] if OS.has_environment("C09_TRIAL_WITNESS") else ["Normal","Expert"]
	for mode in modes:
		var path:String=HULL_PATHS[mode]
		var at_title:=ResourceLoader.has_cached(path)
		var t:=Time.get_ticks_usec()
		var scene:=await open_boss(mode,lab)
		var opened:=Time.get_ticks_usec()-t
		if scene==null:break
		var before_mount:=ResourceLoader.has_cached(path)
		var row:=await measure_route(scene,mode+" boss-only Lab",true,false)
		var terminal:Node=scene._terminal
		if not check(is_instance_valid(terminal) and terminal.scene_file_path==sources.back().terminal_scene,"Exact natural terminal identity"):break
		var mounted:=ResourceLoader.has_cached(path)
		var texture:Texture2D=terminal.get("_ceramic_hull")
		var art:=texture_facts(texture);texture=null
		check(art.get("path","")==path and mounted and not at_title and not before_mount,"Actual lazy selected hull ownership")
		var before_draw:=state(scene)
		await frames(4)
		check(state(scene)==before_draw,"Result/layout sampling leaves actual state unchanged")
		var facts:Dictionary={"sortie_results":control_facts(scene._defeat_menu),"terminal_results":control_facts(terminal.results),"terminal_outcome":terminal.outcome,"terminal_hp":terminal.hp.duplicate(),"final_hp":terminal.final_hp.duplicate(),"survivors":terminal.survivors.duplicate(),"offers":terminal._offered_salvage.duplicate(),"banked":scene._victory_saved}
		var focus:=root.gui_get_focus_owner()
		facts["focus"]=[focus.get_class(),focus.text if focus is Button else String(focus.name)] if focus!=null else []
		row["texture"]=art
		row["result_facts"]=facts
		row["result_sha"]=JSON.stringify(facts).sha256_text()
		row["open_elapsed_us"]=opened
		row["cache_before"]=[at_title,before_mount]
		row["cache_mounted"]=mounted
		var old:=weakref(scene) as WeakRef
		var old_terminal:=weakref(terminal) as WeakRef
		terminal=null;scene=null
		t=Time.get_ticks_usec()
		Route.open_normal_title(self,store);await scene_changed;await frames(4)
		row["return_elapsed_us"]=Time.get_ticks_usec()-t
		row["cache_returned"]=ResourceLoader.has_cached(path)
		check(not is_instance_valid(old.get_ref()) and not is_instance_valid(old_terminal.get_ref()) and not row.cache_returned,"Actual departure frees old boss and selected texture")
		rows.append(row);print("C09 BOSS "+JSON.stringify(row))
	if OS.has_environment("C09_TRIAL_WITNESS"):live.profile.settings=live_before.settings.duplicate(true)
	var unchanged:bool=store.profile==profile_before and live.profile==live_before and FileAccess.file_exists(store.save_path)==save_existed and (not save_existed or FileAccess.get_sha256(store.save_path)==save_sha) and FileAccess.get_sha256(fixture)==FIXTURE_SHA and lab.profile==before and (FileAccess.get_sha256(lab_path) if FileAccess.file_exists(lab_path) else "")==lab_sha
	check(unchanged and sources.size()==modes.size() and rows.size()==modes.size(),"Actual selected boss sources and unchanged profiles")
	print("C09 RESULT "+JSON.stringify({"sources":sources,"rows":rows.size(),"profile_unchanged":unchanged,"failures":failures}))
	await finish();lab.free();quit(int(not failures.is_empty()))
