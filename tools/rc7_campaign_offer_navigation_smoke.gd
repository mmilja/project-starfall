extends "rc7_l42_four_modes_smoke.gd"
## Genuine full Normal campaign completion, both simultaneous alternate-mode
## offers, then one real launch and return. Disposable profile, no shortcuts.
func verify()->void:
	if not Scope.cyclic_active():printerr("Expected current RC7 export");quit(2);return
	var args:=OS.get_cmdline_user_args()
	if args.size()!=1 or args[0] not in ["expert","bullet"]:printerr("Expected expert or bullet");quit(2);return
	var selected:String=args[0]
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	DirAccess.make_dir_recursive_absolute(Scope.campaign_path().get_base_dir())
	var store:=fresh(Scope.campaign_path());set_integrated(store)
	for tag in ["starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(tag,true)
	var menu:=await title_for(store)
	menu.options.get_node("StartNormalRouteQualification").pressed.emit();await scene_changed
	var session:Session=current_scene._normal_campaign
	var cleared:=0
	var scene:Sortie
	for i in Session.CHAIN.size():
		var route:String=Session.CHAIN[i]
		var preview:=current_scene.options.find_child("PreviewWeaponTier",true,false) as SpinBox
		var expected:int=session.briefing_entry_tier(store,route)
		check(int(preview.value)==expected,"Actual current Normal briefing minimum/earned rank")
		session._diagnostic_seed=Seed.derive("%032x"%(1501+i),Seed.NORMAL)
		current_scene.options.get_node("LaunchLiveRoute").pressed.emit();await scene_changed
		scene=current_scene as Sortie;await quiet(scene)
		check(proof(scene,Dynamic.NormalRecipes[route]) and scene._normal_campaign==session and scene.run.primary_tier==expected,"Actual Normal source and rank")
		var row:=await actual(scene,i%2==1)
		check(row.clear and row.seconds>=120 and scene._victory_saved,"Actual Normal sector clear "+route)
		if not scene._victory_saved:quit(1);return
		cleared+=1
		if i<5:scene.get_node("%NextSector").pressed.emit();await scene_changed
	check(session.attest_live_completion(store).get("qualification")==Session.RC2_RECORD_CLASS,"Actual Normal contiguous completion")
	# The qualification harness enters through Route rather than PrivateCoreBoot.
	# Invoke the same real result-offer attach used by the boot listener, with
	# the actual completed scene and banked session above.
	check(preload("res://rc/mode_offer.gd").attach(scene,store),"Actual production result offer attachment")
	var snapshot:Dictionary=store.profile.duplicate(true)
	live.profile.settings["UI scale"]=175;scene.apply_ui_scale()
	await process_frame;await process_frame
	var expert:=scene.find_child("StartExpertBriefing",true,false) as Button
	var bullet:=scene.find_child("StartBulletHellBriefing",true,false) as Button
	check(expert!=null and bullet!=null and expert.is_visible_in_tree() and bullet.is_visible_in_tree(),"Actual simultaneous independent unlock offers")
	if expert==null or bullet==null:quit(1);return
	check(not expert.get_global_rect().intersects(bullet.get_global_rect()),"Distinct simultaneous offer geometry at175%")
	var before_focus=store.get_meta("rc2_return_focus","")
	for row in [[expert,"ExpertJourneyBriefing"],[bullet,"FullBulletBriefing"]]:
		var button:Button=row[0]
		button.grab_focus();button.pressed.emit();await process_frame;await process_frame
		var panel:Node=scene.get_node_or_null(row[1])
		check(panel!=null and button.focus_mode==Control.FOCUS_NONE,"Actual result offer opens shared modal")
		if panel==null:quit(1);return
		panel.find_child("Back",true,false).pressed.emit();await process_frame;await process_frame
		check(button.has_focus() and store.profile==snapshot and store.get_meta("rc2_return_focus","")==before_focus,"Cancel actual result offer without changing return metadata/profile")
	var chosen:Button=expert if selected=="expert" else bullet
	chosen.grab_focus();chosen.pressed.emit();await process_frame;await process_frame
	var panel:Node=scene.get_node("ExpertJourneyBriefing" if selected=="expert" else "FullBulletBriefing")
	panel.find_child("LaunchExpertStage" if selected=="expert" else "LaunchFullBulletStage",true,false).pressed.emit();await scene_changed
	scene=current_scene as Sortie;await quiet(scene)
	var target:="ExpertCampaign" if selected=="expert" else "BulletHellCampaign"
	check(scene.sector_id==Session.CHAIN[0] and store.get_meta("rc2_return_focus","")==target and store.profile==snapshot,"Actual new mode campaign launch returns to proper title action")
	var nav:=scene.get_node("Navigation")
	nav._pause();await process_frame;await process_frame
	var back:Button
	for action in nav.options.find_children("*","Button",true,false):
		if action.text=="Back to Campaign":back=action;break
	check(back!=null,"Actual Back to Campaign in alternate mode")
	if back==null:quit(1);return
	back.pressed.emit();await scene_changed;await process_frame;await process_frame
	menu=current_scene
	check(menu.options.get_node(target).has_focus() and store.profile==snapshot,"Actual alternate-mode Back restores title mode focus without banking")
	check(live.profile.settings.get("UI scale")==175,"Only generated fixture visual scale adjusted")
	live.profile.settings=untouched.settings
	await close_scene(current_scene);store.free()
	print("RC7 CAMPAIGN OFFER mode=",selected," clears=",cleared," failures=",failures)
	quit(int(failures>0))
