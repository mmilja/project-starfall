extends "r32_integrated_candidate_smoke.gd"
## Historical private export, genuine prior Normal qualification through real
## campaign stages, then actual legacy Expert/Bullet Hangar actions.
func verify()->void:
	root.size=Vector2i(720,960)
	if not Scope.valid() or Scope.cyclic_active():printerr("Expected historical private export");quit(2);return
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	DirAccess.make_dir_recursive_absolute(Scope.campaign_path().get_base_dir())
	var store:=fresh(Scope.campaign_path());set_integrated(store)
	Route.open_normal_title(self,store);await scene_changed
	current_scene.options.get_node("Campaign").pressed.emit();await process_frame
	current_scene.options.get_node("StartNormalRouteQualification").pressed.emit();await scene_changed
	var session:Session=current_scene._normal_campaign
	check(session!=null and session.is_rc2_candidate(),"Genuine legacy isolated normal origin")
	var count:=0
	for i in Session.CHAIN.size():
		var route:String=Session.CHAIN[i]
		session._diagnostic_seed=Seed.derive("%032x"%(i+1),Seed.NORMAL)
		current_scene.options.get_node("LaunchLiveRoute").pressed.emit();await scene_changed
		var scene:=current_scene as Sortie;await quiet(scene)
		check(proof(scene,Dynamic.NormalRecipes[route]) and scene._normal_campaign==session,"Actual integrated legacy source "+route)
		var row:=await actual(scene,i%2==1)
		check(row.clear and scene._victory_saved and row.settled_q==scene.private_rc2_manifest().total_q,"Actual legacy Normal bank "+route)
		if failures>0 or not scene._victory_saved:quit(1);return
		count+=1
		if i<5:scene.get_node("%NextSector").pressed.emit();await scene_changed
	var witness:=session.attest_live_completion(store)
	check(witness.get("qualification")==Session.RC2_RECORD_CLASS,"Actual legacy complete Normal proof")
	if failures>0:quit(1);return
	var before:Dictionary=store.profile.duplicate(true)
	await close_scene(current_scene);store.free()
	store=Store.new();store.save_path=Scope.campaign_path();set_integrated(store)
	check(store.load_profile()==OK and store.profile==before and Records.private_live_candidate_completed(store),"Actual cold legacy qualification")
	Route.open_normal_title(self,store);await scene_changed
	current_scene.options.get_node("Campaign").pressed.emit();await process_frame
	var menu:=current_scene
	var modes:=0
	for spec in [["ExpertCampaign","ExpertJourneyBriefing","expert"],["BulletHellCampaign","FullBulletBriefing","bullet_campaign"]]:
		var tab:Button=menu.campaign_tabs_control().get_node("CampaignTab"+String(spec[2]).to_pascal_case())
		tab.pressed.emit();await process_frame;await process_frame
		var action:=menu.options.get_node(spec[0]) as Button
		check(action!=null and action.visible and not action.disabled,"Actual legacy unlocked alternate mode")
		if failures>0:quit(1);return
		action.pressed.emit();await process_frame;await process_frame
		var overlay:=menu.get_node_or_null(spec[1]) as CanvasLayer
		check(overlay!=null and menu.panel.visible and menu.panel.is_visible_in_tree() and overlay.has_method("release_underlay"),"Actual legacy alternate Hangar keeps title visible")
		if failures>0 or overlay==null:quit(1);return
		var back:=overlay.find_child("Back",true,false) as Button
		back.pressed.emit();await process_frame;await process_frame
		check(not is_instance_valid(overlay) and menu.panel.visible and menu.panel.is_visible_in_tree() and action.has_focus(),"Actual legacy Back preserves visibility/focus")
		modes+=1
	check(store.profile==before and live.profile==untouched,"Legacy mode openings preserve cold career and ordinary profile")
	print("UNDERLAY LEGACY ACTUAL normal_clears=%d actual_modes=%d failures=%d"%[count,modes,failures])
	await close_scene(menu);store.free();quit(int(failures>0))
