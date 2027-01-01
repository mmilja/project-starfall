extends "rc7_campaign_tabs_smoke.gd"
## Real mode launch, actual Pause Controls capture, save failure, conflict,
## pointer capture/cancel and resumed verified actions. No direct signals.
const MODE_IDS:=["normal","expert","bullet_campaign","expert_bullet_campaign"]
const OPENER_IDS:=["StartNormalRouteQualification","ExpertCampaign","BulletHellCampaign","ExpertBulletHellCampaign"]
var cases:=0
func frames()->void:
	await process_frame;await process_frame;await process_frame;await process_frame
func action(button:Button,controller:bool)->void:
	if controller:await joy_activate(button)
	else:await keyboard_activate(button)
	await frames()
func held_key(code:Key,down:bool)->void:
	var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=down
	Input.parse_input_event(e);await process_frame
func pointer_button(button:MouseButton,down:bool)->void:
	var e:=InputEventMouseButton.new();e.button_index=button;e.pressed=down
	e.position=root.get_screen_transform()*Vector2(360,650);e.global_position=e.position
	Input.parse_input_event(e);await process_frame
func quiet(scene:Node)->void:
	scene.set_physics_process(false);scene._ship.set_physics_process(false)
	var players:=scene.find_children("*","AudioStreamPlayer",true,false)+scene.find_children("*","AudioStreamPlayer2D",true,false)
	for p in players:p.stop()
	await frames();OS.delay_msec(75);await frames()
	for p in players:p.stream=null
func freeze(scene:Node)->Array:
	return [scene.run.elapsed_time,scene.run.primary_tier,scene.run.missile_charges,scene.run.passive_shields,scene.run.score,scene.run.core_unshielded_contacts,scene._cannon.pulses.size(),scene._missiles.size(),scene._ship.position]
func focus_binding(nav:Node,id:String,controller:bool,pointer:=false)->void:
	var binding:=nav.options.find_child("Binding"+id.to_pascal_case(),true,false) as Button
	nav._menu_scroll.ensure_control_visible(binding);await frames()
	check(nav._menu_scroll.get_global_rect().grow(1.0).encloses(binding.get_global_rect()),"Actual visible binding "+id)
	if pointer:await click(binding)
	else:await action(binding,controller)
	check(nav.capture==id and paused and nav.settings_open and nav.message.visible and nav.options.get_node("Back").text=="Cancel binding","Actual paused capture state "+id)
func feedback_visible(nav:Node)->bool:
	return nav.message.visible and nav._menu_scroll.get_global_rect().grow(1.0).encloses(nav.message.get_global_rect())
