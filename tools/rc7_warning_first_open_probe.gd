extends "rc7_campaign_tabs_smoke.gd"
func chosen(button:Button,kind:String,scroll:ScrollContainer)->void:
	scroll.ensure_control_visible(button);await process_frame;await process_frame
	if kind=="controller":await joy_activate(button)
	elif kind=="pointer":await click(button)
	else:await keyboard_activate(button)
func sample_flag(body:Node,text:String)->CheckButton:
	for child in body.get_children():
		if child is CheckButton and child.text==text:return child
	return null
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
		for kind in ["keyboard","controller","pointer"]:
			var tag:="%d/%s"%[scale,kind]
			var settings:Dictionary=original.duplicate(true)
			settings["UI scale"]=scale;settings["High contrast"]=false;settings["Warning outlines"]=false;settings["Background Brightness"]=70
			check(access.save(settings),"Save actual fixture "+tag)
			Route.open_normal_title(self,store);await scene_changed;await process_frame
			var menu:=current_scene
			await keyboard_activate(menu.options.get_node("Settings"))
			await keyboard_activate(menu.options.get_node("OptionsPages/OptionsPageAccessibility"))
			var scroll:ScrollContainer=menu._menu_scroll
			var main_hc:=menu.options.find_child("HighContrast",true,false) as CheckButton
			var main_out:=menu.options.find_child("WarningOutlines",true,false) as CheckButton
			var main_slider:=menu.options.find_child("BackgroundBrightness",true,false) as HSlider
			var opener:=menu.options.find_child("WarningSampleToggle",true,false) as Button
			var preview:Control=menu.options.find_child("RailPreview",true,false)
			var body:Node=preview.get_parent()
			var hc:=sample_flag(body,"Preview high contrast")
			var outlines:=sample_flag(body,"Preview warning outlines")
			var brightness:=menu.options.find_child("PreviewBrightness",true,false) as HSlider
			var readout:=menu.options.find_child("WarningPreviewBrightnessReadout",true,false) as Label
			if hc==null or outlines==null or main_slider==null:quit(2);return
			check(not body.visible and not hc.button_pressed and not outlines.button_pressed and brightness.value==70,"Initially hidden original sample "+tag)
			await chosen(main_hc,kind,scroll);await chosen(main_out,kind,scroll)
			scroll.ensure_control_visible(main_slider);main_slider.grab_focus();await process_frame;await process_frame
			if kind=="controller":await joy(JOY_BUTTON_DPAD_LEFT)
			else:await key(KEY_LEFT)
			var saved:Dictionary=live.profile.duplicate(true)
			var settings_bytes:=FileAccess.get_file_as_bytes(live.save_path)
			var new_value:float=access.Preferences.effective(saved.settings,"Background Brightness")
			check(saved.settings["High contrast"] and saved.settings["Warning outlines"] and new_value!=70 and main_slider.value==new_value,"Actual intended saved flags and brightness "+tag)
			var nav:=menu.options.get_node("OptionsPages") as Control
			var back:=menu.options.get_node("Back") as Button
			var fixed:Array=[nav.get_global_rect(),back.get_global_rect()]
			await chosen(opener,kind,scroll);await process_frame;await process_frame
			var flags_ok:bool=hc.button_pressed and outlines.button_pressed and preview.visual["High contrast"] and preview.visual["Warning outlines"]
			var brightness_ok:bool=brightness.value==new_value and preview.visual["Background Brightness"]==new_value and readout.text=="Sample brightness · %d%%"%roundi(new_value)
			check(flags_ok,"First open actual warning flags match saved settings "+tag)
			check(brightness_ok,"First open actual warning brightness and readout match saved settings "+tag)
			check(body.visible and opener.has_focus() and scroll.get_global_rect().encloses(preview.get_global_rect()) and live.profile==saved and FileAccess.get_file_as_bytes(live.save_path)==settings_bytes,"Artwork visible, no new save "+tag)
			if scale==175:await capture_panel("warning-first-open-"+kind)
			print("C24 WARNING FIRST scale=",scale," input=",kind," flags=",flags_ok," brightness=",brightness_ok)
			var sample_before_flag:=hc.button_pressed
			var sample_before_brightness:=brightness.value
			await chosen(hc,kind,scroll)
			scroll.ensure_control_visible(brightness);brightness.grab_focus();await process_frame;await process_frame
			if kind=="controller":await joy(JOY_BUTTON_DPAD_LEFT)
			else:await key(KEY_LEFT)
			var independent:Array=[preview.visual.duplicate(true),hc.button_pressed,outlines.button_pressed,brightness.value,readout.text]
			check(hc.button_pressed!=sample_before_flag and brightness.value!=sample_before_brightness,"Actual sample modified independently "+tag)
			await chosen(opener,kind,scroll);check(not body.visible,"Actual collapse "+tag)
			await chosen(opener,kind,scroll);await process_frame;await process_frame
			check(body.visible and [preview.visual,hc.button_pressed,outlines.button_pressed,brightness.value,readout.text]==independent,"Independent sample survives later disclosure "+tag)
			check(live.profile==saved and FileAccess.get_file_as_bytes(live.save_path)==settings_bytes and [nav.get_global_rect(),back.get_global_rect()]==fixed and store.profile==career,"Saved profile and pinned actions untouched by sample "+tag)
			cases+=1
			if await retire_completed_menu(menu):retired+=1
			else:failures+=1;printerr("Actual warning menu did not retire "+tag)
	check(access.save(original),"Restore exact isolated original")
	check(cases==12 and store.profile==career,"Twelve actual first-open cases")
	store.free()
	for i in 4:await process_frame
	print("C24 WARNING RETIREMENT cases=",cases," retired=",retired)
	print("C24 WARNING FIRST cases=",cases," checks=",checks," failures=",failures)
	quit(int(failures!=0))
