extends "rc7_campaign_tabs_smoke.gd"
## Actual captured pointer events with no supported button identity must not erase the
## previous physical mapping or write a sanitized no-op as a success.
func frames()->void:
	await process_frame;await process_frame;await process_frame;await process_frame
func bindings_snapshot(access:Node)->Dictionary:
	var snapshot:Dictionary={}
	for action:String in access.ACTIONS:
		var names:PackedStringArray=[]
		for input:InputEvent in InputMap.action_get_events(action):names.append(input.as_text())
		snapshot[action]=names
	return snapshot
func retire_menu(menu:Node)->void:
	var witness:WeakRef=weakref(menu)
	var players:=menu.find_children("*","AudioStreamPlayer",true,false)
	for player in players:player.stop()
	await frames();OS.delay_msec(75);await frames()
	for player in players:player.stream=null
	players.clear();menu.queue_free();await frames()
	check(witness.get_ref()==null,"Actual completed menu retires")
func raw_mouse(code:MouseButton)->void:
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.button_index=code;e.position=root.get_screen_transform()*Vector2(360,480);e.global_position=e.position;e.pressed=down
		Input.parse_input_event(e);await frames()
func verify()->void:
	if not Scope.cyclic_active():quit(2);return
	store=Store.new();store.save_path=Scope.campaign_path()
	for k in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(k,true)
	store.profile=store.fresh_profile()
	var career:Dictionary=store.profile.duplicate(true)
	var live:=root.get_node("LocalProfile");var access:=root.get_node("Access")
	var original:Dictionary=live.profile.settings.duplicate(true)
	var scales:=[100,125,150,175]
	var sizes:=[Vector2i(540,720),Vector2i(1280,720),Vector2i(1024,768),Vector2i(1920,1080)]
	var cases:=0
	for i in scales.size():
		root.size=sizes[i];await frames()
		for code:MouseButton in [10 as MouseButton,11 as MouseButton]:
			var tag:="%d/%d"%[scales[i],code]
			var fixture:=original.duplicate(true);fixture["UI scale"]=scales[i]
			fixture["secondary_fire"]={"key":KEY_Z,"mouse":MOUSE_BUTTON_XBUTTON1}
			check(access.save(fixture),"Save actual preexisting alternate binding "+tag)
			var saved:Dictionary=live.profile.duplicate(true);var bytes:=FileAccess.get_file_as_bytes(live.save_path);var inputs:=bindings_snapshot(access)
			Route.open_normal_title(self,store);await scene_changed;await frames()
			var menu:=current_scene
			await click(menu.options.get_node("Settings"))
			await keyboard_activate(menu.options.get_node("OptionsPages/OptionsPageControls"))
			var binding:=menu.options.find_child("BindingSecondaryFire",true,false) as Button
			var scroll:ScrollContainer=menu._menu_scroll
			scroll.ensure_control_visible(binding);await frames()
			await joy_activate(binding)
			check(menu.capture=="secondary_fire" and binding.has_focus(),"Actual capture focused "+tag)
			await raw_mouse(code)
			var retained:bool=menu.capture=="secondary_fire"
			var preserved:bool=live.profile==saved and FileAccess.get_file_as_bytes(live.save_path)==bytes and bindings_snapshot(access)==inputs
			var feedback:bool=menu.message.visible and "recognized" in menu.message.text.to_lower() and scroll.get_global_rect().encloses(menu.message.get_global_rect())
			print("UNRECOGNIZED POINTER ",tag," capture_retained=",retained," preserved=",preserved," feedback=",feedback," saved=",live.profile.settings.get("secondary_fire"))
			check(retained,"Unrecognized actual input must leave capture retryable "+tag)
			check(preserved,"Unknown pointer button never replaces exact previously saved keyboard/mouse mapping "+tag)
			check(feedback,"Actual unrecognized input has visible correction feedback "+tag)
			check(store.profile==career,"Capture failure never changes career "+tag)
			# An admitted subsequent key is still usable in the actual capture.
			# On the failing predecessor re-enter the capture independently,
			# without rewriting baseline results or input state.
			if not retained:
				binding=menu.options.find_child("BindingSecondaryFire",true,false) as Button
				scroll=menu._menu_scroll;scroll.ensure_control_visible(binding);await frames()
				binding.grab_focus();await frames();await joy(JOY_BUTTON_A)
			await raw_mouse(MOUSE_BUTTON_XBUTTON2)
			check(menu.capture.is_empty() and live.profile.settings.get("secondary_fire",{})=={"key":KEY_Z,"mouse":MOUSE_BUTTON_XBUTTON2} and live._read_valid(live.save_path).settings==live.profile.settings,"Actual recognized retry still saves correct mapping "+tag)
			check(menu.options.find_child("BindingSecondaryFire",true,false).has_focus() and store.profile==career,"Recognized retry restores focus/no career mutation "+tag)
			await retire_menu(menu)
			cases+=1
	check(access.save(original),"Restore isolated original settings")
	check(cases==8 and store.profile==career,"Complete independent actual unknown-input matrix")
	store.free();await frames()
	print("UNRECOGNIZED POINTER RECOVERY cases=",cases," checks=",checks," failures=",failures)
	quit(int(failures!=0))
