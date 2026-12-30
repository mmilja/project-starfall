extends SceneTree
const Store:=preload("res://profile/local_profile.gd")
const Scope:=preload("res://rc/private_scope.gd")
const Route:=preload("res://profile/campaign_route_contract.gd")
var store:Node
var failures:=0
func check(ok:bool,detail:String)->void:
	if not ok:failures+=1;printerr("SETTINGS DRAG FAIL ",detail)
func _initialize()->void:call_deferred("measure")
func elapsed(start:int)->float:return (Time.get_ticks_usec()-start)/1000.0
func measure()->void:
	if not Scope.cyclic_active():printerr("Expected isolated RC7 pack");quit(2);return
	root.size=Vector2i(720,960)
	store=Store.new();store.save_path=Scope.campaign_path()
	for k in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(k,true)
	store.profile=store.fresh_profile()
	Route.open_normal_title(self,store);await scene_changed;await process_frame
	var menu:=current_scene
	menu._settings("Audio");await process_frame
	var slider:HSlider=menu.options.find_child("Music",true,false)
	var live:=root.get_node("LocalProfile")
	var bus:=AudioServer.get_bus_index("Music")
	var changes:=0;var timing:Array[float]=[];var start:=Time.get_ticks_usec();var last:Variant=live.profile.settings.get("Music",100)
	slider.drag_started.emit()
	for level in range(99,39,-1):
		var t:=Time.get_ticks_usec();slider.value=level;timing.append(elapsed(t))
		var now:Variant=live.profile.settings.get("Music",100)
		if now!=last:changes+=1;last=now
	var before_end:Variant=live.profile.settings.get("Music",100)
	var preview_db:=AudioServer.get_bus_volume_db(bus)
	slider.drag_ended.emit(true)
	var final:Variant=live.profile.settings.get("Music",100)
	if final!=last:changes+=1
	var total:=elapsed(start);timing.sort()
	print("SETTINGS DRAG ",JSON.stringify({"changes":60,"committed_profile_changes":changes,"before_release":before_end,"final":final,"preview_db":preview_db,"total_ms":total,"p95_callback_ms":timing[int(timing.size()*.95)],"max_callback_ms":timing.back()}))
	check(final==40 and before_end==100 and changes==1 and absf(preview_db-linear_to_db(.4))<.01,"60 pointer updates, live audio, one saved release")
	slider.value=39
	check(live.profile.settings.get("Music")==39,"Immediate non-drag update retained")
	check(live.load_profile()==OK and live.profile.settings.get("Music")==39,"Disk persistence retained")
	# A real mouse press/motion/release must use the same path as synthetic signals.
	var area:=slider.get_global_rect()
	var mouse:=InputEventMouseButton.new();mouse.button_index=MOUSE_BUTTON_LEFT;mouse.pressed=true;mouse.position=area.position+Vector2(area.size.x*.65,area.size.y*.5);mouse.global_position=mouse.position
	root.push_input(mouse,true);await process_frame
	var motion:=InputEventMouseMotion.new();motion.button_mask=MOUSE_BUTTON_MASK_LEFT;motion.position=area.position+Vector2(area.size.x*.8,area.size.y*.5);motion.global_position=motion.position;motion.relative=motion.position-mouse.position
	root.push_input(motion,true);await process_frame
	var pointer_value:=slider.value
	check(pointer_value>50 and live.profile.settings.get("Music")==39,"Actual mouse motion previews without saving")
	mouse=InputEventMouseButton.new();mouse.button_index=MOUSE_BUTTON_LEFT;mouse.pressed=false;mouse.position=motion.position;mouse.global_position=mouse.position
	root.push_input(mouse,true);await process_frame
	check(live.profile.settings.get("Music")==pointer_value,"Actual pointer release commits")
	# Failure leaves both the rendered control and live audio at the saved value.
	var committed:=slider.value
	var saved_path:String=live.save_path
	live.save_path="user://nonexistent-settings-drag-directory/settings.save"
	slider.drag_started.emit();slider.value=20;slider.drag_ended.emit(true)
	live.save_path=saved_path
	check(slider.value==committed and live.profile.settings.get("Music")==committed and absf(AudioServer.get_bus_volume_db(bus)-linear_to_db(committed/100.0))<.01,"Failed write restores last committed value and audio")
	# Navigation away while dragging discards preview and restores the buses.
	slider.drag_started.emit();slider.value=18
	menu._settings("Display");await process_frame;await process_frame
	check(live.profile.settings.get("Music")==committed and absf(AudioServer.get_bus_volume_db(bus)-linear_to_db(committed/100.0))<.01,"Leaving settings restores committed audio")
	menu._settings("Audio");await process_frame
	var effects:HSlider=menu.options.find_child("Effects",true,false)
	var warning:HSlider=menu.options.find_child("WarningSignals",true,false)
	if not live.profile.settings.has("Warning Signals"):
		var initial_warning:float=warning.value
		var warning_readout:Label=warning.get_parent().get_node("SettingReadout")
		check(warning.accessibility_description=="Follows Effects until adjusted.","Inherited warning slider explains its actual linkage")
		effects.drag_started.emit();effects.value=64
		check(warning.value==64 and warning_readout.text=="64%","Inherited warning slider and readout follow actual preview")
		check(absf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Warning Signals"))-linear_to_db(.64))<.01 and not live.profile.settings.has("Warning Signals"),"Legacy warning fallback previews without persisting an explicit warning preference")
		effects.drag_ended.emit(false)
		check(warning.value==initial_warning and warning_readout.text=="%d%%"%roundi(initial_warning) and not live.profile.settings.has("Warning Signals"),"Canceled preview restores inherited slider and readout")
	warning.value=75;effects.value=40
	check(warning.value==75 and warning.get_parent().get_node("SettingReadout").text=="75%" and warning.accessibility_description=="Independent of effects.","Explicit warning remains independent in actual UI")
	check(live.profile.settings.get("Warning Signals")==75 and live.profile.settings.get("Effects")==40 and absf(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Warning Signals"))-linear_to_db(.75))<.01,"Independent warning and effects sliders")
	menu._settings("Accessibility");await process_frame
	var brightness:HSlider=menu.options.find_child("BackgroundBrightness",true,false)
	var original: float=brightness.value
	brightness.drag_started.emit();brightness.value=60
	check(live.profile.settings.get("Background Brightness",100)==original,"Brightness drag stays unsaved")
	brightness.drag_ended.emit(true)
	check(live.profile.settings.get("Background Brightness")==60,"Brightness release commits")
	for scale in [100,125,150,175]:
		live.profile.settings["UI scale"]=scale
		for page in ["Display","Controls","Accessibility","Audio"]:
			menu._settings(page);await process_frame;await process_frame
			var tabs:Control=menu.options.get_node("OptionsPages")
			var body:Control=menu.options.find_child("PageContent",true,false)
			var back:Button=menu.options.get_node("Back")
			check(back.get_index()<menu._menu_scroll.get_index() and menu._menu_scroll.is_ancestor_of(body),"Back available before the lengthy settings list")
			var reset:Button=menu.options.find_child(("Restore "+page+" defaults").to_pascal_case(),true,false)
			check(reset.text=="Restore %s defaults"%page,"Restore action names exact settings page")
			for label in body.find_children("SettingLabel","Label",true,false):
				var row:=label.get_parent().get_parent()
				var widget:Control=row.get_child(1)
				if not widget is BaseButton and not widget is Range:
					var slider_children:=widget.find_children("*","HSlider",true,false)
					if not slider_children.is_empty():widget=slider_children[0]
				check(widget.accessibility_name==label.text and not widget.tooltip_text.is_empty(),"Accessible settings value "+label.text)
			var active:=0
			for tab in tabs.get_children():
				if tab.button_pressed:active+=1
			check(active==1 and tabs.get_node("OptionsPage"+page).button_pressed,"Exactly one active settings tab")
			var header_before:Rect2=tabs.get_global_rect()
			var back_before:Rect2=back.get_global_rect()
			var viewport:Rect2=root.get_visible_rect()
			check(viewport.encloses(header_before) and viewport.encloses(back_before),"Settings header fully on screen")
			check(not menu._menu_scroll.is_ancestor_of(tabs) and not menu._menu_scroll.is_ancestor_of(back),"Settings tabs and Back pinned outside scroll")
			menu._menu_scroll.scroll_vertical=int(menu._menu_scroll.get_v_scroll_bar().max_value)
			await process_frame;await process_frame
			check(tabs.get_global_rect()==header_before and back.get_global_rect()==back_before,"Settings navigation remains fixed at deepest scroll")
			var bounds:Rect2=menu.options.get_global_rect()
			for child in [tabs,body,back]+body.find_children("*","Control",true,false):
				if not child.is_visible_in_tree():continue
				var rect:Rect2=child.get_global_rect()
				check(rect.position.x>=bounds.position.x-1.0 and rect.end.x<=bounds.end.x+1.0,"Settings control fits at %d%%: %s"%[scale,child.name])
			if page=="Accessibility":
				var warning_sample:Button=body.find_child("WarningSampleToggle",true,false)
				var background:Control=body.find_child("BackgroundBrightness",true,false)
				check(warning_sample!=null and background!=null and warning_sample.get_index()<background.get_parent().get_parent().get_parent().get_index(),"Warning sample is grouped with visibility before scenery")

	live.profile.settings["UI scale"]=175
	menu._settings("Audio");await process_frame;await process_frame
	var music:=menu.options.find_child("Music",true,false) as HSlider
	var prior:float=music.value
	var original_path:String=live.save_path
	live.save_path="user://nonexistent-settings-drag-directory/settings.save"
	music.drag_started.emit();music.value=20.0 if prior!=20.0 else 21.0;music.drag_ended.emit(true)
	live.save_path=original_path
	await process_frame;await process_frame
	check(menu.message.visible and "Save failed" in menu.message.text and root.get_visible_rect().encloses(menu.message.get_global_rect()) and not menu._menu_scroll.is_ancestor_of(menu.message),"Actual save failure remains pinned and visible at 175%")
	check(music.value==prior and live.profile.settings.get("Music")==prior,"High-scale save failure restores exact committed value")
	var new_level:=25.0 if prior!=25.0 else 26.0
	music.value=new_level
	check(not menu.message.visible and menu.message.text.is_empty() and live.profile.settings.get("Music")==new_level,"Successful retry clears stale feedback")
	check(absf(AudioServer.get_bus_volume_db(bus)-linear_to_db(new_level/100.0))<.01 and live.load_profile()==OK and live.profile.settings.get("Music")==new_level,"Successful retry retains exact audio and disk state")
	current_scene.queue_free();await process_frame;await process_frame;store.free();print("SETTINGS DRAG failures=%d"%failures);quit(int(failures>0))
