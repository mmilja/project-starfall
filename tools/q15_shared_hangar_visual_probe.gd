extends "r32_integrated_candidate_smoke.gd"
const CurrentJourney := preload("res://profile/expert_journey.gd")

func launch_shell(panel:Node, launch_name:String)->Button:
	var launch:=panel.find_child(launch_name,true,false) as Button
	check(launch!=null and not launch.disabled,"Equipped owned configuration is launchable")
	check(panel.find_child("FitSource",true,false) is OptionButton, "Shared current fitting source")
	var display:=panel.find_child("FitPreview",true,false)
	var rank:=panel.find_child("PreviewWeaponTier",true,false) as SpinBox
	check(display!=null and rank!=null and display.find_child("ActualFittings",true,false)!=null, "Shared real fitted ship and rank preview")
	if rank!=null and display!=null:
		rank.value=18
		check(display.preview_tier==18 and not display.tier_model.is_empty(),"Live rank illustration updates without changing the game")
	return launch

func verify()->void:
	root.size=Vector2i(720,960)
	var store:=Store.new()
	store.save_path=Scope.campaign_path()
	set_integrated(store)
	store.profile=store.fresh_profile()
	var before:Dictionary=store.profile.duplicate(true)
	Route.open_normal_title(self,store)
	await scene_changed
	var menu:=current_scene
	if not menu.options.has_node("StartNormalRouteQualification"):
		menu.options.get_node("Campaign").pressed.emit()
		await process_frame
	menu.options.get_node("StartNormalRouteQualification").pressed.emit()
	await scene_changed
	var normal_menu:=current_scene
	check(normal_menu.options.has_node("LaunchLiveRoute"),"Actual Normal campaign launch authority")
	launch_shell(normal_menu.options,"LaunchLiveRoute")
	var scene:=Node.new()
	root.add_child(scene)
	for spec in [["ExpertJourneyBriefing","LaunchExpertStage",8],["FullBulletBriefing","LaunchFullBulletStage",3],["ExpertBulletShell","LaunchExpertBulletShell",8]]:
		# Exercise the common live shell without inventing record or unlock
		# authority. R37 and the full campaign cover the real mode admissions.
		var holder:=CurrentJourney.new()
		holder._store=store
		holder._briefing_scale_override=130
		var calls:=[0,{}]
		var admit:=func(fit:Dictionary):calls[0]+=1;calls[1]=fit;return null
		check(holder._build_briefing(scene,Fit.ROUTE,Fit.current_draft(store),admit,null,{"panel":spec[0],"launch_name":spec[1],"entry":spec[2]}),"Current shared mode briefing")
		var panel:=scene.get_node_or_null(spec[0])
		if panel==null:continue
		var launch:=launch_shell(panel,spec[1])
		var primary:=panel.find_child("ExpertFitPrimary",true,false) as OptionButton
		var owned:=primary.selected
		var locked:=range(primary.item_count).filter(func(i):return primary.is_item_disabled(i))
		check(not locked.is_empty(),"Visible unowned equipment is locked")
		if not locked.is_empty():
			primary.select(locked[0]);primary.item_selected.emit(locked[0]);launch.pressed.emit()
			check(launch.disabled and calls[0]==0,"Disabled choice cannot reach mode admission")
		primary.select(owned);primary.item_selected.emit(owned);launch.pressed.emit()
		check(calls[0]==1 and calls[1].gear==Fit.current_draft(store).gear,"Shared preview does not rewrite the exact admitted gear")
		panel.free()
	check(store.profile==before,"Hangar does not mutate career save")
	print("Q15 current shared Hangar presentations=4 failures=%d"%failures)
	scene.free()
	await close_scene(current_scene)
	store.free()
	await process_frame
	quit(int(failures>0))
