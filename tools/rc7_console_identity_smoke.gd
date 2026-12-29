extends SceneTree
## Actual exported RC7 navigation, without touching campaign or player profiles.
const Store := preload("res://profile/local_profile.gd")
const Scope := preload("res://rc/private_scope.gd")
const Route := preload("res://profile/campaign_route_contract.gd")
var failures := 0
var checks := 0

func _initialize()->void:
	call_deferred("verify")

func check(ok:bool,what:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("IDENTITY FAIL ",what)

func activate(button:Button)->void:
	check(is_instance_valid(button) and button.is_visible_in_tree() and not button.disabled,"Visible enabled UI action")
	if not is_instance_valid(button) or not button.is_visible_in_tree() or button.disabled:return
	button.grab_focus()
	var event:=InputEventAction.new()
	event.action=&"ui_accept";event.pressed=true
	Input.parse_input_event(event)
	await process_frame
	event=InputEventAction.new()
	event.action=&"ui_accept";event.pressed=false
	Input.parse_input_event(event)
	await process_frame;await process_frame

func layout(menu:Node,detail:String)->void:
	var frame:Rect2=menu._menu_scroll.get_global_rect()
	for child in menu.options.get_children():
		if child is Control and child.is_visible_in_tree():
			var area:Rect2=child.get_global_rect()
			check(area.position.x>=frame.position.x-1.0 and area.end.x<=frame.end.x+1.0,detail+" visible row fits "+str(child.name))

func portrait(menu:Node,detail:String)->void:
	var hull:=menu.options.find_child("VanguardPortrait",true,false) as TextureRect
	check(hull!=null and hull.texture!=null and hull.texture.resource_path=="res://art/vanguard/ceramic_patrol/hull/vanguard.png",detail+" existing generated hull")
	if hull!=null:
		check(hull.mouse_filter==Control.MOUSE_FILTER_IGNORE and hull.custom_minimum_size.y<=230.0,detail+" bounded, noninteractive portrait")

func verify()->void:
	if not Scope.cyclic_active():printerr("Expected isolated cyclic RC7 export");quit(2);return
	root.size=Vector2i(720,960)
	var access:=root.get_node("Access")
	# Exercise actual engine captions, not an independently formatted string.
	var left:String=access.binding_label(&"steer_left")
	var right:String=access.binding_label(&"steer_right")
	check("A" in left and "Left" in left and not "Physical" in left,"Actual left labels")
	check("D" in right and "Right" in right and not "Physical" in right,"Actual right labels")
	var action:=&"rc7_label_probe"
	InputMap.add_action(action)
	check(access.binding_label(action)=="Unbound","Unbound label")
	var key:=InputEventKey.new();key.physical_keycode=KEY_Q;key.shift_pressed=true
	InputMap.action_add_event(action,key)
	var wheel:=InputEventMouseButton.new();wheel.button_index=MOUSE_BUTTON_WHEEL_UP
	InputMap.action_add_event(action,wheel)
	var before:=InputMap.action_get_events(action)
	var caption:String=access.binding_label(action)
	check("Q" in caption and "Shift" in caption and "Mouse wheel up" in caption and not "Physical" in caption,"Physical chord and actual mouse label")
	check(InputMap.action_get_events(action)==before,"Caption does not mutate live binding")
	InputMap.erase_action(action)
	var store:=Store.new();store.save_path=Scope.campaign_path()
	for k in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(k,true)
	store.profile=store.fresh_profile()
	var bank:Dictionary=store.profile.duplicate(true)
	var live:=root.get_node("LocalProfile")
	var saved:Dictionary=live.profile.duplicate(true)
	for scale in [100,125,150,175]:
		live.profile.settings["UI scale"]=scale
		Route.open_normal_title(self,store);await scene_changed;await process_frame;await process_frame
		var title:=current_scene
		portrait(title,"Title");layout(title,"Title")
		check(title.options.get_node("Campaign").has_focus(),"Campaign is primary title focus")
		await activate(title.options.get_node("Settings"))
		check(title.options.find_child("DisplayEffective",true,false)!=null and title.options.find_child("SettingsSectionCurrentDisplay",true,false)!=null,"Display current state is explicitly labelled")
		if title.display.available():
			check(title.options.find_child("SettingsSectionProposedWindow",true,false)!=null and title.options.find_child("SettingsSectionProposedPerformance",true,false)!=null,"Draft groups separate proposed values")
		await activate(title.options.get_node("OptionsPages/OptionsPageControls"))
		var binding:=title.options.find_child("BindingSecondaryFire",true,false) as Button
		await activate(binding)
		check(title.capture=="secondary_fire" and title.message.get_parent()==title.options.find_child("PageContent",true,false),"Binding capture feedback directly follows the chosen control row")
		var key_event:=InputEventKey.new();key_event.physical_keycode=KEY_A;key_event.pressed=true
		Input.parse_input_event(key_event);await process_frame
		key_event=InputEventKey.new();key_event.physical_keycode=KEY_A;key_event.pressed=false;Input.parse_input_event(key_event);await process_frame
		check("Already used by Move left" in title.message.text and title.capture=="secondary_fire","Conflict shows readable current binding name")
		var escape:=InputEventKey.new();escape.physical_keycode=KEY_ESCAPE;escape.pressed=true;Input.parse_input_event(escape);await process_frame
		escape=InputEventKey.new();escape.physical_keycode=KEY_ESCAPE;escape.pressed=false;Input.parse_input_event(escape);await process_frame
		check(title.capture.is_empty() and title.settings_open and title.settings_page=="Controls","Escape cancels capture, not Settings")
		await activate(title.options.get_node("Back"));portrait(title,"Title after Settings")
		await activate(title.options.get_node("Extras"));portrait(title,"Extras");layout(title,"Extras")
		check(title.options.get_node("OptionalCorePractice").has_focus(),"Learn to Fly is initial Extras focus")
		await activate(title.options.get_node("OptionalCorePractice"));await process_frame;await process_frame
		var briefing:=current_scene
		check(briefing!=title and briefing.options.has_node("LearnRulesInPractice"),"Actual practice briefing reached")
		check(briefing.panel.has_node("PrivateConsoleBackdrop"),"Practice briefing uses Ceramic frame")
		layout(briefing,"Practice briefing")
		await activate(briefing.options.get_node("LearnRulesInPractice"));await process_frame;await process_frame
		var practice:=current_scene
		check(practice!=briefing and practice.is_core_practice(),"Actual Core practice unchanged")
		var coach:=practice.get_node("PracticeCoach")
		check(not "Physical" in coach._label.text and "A" in coach._label.text and "D" in coach._label.text,"Actual practice instructions show real friendly bindings")
		check(Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(coach._panel.get_global_rect()),"Practice prompt fits viewport")
		var nav:=practice.get_node("Navigation")
		nav._pause();await process_frame;await process_frame
		check(nav.panel.has_node("PrivateConsoleBackdrop") and nav.options.has_node("Resume"),"Pause panel shares frame and Resume action")
		portrait(nav,"Pause");layout(nav,"Pause")
		await activate(nav.options.get_node("Resume"))
		check(not paused and not nav.panel.visible,"Actual resume unpauses")
		nav._pause();await process_frame;await process_frame
		await activate(nav.options.get_node("BackToPracticeBriefing"));await process_frame;await process_frame
		await activate(current_scene.options.get_node("SkipPractice"));await process_frame;await process_frame
		check(current_scene.options.has_node("OptionalCorePractice"),"Skip returns to Extras")
		check(current_scene.options.get_node("OptionalCorePractice").has_focus(),"Return preserves exact focus")
		check(store.profile==bank,"Practice/menu do not bank career")
		print("IDENTITY scale=",scale," checks=",checks," failures=",failures)
		current_scene.queue_free();await process_frame;await process_frame
	live.profile=saved
	store.free()
	print("IDENTITY checks=",checks," failures=",failures)
	quit(int(failures>0))
