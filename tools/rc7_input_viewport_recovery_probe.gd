extends "rc7_campaign_tabs_smoke.gd"
## Optional actual exported-menu diagnostic. Physical-size changes test the UI
## transform and hit targets, not new world coordinates. Use an isolated HOME.

func frames()->void:
	await process_frame;await process_frame;await process_frame;await process_frame

func snapshot_bindings()->Dictionary:
	var snapshot:Dictionary={}
	for action:String in root.get_node("Access").ACTIONS:
		var names:PackedStringArray=[]
		for input:InputEvent in InputMap.action_get_events(action):names.append(input.as_text())
		snapshot[action]=names
	return snapshot

func verify()->void:
	if not Scope.cyclic_active():quit(2);return
	store=Store.new();store.save_path=Scope.campaign_path()
	for k in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(k,true)
	store.profile=store.fresh_profile()
	var career:Dictionary=store.profile.duplicate(true)
	var live:=root.get_node("LocalProfile")
	var access:=root.get_node("Access")
	var original:Dictionary=live.profile.settings.duplicate(true)
	var cases:=0
	for physical_size:Vector2i in [Vector2i(540,720),Vector2i(1280,720),Vector2i(1024,768),Vector2i(900,1200),Vector2i(1920,1080)]:
		root.size=physical_size
		await frames()
		for scale:int in [100,125,150,175]:
			var tag:="%s/%d"%[str(physical_size),scale]
			var fixture:Dictionary=original.duplicate(true)
			fixture["UI scale"]=scale
			for action:String in access.ACTIONS:fixture.erase(action)
			check(access.save(fixture),"Isolated actual settings saved "+tag)
			var before:Dictionary=live.profile.duplicate(true)
			var digest:=FileAccess.get_sha256(live.save_path)
			var bindings:=snapshot_bindings()
			Route.open_normal_title(self,store);await scene_changed;await frames()
			var menu:=current_scene
			check(root.size==physical_size,"Actual window size "+tag+" actual="+str(root.size))
			await click(menu.options.get_node("Settings"))
			check(menu.settings_open,"Pointer reached actual Settings "+tag)
			await click(menu.options.get_node("OptionsPages/OptionsPageControls"))
			check(menu.settings_page=="Controls","Pointer reached actual Controls "+tag)
			var binding:=menu.options.find_child("BindingDrillPause",true,false) as Button
			var back:=menu.options.get_node("Back") as Button
			binding.grab_focus();await frames();menu._menu_scroll.ensure_control_visible(binding);await frames()
			check(menu._menu_scroll.get_global_rect().encloses(binding.get_global_rect()),"Focus reveals last actual binding "+tag)
			await click(binding)
			check(menu.capture=="drill_pause" and back.text=="Cancel binding","Pointer enters real binding capture "+tag)
			await key(KEY_SPACE)
			check(menu.capture=="drill_pause" and "Primary weapon" in menu.message.text,"Physical conflicting key rejected "+tag)
			check(menu.message.visible and binding.has_focus() and menu._menu_scroll.get_global_rect().encloses(menu.message.get_global_rect()),"Conflict feedback fully visible without stealing focus "+tag)
			check(live.profile==before and FileAccess.get_sha256(live.save_path)==digest and snapshot_bindings()==bindings,"Conflict rejection leaves actual profile/input untouched "+tag)
			# An accepted unused key that cannot be persisted must leave the capture
			# retryable, preserve last committed bytes, and disclose the error.
			var real_path:String=live.save_path
			live.save_path="user://nonexistent-binding-write-failure/settings.save"
			await key(KEY_Z)
			live.save_path=real_path
			check(menu.capture=="drill_pause" and "Save failed" in menu.message.text and menu.message.visible,"Failed save remains retryable "+tag)
			check(live.profile==before and FileAccess.get_sha256(real_path)==digest and snapshot_bindings()==bindings,"Failed write leaves exact profile/input untouched "+tag)
			check(root.get_visible_rect().encloses(back.get_global_rect()) and menu._menu_scroll.get_global_rect().encloses(menu.message.get_global_rect()),"Failed write and pointer cancel both visible "+tag)
			await click(back)
			check(menu.capture.is_empty() and menu.settings_open and back.text=="Back" and binding.has_focus(),"Physical transformed cancel restores binding focus "+tag)
			check(live.profile==before and FileAccess.get_sha256(real_path)==digest and snapshot_bindings()==bindings,"Pointer cancel does not persist or remap "+tag)
			await joy_activate(binding);await key(KEY_Z)
			check(menu.capture.is_empty() and live.profile.settings.get("drill_pause",{}).get("key",0)==KEY_Z,"Controller enter then valid keyboard saves "+tag)
			check(live._read_valid(real_path).settings==live.profile.settings and store.profile==career,"Saved input round-trips without campaign mutation "+tag)
			check(menu.options.find_child("BindingDrillPause",true,false).has_focus(),"Successful save keeps actual binding focus "+tag)
			print("VIEWPORT RECOVERY CASE ",tag," logical=",root.get_visible_rect()," transform=",root.get_screen_transform())
			menu.queue_free();await frames()
			cases+=1
	check(access.save(original),"Restore isolated original settings")
	check(cases==20 and store.profile==career,"Complete physical size/scale matrix and campaign invariant")
	store.free()
	print("VIEWPORT RECOVERY cases=",cases," checks=",checks," failures=",failures)
	quit(int(failures!=0))
