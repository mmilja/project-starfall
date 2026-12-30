extends "rc7_l42_four_modes_smoke.gd"
## Actual current replay completion and UI navigation. Historical profile
## provides validated unlocked routes; current clear is newly simulated.
var ui_checks:=0
func ui_check(ok:bool,detail:String)->void:
	ui_checks+=1;check(ok,detail)

func escape()->void:
	var event:=InputEventKey.new();event.keycode=KEY_ESCAPE;event.physical_keycode=KEY_ESCAPE;event.pressed=true
	Input.parse_input_event(event);await process_frame
	event=InputEventKey.new();event.keycode=KEY_ESCAPE;event.physical_keycode=KEY_ESCAPE;event.pressed=false
	Input.parse_input_event(event);await process_frame;await process_frame

func verify()->void:
	if not Scope.cyclic_active():printerr("Expected current RC7 export");quit(2);return
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	DirAccess.make_dir_recursive_absolute(Scope.campaign_path().get_base_dir())
	var store:=fresh(Scope.campaign_path());set_integrated(store)
	for tag in ["starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(tag,true)
	var history:Dictionary=store._read_valid(OS.get_environment("PERF_FIXTURE"))
	ui_check(not history.is_empty(),"Validated historical generated fixture")
	if history.is_empty():quit(2);return
	ui_check(store.save_profile(history)==OK,"Save validated fixture to disposable profile")
	var menu:=await title_for(store)
	var start:=menu.options.get_node("ExpertReplayOrbitalDefense") as Button
	ui_check(not start.disabled,"Actual unlocked Expert replay")
	start.pressed.emit();await process_frame;await process_frame
	var panel:Node=menu.get_node_or_null("ExpertJourneyBriefing")
	if panel==null:ui_check(false,"Actual Expert replay briefing");quit(1);return
	panel.find_child("LaunchExpertStage",true,false).pressed.emit();await scene_changed
	var scene:=current_scene as Sortie;await quiet(scene)
	var seen:Array=[]
	for old in history[ER.KEY].campaigns+history[ER.KEY].standalone:
		for receipt in old.stages:seen.append(receipt.seed.root)
	var actual_root:String=scene.qualification_attempt().seed.root
	ui_check(actual_root not in seen,"Actual current replay root distinct from historical receipts")
	print("Probe Expert roots: actual=",actual_root," previous=",seen)
	var row:=await actual(scene,false)
	ui_check(row.clear and scene._expert_journey.settled() and scene._victory_saved,"Actual current standalone Expert bank")
	if not scene._victory_saved:
		print("Probe diagnostic: completed=",scene.expert_diagnostic_completed()," settled=",scene._expert_journey.settled()," frozen=",not scene._expert_journey._frozen.is_empty()," save=",store.save_path," result=",scene._final_score.text," route=",scene.sector_id," revision=",store.profile[ER.KEY].revision)
		await close_scene(current_scene);store.free();await process_frame;quit(1);return
	var snapshot:Dictionary=store.profile.duplicate(true)
	var replay:=scene.find_child("ExpertReplay",true,false) as Button
	ui_check(replay!=null and replay.is_visible_in_tree() and scene.get_node("%ResultTitle").text=="Expert sector cleared","Actual replay offer and appropriate result title")
	if replay==null:quit(1);return
	for scale in [100,175]:
		live.profile.settings["UI scale"]=scale;scene.apply_ui_scale()
		replay.grab_focus();replay.pressed.emit();await process_frame;await process_frame
		panel=scene.get_node_or_null("ExpertReplayPicker")
		ui_check(panel!=null and panel.has_method("release_underlay") and replay.focus_mode==Control.FOCUS_NONE,"Current modal replay picker suppresses underlying actual result")
		if panel==null:quit(1);return
		var picker:=panel.find_child("ExpertReplayRoute",true,false) as OptionButton
		var launch:=panel.find_child("OpenReplayBriefing",true,false) as Button
		var back:=panel.find_child("Back",true,false) as Button
		ui_check(back!=null and back.text=="Back to results" and back.accessibility_name==back.text,"Actual replay picker names its result destination")
		ui_check(picker.item_count==6 and picker.get_item_metadata(1)==Session.CHAIN[1] and picker.get_popup().get_theme_font_size("font_size")==roundi(18*scale/100.0),"Actual route metadata and scaled popup")
		ui_check(root.get_visible_rect().encloses(launch.get_global_rect()) and root.get_visible_rect().encloses(back.get_global_rect()) and not launch.get_global_rect().intersects(back.get_global_rect()),"Actual fixed visible replay actions")
		if scale==100:
			back.pressed.emit();await process_frame;await process_frame
			ui_check(scene.get_node_or_null("ExpertReplayPicker")==null and replay.has_focus(),"Back restores exact result action")
		else:
			await escape()
			ui_check(scene.get_node_or_null("ExpertReplayPicker")==null and replay.has_focus(),"Escape restores exact result action")
		ui_check(store.profile==snapshot,"Closing replay picker does not change banked profile")
	replay.pressed.emit();await process_frame;await process_frame
	panel=scene.get_node("ExpertReplayPicker")
	(panel.find_child("ExpertReplayRoute",true,false) as OptionButton).select(1)
	panel.find_child("OpenReplayBriefing",true,false).pressed.emit();await process_frame;await process_frame
	panel=scene.get_node_or_null("ExpertJourneyBriefing")
	ui_check(panel!=null and panel.find_child("HangarTitle",true,false).text==store.catalog.sectors[Session.CHAIN[1]].display_name,"Exact selected replay opens genuine briefing")
	if panel==null:quit(1);return
	var result_back:=panel.find_child("Back",true,false) as Button
	ui_check(result_back!=null and result_back.text=="Back to results" and result_back.accessibility_name==result_back.text,"Actual result-origin Hangar names the result destination")
	result_back.pressed.emit();await process_frame;await process_frame
	ui_check(replay.has_focus() and store.profile==snapshot,"Cancel actual Hangar returns to result without writing profile")
	replay.pressed.emit();await process_frame;await process_frame
	panel=scene.get_node("ExpertReplayPicker")
	(panel.find_child("ExpertReplayRoute",true,false) as OptionButton).select(1)
	panel.find_child("OpenReplayBriefing",true,false).pressed.emit();await process_frame;await process_frame
	panel=scene.get_node("ExpertJourneyBriefing")
	panel.find_child("LaunchExpertStage",true,false).pressed.emit();await scene_changed
	scene=current_scene as Sortie;await quiet(scene)
	ui_check(scene.sector_id==Session.CHAIN[1] and scene._expert_journey.origin().kind=="standalone" and store.get_meta("rc2_return_focus","")=="ExpertReplayDeadColony","Actual successful replay sets canonical new return action")
	ui_check(store.profile==snapshot,"Standalone launch does not bank new record")
	var nav:=scene.get_node("Navigation")
	nav._pause();await process_frame;await process_frame
	var return_button:Button
	for action in nav.options.find_children("*","Button",true,false):
		if action.text=="Back to Campaign":return_button=action;break
	ui_check(return_button!=null,"Actual pause offers Back to Campaign")
	if return_button==null:quit(1);return
	return_button.pressed.emit();await scene_changed;await process_frame;await process_frame
	menu=current_scene
	ui_check(menu.options.get_node("ExpertReplayDeadColony").has_focus(),"Actual Back restores new Expert replay action")
	ui_check(store.profile==snapshot,"Navigation never banks an unplayed replay")
	# A genuine standalone full Bullet run exposes Next, and the final
	# standalone route exposes Back after the real frozen save/retry.
	for route in [Session.CHAIN[0],Session.CHAIN[5]]:
		menu.campaign_tabs_control().get_node("CampaignTabBulletCampaign").pressed.emit()
		await process_frame;await process_frame
		var title_action:=menu.options.get_node("BulletCampaignReplay"+route.to_pascal_case()) as Button
		ui_check(title_action.is_visible_in_tree() and not title_action.disabled,"Actual unlocked Bullet replay "+route)
		title_action.pressed.emit();await process_frame;await process_frame
		panel=menu.get_node_or_null("FullBulletBriefing")
		if panel==null:ui_check(false,"Actual Bullet replay briefing");quit(1);return
		panel.find_child("LaunchFullBulletStage",true,false).pressed.emit();await scene_changed
		scene=current_scene as Sortie;await quiet(scene)
		if route==Session.CHAIN[5]:
			var blocker:=FileAccess.open(BLOCKED.get_base_dir(),FileAccess.WRITE)
			if blocker==null:ui_check(false,"Prepare disposable blocked save");quit(1);return
			blocker.store_string("fixture: never save");blocker.close()
			store.save_path=BLOCKED
		var bullet_row:=await actual(scene,false)
		ui_check(bullet_row.clear and scene.expert_diagnostic_completed(),"Actual current Bullet replay clear "+route)
		if route==Session.CHAIN[5]:
			ui_check(not scene._victory_saved and scene.get_node("%SaveRetry").has_focus(),"Actual failed final-route save focuses Retry Save")
			store.save_path=Scope.campaign_path();scene.get_node("%SaveRetry").pressed.emit()
			await process_frame;await process_frame
			ui_check(scene._victory_saved and scene._expert_journey.settled() and scene.get_node("%DefeatReturnButton").has_focus(),"Actual successful retry focuses Back when no next replay")
			ui_check(scene.get_node("%ResultTitle").text.ends_with("sector cleared"),"Actual standalone result does not imply full campaign completion")
			scene.get_node("%DefeatReturnButton").pressed.emit();await scene_changed;await process_frame
			menu=current_scene
			ui_check(menu.options.get_node("BulletCampaignReplayFinalArmada").has_focus(),"Actual result Back restores correct Bullet mode and route")
		else:
			ui_check(scene._victory_saved and scene.get_node("%NextSector").has_focus(),"Actual successful standalone with next route focuses Next")
			scene.get_node("%NextSector").pressed.emit();await process_frame;await process_frame
			panel=scene.get_node_or_null("FullBulletBriefing")
			if panel==null:ui_check(false,"Actual next replay briefing");quit(1);return
			var next_back:=panel.find_child("Back",true,false) as Button
			ui_check(next_back!=null and next_back.text=="Back to results" and next_back.accessibility_name==next_back.text,"Actual next-sector overlay names the underlying results destination")
			panel.find_child("LaunchFullBulletStage",true,false).pressed.emit();await scene_changed
			scene=current_scene as Sortie;await quiet(scene)
			ui_check(scene.sector_id==Session.CHAIN[1] and store.get_meta("rc2_return_focus","")=="BulletCampaignReplayDeadColony","Actual next Bullet replay sets canonical new route")
			nav=scene.get_node("Navigation");nav._pause();await process_frame;await process_frame
			return_button=null
			for action in nav.options.find_children("*","Button",true,false):
				if action.text=="Back to Campaign":return_button=action;break
			if return_button==null:ui_check(false,"Actual next replay Back");quit(1);return
			return_button.pressed.emit();await scene_changed;await process_frame;await process_frame
			menu=current_scene
			ui_check(menu.options.get_node("BulletCampaignReplayDeadColony").has_focus(),"Actual next replay Back restores exact route")
	live.profile.settings=untouched.settings
	await close_scene(current_scene);store.free()
	print("RC7 RESULT NAVIGATION actual_expert_replay=1 actual_bullet_replays=2 ui_checks=",ui_checks," failures=",failures)
	quit(int(failures>0))
