extends "r32_integrated_candidate_smoke.gd"
func verify()->void:
	root.size=Vector2i(720,960)
	if not Scope.valid() or Scope.cyclic_active():printerr("Expected historical private export");quit(2);return
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	var store:=Store.new();store.save_path=Scope.campaign_path();set_integrated(store)
	check(store.load_profile()==OK and Records.private_live_candidate_completed(store),"Actual previously generated cold legacy Normal qualification")
	if failures>0:store.free();quit(1);return
	var before:Dictionary=store.profile.duplicate(true)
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
	print("UNDERLAY LEGACY ACTUAL cold_actual_modes=%d failures=%d"%[modes,failures])
	await close_scene(menu);store.free();quit(int(failures>0))
