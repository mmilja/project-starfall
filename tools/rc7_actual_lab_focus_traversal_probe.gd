extends "rc7_campaign_tabs_smoke.gd"
## Actual Tab and reverse Tab traversal of the current Test Lab. Every
## visible keyboard-focusable control is reachable. Disabled controls remain
## focusable for their denial explanations, but cannot activate. Fixtures
## do not prepare/launch any encounter.
const LabFit:=preload("res://profile/core_fit_contract.gd")
var cases:=0
var traversals:=0
func frames()->void:
	await process_frame;await process_frame;await process_frame;await process_frame
func focused_key(reverse:bool)->void:
	for down in [true,false]:
		var event:=InputEventKey.new()
		event.keycode=KEY_TAB;event.physical_keycode=KEY_TAB;event.shift_pressed=reverse;event.pressed=down
		Input.parse_input_event(event);await process_frame
	await frames()
func action(lab:Node,button:Button,controller:bool)->void:
	var scroll:ScrollContainer=lab.page.get_parent()
	scroll.ensure_control_visible(button);await frames()
	if controller:await joy_activate(button)
	else:await keyboard_activate(button)
	await frames()
func select_id(lab:Node,picker:OptionButton,id:String,controller:bool)->void:
	var index:=-1
	for i in picker.item_count:
		if picker.get_item_metadata(i)==id:index=i
	check(index>=0 and not picker.is_item_disabled(index),"Actual option admitted: "+id)
	if index<0 or picker.is_item_disabled(index):return
	await action(lab,picker,controller)
	var popup:=picker.get_popup()
	check(popup.visible,"Actual popup opened: "+id)
	if popup.visible:
		popup.set_focused_item(index);await frames()
		if controller:await joy(JOY_BUTTON_A)
		else:await key(KEY_ENTER)
	await frames()
	check(picker.get_selected_metadata()==id,"Actual option selected: "+id)
func collect(node:Node,values:Array[Control])->void:
	if node is Control and node.is_visible_in_tree() and node.focus_mode==Control.FOCUS_ALL and (not node is LineEdit or node.editable):
		values.append(node)
	for child in node.get_children(true):
		if not child is Window:collect(child,values)
func path_names(nodes:Array[Control])->Array[String]:
	var result:Array[String]=[]
	for node in nodes:result.append(String(node.get_path()))
	return result
func inspect(lab:Node,tag:String)->void:
	var expected:Array[Control]=[]
	collect(lab,expected)
	var scroll:=lab.page.get_parent() as ScrollContainer
	var saved:Dictionary=root.get_node("LocalProfile").profile.duplicate(true)
	var bytes:=FileAccess.get_file_as_bytes(root.get_node("LocalProfile").save_path)
	var career:Dictionary=lab.store.profile.duplicate(true)
	var draft:Dictionary=lab.draft().duplicate(true)
	var start:Control=lab.mode
	scroll.ensure_control_visible(start);start.grab_focus();await frames()
	var forward:Array[Control]=[start]
	var reverse_order:Array[Control]=[start]
	var all_visible:=true
	var all_eligible:=true
	var forward_closed:=false
	var reverse_closed:=false
	var unexpected:Array[String]=[]
	for direction in [false,true]:
		var sequence:Array[Control]=reverse_order if direction else forward
		for i in range(expected.size()+3):
			await focused_key(direction)
			var focused:=root.gui_get_focus_owner()
			if focused==start:
				if direction:reverse_closed=true
				else:forward_closed=true
				break
			if focused==null:
				unexpected.append("null")
				all_eligible=false
				break
			if focused in sequence:
				unexpected.append("repeat:"+String(focused.get_path()))
				break
			sequence.append(focused)
			if not focused in expected:
				all_eligible=false
				unexpected.append(String(focused.get_path()))
			var bounds:=scroll.get_global_rect() if scroll.is_ancestor_of(focused) else root.get_visible_rect()
			if not bounds.grow(1.0).encloses(focused.get_global_rect()):
				all_visible=false
				unexpected.append("clipped:"+String(focused.get_path())+" "+str(bounds)+" to "+str(focused.get_global_rect()))
		start.grab_focus();scroll.ensure_control_visible(start);await frames()
	var missing:Array[Control]=[]
	for target in expected:
		if target not in forward or target not in reverse_order:missing.append(target)
	var reverse_forward:=forward.duplicate()
	reverse_forward.pop_front();reverse_forward.reverse();reverse_forward.push_front(start)
	print("LAB TAB TRAVERSAL ",tag," expected=",expected.size()," forward=",forward.size()," reverse=",reverse_order.size()," closed=",forward_closed,"/",reverse_closed," eligibility=",all_eligible," visible=",all_visible," missing=",path_names(missing)," unexpected=",unexpected)
	check(forward_closed and reverse_closed,"Actual Tab loops both return to start "+tag)
	check(all_eligible and missing.is_empty(),"All visible focus targets and no hidden controls reachable "+tag)
	check(reverse_order==reverse_forward,"Reverse Tab is exact reverse order "+tag)
	check(all_visible,"Every actual keyboard focus rectangle fully inside viewport/body "+tag)
	check(lab.store.profile==career and root.get_node("LocalProfile").profile==saved and FileAccess.get_file_as_bytes(root.get_node("LocalProfile").save_path)==bytes and lab.draft()==draft and not lab._packet_load_pending and lab.packet_preview.is_empty(),"Traversal is non-mutating and never loads source "+tag)
	for target in expected:
		if target is BaseButton and target.disabled:
			# Native Godot disabled controls participate in Tab so keyboard/
			# assistive users can read their factual explanations.
			var denied:=target as BaseButton
			var state:=[lab._packet_load_generation,lab._packet_load_pending,lab._launch_pending,lab.boss.button_pressed,lab.isolate.button_pressed,lab.draft().duplicate(true)]
			var description:String=denied.accessibility_description
			check(not description.is_empty(),"Focused disabled action has an explanation "+tag+" "+denied.text)
			denied.grab_focus();await frames();await key(KEY_ENTER);await joy(JOY_BUTTON_A)
			var intact:bool=current_scene==lab and denied.has_focus() and denied.disabled and state==[lab._packet_load_generation,lab._packet_load_pending,lab._launch_pending,lab.boss.button_pressed,lab.isolate.button_pressed,lab.draft().duplicate(true)]
			check(intact,"Native Enter/controller accept cannot activate a denied action "+tag+" "+denied.text)
	traversals+=2;cases+=1
