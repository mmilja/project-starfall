extends SceneTree
## Optional actual menu transition and record-presentation evidence.
## Actual enabled buttons, exact generated profiles, no banking.
const Store:=preload("res://profile/local_profile.gd")
const Scope:=preload("res://rc/private_scope.gd")
const Route:=preload("res://profile/campaign_route_contract.gd")
const Records:=preload("res://profile/full_bullet_records.gd")
const PREVIEW_PATH:="res://art/dead_colony/foundry.svg"
const FIXTURE_SHA:="183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b"
var failures:Array[String]=[]
var store:Node
func _initialize()->void:call_deferred("verify")
func check(ok:bool,detail:String)->bool:
	if not ok:failures.append(detail);printerr("C10 FAIL "+detail)
	return ok
func frames(n:int)->void:
	for i in n:await process_frame
func snap()->Dictionary:
	return {"objects":Performance.get_monitor(Performance.OBJECT_COUNT),"resources":Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),"nodes":Performance.get_monitor(Performance.OBJECT_NODE_COUNT),"orphans":Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),"static_bytes":Performance.get_monitor(Performance.MEMORY_STATIC)}
func stats(rows:Array)->Dictionary:
	rows.sort()
	return {"count":rows.size(),"p50_us":rows[floori((rows.size()-1)*.5)],"p95_us":rows[floori((rows.size()-1)*.95)],"max_us":rows.back()}
func facts(node:Node)->Array:
	var rows:Array=[]
	if node is Control:
		var control:=node as Control
		var nm:=String(control.name)
		if nm.begins_with("@"):nm=""
		var f:Dictionary={"name":nm,"class":control.get_class(),"visible":control.visible,"tree":control.is_visible_in_tree(),"position":control.position,"size":control.size,"minimum":control.custom_minimum_size,"focus":control.has_focus(),"focus_mode":int(control.focus_mode),"meta_mode":control.get_meta("campaign_mode",""),"access":[control.accessibility_name,control.accessibility_description]}
		if control is Label:f["text"]=control.text;f["font"]=control.get_theme_font_size("font_size")
		if control is Button:f["text"]=control.text;f["disabled"]=control.disabled;f["pressed"]=control.button_pressed;f["tooltip"]=control.tooltip_text;f["font"]=control.get_theme_font_size("font_size");f["icon"]=control.icon.resource_path if control.icon!=null else ""
		if control is ScrollContainer:f["scroll"]=[control.scroll_horizontal,control.scroll_vertical,control.follow_focus]
		rows.append(f)
	for child in node.get_children():rows.append(facts(child))
	return rows
func timed_press(parent:Node,name:String)->Dictionary:
	var b:=parent.find_child(name,true,false) as Button
	if not check(b!=null and b.is_visible_in_tree() and not b.disabled,"Actual visible enabled action "+name):return {}
	b.grab_focus()
	var t:=Time.get_ticks_usec()
	b.pressed.emit()
	var callback:=Time.get_ticks_usec()-t
	await frames(3)
	return {"callback_us":callback,"ready_us":Time.get_ticks_usec()-t}
func availability(menu:Node)->Dictionary:
	var result:Dictionary={}
	for prefix in ["Replay","ExpertReplay","BulletCampaignReplay","ExpertBulletCampaignReplay"]:
		for route in Route.CHAIN:
			var id:String=prefix+route.to_pascal_case()
			var b:=menu.options.get_node_or_null(id) as Button
			check(b!=null,"Actual stable direct replay ID "+id)
			if b!=null:result[id]=not b.disabled
	for id in ["StartNormalRouteQualification","ExpertCampaign","BulletHellCampaign","ExpertBulletHellCampaign"]:
		var b:=menu.options.get_node_or_null(id) as Button
		check(b!=null,"Actual stable launch ID "+id)
		if b!=null:result[id]=not b.disabled
	return result
# Diagnostic pure presentation availability only. Original launch procedures
# continue to invoke Records.unlocked() independently, never this snapshot.
func original_pair()->Array:
	return [Records.unlocked(store,Records.MODES[0],Route.CHAIN[0]),Records.unlocked(store,Records.MODES[1],Route.CHAIN[0])]
func alternate_pair()->Array:
	if not Scope.integrated_store(store) or not Records.valid(store.profile.get(Records.KEY,{}),store.profile,store):return [false,false]
	return [not store.profile[Records.KEY][Records.MODES[0]].campaigns.is_empty(),not store.profile[Records.KEY][Records.MODES[1]].campaigns.is_empty()]
func compare_pair(label:String)->Dictionary:
	var a:=original_pair()
	var b:=alternate_pair()
	check(a==b,"Original and candidate presentation pairs match "+label)
	var costs:Dictionary={"original":[],"candidate":[]}
	for fast in [false,true,true,false,true,false,false,true]:
		var t:=Time.get_ticks_usec()
		var result:=alternate_pair() if fast else original_pair()
		var elapsed:=Time.get_ticks_usec()-t
		check(result==a,"Timed pair exact "+label)
		costs["candidate" if fast else "original"].append(elapsed)
	return {"label":label,"pair":a,"original_us":costs.original,"candidate_us":costs.candidate}

