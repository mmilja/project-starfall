extends "rc7_campaign_tabs_smoke.gd"
## Actual loaded isolated packet, accepted loss boundary and native exact
## Repeat / Return. No fabricated clear, grant or qualification.
var cases:=0
func frames()->void:
	await process_frame;await process_frame;await process_frame;await process_frame
func action(button:Button,controller:bool)->void:
	if controller:await joy_activate(button)
	else:await keyboard_activate(button)
	await frames()
func lab_action(lab:Node,button:Button,controller:bool)->void:
	var scroll:ScrollContainer=lab.page.get_parent()
	if scroll.is_ancestor_of(button):scroll.ensure_control_visible(button);await frames()
	await action(button,controller)
func choice(lab:Node,picker:OptionButton,index:int,controller:bool)->void:
	check(index>=0 and not picker.is_item_disabled(index),"Actual option admitted")
	if index<0 or picker.is_item_disabled(index):return
	await lab_action(lab,picker,controller)
	var popup:=picker.get_popup()
	check(popup.visible,"Actual native popup opened")
	for step in range(picker.item_count+2):
		if popup.get_focused_item()==index:break
		if controller:await joy(JOY_BUTTON_DPAD_DOWN)
		else:await key(KEY_DOWN)
	check(popup.get_focused_item()==index,"Actual packet/fitting native direction reached requested highlight")
	if popup.get_focused_item()!=index:return
	if controller:await joy(JOY_BUTTON_A)
	else:await key(KEY_ENTER)
	await frames()
	check(picker.selected==index and not popup.visible and picker.has_focus(),"Actual exact choice accepted and focus restored")
func select_id(lab:Node,picker:OptionButton,id:String,controller:bool)->void:
	var index:=-1
	for i in picker.item_count:
		if picker.get_item_metadata(i)==id:index=i
	await choice(lab,picker,index,controller)
func quiet(scene:Node)->void:
	scene.set_physics_process(false);scene._ship.set_physics_process(false)
	var players:=scene.find_children("*","AudioStreamPlayer",true,false)+scene.find_children("*","AudioStreamPlayer2D",true,false)
	for p in players:p.stop()
	await frames();OS.delay_msec(75);await frames()
	for p in players:p.stream=null
func lose(scene:Node,tag:String)->void:
	await quiet(scene)
	check(scene.run.is_alive(),"Actual isolated live entry before controlled contact "+tag)
	scene.run.primary_tier=1;scene.run.passive_shields=0;scene.run.invulnerability_remaining=0
	scene._launch_terminal_bolt(scene._ship.position,Vector2.DOWN)
	scene._physics_process(1.0/60.0);await frames()
	var title:=scene.get_node("%ResultTitle") as Label
	var repeat:=scene.get_node("%RetryButton") as Button
	var back:=scene.get_node("%DefeatReturnButton") as Button
	check(not scene.run.is_alive() and scene._defeat_menu.visible and title.text=="Encounter lost" and repeat.has_focus(),"Actual isolated loss produces correct Results focus "+tag)
	check(repeat.text=="Repeat encounter" and repeat.tooltip_text=="Repeat the same seed, packet and fitting." and back.text=="Back to Test Lab" and not scene.get_node("%SaveRetry").visible and not scene.get_node("%NextSector").visible,"Actual result truth; no campaign options "+tag)
	var minimum:float=repeat.get_theme_font("font").get_string_size(repeat.text,HORIZONTAL_ALIGNMENT_LEFT,-1,repeat.get_theme_font_size("font_size")).x+repeat.get_theme_stylebox("normal").get_minimum_size().x
	if repeat.icon!=null:minimum+=repeat.get_theme_constant("icon_max_width")+repeat.get_theme_constant("h_separation")
	print("ACTUAL LAB REPEAT CAPTION ",tag," width=",repeat.size.x," required=",minimum," rect=",repeat.get_global_rect()," back=",back.get_global_rect())
	caption_visible(repeat);caption_visible(back)
	check(root.get_visible_rect().grow(1.0).encloses(repeat.get_global_rect()) and root.get_visible_rect().grow(1.0).encloses(back.get_global_rect()) and not repeat.get_global_rect().intersects(back.get_global_rect()),"Actual result actions fit without overlap "+tag)
