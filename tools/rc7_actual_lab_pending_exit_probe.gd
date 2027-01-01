extends "rc7_actual_lab_repeat_return_probe.gd"
## Physical in-flight cancellation of preparation and launch from actual Lab.
## No direct signal, fake source, balance or record changes.
func open_lab(controller:bool)->Node:
	var title:=current_scene
	if not title.options.has_node("TestLab"):await action(title.options.get_node("Extras"),controller)
	await action(title.options.get_node("TestLab"),not controller)
	return current_scene
func begin_accept(button:Button,controller:bool)->void:
	button.grab_focus();await frames()
	var e:InputEvent
	if controller:
		e=InputEventJoypadButton.new();e.device=0;e.button_index=JOY_BUTTON_A
	else:
		e=InputEventKey.new();e.keycode=KEY_ENTER;e.physical_keycode=KEY_ENTER
	e.pressed=true;Input.parse_input_event(e);await process_frame
	e=e.duplicate();e.pressed=false;Input.parse_input_event(e);await process_frame
func cancel_and_release(controller:bool)->void:
	var e:InputEvent
	if controller:
		e=InputEventJoypadButton.new();e.device=0;e.button_index=JOY_BUTTON_B
	else:
		e=InputEventKey.new();e.keycode=KEY_ESCAPE;e.physical_keycode=KEY_ESCAPE
	e.pressed=true;Input.parse_input_event(e)
	await process_frame
	e=e.duplicate();e.pressed=false;Input.parse_input_event(e)
	await frames()
func setup(lab:Node,controller:bool)->void:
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
	lab.seed_text.grab_focus();lab.seed_text.select_all();await frames()
	for down in [true,false]:
		var digit:=InputEventKey.new();digit.keycode=KEY_7;digit.physical_keycode=KEY_7;digit.unicode=55 if down else 0;digit.pressed=down
		Input.parse_input_event(digit);await process_frame
	await frames()
	check(lab.seed_text.text=="7" and not lab.load_packets.disabled and lab.launch.disabled and lab.packet_preview.is_empty(),"Actual physical seed ready without preloading")
	scroll.ensure_control_visible(lab.load_packets);await frames()
func inspect(scale:int,controller:bool)->void:
	var live:=root.get_node("LocalProfile")
	var profile:Dictionary=live.profile.duplicate(true);var bytes:=FileAccess.get_file_as_bytes(live.save_path)
	var lab:=await open_lab(controller)
	await setup(lab,controller)
	var career:Dictionary=lab.store.profile.duplicate(true)
	var old:WeakRef=weakref(lab)
	await begin_accept(lab.load_packets,controller)
	check(lab._packet_load_pending and lab.load_packets.disabled and lab.status.text=="Preparing encounter list…" and lab.packet_preview.is_empty(),"Real physical Load acknowledged before source proof")
	if not lab._packet_load_pending:
		# The test must not report coverage if actual pending was already over.
		await cancel_and_release(controller);return
	await cancel_and_release(controller)
	check(old.get_ref()==null and current_scene.options.has_node("TestLab") and current_scene.options.get_node("TestLab").has_focus(),"Physical cancellation during source preparation returns Extras and retires Lab")
	lab=await open_lab(not controller)
	check(not lab._packet_load_pending and lab.packet_preview.is_empty() and not lab.isolate.button_pressed and not lab.launch.disabled and lab.store.profile==career,"Actual reopened Lab owns no stale preview or pending request")
	await setup(lab,not controller)
	await lab_action(lab,lab.load_packets,not controller)
	check(not lab._packet_load_pending and not lab.packet_preview.is_empty() and lab.packet.item_count>0 and not lab.launch.disabled,"New explicit physical load produces actual exact source")
	if lab.launch.disabled:return
	old=weakref(lab)
	await begin_accept(lab.launch,not controller)
	check(lab._launch_pending and lab.launch.disabled and lab.status.text=="Preparing test…","Real physical launch acknowledged before actual sortie")
	if not lab._launch_pending:
		await cancel_and_release(not controller);return
	await cancel_and_release(not controller)
	check(old.get_ref()==null and current_scene.options.has_node("TestLab") and current_scene.options.get_node("TestLab").has_focus(),"Physical cancellation during launch returns Extras and retires Lab")
	lab=await open_lab(controller)
	check(not lab._launch_pending and not lab._packet_load_pending and lab.packet_preview.is_empty() and lab.store.profile==career,"Fresh Lab cannot admit retired pending launch")
	check(live.profile==profile and FileAccess.get_file_as_bytes(live.save_path)==bytes,"Both cancellations leave live and isolated profiles unchanged")
	await action(lab.launch.get_parent().get_child(0),not controller)
	check(current_scene.options.get_node("TestLab").has_focus(),"Actual Back restores Extras Test Lab opener")
	print("ACTUAL LAB PENDING EXIT scale=",scale," controller=",controller)
	cases+=1
