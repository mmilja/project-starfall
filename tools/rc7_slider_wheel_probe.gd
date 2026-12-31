extends SceneTree
const Store:=preload("res://profile/local_profile.gd")
const Scope:=preload("res://rc/private_scope.gd")
const Route:=preload("res://profile/campaign_route_contract.gd")
var store:Node
var checks:=0
var failures:=0
func _initialize()->void:verify.call_deferred()
func check(ok:bool,detail:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("SLIDER FAIL ",detail)
func frames()->void:
	await process_frame;await process_frame;await process_frame;await process_frame
func key(code:Key)->void:
	for down in [true,false]:
		var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=down
		Input.parse_input_event(e);await process_frame
	await frames()
func activate(b:Button)->void:
	b.grab_focus();await frames();await key(KEY_ENTER)
func buses()->Array:
	var facts:Array=[]
	for name in ["Music","Effects","Warning Signals"]:
		var i:=AudioServer.get_bus_index(name);facts.append([i,AudioServer.get_bus_volume_db(i),AudioServer.is_bus_mute(i)])
	return facts
func open_page(page:String)->Node:
	Route.open_normal_title(self,store);await scene_changed;await frames()
	var menu:=current_scene
	if not menu.options.has_node("Settings"):
		if menu.campaign_back_control()!=null:await activate(menu.campaign_back_control())
		elif menu.options.has_node("Back"):await activate(menu.options.get_node("Back"))
	if not menu.options.has_node("Settings"):return null
	await activate(menu.options.get_node("Settings"))
	await activate(menu.options.get_node("OptionsPages/OptionsPage"+page))
	return menu
func pointer(slider:HSlider,fraction:Vector2)->Vector2:
	var p:=slider.get_viewport().get_screen_transform()*slider.get_global_transform_with_canvas()*(slider.size*fraction)
	var motion:=InputEventMouseMotion.new();motion.position=p;motion.global_position=p
	Input.parse_input_event(motion);await frames()
	return p
func wheel(p:Vector2,direction:MouseButton)->void:
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.button_index=direction;e.position=p;e.global_position=p;e.pressed=down;e.factor=1.0
		Input.parse_input_event(e);await process_frame
	await frames()
func verify()->void:
	root.size=Vector2i(720,960)
	if not Scope.cyclic_active():quit(2);return
	store=Store.new();store.save_path=Scope.campaign_path()
	for k in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(k,true)
	var history:Dictionary=store._read_valid(OS.get_environment("PERF_FIXTURE"))
	if history.is_empty():quit(2);return
	store.profile=history.duplicate(true)
	var live:=root.get_node("LocalProfile");var access:=root.get_node("Access")
	var original:Dictionary=live.profile.settings.duplicate(true)
	for scale in [100,125,150,175]:
		for row in [["Audio","Music"],["Audio","Effects"],["Audio","WarningSignals"],["Accessibility","BackgroundBrightness"],["Accessibility","PreviewBrightness"]]:
			var fixture:Dictionary=original.duplicate(true);fixture["UI scale"]=scale;fixture["Music"]=50;fixture["Effects"]=55;fixture["Background Brightness"]=60;fixture.erase("Warning Signals")
			check(access.save(fixture),"Save actual isolated settings fixture")
			var menu:=await open_page(row[0])
			if menu==null:quit(2);return
			var is_sample:bool=row[1]=="PreviewBrightness"
			if is_sample:await activate(menu.options.find_child("WarningSampleToggle",true,false) as Button)
			var slider:=menu.options.find_child(row[1],true,false) as HSlider
			if slider==null:printerr("Missing real slider ",row);quit(2);return
			var sample=menu.options.find_child("RailPreview",true,false) if is_sample else null
			var readout:Label=menu.options.find_child("WarningPreviewBrightnessReadout",true,false) as Label if is_sample else slider.get_parent().get_node("SettingReadout") as Label
			var warning:=menu.options.find_child("WarningSignals",true,false) as HSlider
			var scroll:ScrollContainer=menu._menu_scroll
			scroll.ensure_control_visible(slider);await frames()
			var p:=await pointer(slider,Vector2(.5,.5))
			var hovered:=root.gui_get_hovered_control()
			var tag:="%d/%s"%[scale,row[1]]
			check(scroll.get_global_rect().encloses(slider.get_global_rect()) and (hovered==slider or (hovered!=null and slider.is_ancestor_of(hovered))),"Actual visible hovered slider "+tag)
			var bar:=scroll.get_v_scroll_bar();var pos:=scroll.scroll_vertical;var maximum:=maxi(0,roundi(bar.max_value-bar.page));var room_down:=maximum-pos;var room_up:=pos
			var direction:MouseButton=MOUSE_BUTTON_WHEEL_DOWN if room_down>=room_up else MOUSE_BUTTON_WHEEL_UP
			var room:int=maxi(room_down,room_up)
			var before:float=slider.value;var copy:=readout.text;var prev_visual:Dictionary=sample.visual.duplicate(true) if sample!=null else {};var prev_warning:float=warning.value if warning!=null else 0.0
			var saved:Dictionary=live.profile.duplicate(true);var bytes:=FileAccess.get_file_as_bytes(live.save_path);var old_buses:=buses()
			await wheel(p,direction)
			print("SLIDER WHEEL ",tag," value=",before,"->",slider.value," step=",slider.step," scrollable=",slider.scrollable," scroll=",pos,"->",scroll.scroll_vertical," room=",room," direction=",direction)
			check(current_scene==menu and menu.settings_open and slider.value==before and readout.text==copy and live.profile==saved and FileAccess.get_file_as_bytes(live.save_path)==bytes and buses()==old_buses and (sample==null or sample.visual==prev_visual) and (warning==null or warning.value==prev_warning) and store.profile==history,"Wheel over actual slider never edits values, bytes or linked preview "+tag)
			if room>=2:check(scroll.scroll_vertical>pos if direction==MOUSE_BUTTON_WHEEL_DOWN else scroll.scroll_vertical<pos,"Wheel over actual slider scrolls overflowing body "+tag)
			if live.profile!=saved:check(access.save(saved.settings),"Restore isolated wheel fixture "+tag)
			if slider.value!=before:slider.set_value_no_signal(before);readout.text=copy
			if sample!=null:sample.visual=prev_visual
			if warning!=null:warning.set_value_no_signal(prev_warning);menu._refresh_warning_slider_display(saved.settings)
			slider.grab_focus();await frames();await key(KEY_RIGHT)
			check(slider.value>before and readout.text!=copy and slider.has_focus(),"Actual keyboard deliberate adjustment is visible "+tag)
			if is_sample:check(sample.visual["Background Brightness"]==slider.value and live.profile==saved,"Independent preview keyboard never saves "+tag)
			else:
				var setting_name:String={"Music":"Music","Effects":"Effects","WarningSignals":"Warning Signals","BackgroundBrightness":"Background Brightness"}[row[1]]
				check(live.profile.settings.get(setting_name)==slider.value,"Actual keyboard deliberate value saved "+tag)
			# Deliberate pointer adjustment must still work at every scale.
			scroll.ensure_control_visible(slider);await frames()
			var pre_click:=slider.value;var key_profile:Dictionary=live.profile.duplicate(true)
			var click_pos:=await pointer(slider,Vector2(.85,.5))
			for down in [true,false]:
				var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=click_pos;e.global_position=click_pos;e.pressed=down
				Input.parse_input_event(e);await process_frame
			await frames()
			check(slider.value>pre_click,"Actual pointer deliberate adjustment still works "+tag)
			if is_sample:check(sample.visual["Background Brightness"]==slider.value and live.profile==key_profile,"Actual independent pointer preview never saves "+tag)
			else:
				var setting_name:String={"Music":"Music","Effects":"Effects","WarningSignals":"Warning Signals","BackgroundBrightness":"Background Brightness"}[row[1]]
				check(live.profile.settings.get(setting_name)==slider.value,"Actual deliberate pointer value saved "+tag)
			menu.queue_free();await frames()
	check(access.save(original),"Restore exact original live settings")
	store.free();print("TARGET SLIDER WHEEL checks=",checks," failures=",failures);quit(int(failures!=0))