func inspect(scale:int,controller:bool)->void:
	var title:=current_scene
	if not title.options.has_node("TestLab"):await action(title.options.get_node("Extras"),controller)
	await action(title.options.get_node("TestLab"),not controller)
	var lab:=current_scene
	var tag:="%d"%scale
	await select_id(lab,lab.mode,"Normal",controller)
	await select_id(lab,lab.sector,"orbital_defense",controller)
	await select_id(lab,lab.pickers.primary,"pulse_cannon",controller)
	await select_id(lab,lab.pickers.secondary,"missile_burst",controller);await lab_action(lab,lab.path_buttons.secondary[0],controller)
	await select_id(lab,lab.pickers.utility,"engine_accelerator",controller);await lab_action(lab,lab.path_buttons.utility[0],controller)
	if lab.calibration.button_pressed:await lab_action(lab,lab.calibration,controller)
	if lab.boss.button_pressed:await lab_action(lab,lab.boss,controller)
	if not lab.isolate.button_pressed:await lab_action(lab,lab.isolate,controller)
	var scroll:ScrollContainer=lab.page.get_parent()
	scroll.ensure_control_visible(lab.seed_text);await frames()
	lab.seed_text.grab_focus();lab.seed_text.select_all();await frames();var digit:=InputEventKey.new();digit.keycode=KEY_3;digit.physical_keycode=KEY_3;digit.unicode=51;digit.pressed=true
	Input.parse_input_event(digit);await process_frame
	digit=InputEventKey.new();digit.keycode=KEY_3;digit.physical_keycode=KEY_3;digit.pressed=false;Input.parse_input_event(digit);await frames()
	check(lab.seed_text.text=="3","Actual typed exact seed "+tag)
	await lab_action(lab,lab.load_packets,controller)
	for i in 300:
		if not lab._packet_load_pending:break
		await process_frame
	await frames()
	check(not lab.packet_preview.is_empty() and lab.packet.item_count>1,"Actual loaded packet source "+tag)
	if lab.packet.item_count<2:return
	await choice(lab,lab.packet,1,not controller)
	var row:Dictionary=lab.packet.get_selected_metadata().duplicate(true)
	var rank:int=int(lab.rank.value)
	var draft:Dictionary=lab.draft().duplicate(true)
	var career:Dictionary=lab.store.profile.duplicate(true)
	var live:=root.get_node("LocalProfile")
	var profile:Dictionary=live.profile.duplicate(true);var bytes:=FileAccess.get_file_as_bytes(live.save_path)
	await lab_action(lab,lab.launch,controller)
	var scene:=current_scene
	check(scene.has_method("is_private_lab") and scene.is_private_lab() and scene._lab_packet_spec.number==3 and scene._lab_packet_spec.row==row and scene._lab_packet_draft==draft and scene.run.primary_tier==rank,"Actual exact isolated source/rank/fit admitted "+tag)
	if not scene.has_method("is_private_lab"):return
	var spec:Dictionary=scene._lab_packet_spec.duplicate(true)
	await lose(scene,tag)
	var first:WeakRef=weakref(scene)
	var alias:StringName=scene.control_action(&"primary_fire")
	await action(scene.get_node("%RetryButton"),not controller)
	scene=current_scene
	check(first.get_ref()==null and not InputMap.has_action(alias) and scene.is_private_lab() and scene._lab_packet_spec==spec and scene._lab_packet_draft==draft and scene.run.primary_tier==rank and scene._core_record_probe_store.profile==career,"Actual native Repeat retires former alias, preserves exact seed/packet/rank/fit and nonbanking profile "+tag)
	await lose(scene,tag+"/repeat")
	var second:WeakRef=weakref(scene)
	alias=scene.control_action(&"primary_fire")
	await action(scene.get_node("%DefeatReturnButton"),controller)
	lab=current_scene
	check(second.get_ref()==null and not InputMap.has_action(alias) and lab.launch.has_focus() and not lab._launch_pending and lab.isolate.button_pressed and lab.seed_text.text=="3" and lab.packet.get_selected_metadata()==row and lab.draft()==draft and int(lab.rank.value)==rank,"Actual native Return restores exact isolated source, fitting, rank and Launch focus "+tag)
	check(lab.store.profile==career and live.profile==profile and FileAccess.get_file_as_bytes(live.save_path)==bytes,"Repeat, result, return never bank profile, gear or progress "+tag)
	print("ACTUAL LAB REPEAT RETURN ",tag," packet=",row.wave," rank=",rank," focus=",lab.launch.has_focus())
	await action(lab.launch.get_parent().get_child(0),not controller)
	check(current_scene.options.get_node("TestLab").has_focus(),"Actual Lab Back restores Extras Test Lab opener "+tag)
	cases+=1
func verify()->void:
	if not Scope.cyclic_active():quit(2);return
	var live:=root.get_node("LocalProfile")
	var original:Dictionary=live.profile.settings.duplicate(true)
	var boot:=preload("res://rc/private_boot.gd").new();boot.name="PrivateCoreBoot";root.add_child(boot);await scene_changed;await frames()
	var scales:=[100,125,150,175];var sizes:=[Vector2i(540,720),Vector2i(1280,720),Vector2i(1024,768),Vector2i(1920,1080)]
	for i in scales.size():
		root.size=sizes[i];await frames()
		var fixture:=original.duplicate(true);fixture["UI scale"]=scales[i]
		check(root.get_node("Access").save(fixture),"Isolated UI scale saved")
		await inspect(scales[i],i%2==1)
	check(root.get_node("Access").save(original),"Restore isolated original settings")
	check(cases==4,"Complete isolated Repeat and Return matrix")
	var menu:=current_scene
	var players:=menu.find_children("*","AudioStreamPlayer",true,false)
	for p in players:p.stop()
	await frames();OS.delay_msec(75);await frames()
	for p in players:p.stream=null
	players.clear();menu.queue_free();await frames()
	boot.free();await frames()
	print("ACTUAL LAB REPEAT RETURN cases=",cases," checks=",checks," failures=",failures)
	quit(int(failures!=0))
