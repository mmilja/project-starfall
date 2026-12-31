extends "rc7_campaign_tabs_smoke.gd"
func chosen(button:Button,controller:bool)->void:
	if controller:await joy_activate(button)
	else:await keyboard_activate(button)
# Functional evidence and native captures precede all cleanup. Stop the
# actual title mixer players, wait for the mixer, then clear the streams and
# retire the scene. The strict hosted error check and original count stay intact.
func retire_completed_menu(menu:Node)->bool:
	var witness:WeakRef=weakref(menu)
	var players:Array[Node]=menu.find_children("*","AudioStreamPlayer",true,false)
	for player in players:
		(player as AudioStreamPlayer).stop()
	for i in 4:await process_frame
	OS.delay_msec(75)
	for i in 4:await process_frame
	for player in players:
		(player as AudioStreamPlayer).stream=null
	players.clear()
	menu.queue_free()
	for i in 4:await process_frame
	return witness.get_ref()==null

func verify()->void:
	if not Scope.cyclic_active():quit(2);return
	root.size=Vector2i(720,960)
	store=Store.new();store.save_path=Scope.campaign_path()
	for k in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(k,true)
	var history:Dictionary=store._read_valid(OS.get_environment("PERF_FIXTURE"))
	if history.is_empty():quit(2);return
	store.profile=history.duplicate(true)
	var live:=root.get_node("LocalProfile")
	var original:Dictionary=live.profile.settings.duplicate(true)
	var career:Dictionary=store.profile.duplicate(true)
	var cases:=0
	var retired:=0
	for scale in [100,125,150,175]:
		for controller in [false,true]:
			var tag:="%d/%s"%[scale,"controller" if controller else "keyboard"]
			var settings:Dictionary=original.duplicate(true);settings["UI scale"]=scale
			check(root.get_node("Access").save(settings),"Save actual fixture "+tag)
			var profile:Dictionary=live.profile.duplicate(true)
			var bytes:=FileAccess.get_file_as_bytes(live.save_path)
			var menu:=await title_for()
			await chosen(menu.campaign_tabs_control().get_node("CampaignTabNormal"),controller)
			await chosen(menu.options.get_node("StartNormalRouteQualification"),controller)
			var hangar:=current_scene
			check(is_instance_valid(hangar) and hangar!=menu,"Actual Normal Hangar "+tag)
			var primary:=hangar.find_child("FitPrimary",true,false) as OptionButton
			var secondary:=hangar.find_child("FitSecondary",true,false) as OptionButton
			var utility:=hangar.find_child("FitUtility",true,false) as OptionButton
			select_owned_comparison_gear(primary,"threadbeam");select_owned_comparison_gear(secondary,"interceptor_pod");select_owned_comparison_gear(utility,"engine_accelerator")
			var rank:=hangar.find_child("PreviewWeaponTier",true,false) as SpinBox;rank.value=30
			var compare:=hangar.find_child("CompareEquippedFit",true,false) as Button
			var detail:=hangar.find_child("FitComparison",true,false) as Label
			var status:=hangar.find_child("FitStatus",true,false) as Label
			var scroll:ScrollContainer=hangar._menu_scroll
			scroll.ensure_control_visible(compare);await process_frame;await process_frame
			await chosen(compare,controller);await process_frame;await process_frame
			check(detail.visible and compare.has_meta("comparison_reader_installed"),"Original real reader active "+tag)
			var original_detail:=detail.text
			var draft:Dictionary=hangar._fit_draft.duplicate(true)
			var status_text:=status.text
			var settings_button:=hangar.options.find_child("Settings",true,false) as Button
			scroll.ensure_control_visible(settings_button);await process_frame;await process_frame
			await chosen(settings_button,controller)
			check(hangar.settings_open,"Actual Settings open "+tag)
			await chosen(hangar.options.get_node("Back"),controller)
			await process_frame;await process_frame
			compare=hangar.find_child("CompareEquippedFit",true,false) as Button
			detail=hangar.find_child("FitComparison",true,false) as Label
			status=hangar.find_child("FitStatus",true,false) as Label
			rank=hangar.find_child("PreviewWeaponTier",true,false) as SpinBox
			scroll=hangar._menu_scroll
			settings_button=hangar.options.find_child("Settings",true,false) as Button
			check(current_scene==hangar and not hangar.settings_open and settings_button.has_focus(),"Settings Back restores fitting Settings focus "+tag)
			check(detail.visible and compare.text=="Hide comparison" and detail.text==original_detail and hangar._fit_draft==draft and status.text==status_text and rank.value==30,"Actual expanded comparison and fitting preserved "+tag)
			var installed:bool=compare.has_meta("comparison_reader_installed")
			check(installed,"Newly rebuilt comparison reader installed "+tag)
			var launch:=hangar.find_child("LaunchLiveRoute",true,false) as Button
			var back:=hangar.find_child("BackToCampaign",true,false) as Button
			var fixed:Array=[launch.get_global_rect(),back.get_global_rect()]
			var old_scroll:=reading_scroll_state(scroll)
			scroll.ensure_control_visible(compare);compare.grab_focus();await process_frame;await process_frame
			var first:=comparison_interval(scroll,detail);var covered:=first.y
			if first.x>1 or first.y>=detail.size.y-1:
				scroll.scroll_vertical=maxi(0,roundi(scroll.scroll_vertical+compare.get_global_rect().end.y-scroll.get_global_rect().end.y))
				await process_frame;await process_frame
				first=comparison_interval(scroll,detail);covered=first.y
			var long_read:bool=first.x<=1 and covered<detail.size.y-1
			if scale>=150:check(long_read,"Long detail partially visible before real Down "+tag)
			var contiguous:=true
			if long_read:
				for i in 24:
					if covered>=detail.size.y-1:break
					await comparison_read_action(controller,true)
					var current:=comparison_interval(scroll,detail)
					if not scroll.has_focus() or not scroll.draw_focus_border or current.x>covered+1:
						contiguous=false;break
					covered=maxf(covered,current.y)
				check(contiguous and covered>=detail.size.y-1,"Real Down reads contiguous rebuilt comparison "+tag)
				if contiguous and covered>=detail.size.y-1:
					if scale==175:await capture_panel("comparison-return-"+("controller" if controller else "keyboard"))
					await comparison_read_action(controller,true)
					var roadmap:=hangar.find_child("RecoveryRoadmap",true,false) as Button
					check(roadmap.has_focus() and reading_scroll_state(scroll)==old_scroll,"Down at end restores next actual action "+tag)
					compare.grab_focus();await process_frame;await process_frame
					await comparison_read_action(controller,true)
					for i in 24:
						if compare.has_focus():break
						await comparison_read_action(controller,false)
					check(compare.has_focus() and reading_scroll_state(scroll)==old_scroll,"Up restores opener at beginning "+tag)
			check(hangar._fit_draft==draft and status.text==status_text and rank.value==30 and [launch.get_global_rect(),back.get_global_rect()]==fixed and live.profile==profile and FileAccess.get_file_as_bytes(live.save_path)==bytes and store.profile==career,"Actual fitting, pinned controls, profiles unchanged "+tag)
			print("C23 COMPARISON RETURN scale=",scale," controller=",controller," installed=",installed," long=",long_read," contiguous=",contiguous," covered=",covered," size=",detail.size.y)
			cases+=1
			if await retire_completed_menu(hangar):retired+=1
			else:failures+=1;printerr("Actual completed menu did not retire")
	check(root.get_node("Access").save(original),"Restore exact isolated settings")
	check(cases==8 and store.profile==career,"Eight actual Settings round trips")
	store.free()
	for i in 4:await process_frame
	print("C23 COMPARISON RETIREMENT cases=",cases," retired=",retired)
	print("C23 COMPARISON RETURN cases=",cases," checks=",checks," failures=",failures)
	quit(int(failures!=0))