func guard_replay(menu:Node,mode:String,before:Dictionary,launch:bool)->Dictionary:
	if menu.options.has_node("Campaign"):await timed_press(menu.options,"Campaign")
	await timed_press(menu.campaign_tabs_control(),"CampaignTab"+mode.to_pascal_case())
	var name:String=mode.to_pascal_case()+"ReplayFinalArmada"
	var opener:=menu.options.get_node_or_null(name) as Button
	if not check(opener!=null and opener.is_visible_in_tree() and not opener.disabled,"Actual populated replay card available"):return {}
	var corrupted:=before.duplicate(true)
	corrupted[Records.KEY][Records.MODES[0]].campaigns[0].stages[0].resolved_q=-1
	store.profile=corrupted
	await timed_press(menu.options,name)
	check(current_scene==menu and menu.get_node_or_null("FullBulletBriefing")==null,"Stale enabled replay card must NOT bypass original actual admission")
	store.profile=before
	var opened:=await timed_press(menu.options,name)
	var panel:=menu.get_node_or_null("FullBulletBriefing")
	if not check(panel!=null and panel.visible,"Restored exact valid profile opens actual fitting"):return {}
	var row:Dictionary={"mode":mode,"stale_denied":true,"fit_sha":JSON.stringify(facts(panel)).sha256_text(),"open":opened}
	if launch:
		var b:=panel.find_child("LaunchFullBulletStage",true,false) as Button
		if not check(b!=null and b.is_visible_in_tree() and not b.disabled,"Actual valid launch"):return {}
		b.grab_focus();var t:=Time.get_ticks_usec();b.pressed.emit();await scene_changed;await frames(3)
		row["launch_us"]=Time.get_ticks_usec()-t
		var scene:Node=current_scene
		var manifest:Dictionary=scene.private_strategy_manifest()
		var attempt:Dictionary=scene.qualification_attempt()
		check(scene.sector_id=="final_armada" and scene.encounter==manifest.encounter and scene._waves.budget._receipts==manifest.receipts and scene._waves.validation_errors.is_empty(),"Actual live replay source and receipt equality")
		check(load("res://rc/rc7_cyclic_seed_bank.gd").rows().any(func(r):return r.root==attempt.seed.root and r.source_signature==manifest.source_signature and int(r.total_q)==manifest.total_q),"Actual certified replay bank identity")
		row["source"]={"root":attempt.seed.root,"source":manifest.source_signature,"receipts":JSON.stringify(manifest.receipts).sha256_text(),"q":manifest.total_q,"rank":scene.run.primary_tier}
		var old:=weakref(scene) as WeakRef
		check(scene.leave_normal_campaign(),"Actual nonbanking replay departure")
		await scene_changed;await frames(5)
		check(not is_instance_valid(old.get_ref()),"Actual sortie retired")
	else:
		await timed_press(panel,"Back")
		check(not is_instance_valid(panel) and opener.has_focus(),"Actual overlay departure restores opener")
		await timed_press(menu.campaign_back_control().get_parent(),"Back")
	return row

