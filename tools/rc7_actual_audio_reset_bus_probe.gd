extends "rc7_campaign_tabs_smoke.gd"
var cases:=0
func frames()->void:
	await process_frame;await process_frame;await process_frame;await process_frame
func state_truth(menu:Node,settings:Dictionary,tag:String)->void:
	var access:=root.get_node("Access")
	for bus:String in access.BUSES:
		var slider:=menu.options.find_child(bus.to_pascal_case(),true,false) as HSlider
		var effective:float=float(access.Preferences.effective(settings,bus))
		var index:=AudioServer.get_bus_index(bus)
		check(slider!=null and slider.value==effective and slider.get_parent().get_node("SettingReadout").text=="%d%%"%roundi(effective),"Live slider/readout: "+tag+bus)
		check(AudioServer.is_bus_mute(index)==(effective==0) and absf(AudioServer.get_bus_volume_db(index)-linear_to_db(maxf(effective,0.01)/100.0))<0.02,"Live audio bus: "+tag+bus)
	var warning:=menu.options.find_child("WarningSignals",true,false) as HSlider
	var follow:=menu.options.find_child("WarningSignalsFollowEffects",true,false) as Button
	var linked:=not settings.has("Warning Signals")
	check(warning.accessibility_description==("Follows Effects until adjusted." if linked else "Independent of effects.") and follow.text==("Following Effects" if linked else "Follow Effects"),"Actual linked Warning presentation "+tag)
func verify()->void:
	if not Scope.cyclic_active():quit(2);return
	root.size=Vector2i(720,960)
	store=Store.new();store.save_path=Scope.campaign_path()
	for k in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(k,true)
	store.profile=store.fresh_profile()
	var live:=root.get_node("LocalProfile");var access:=root.get_node("Access")
	var original:Dictionary=live.profile.settings.duplicate(true);var career:Dictionary=store.profile.duplicate(true)
	for scale in [100,125,150,175]:
		for linked in [false,true]:
			var custom:Dictionary=original.duplicate(true);custom.merge({"UI scale":scale,"High contrast":true,"Music":25,"Effects":0,"Warning Signals":13,"Primary fire mode":"Toggle"},true)
			if linked:custom.erase("Warning Signals")
			check(access.save(custom),"Save actual isolated custom audio fixture")
			var saved:Dictionary=live.profile.settings.duplicate(true);var expected:Dictionary=access.Preferences.page_reset(saved,"Audio")
			var path:String=live.save_path;var bytes:=FileAccess.get_file_as_bytes(path)
			Route.open_normal_title(self,store);await scene_changed;await frames()
			var menu:=current_scene
			await keyboard_activate(menu.options.get_node("Settings"));await joy_activate(menu.options.get_node("OptionsPages/OptionsPageAudio"));await frames()
			var reset:=menu.options.find_child("RestoreAudioDefaults",true,false) as Button
			menu._menu_scroll.ensure_control_visible(reset);await frames()
			var tag:="%d/%s"%[scale,linked]
			state_truth(menu,saved,tag+" before")
			live.save_path="user://nonexistent-audio-reset-parent/settings.save"
			if linked:await joy_activate(reset)
			else:await click(reset)
			live.save_path=path;await frames()
			state_truth(menu,saved,tag+" denied")
			check(live.profile.settings==saved and FileAccess.get_file_as_bytes(path)==bytes and menu.message.text=="Save failed. Try again.","Actual failed save leaves original profile "+tag)
			if linked:await joy_activate(reset)
			else:await keyboard_activate(reset)
			await frames()
			state_truth(menu,expected,tag+" restored")
			reset=menu.options.find_child("RestoreAudioDefaults",true,false) as Button
			check(reset.has_focus() and menu._menu_scroll.get_global_rect().encloses(reset.get_global_rect()) and live.profile.settings==expected and live._read_valid(path).settings==expected and store.profile==career,"Actual saved reset visible, exact profile/career "+tag)
			print("ACTUAL AUDIO RESET scale=",scale," linked=",linked);cases+=1
			menu.queue_free();await frames()
	check(access.save(original),"Restore isolated original settings")
	await frames();store.free();await frames()
	print("ACTUAL AUDIO RESET cases=",cases," checks=",checks," failures=",failures);quit(int(failures!=0))