func retire(scene:Node)->void:
	var witness:WeakRef=weakref(scene)
	var players:=scene.find_children("*","AudioStreamPlayer",true,false)
	for p in players:p.stop()
	await frames();OS.delay_msec(75);await frames()
	for p in players:p.stream=null
	players.clear();scene.queue_free();await frames()
	check(witness.get_ref()==null,"Actual final menu retired")
func verify()->void:
	if not Scope.cyclic_active():quit(2);return
	var live:=root.get_node("LocalProfile")
	var original:Dictionary=live.profile.settings.duplicate(true)
	var boot:=preload("res://rc/private_boot.gd").new();boot.name="PrivateCoreBoot";root.add_child(boot);await scene_changed;await frames()
	var scales:=[100,125,150,175]
	var sizes:=[Vector2i(540,720),Vector2i(1280,720),Vector2i(1024,768),Vector2i(1920,1080)]
	for i in scales.size():
		root.size=sizes[i];await frames()
		var fixture:=original.duplicate(true);fixture["UI scale"]=scales[i]
		check(root.get_node("Access").save(fixture),"Isolated scale fixture saved")
		var title:=current_scene
		if not title.options.has_node("TestLab"):await keyboard_activate(title.options.get_node("Extras"))
		await keyboard_activate(title.options.get_node("TestLab"));await frames()
		var lab:=current_scene;var controller:bool=i%2==1
		await select_id(lab,lab.mode,"Normal",controller)
		await select_id(lab,lab.pickers.primary,"pulse_cannon",controller)
		await select_id(lab,lab.pickers.secondary,"missile_burst",controller);await action(lab,lab.path_buttons.secondary[0],controller)
		await select_id(lab,lab.pickers.utility,"engine_accelerator",controller);await action(lab,lab.path_buttons.utility[0],controller)
		if lab.calibration.button_pressed:await action(lab,lab.calibration,controller)
		if lab.isolate.button_pressed:await action(lab,lab.isolate,controller)
		if lab.boss.button_pressed:await action(lab,lab.boss,controller)
		check(not lab.launch.disabled and not lab.packet_controls.visible,"Ordinary valid fixture")
		await inspect(lab,"%d/ordinary"%scales[i])
		await action(lab,lab.isolate,controller)
		check(lab.launch.disabled and lab.packet_controls.visible and lab.packet.disabled and not lab.load_packets.disabled,"Unloaded isolated fixture")
		await inspect(lab,"%d/isolated"%scales[i])
		await action(lab,lab.isolate,controller)
		await select_id(lab,lab.mode,"Bullet Hell ×2",controller)
		check(lab.boss.disabled and not lab.boss.button_pressed and not lab.launch.disabled,"Stress no-boss fixture")
		await inspect(lab,"%d/stress"%scales[i])
		await select_id(lab,lab.mode,"Normal",controller)
		await select_id(lab,lab.pickers.utility,"reflection_lens",controller)
		check(lab.launch.disabled and lab.path_buttons.utility[0].disabled and not LabFit.inspect(lab.store,lab.sector.get_selected_metadata(),lab.draft(),true).ok,"Denied utility fixture")
		await inspect(lab,"%d/denied"%scales[i])
		await keyboard_activate(lab.launch.get_parent().get_child(0));await frames()
	check(root.get_node("Access").save(original),"Restore isolated original settings")
	check(cases==16 and traversals==32,"Complete focus traversal inventory")
	await retire(current_scene)
	boot.free();await frames()
	print("ACTUAL LAB TAB TRAVERSAL cases=",cases," traversals=",traversals," checks=",checks," failures=",failures)
	quit(int(failures!=0))
