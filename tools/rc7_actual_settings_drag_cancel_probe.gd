extends "rc7_actual_practice_pause_return_probe.gd"
## Real pointer-held Audio preview interrupted by native keyboard/controller
## navigation. No direct signals, setting edits or preview-bus mocks.
func audio_facts()->Array:
	var out:Array=[]
	for name in ["Effects","Warning Signals"]:
		var i:=AudioServer.get_bus_index(name)
		out.append([AudioServer.get_bus_volume_db(i),AudioServer.is_bus_mute(i)])
	return out
func move_slider(slider:HSlider,fraction:float,down:bool)->Vector2:
	var point:=slider.get_viewport().get_screen_transform()*slider.get_global_transform_with_canvas()*Vector2(slider.size.x*fraction,slider.size.y/2)
	var motion:=InputEventMouseMotion.new();motion.position=point;motion.global_position=point;motion.button_mask=MOUSE_BUTTON_MASK_LEFT if not down else 0
	Input.parse_input_event(motion);await process_frame
	if down:
		var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=point;e.global_position=point;e.pressed=true
		Input.parse_input_event(e);await process_frame
	await frames()
	return point
func mouse_release(point:Vector2)->void:
	var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=point;e.global_position=point;e.pressed=false
	Input.parse_input_event(e);await frames()
func drag_cancel(nav:Node,controller:bool,tag:String)->void:
	var live:=root.get_node("LocalProfile")
	await action(nav.options.find_child("OptionsPageAudio",true,false),1 if controller else 0)
	var effects:=nav.options.find_child("Effects",true,false) as HSlider
	var warning:=nav.options.find_child("WarningSignals",true,false) as HSlider
	var follow:=nav.options.find_child("WarningSignalsFollowEffects",true,false) as Button
	var prior:=audio_facts()
	var profile:Dictionary=live.profile.duplicate(true);var bytes:=FileAccess.get_file_as_bytes(live.save_path)
	var linked:bool=not profile.settings.has("Warning Signals")
	nav._menu_scroll.ensure_control_visible(effects);await frames()
	var held_point:=await move_slider(effects,0.65,true)
	held_point=await move_slider(effects,0.22,false)
	var preview:=audio_facts()
	check(effects.value<40 and not is_equal_approx(preview[0][0],prior[0][0]) and live.profile==profile and FileAccess.get_file_as_bytes(live.save_path)==bytes,"Actual held pointer previews Effects without saving "+tag)
	check((warning.value==effects.value and preview[0]==preview[1] and follow.text=="Following Effects") if linked else (warning.value==profile.settings["Warning Signals"] and preview[1]==prior[1] and follow.text=="Follow Effects"),"Actual held preview preserves warning linkage truth "+tag)
	var ref:WeakRef=weakref(effects)
	if controller:await joy(JOY_BUTTON_B)
	else:await key(KEY_ESCAPE)
	await frames()
	check(ref.get_ref()==null and not nav.settings_open and audio_facts()==prior and live.profile==profile and FileAccess.get_file_as_bytes(live.save_path)==bytes,"Native cancel while pointer held restores committed audio and retires preview "+tag)
	await mouse_release(held_point)
	check(audio_facts()==prior and live.profile==profile and FileAccess.get_file_as_bytes(live.save_path)==bytes,"Late physical release cannot commit retired preview "+tag)
	check(nav.options.get_node("Settings").has_focus(),"Actual Settings opener focus returned "+tag)
	await action(nav.options.get_node("Settings"),0 if controller else 1)
	await action(nav.options.find_child("OptionsPageAudio",true,false),0)
	effects=nav.options.find_child("Effects",true,false)
	warning=nav.options.find_child("WarningSignals",true,false)
	follow=nav.options.find_child("WarningSignalsFollowEffects",true,false)
	check(effects.value==profile.settings["Effects"] and warning.value==(effects.value if linked else profile.settings["Warning Signals"]) and follow.text==("Following Effects" if linked else "Follow Effects") and audio_facts()==prior,"Reopened actual Audio reflects only committed values "+tag)
	await action(nav.options.get_node("Back"),1 if controller else 0)
func inspect(scale:int,kind:int)->void:
	var live:=root.get_node("LocalProfile")
	var profile:Dictionary=live.profile.duplicate(true)
	var career:Dictionary=store.profile.duplicate(true)
	var access:=root.get_node("Access")
	var fixture:Dictionary=profile.settings.duplicate(true);fixture["Effects"]=70
	if kind%2==0:fixture.erase("Warning Signals")
	else:fixture["Warning Signals"]=55
	check(access.save(fixture),"Isolated exact audio linkage settings")
	Route.open_normal_title(self,store);await scene_changed;await frames()
	var menu:=current_scene
	await action(menu.options.get_node("Settings"),kind)
	await drag_cancel(menu,kind%2==1,"title/%d"%scale)
	await action(menu.options.get_node("Extras"),kind)
	await action(menu.options.get_node("OptionalCorePractice"),(kind+1)%3)
	var briefing:=current_scene
	await action(briefing.options.get_node("LearnRulesInPractice"),kind)
	var scene:=current_scene
	check(scene.has_method("is_core_practice") and scene.is_core_practice(),"Actual Learn launches real practice")
	if not scene.has_method("is_core_practice"):return
	await quiet(scene)
	var coach:=scene.get_node("PracticeCoach") as Coach
	await held(KEY_A,true);step(scene,24);await held(KEY_A,false);await frames()
	check(coach.lesson==Coach.Lesson.AIM,"Physical lesson movement progressed before paused settings")
	var nav:=scene.get_node("Navigation")
	await key(KEY_ESCAPE);await frames()
	var frozen:=freeze(scene,coach)
	await action(nav.options.get_node("Settings"),kind)
	await drag_cancel(nav,kind%2==0,"practice/%d"%scale)
	check(paused and nav.panel.visible and freeze(scene,coach)==frozen and store.profile==career,"Actual preview cancellation preserves entire practice state")
	await action(nav.options.get_node("Resume"),kind)
	check(not paused and freeze(scene,coach)==frozen,"Resume preserves practice proof and clock")
	await key(KEY_ESCAPE);await frames()
	await action(nav.options.get_node("BackToPracticeBriefing"),kind)
	briefing=current_scene
	await action(briefing.options.get_node("SkipPractice"),(kind+1)%3)
	menu=current_scene
	check(access.save(profile.settings),"Restore isolated settings")
	check(live.profile==profile and store.profile==career,"Both real contexts preserve records and restore settings")
	print("ACTUAL SETTINGS DRAG CANCEL scale=",scale," checks=",checks," linked=",kind%2==0)
	await quiet_title(menu);cases+=1
