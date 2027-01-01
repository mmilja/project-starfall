extends "rc7_actual_fit_source_reselection_probe.gd"
## Real owned fit and expanded comparison, actual Accessibility scale change
## from the Hangar, restored focus, comparison and fixed launch contract.
func choose_owned(picker:OptionButton,id:String,controller:bool,scroll:ScrollContainer)->void:
	var at:=-1
	for i in picker.item_count:
		if picker.get_item_metadata(i)==id:at=i
	check(at>=0 and not picker.is_item_disabled(at),"Actual owned requested fitting available")
	if at>=0 and not picker.is_item_disabled(at):await select_popup(picker,at,controller,scroll)
func scale_choice(picker:OptionButton,index:int,controller:bool,scroll:ScrollContainer)->void:
	scroll.ensure_control_visible(picker);await frames()
	await action(picker,controller)
	var popup:=picker.get_popup()
	check(popup.visible,"Physical scale popup opened")
	for step in range(picker.item_count+2):
		if popup.get_focused_item()==index:break
		if controller:await joy(JOY_BUTTON_DPAD_DOWN)
		else:await key(KEY_DOWN)
		await frames()
	check(popup.get_focused_item()==index,"Physical scale target highlighted")
	if popup.get_focused_item()!=index:return
	if controller:await joy(JOY_BUTTON_A)
	else:await key(KEY_ENTER)
	await frames()