func verify()->void:
	var fixture:=OS.get_environment("PERF_FIXTURE")
	if not check(Scope.cyclic_active() and FileAccess.get_sha256(fixture)==FIXTURE_SHA,"Exact exported fixture"):quit(2);return
	root.size=Vector2i(720,960)
	var live:=root.get_node("LocalProfile")
	var live_before:Dictionary=live.profile.duplicate(true)
	var scale:=int(OS.get_environment("C10_SCALE"))
	if scale not in [100,125,150,175]:scale=100
	live.profile.settings["UI scale"]=scale
	var populated:bool=OS.get_environment("C10_FRESH")!="1"
	store=Store.new();store.save_path=Scope.campaign_path()
	for key in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(key,true)
	store.profile=store._read_valid(fixture) if populated else store.fresh_profile()
	var before:Dictionary=store.profile.duplicate(true)
	var save_before:=FileAccess.get_sha256(store.save_path) if FileAccess.file_exists(store.save_path) else ""
	check(not before.is_empty(),"Actual independent generated profile")
	Route.open_normal_title(self,store);await scene_changed;await frames(4)
	var menu:=current_scene
	var title_before:=snap()
	var rows:Array=[];var control_hashes:Array=[];var access_rows:Array=[]
	for i in 5:
		var r:Dictionary={"cycle":i,"campaign":await timed_press(menu.options,"Campaign")}
		var options_count:int=menu.options.get_child_count()
		var access:=availability(menu)
		var hashes:Array=[]
		var tabs:Node=menu.campaign_tabs_control()
		for mode in ["normal","expert","bullet_campaign","expert_bullet_campaign"]:
			var tab:=await timed_press(tabs,"CampaignTab"+mode.to_pascal_case())
			r[mode]=tab
			var all:Array=facts(menu.panel)
			hashes.append([mode,JSON.stringify(all).sha256_text()])
		r["campaign_controls"]=options_count;r["campaign_counters"]=snap()
		control_hashes.append(hashes);access_rows.append(access)
		var old:=weakref(menu.options.get_node("ReplayOrbitalDefense")) as WeakRef
		r["return"]=await timed_press(menu.campaign_back_control().get_parent(),"Back")
		check(not is_instance_valid(old.get_ref()),"Outgoing campaign card retired")
		r["title_after"]=snap();rows.append(r)
	# Exercise multiple real distinct paths, not only campaign construction.
	var secondary:Array=[]
	for i in 3:
		var r:Dictionary={"cycle":i,"settings":await timed_press(menu.options,"Settings")}
		for page in ["OptionsPageControls","OptionsPageAccessibility","OptionsPageAudio","OptionsPageDisplay"]:
			if page=="OptionsPageAccessibility":r["warning_cached_before"]=ResourceLoader.has_cached(PREVIEW_PATH)
			r[page]=await timed_press(menu.options,page)
			if page=="OptionsPageAccessibility":
				var preview:=menu.options.find_child("RailPreview",true,false) as Control
				var texture:Texture2D=preview.get("_scenery") if preview!=null else null
				r["warning_cached_hidden"]=ResourceLoader.has_cached(PREVIEW_PATH)
				check(preview!=null and not preview.is_visible_in_tree() and texture!=null and texture.resource_path==PREVIEW_PATH and r.warning_cached_hidden,"Existing actual warning asset loaded only on Accessibility, disclosure initially hidden")
				if i==0:
					var image:=texture.get_image()
					if image.is_compressed():image.decompress()
					image.convert(Image.FORMAT_RGBA8)
					var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(image.get_data())
					r["warning_rgba"]={"width":image.get_width(),"height":image.get_height(),"sha":h.finish().hex_encode()}
					check(r.warning_rgba.sha=="dbdaff5a5310eb68096da7f610e6e96310e6e7703e43874d4cf60e0bd74f8a27","Original warning texture decoded exact")
					image=null
					r["warning_open"]=await timed_press(menu.options,"WarningSampleToggle")
					check(preview.is_visible_in_tree(),"Actual warning disclosure expands")
					r["warning_close"]=await timed_press(menu.options,"WarningSampleToggle")
					check(not preview.is_visible_in_tree(),"Actual warning disclosure closes")
				texture=null
		r["settings_back"]=await timed_press(menu.options,"Back")
		r["warning_cached_return"]=ResourceLoader.has_cached(PREVIEW_PATH)
		r["extras"]=await timed_press(menu.options,"Extras")
		r["extras_back"]=await timed_press(menu.options,"Back")
		r["title_after"]=snap();secondary.append(r)
	var checks:Array=[compare_pair("actual generated profile")]
	# Local independent invalid profile probes, never persisted and no action admission.
	if populated:
		for variant in ["missing","wrong_version","wrong_parent","wrong_stage_q","empty_campaigns"]:
			var edited:=before.duplicate(true)
			match variant:
				"missing":edited.erase(Records.KEY)
				"wrong_version":edited[Records.KEY].version=-1
				"wrong_parent":edited[Records.KEY][Records.MODES[0]].campaigns[0].parent={}
				"wrong_stage_q":edited[Records.KEY][Records.MODES[0]].campaigns[0].stages[0].resolved_q=-1
				"empty_campaigns":
					for mode in Records.MODES:edited[Records.KEY][mode].campaigns=[];edited[Records.KEY][mode].standalone=[]
			store.profile=edited
			var case:=compare_pair(variant)
			check(case.pair==[false,false],"Both modes reject or remain locked "+variant)
			checks.append(case)
		store.profile=before
	var guard_rows:Array=[]
	if populated:
		for mode in ["bullet_campaign","expert_bullet_campaign"]:
			var launch:bool=OS.get_environment("C10_LAUNCH_MODE")==mode
			var result:=await guard_replay(current_scene,mode,before,launch)
			guard_rows.append(result)
	var unchanged:bool=store.profile==before and (FileAccess.get_sha256(store.save_path) if FileAccess.file_exists(store.save_path) else "")==save_before and FileAccess.get_sha256(fixture)==FIXTURE_SHA
	live.profile.settings=live_before.settings.duplicate(true)
	check(unchanged and live.profile==live_before,"No bank or persistent generated/profile/settings mutation")
	print("C10 MENU "+JSON.stringify({"scale":scale,"populated":populated,"title_before":title_before,"campaign_rows":rows,"secondary_rows":secondary,"control_hashes":control_hashes,"availability":access_rows,"record_pair_checks":checks,"guard_rows":guard_rows,"profile_unchanged":unchanged,"failures":failures}))
	current_scene.queue_free();await frames(5);OS.delay_msec(350);await frames(4);store.free();quit(int(not failures.is_empty()))
