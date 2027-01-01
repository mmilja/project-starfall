extends "rc7_actual_alt_continuation_modal_probe.gd"
## Actual historical-root record collision on existing valid storage; native
## retry feedback, no authority or seed changes.
func verify()->void:
	if not Scope.cyclic_active():quit(2);return
	var index:=-1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--mode="):index=MODE_IDS.find(arg.trim_prefix("--mode="))
	if index<0:quit(2);return
	var scales:=[175,125,150];var sizes:=[Vector2i(1920,1080),Vector2i(1280,720),Vector2i(1024,768)]
	root.size=sizes[index]
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var initial:Dictionary=live.profile.settings.duplicate(true)
	var settings:=initial.duplicate(true);settings["UI scale"]=scales[index]
	check_ui(root.get_node("Access").save(settings),"Actual scale saved before entry")
	await frames()
	DirAccess.make_dir_recursive_absolute(Scope.campaign_path().get_base_dir())
	var store:=fresh(Scope.campaign_path());set_integrated(store)
	for tag in ["starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(tag,true)
	var history:Dictionary=store._read_valid(OS.get_environment("PERF_FIXTURE"))
	if history.is_empty():quit(2);return
	check_ui(store.save_profile(history)==OK,"Persist only generated validated historical profile")
	var career:Dictionary=store.profile.duplicate(true);var bytes:=FileAccess.get_file_as_bytes(store.save_path)
	var valid_path:String=store.save_path
	var prefix:String=["ExpertReplay","BulletCampaignReplay","ExpertBulletCampaignReplay"][index]
	Route.open_normal_title(self,store);await scene_changed;await frames()
	var menu:=current_scene
	if menu.options.has_node("Campaign"):await action(menu.options.get_node("Campaign"),false)
	await action(menu.campaign_tabs_control().get_node("CampaignTab"+MODE_IDS[index].to_pascal_case()),index%2==1)
	var opener:=menu.options.get_node(prefix+Session.CHAIN[0].to_pascal_case()) as Button
	menu._menu_scroll.ensure_control_visible(opener);await frames()
	await action(opener,index%2==0)
	var panel:Node=menu.get_node_or_null(PANELS[index])
	check_ui(panel!=null,"Actual standalone Hangar opens")
	if panel==null:quit(1);return
	await choose_id(panel,panel.find_child("ExpertFitPrimary",true,false),"pulse_cannon",false)
	await choose_id(panel,panel.find_child("ExpertFitSecondary",true,false),"missile_burst",true)
	await choose_id(panel,panel.find_child("ExpertFitUtility",true,false),"engine_accelerator",false)
	var selected_path:String="B" if Fit.current_draft(store).secondary_path=="A" else "A"
	await path_choice(panel,selected_path,true)
	await action(panel.find_child(LAUNCHES[index],true,false),index%2==1)
	var scene:=current_scene as Sortie;await quiet(scene)
	var journey:RefCounted=scene._expert_journey
	var origin:Dictionary=journey.origin()
	# Existing pre-completion retry selects the alternate exact certified
	# root, already present in the unchanged historical campaign fixture.
	scene.retry();await quiet(scene)
	var source_seed:String=scene.qualification_attempt().seed.root
	var prior_campaigns:Array
	if index==0:prior_campaigns=career[preload("res://profile/expert_campaign_records.gd").KEY].campaigns
	else:prior_campaigns=career[preload("res://profile/full_bullet_records.gd").KEY][MODE_IDS[index]].campaigns
	check_ui(prior_campaigns.any(func(c):return c.stages.any(func(s):return s.seed.root==source_seed)),"Actual retry root already banked in historical campaign")
	check_ui(origin.kind=="standalone" and origin.mode==MODE_IDS[index] and scene.sector_id==Session.CHAIN[0],"Real standalone exact source admitted")
	var row:=await actual(scene,index%2==1);await frames()
	var retry:=scene.get_node("%SaveRetry") as Button
	var back:=scene.get_node("%DefeatReturnButton") as Button
	var onward:=scene.get_node("%NextSector") as Button
	var frozen:Dictionary=journey.frozen_record()
	check_ui(row.clear and row.seconds>=120 and scene.expert_diagnostic_completed() and not journey.settled() and not scene._victory_saved and not frozen.is_empty(),"Genuine complete historical-root collision correctly not banked")
	if frozen.is_empty():quit(1);return
	var result:=scene.get_node("%FinalScore") as Label
	var result_copy:String=result.text
	var candidate:Dictionary=career.duplicate(true)
	var bucket:Dictionary=candidate[preload("res://profile/expert_campaign_records.gd").KEY] if index==0 else candidate[preload("res://profile/full_bullet_records.gd").KEY][MODE_IDS[index]]
	bucket.standalone.append(frozen.duplicate(true));bucket.revision+=1
	check_ui(journey.authorized(store,frozen) and not store._valid(candidate),"Actual authorized frozen record rejected by existing profile validation")
	check_ui("Record validation rejected this result." in result_copy and retry.tooltip_text=="Retry validation and save. This result has not been saved." and retry.accessibility_description==retry.tooltip_text,"Actual rejection disclosed truthfully and accessibly")
	check_ui(retry.has_focus() and caption_fits(retry) and not back.visible and not onward.visible and retry.visible,"Actual pending Result offers only persistence action")
	check_ui(store.save_path==valid_path and store.profile==career and FileAccess.get_file_as_bytes(valid_path)==bytes,"Valid save path and historical profile unchanged")
	print("ACTUAL COLLISION FEEDBACK mode=",MODE_IDS[index]," result=",result_copy.replace("\n"," / ")," tooltip=",retry.tooltip_text," accessible=",retry.accessibility_description)
	# Physical retry twice. No source, policy, fixture, prior receipt or
	# storage alteration; independence from temporary file errors is explicit.
	for c in [false,true]:
		await input(c)
		check_ui(retry.has_focus() and not scene._victory_saved and journey.frozen_record()==frozen and store.profile==career and FileAccess.get_file_as_bytes(valid_path)==bytes,"Physical retry correctly refuses duplicate historic receipt")
		check_ui(result.text==result_copy and caption_fits(retry),"Visible result retains exact rejection feedback")
	check_ui(root.get_node("Access").save(initial),"Restore only generated isolated settings")
	check_ui(live.profile==untouched,"Live settings/profile restored")
	await close_scene(current_scene);store.free()
	print("ACTUAL COLLISION FEEDBACK mode=",MODE_IDS[index]," ui_checks=",ui_checks," failures=",failures," full_source_q=",row.source_q," seconds=",row.seconds)
	quit(int(failures>0))