func inspect_scale(start:int,target:int,controller:bool)->void:
	var title:=await title_for()
	await action(title.campaign_tabs_control().get_node("CampaignTabNormal"),controller)
	await action(title.options.get_node("StartNormalRouteQualification"),not controller)
	var hangar:=current_scene
	check(hangar!=title and hangar.has_method("_private_fit_briefing"),"Actual Hangar opened")
	var scroll:ScrollContainer=hangar._menu_scroll
	for spec in [["FitPrimary","threadbeam"],["FitSecondary","interceptor_pod"],["FitUtility","engine_accelerator"]]:
		await choose_owned(hangar.find_child(spec[0],true,false),spec[1],controller,scroll)
	var rank:=hangar.find_child("PreviewWeaponTier",true,false) as SpinBox
	scroll.ensure_control_visible(rank);await frames()
	var editor:=rank.get_line_edit();editor.grab_focus();editor.select_all();await frames()
	for ch in ["3","0"]:
		for down in [true,false]:
			var e:=InputEventKey.new();e.keycode=KEY_3 if ch=="3" else KEY_0;e.physical_keycode=e.keycode;e.unicode=ch.unicode_at(0) if down else 0;e.pressed=down
			Input.parse_input_event(e);await process_frame
	await key(KEY_ENTER);await frames()
	check(rank.value==30,"Actual typed artwork-only rank")
	var compare:=hangar.find_child("CompareEquippedFit",true,false) as Button
	scroll.ensure_control_visible(compare);await frames();await action(compare,not controller)
	var detail:=hangar.find_child("FitComparison",true,false) as Label
	var status:=hangar.find_child("FitStatus",true,false) as Label
	var expected_fit:Dictionary=hangar._fit_draft.duplicate(true)
	var expected_copy:=detail.text;var expected_status:=status.text
	check(detail.visible and compare.text=="Hide comparison","Actual expanded comparison before changing Settings scale")
	var settings:=hangar.find_child("Settings",true,false) as Button
	scroll.ensure_control_visible(settings);await frames();await action(settings,controller)
	await action(hangar.options.find_child("OptionsPageAccessibility",true,false),not controller)
	var live:=root.get_node("LocalProfile")
	var profile:Dictionary=live.profile.duplicate(true);var career:Dictionary=store.profile.duplicate(true)
	var scale:=hangar.options.find_child("UIScale",true,false) as OptionButton
	var ref:WeakRef=weakref(scale)
	await scale_choice(scale,[100,125,150,175].find(target),controller,hangar._menu_scroll)
	scale=hangar.options.find_child("UIScale",true,false)
	var expected_profile:Dictionary=profile.duplicate(true);expected_profile.settings["UI scale"]=target
	check(ref.get_ref()==null and scale.has_focus() and live.profile==expected_profile and int(scale.text.trim_suffix("%"))==target,"Actual new scale committed and rebuilt focused control")
	var scale_bounds:Rect2=hangar._menu_scroll.get_global_rect()
	check(scale_bounds.grow(1.0).encloses(scale.get_global_rect()),"Rebuilt physically focused scale control visible")
	await action(hangar.options.get_node("Back"),not controller)
	compare=hangar.find_child("CompareEquippedFit",true,false);detail=hangar.find_child("FitComparison",true,false);status=hangar.find_child("FitStatus",true,false)
	settings=hangar.find_child("Settings",true,false);rank=hangar.find_child("PreviewWeaponTier",true,false)
	scroll=hangar._menu_scroll
	var launch:=hangar.find_child("LaunchLiveRoute",true,false) as Button
	var back:=hangar.find_child("BackToCampaign",true,false) as Button
	check(current_scene==hangar and not hangar.settings_open and settings.has_focus(),"Actual Back restores original Hangar Settings focus")
	var bounds:=scroll.get_global_rect()
	check(bounds.grow(1.0).encloses(settings.get_global_rect()),"Actual restored deep Settings focus visible without additional input")
	check(detail.visible and compare.text=="Hide comparison" and detail.text==expected_copy and hangar._fit_draft==expected_fit and status.text==expected_status and rank.value==30 and not launch.disabled,"Actual selected fit/rank/compare preserved across physical scale change")
	check(root.get_visible_rect().grow(1.0).encloses(launch.get_global_rect()) and root.get_visible_rect().grow(1.0).encloses(back.get_global_rect()) and not scroll.is_ancestor_of(launch) and not scroll.is_ancestor_of(back),"Fixed existing launch/back visible")
	print("ACTUAL HANGAR SCALE ",start,"->",target," controller=",controller," settings=",settings.get_global_rect()," body=",bounds," scroll=",scroll.scroll_vertical," scale=",scale_bounds)
	check(store.profile==career and live.profile==expected_profile,"Scale change only persisted; career and fit not banked")
	await action(back,controller)
	check(current_scene.options.get_node("StartNormalRouteQualification").has_focus(),"Actual campaign opener restored")
	await retire(current_scene);cases+=1
func verify()->void:
	if not Scope.cyclic_active():quit(2);return
	store=Store.new();store.save_path=Scope.campaign_path()
	for k in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(k,true)
	var history:Dictionary=store._read_valid(OS.get_environment("PERF_FIXTURE"))
	if history.is_empty():quit(2);return
	store.profile=history.duplicate(true)
	var live:=root.get_node("LocalProfile");var original:Dictionary=live.profile.settings.duplicate(true)
	var pairs:=[[100,175],[125,150],[175,100],[150,125],[100,175],[125,175]]
	var sizes:=[Vector2i(1280,720),Vector2i(1024,768),Vector2i(540,720),Vector2i(1920,1080),Vector2i(540,720),Vector2i(1920,1080)]
	for i in pairs.size():
		root.size=sizes[i];await frames()
		var fixture:=original.duplicate(true);fixture["UI scale"]=pairs[i][0]
		check(root.get_node("Access").save(fixture),"Isolated launch scale saved")
		await inspect_scale(pairs[i][0],pairs[i][1],i%2==1)
	check(root.get_node("Access").save(original),"Restore isolated original settings")
	check(cases==pairs.size() and store.profile==history,"Complete matrix; permanent records unchanged")
	store.free();await frames()
	print("ACTUAL HANGAR SCALE cases=",cases," checks=",checks," failures=",failures)
	quit(int(failures!=0))
