extends "rc7_actual_alt_continuation_modal_probe.gd"
## Real completed standalone run in each alternate mode; invalid storage,
## physical Retry Save, real replay handoff without carrying campaign credit.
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
	# Natural initial cyclic-bank source uses the other certified root from
	# the historical campaign; the fixture's already-banked root cannot be reused.
	var source_seed:String=scene.qualification_attempt().seed.root
	check_ui(not FileAccess.get_file_as_bytes(OS.get_environment("PERF_FIXTURE")).get_string_from_ascii().contains(source_seed),"Initial certified root distinct from historical receipt")
	var initial_fit:Dictionary=scene._expert_foundation._entry.fitting
	check_ui(origin.kind=="standalone" and origin.mode==MODE_IDS[index] and scene.sector_id==Session.CHAIN[0] and initial_fit.secondary_path==selected_path,"Real standalone exact fitting admitted")
	store.save_path="user://c16-probe/rc2/nonexistent-cycle12-folder/result.save"
	var row:=await actual(scene,false);await frames()
	var retry:=scene.get_node("%SaveRetry") as Button
	var back:=scene.get_node("%DefeatReturnButton") as Button
	var onward:=scene.get_node("%NextSector") as Button
	var frozen:Dictionary=journey.frozen_record()
	check_ui(row.clear and row.seconds>=120 and scene.expert_diagnostic_completed() and not journey.settled() and not scene._victory_saved and not frozen.is_empty(),"Genuine complete standalone has exact pending record")
	if frozen.is_empty():quit(1);return
	check_ui(retry.has_focus() and caption_fits(retry) and not back.visible and not onward.visible and retry.visible and "Save pending" in scene.get_node("%FinalScore").text,"Actual pending Result offers only visible persistence action")
	check_ui(store.profile==career and FileAccess.get_file_as_bytes(valid_path)==bytes,"Failed save leaves earlier profile untouched")
	await input(index%2==1)
	check_ui(retry.has_focus() and not scene._victory_saved and journey.frozen_record()==frozen and store.profile==career and FileAccess.get_file_as_bytes(valid_path)==bytes,"Physical retry stays pending without duplicate credit")
	store.save_path=valid_path
	await input(index%2==0)
	check_ui(scene._victory_saved and journey.settled() and not retry.visible and back.visible and "Progress saved" in scene.get_node("%FinalScore").text,"Physical retry banks actual standalone result")
	var banked:Dictionary=store.profile.duplicate(true);var saved_bytes:=FileAccess.get_file_as_bytes(valid_path)
	check_ui(banked!=career and saved_bytes!=bytes and journey.frozen_record()==frozen,"Persisted genuine receipt, not altered by retry")
	var record_rows:Array
	var campaign_rows:Array
	var prior_rows:Array
	if index==0:
		var records:=preload("res://profile/expert_campaign_records.gd")
		record_rows=banked[records.KEY].standalone;campaign_rows=banked[records.KEY].campaigns;prior_rows=career[records.KEY].standalone
		check_ui(campaign_rows==career[records.KEY].campaigns,"Standalone cannot alter completed campaigns")
	else:
		var records:=preload("res://profile/full_bullet_records.gd")
		record_rows=banked[records.KEY][MODE_IDS[index]].standalone;campaign_rows=banked[records.KEY][MODE_IDS[index]].campaigns;prior_rows=career[records.KEY][MODE_IDS[index]].standalone
		check_ui(campaign_rows==career[records.KEY][MODE_IDS[index]].campaigns,"Standalone cannot alter completed campaigns")
	check_ui(record_rows.size()==prior_rows.size()+1 and record_rows.back()==frozen,"One exact new standalone receipt")
	var replay:Button=scene.find_child("ExpertReplay",true,false) if index==0 else onward
	check_ui(replay!=null and replay.has_focus() and caption_fits(replay) and caption_fits(back),"Actual saved Result readable and focused replay action")
	if replay==null:quit(1);return
	var return_meta:Array=[store.get_meta("rc2_return_page",""),store.get_meta("rc2_return_focus","")]
	var result_copy:String=scene.get_node("%FinalScore").text
	for attempt in 2:
		await action(replay,index%2==0)
		if index==0:
			var picker_panel:=scene.get_node_or_null("ExpertReplayPicker")
			check_ui(picker_panel!=null,"Actual Expert replay picker opened")
			if picker_panel==null:quit(1);return
			var picker:=picker_panel.find_child("ExpertReplayRoute",true,false) as OptionButton
			var picker_launch:=picker_panel.find_child("OpenReplayBriefing",true,false) as Button
			var picker_back:=picker_panel.find_child("Back",true,false) as Button
			check_ui(picker.has_focus() and picker.item_count==6 and caption_fits(picker_launch) and caption_fits(picker_back),"Actual Expert all six owned replay routes and fixed actions")
			if attempt==0:
				await input(true,false)
				check_ui(not is_instance_valid(picker_panel) and replay.has_focus() and scene.is_processing_unhandled_input(),"Native picker cancel restores exact Results focus")
				continue
			await action(picker,false)
			var popup:=picker.get_popup()
			check_ui(popup.visible,"Native replay route picker popup open")
			await key(KEY_DOWN)
			check_ui(popup.get_focused_item()==1,"Native route highlight is next unlocked stage")
			await input(false)
			check_ui(picker.get_selected_metadata()==Session.CHAIN[1],"Physical next route selection")
			await action(picker_launch,true)
		panel=scene.get_node_or_null(PANELS[index])
		check_ui(panel!=null and not scene.is_processing_unhandled_input(),"Actual standalone next replay Hangar suspends Results")
		if panel==null:quit(1);return
		var launch:=panel.find_child(LAUNCHES[index],true,false) as Button
		var preview:=panel.find_child("PreviewWeaponTier",true,false) as SpinBox
		var fit_status:=panel.find_child("FitStatus",true,false) as Label
		var expected:int=(Carry.NORMAL_BASE if index==1 else Carry.EXPERT_BASE)[1]
		var cap:int=20 if index==1 else 30
		check_ui(int(preview.value)==expected and "entry T%d / %d"%[expected,cap] in fit_status.text and caption_fits(launch),"Actual new standalone uses fixed new route entry rank")
		if attempt==0:
			await input(false,false)
			check_ui(not is_instance_valid(panel) and replay.has_focus() and scene.is_processing_unhandled_input() and journey.frozen_record()==frozen and scene.get_node("%FinalScore").text==result_copy and [store.get_meta("rc2_return_page",""),store.get_meta("rc2_return_focus","")]==return_meta,"Actual cancel restores exact paid result and focus")
		else:
			var witness:WeakRef=weakref(scene)
			await action(launch,index%2==0)
			scene=current_scene as Sortie;await quiet(scene)
			check_ui(witness.get_ref()==null and scene.sector_id==Session.CHAIN[1] and scene._expert_journey.origin().kind=="standalone" and scene._expert_journey.origin().id!=origin.id and scene.run.primary_tier==expected and scene.run.primary_tier_cap==cap and scene._expert_foundation._prior_stages.is_empty(),"Actual new standalone launch creates distinct origin without carried campaign receipt")
	check_ui(store.profile==banked and FileAccess.get_file_as_bytes(valid_path)==saved_bytes,"Selection and new launch cannot bank again")
	await key(KEY_ESCAPE);await frames()
	await action(scene.get_node("Navigation").options.get_node("BackToCampaign"),true)
	menu=current_scene
	check_ui(menu.options.get_node(prefix+Session.CHAIN[1].to_pascal_case()).has_focus() and store.profile==banked and FileAccess.get_file_as_bytes(valid_path)==saved_bytes,"Actual exit targets newly selected standalone route, no extra bank")
	check_ui(root.get_node("Access").save(initial),"Restore only generated isolated settings")
	check_ui(live.profile==untouched,"Live settings/profile restored")
	await close_scene(current_scene);store.free()
	print("ACTUAL ALT REPLAY BANK mode=",MODE_IDS[index]," ui_checks=",ui_checks," failures=",failures," full_source_q=",row.source_q," seconds=",row.seconds)
	quit(int(failures>0))