func inspect(index:int,scale:int,controller:bool)->void:
	var title:=await title_for()
	await action(title.campaign_tabs_control().get_node("CampaignTab"+MODE_IDS[index].to_pascal_case()),controller)
	await action(title.options.get_node(OPENER_IDS[index]),controller)
	var shell:Node=current_scene if index==0 else title.get_node_or_null("ExpertJourneyBriefing" if index==1 else "FullBulletBriefing")
	check(is_instance_valid(shell),"Actual mode Hangar entered")
	if not is_instance_valid(shell):return
	var launch:=shell.find_child("LaunchLiveRoute" if index==0 else ("LaunchExpertStage" if index==1 else "LaunchFullBulletStage"),true,false) as Button
	var career:Dictionary=store.profile.duplicate(true)
	var live:=root.get_node("LocalProfile")
	var profile:Dictionary=live.profile.duplicate(true)
	var bytes:=FileAccess.get_file_as_bytes(live.save_path)
	var access:=root.get_node("Access")
	await action(launch,controller)
	var scene:=current_scene
	var tag:="%d/%s"%[scale,MODE_IDS[index]]
	check(scene!=null and scene.has_method("_show_results") and scene.sector_id=="orbital_defense","Actual live Orbital sortie entry "+tag)
	if scene==null or not scene.has_method("_show_results"):return
	await quiet(scene)
	var nav:=scene.get_node("Navigation")
	var primary:StringName=scene.control_action(&"primary_fire")
	var secondary:StringName=scene.control_action(&"secondary_fire")
	var initial_primary:String=access.binding_label(primary)
	var initial_secondary:String=access.binding_label(secondary)
	await key(KEY_ESCAPE)
	check(paused and nav.panel.visible and nav.options.get_node("Resume").has_focus(),"Actual Pause opens "+tag)
	var before:=freeze(scene)
	await action(nav.options.get_node("Settings"),controller)
	await action(nav.options.find_child("OptionsPageControls",true,false),not controller)
	await focus_binding(nav,"primary_fire",controller)
	# Use an actual blocked isolated save path for one valid physical input.
	var path:String=live.save_path
	live.save_path="user://nonexistent-cycle09-binding-path/settings.save"
	await key(KEY_J);await frames()
	live.save_path=path
	check(nav.capture=="primary_fire" and nav.message.text=="Save failed. Try again." and feedback_visible(nav),"Actual failed save leaves visible retryable capture "+tag)
	check(live.profile==profile and FileAccess.get_file_as_bytes(path)==bytes and access.binding_label(primary)==initial_primary and freeze(scene)==before and store.profile==career,"Failed capture cannot mutate actual mappings or paused run "+tag)
	await key(KEY_J);await frames()
	var binding:=nav.options.find_child("BindingPrimaryFire",true,false) as Button
	print("ACTUAL PRIMARY RETRY RECT ",tag," focus=",binding.has_focus()," capture=",nav.capture," text=",binding.text," alias=",access.binding_label(primary)," rect=",binding.get_global_rect()," area=",nav._menu_scroll.get_global_rect()," scroll=",nav._menu_scroll.scroll_vertical)
	check(nav.capture.is_empty() and binding.has_focus() and nav._menu_scroll.get_global_rect().grow(1.0).encloses(binding.get_global_rect()) and binding.text==access.binding_label(primary) and int(live.profile.settings.get("primary_fire",{}).get("key",0))==KEY_J,"Actual valid Primary retry updates alias and visible binding focus "+tag)
	var persisted:Dictionary=live.profile.duplicate(true)
	var persisted_bytes:=FileAccess.get_file_as_bytes(path)
	await focus_binding(nav,"secondary_fire",not controller,true)
	await key(KEY_J);await frames()
	check(nav.capture=="secondary_fire" and nav.message.text=="Already used by Primary weapon. Choose another input." and feedback_visible(nav),"Actual conflicting capture points at current Primary "+tag)
	check(live.profile==persisted and FileAccess.get_file_as_bytes(path)==persisted_bytes and access.binding_label(secondary)==initial_secondary and freeze(scene)==before,"Conflict cannot mutate mapping or paused run "+tag)
	await joy(JOY_BUTTON_B);await frames()
	binding=nav.options.find_child("BindingSecondaryFire",true,false) as Button
	check(nav.capture.is_empty() and binding.has_focus() and nav.options.get_node("Back").text=="Back" and live.profile==persisted,"Actual controller cancellation restores same binding "+tag)
	await focus_binding(nav,"secondary_fire",controller)
	await pointer_button(MOUSE_BUTTON_XBUTTON2,true);await pointer_button(MOUSE_BUTTON_XBUTTON2,false);await frames()
	binding=nav.options.find_child("BindingSecondaryFire",true,false) as Button
	check(nav.capture.is_empty() and binding.has_focus() and binding.text==access.binding_label(secondary) and int(live.profile.settings.get("secondary_fire",{}).get("mouse",0))==MOUSE_BUTTON_XBUTTON2,"Actual pointer binding updates secondary alias and focus "+tag)
	await focus_binding(nav,"drill_pause",not controller)
	await key(KEY_P);await frames()
	binding=nav.options.find_child("BindingDrillPause",true,false) as Button
	check(nav.capture.is_empty() and binding.has_focus() and binding.text==access.binding_label(&"drill_pause") and int(live.profile.settings.get("drill_pause",{}).get("key",0))==KEY_P and paused,"Captured Pause key cannot resume on capture/release "+tag)
	var expected:Dictionary=profile.duplicate(true)
	expected.settings["primary_fire"]={"key":KEY_J}
	expected.settings["secondary_fire"]={"mouse":MOUSE_BUTTON_XBUTTON2}
	expected.settings["drill_pause"]={"key":KEY_P}
	check(live.profile==expected and store.profile==career and freeze(scene)==before,"Only three intended persisted settings changed, paused run untouched "+tag)
	await joy(JOY_BUTTON_B);await frames()
	var resume_hint:Label
	for child in nav.options.get_children():
		if child is Label and child.text.begins_with("Pause / resume:"):resume_hint=child;break
	check(paused and nav.panel.visible and not nav.settings_open and nav.options.get_node("Settings").has_focus() and resume_hint!=null and resume_hint.text=="Pause / resume: "+access.binding_label(&"drill_pause") and resume_hint.tooltip_text==scene.core_control_hint(),"Actual pause hint refreshes both bindings and Settings focus "+tag)
	await key(KEY_P);await frames()
	check(not paused and not nav.panel.visible and freeze(scene)==before and not scene._cannon.fire_held(),"Actual new Pause resumes without firing or resource use "+tag)
	await key(KEY_ESCAPE);await frames()
	check(not paused,"Old Pause no longer pauses active flight "+tag)
	await held_key(KEY_SPACE,true)
	check(not Input.is_action_pressed(primary) and not scene._cannon.fire_held(),"Replaced Primary key cannot fire "+tag)
	await held_key(KEY_SPACE,false)
	await held_key(KEY_J,true)
	check(Input.is_action_pressed(primary) and scene._cannon.fire_held(),"Actual new Primary Hold reaches admitted current alias "+tag)
	await held_key(KEY_J,false)
	check(not scene._cannon.fire_held(),"Actual Primary release stops Hold "+tag)
	var charges:int=scene.run.missile_charges
	await pointer_button(MOUSE_BUTTON_RIGHT,true);await pointer_button(MOUSE_BUTTON_RIGHT,false)
	check(scene.run.missile_charges==charges,"Replaced secondary pointer does not spend charge "+tag)
	await pointer_button(MOUSE_BUTTON_XBUTTON2,true);await pointer_button(MOUSE_BUTTON_XBUTTON2,false)
	check(scene.run.missile_charges==charges-1,"Actual new secondary pointer spends exactly one charge "+tag)
	await key(KEY_P);await frames()
	check(paused and nav.panel.visible and nav.options.get_node("Resume").has_focus(),"New Pause works again from actual flight "+tag)
	check(scene.run.elapsed_time==before[0] and scene.run.score==before[4] and store.profile==career,"No unrelated time/score/progression changes "+tag)
	check(access.save(profile.settings),"Restore isolated original settings before exit")
	var back:Button
	for child in nav.options.get_children():
		if child is Button and child.text=="Back to Campaign":back=child;break
	var witness:WeakRef=weakref(scene)
	await action(back,not controller)
	var returned:=current_scene
	check(not paused and witness.get_ref()==null and returned.options.get_node(OPENER_IDS[index]).has_focus() and not InputMap.has_action(primary) and not InputMap.has_action(secondary),"Actual pause Back retires old sortie aliases and restores original campaign focus "+tag)
	print("ACTUAL PAUSED REBIND ",tag," checks=",checks," profile=",store.profile==career)
	await quiet_title(returned)
	cases+=1
