extends "rc7_campaign_tabs_smoke.gd"
## Verify native popup cancellation owns the first Escape/controller B,
## leaves the real active screen and selections intact, restores picker focus.
func frames()->void:
	await process_frame;await process_frame;await process_frame;await process_frame
func retire_menu(menu:Node)->void:
	var witness:WeakRef=weakref(menu)
	var players:=menu.find_children("*","AudioStreamPlayer",true,false)
	for player in players:player.stop()
	await frames();OS.delay_msec(75);await frames()
	for player in players:player.stream=null
	players.clear();menu.queue_free();await frames()
	check(witness.get_ref()==null,"Actual completed menu retires")
func picker_scroll(picker:OptionButton)->ScrollContainer:
	var cursor:=picker.get_parent_control()
	while cursor!=null and not cursor is ScrollContainer:cursor=cursor.get_parent_control()
	return cursor as ScrollContainer
func cancel_popup(picker:OptionButton,host:Node,shell:Node,tag:String,controller:bool)->void:
	var scroll:=picker_scroll(picker)
	if scroll!=null:scroll.ensure_control_visible(picker);await frames()
	var current_selection:int=picker.selected
	var metadata:Variant=picker.get_selected_metadata()
	var live:=root.get_node("LocalProfile")
	var profile:Dictionary=live.profile.duplicate(true);var bytes:=FileAccess.get_file_as_bytes(live.save_path)
	var career:Dictionary=store.profile.duplicate(true)
	if controller:await joy_activate(picker)
	else:await click(picker)
	var popup:=picker.get_popup()
	check(popup.visible,"Actual popup opened using physical control "+tag)
	if not popup.visible:return
	var focused_item:=popup.get_focused_item()
	if controller:await joy(JOY_BUTTON_DPAD_DOWN)
	else:await key(KEY_DOWN)
	check(popup.visible and popup.get_focused_item()!=focused_item,"Actual native popup directional selection changes highlight only "+tag)
	check(picker.selected==current_selection and picker.get_selected_metadata()==metadata,"Highlight does not admit a selection "+tag)
	if controller:await joy(JOY_BUTTON_B)
	else:await key(KEY_ESCAPE)
	await frames()
	var intact:=is_instance_valid(host) and is_instance_valid(shell) and current_scene==host and not shell.is_queued_for_deletion() and is_instance_valid(picker) and picker.is_inside_tree() and picker.is_visible_in_tree()
	var closed:bool=intact and not popup.visible
	var restored:bool=closed and picker.has_focus()
	print("POPUP CANCEL ",tag," intact=",intact," closed=",closed," restored=",restored)
	check(intact and closed,"First cancel closes only actual native popup "+tag)
	check(restored,"Native picker restores its own focus "+tag)
	check(intact and picker.selected==current_selection and picker.get_selected_metadata()==metadata and live.profile==profile and FileAccess.get_file_as_bytes(live.save_path)==bytes and store.profile==career,"Cancel unchanged selections and exact profile state "+tag)
	if intact and popup.visible:popup.hide();await frames()

func verify()->void:
	if not Scope.cyclic_active():quit(2);return
	store=Store.new();store.save_path=Scope.campaign_path()
	for k in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(k,true)
	var history:Dictionary=store._read_valid(OS.get_environment("PERF_FIXTURE"))
	if history.is_empty():quit(2);return
	store.profile=history.duplicate(true);var career:Dictionary=store.profile.duplicate(true)
	var live:=root.get_node("LocalProfile");var access:=root.get_node("Access")
	var original:Dictionary=live.profile.settings.duplicate(true)
	var scales:=[100,125,150,175];var sizes:=[Vector2i(540,720),Vector2i(1280,720),Vector2i(1024,768),Vector2i(1920,1080)]
	var specs:=[["normal","StartNormalRouteQualification",""],["expert","ExpertCampaign","ExpertJourneyBriefing"],["bullet_campaign","BulletHellCampaign","FullBulletBriefing"],["expert_bullet_campaign","ExpertBulletHellCampaign","FullBulletBriefing"]]
	var cases:=0
	for i in scales.size():
		root.size=sizes[i];await frames()
		var settings:=original.duplicate(true);settings["UI scale"]=scales[i]
		check(access.save(settings),"Save actual scale fixture")
		for context in [["Controls","PrimaryFireMode"],["Accessibility","UIScale"]]:
			Route.open_normal_title(self,store);await scene_changed;await frames()
			var menu:=current_scene
			await keyboard_activate(menu.options.get_node("Settings"))
			await keyboard_activate(menu.options.get_node("OptionsPages/OptionsPage"+context[0]))
			for controller in [false,true]:
				var picker:=menu.options.find_child(context[1],true,false) as OptionButton
				if picker==null:quit(2);return
				await cancel_popup(picker,menu,menu,"Settings %s/%d/%s"%[context[0],scales[i],controller],controller)
				check(menu.settings_open and menu.settings_page==context[0],"Actual Settings page retained")
				cases+=1
			await retire_menu(menu)
		for spec in specs:
			var title:=await title_for()
			await keyboard_activate(title.campaign_tabs_control().get_node("CampaignTab"+String(spec[0]).to_pascal_case()))
			await keyboard_activate(title.options.get_node(String(spec[1])))
			var shell:=current_scene if spec[0]=="normal" else title.get_node_or_null(String(spec[2]))
			if shell==null:quit(2);return
			var picker:=shell.find_child("ExpertFitPrimary" if spec[0]!="normal" else "FitPrimary",true,false) as OptionButton
			for controller in [false,true]:
				if not is_instance_valid(picker):quit(2);return
				await cancel_popup(picker,current_scene,shell,"Hangar %s/%d/%s"%[spec[0],scales[i],controller],controller)
				cases+=1
			await retire_menu(current_scene)
	var boot:=preload("res://rc/private_boot.gd").new();boot.name="PrivateCoreBoot";root.add_child(boot);await scene_changed;await frames()
	var boot_career:Dictionary=boot._store.profile.duplicate(true)
	for i in scales.size():
		root.size=sizes[i];await frames()
		var settings:=original.duplicate(true);settings["UI scale"]=scales[i]
		check(access.save(settings),"Save actual Lab scale fixture")
		boot.return_to_extras();await scene_changed;await frames()
		var title:=current_scene
		if title.options.has_node("Extras"):await keyboard_activate(title.options.get_node("Extras"))
		await keyboard_activate(title.options.get_node("TestLab"));await frames()
		var lab:=current_scene
		if lab==title:quit(2);return
		var loaner:Dictionary=lab.store.profile.duplicate(true)
		for controller in [false,true]:
			await cancel_popup(lab.mode,lab,lab,"Lab mode/%d/%s"%[scales[i],controller],controller)
			check(lab.store.profile==loaner and boot._store.profile==boot_career,"Actual Lab remains nonbanking")
			cases+=1
		await retire_menu(lab)
	check(access.save(original),"Restore isolated original settings")
	check(cases==56 and store.profile==career and boot._store.profile==boot_career,"Complete actual seven-context popup matrix")
	boot.free();await frames();store.free();await frames()
	print("ACTUAL POPUP CANCEL cases=",cases," checks=",checks," failures=",failures)
	quit(int(failures!=0))
