extends "rc7_campaign_tabs_smoke.gd"
func bindings_snapshot(access:Node)->Dictionary:
	var out:Dictionary={}
	for action in access.ACTIONS:
		var rows:Array=[]
		for e in InputMap.action_get_events(action):rows.append(e.as_text())
		out[action]=rows
	return out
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
	var career:Dictionary=store.profile.duplicate(true)
	var live:=root.get_node("LocalProfile")
	var access:=root.get_node("Access")
	var original:Dictionary=live.profile.settings.duplicate(true)
	var cases:=0
	var retired:=0
	for scale in [100,125,150,175]:
		var settings:Dictionary=original.duplicate(true)
		settings["UI scale"]=scale
		for action in ["drill_restart","drill_hitboxes","secondary_fire"]:settings.erase(action)
		check(access.save(settings),"Save isolated actual controls")
		var saved:Dictionary=live.profile.duplicate(true)
		var digest:=FileAccess.get_sha256(live.save_path)
		var inputs:=bindings_snapshot(access)
		Route.open_normal_title(self,store);await scene_changed;await process_frame
		var menu:=current_scene
		await keyboard_activate(menu.options.get_node("Settings"))
		await joy_activate(menu.options.get_node("OptionsPages/OptionsPageControls"))
		var binding:=menu.options.find_child("BindingSecondaryFire",true,false) as Button
		var back:=menu.options.get_node("Back") as Button
		var original_back:=back.text
		check(menu.options.find_child("BindingDrillRestart",true,false)==null and menu.options.find_child("BindingDrillHitboxes",true,false)==null,"No editable reserved shortcut rows")
		for row in [["drill_restart",KEY_R,"Restart sortie"],["drill_hitboxes",KEY_H,"Contact overlay"]]:
			var action:String=row[0]
			var code:Key=row[1]
			var tag:="%d/%s"%[scale,action]
			var event:=InputEventKey.new();event.physical_keycode=code;event.pressed=true
			check(event.is_action(action),"Existing actual reserved key "+tag)
			await keyboard_activate(binding)
			check(menu.capture=="secondary_fire" and back.text=="Cancel binding","Actual secondary capture "+tag)
			await key(code)
			await process_frame;await process_frame
			var truthful:bool=row[2] in menu.message.text and "reserved" in menu.message.text and "Esc" in menu.message.text and "controller B" in menu.message.text
			check(truthful,"Actual understandable reserved conflict "+tag+" copy="+menu.message.text)
			check(menu.capture=="secondary_fire" and menu.message.is_visible_in_tree() and menu._menu_scroll.get_global_rect().encloses(menu.message.get_global_rect()) and root.get_visible_rect().encloses(back.get_global_rect()),"Actual feedback and pinned Cancel visible "+tag)
			check(live.profile==saved and FileAccess.get_sha256(live.save_path)==digest and bindings_snapshot(access)==inputs and store.profile==career,"Actual rejection no writes or remapping "+tag)
			if scale==175:await capture_panel("reserved-binding-"+action)
			if action=="drill_restart":await key(KEY_ESCAPE)
			else:await joy(JOY_BUTTON_B)
			check(menu.capture.is_empty() and binding.has_focus() and back.text==original_back and live.profile==saved and FileAccess.get_sha256(live.save_path)==digest and bindings_snapshot(access)==inputs,"Physical cancel restores binding focus, no mutation "+tag)
			print("C22 RESERVED scale=",scale," action=",action," truthful=",truthful)
			cases+=1
		await keyboard_activate(binding)
		await key(KEY_Z)
		var expected:Dictionary=saved.duplicate(true)
		expected.settings["secondary_fire"]={"key":KEY_Z}
		var expected_inputs:Dictionary=inputs.duplicate(true)
		var current_inputs:=bindings_snapshot(access)
		expected_inputs["secondary_fire"]=current_inputs["secondary_fire"]
		check(menu.capture.is_empty() and live.profile==expected and current_inputs==expected_inputs and store.profile==career,"Legal actual secondary Z changes only intended binding")
		if await retire_completed_menu(menu):retired+=1
		else:failures+=1;printerr("Actual completed menu did not retire")
	check(access.save(original),"Restore exact isolated original settings")
	check(cases==8 and store.profile==career,"Eight real reserved conflicts and campaign invariant")
	store.free()
	for i in 4:await process_frame
	print("C22 RESERVED RETIREMENT menus=",4," retired=",retired)
	print("C22 RESERVED BINDINGS cases=",cases," checks=",checks," failures=",failures)
	quit(int(failures!=0))