func quiet_title(scene:Node)->void:
	var players:=scene.find_children("*","AudioStreamPlayer",true,false)
	for p in players:p.stop()
	await frames();OS.delay_msec(75);await frames()
	for p in players:p.stream=null
	players.clear();scene.queue_free();await frames()
func verify()->void:
	if not Scope.cyclic_active():quit(2);return
	store=Store.new();store.save_path=Scope.campaign_path()
	for k in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(k,true)
	var history:Dictionary=store._read_valid(OS.get_environment("PERF_FIXTURE"))
	if history.is_empty():quit(2);return
	store.profile=history.duplicate(true)
	var live:=root.get_node("LocalProfile")
	var original:Dictionary=live.profile.settings.duplicate(true)
	var scales:=[100,125,150,175];var sizes:=[Vector2i(540,720),Vector2i(1280,720),Vector2i(1024,768),Vector2i(1920,1080)]
	for i in scales.size():
		root.size=sizes[i];await frames()
		var fixture:=original.duplicate(true);fixture["UI scale"]=scales[i];fixture["Primary fire mode"]="Hold"
		for k in ["primary_fire","secondary_fire","drill_pause"]:fixture.erase(k)
		check(root.get_node("Access").save(fixture),"Isolated scale and default controls fixture saved")
		for index in [i,(i+2)%4]:await inspect(index,scales[i],(i+index)%2==1)
	check(root.get_node("Access").save(original),"Restore isolated original settings")
	check(cases==8 and store.profile==history,"Complete matrix; permanent history preserved")
	store.free();await frames()
	print("ACTUAL PAUSED REBIND RESUME cases=",cases," checks=",checks," failures=",failures)
	quit(int(failures!=0))
