extends "access_smoke.gd"
const Sortie := preload("res://combat/sortie.gd")
const Coach := preload("res://combat/core_practice_coach.gd")
const Scope := preload("res://rc/private_scope.gd")
const BRIEFING := "res://ui/c14_practice_briefing.tscn"
const STEP := 1.0 / 60.0
var scene: Sortie
var coach: Coach

func prompt_geometry(tag:String)->void:
	await process_frame
	await process_frame
	var readout:Control=scene.get_node("Overlay/Hud/Readout")
	var rect:Rect2=coach._panel.get_global_rect()
	var intersected:Array[String]=[]
	for child in readout.get_children():
		if child is Control and child.is_visible_in_tree() and rect.intersects(child.get_global_rect()):
			intersected.append(String(child.name))
	check(intersected.is_empty(),"Practice coach independent of live HUD rows "+tag+": "+str(intersected))
	check(Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(rect),"Practice coach remains in view "+tag)
	var opener:=scene.get_node("Navigation").opener as Button
	var pause_rect:=opener.get_global_rect()
	check(not opener.visible or not rect.intersects(pause_rect),"Practice coach avoids actual Pause control "+tag)
	print("PRACTICE PAUSE GEOMETRY ",tag," coach=",rect," pause=",pause_rect," overlap=",rect.intersects(pause_rect))
	if is_instance_valid(coach._emitter) and coach._emitter.active:
		var top:float=coach._emitter.origin.y-15.0-coach.Emitter.SHIELD_RADIUS
		check(rect.end.y<top,"Practice coach stays clear of actual shielded emitter "+tag)
	print("PRACTICE GEOMETRY ",tag," scale=",root.get_node("LocalProfile").profile.settings.get("UI scale",100)," coach=",rect," overlaps=",intersected)
	var folder:=OS.get_environment("RC7_UI_CAPTURE_DIR")
	if not folder.is_empty() and DisplayServer.get_name()!="headless" and tag in ["steer","shield_absorb","conflict_primary_fire","conflict_secondary_fire"]:
		await RenderingServer.frame_post_draw
		var image:=root.get_texture().get_image()
		check(image!=null and not image.is_empty(),"Native practice capture image "+tag)
		if image!=null and not image.is_empty():
			var name:="practice-coach-steer-175" if tag=="steer" else ("practice-coach-shield-feedback-175" if tag=="shield_absorb" else "practice-coach-"+tag+"-175")
			check(image.save_png(folder.path_join(name+".png"))==OK,"Native practice capture saved "+tag)


func pause_pointer_check(tag:String)->void:
	var nav:=scene.get_node("Navigation")
	await process_frame
	var point:Vector2=root.get_screen_transform()*nav.opener.get_global_transform_with_canvas()*(nav.opener.size*0.5)
	var mouse:=InputEventMouseMotion.new();mouse.position=point;mouse.global_position=point
	Input.parse_input_event(mouse);await process_frame
	var before_time:=scene.run.elapsed_time
	var before_pulses:=scene._cannon.pulses.size()
	var button:=InputEventMouseButton.new();button.button_index=MOUSE_BUTTON_LEFT;button.position=point;button.global_position=point;button.pressed=true
	Input.parse_input_event(button);await process_frame
	check(paused and nav.panel.visible and not nav.opener.visible,"Actual pointer Pause activates on press "+tag)
	# If admission failed, allow the same six live ticks as a held input.
	if not paused:steps(6)
	else:
		for i in 6:await process_frame
	check(scene.run.elapsed_time==before_time and scene._cannon.pulses.size()==before_pulses,"Pause press cannot advance live time or emit shots "+tag)
	check(is_equal_approx(scene._ship._mouse_target,scene._ship._distance),"Pause drops active pointer target "+tag)
	button=InputEventMouseButton.new();button.button_index=MOUSE_BUTTON_LEFT;button.position=point;button.global_position=point;button.pressed=false
	Input.parse_input_event(button);await process_frame;await process_frame
	check(paused and nav.panel.visible,"Pointer release does not activate a pause-menu item "+tag)
	key(KEY_ESCAPE);await process_frame;await process_frame
	check(not paused and not scene._cannon.fire_held(),"Actual Escape resumes with released primary control "+tag)
	print("PRACTICE PAUSE POINTER ",tag," paused_on_press=true")

func conflict_guidance(action:StringName,banked:Dictionary)->void:
	var store:=root.get_node("LocalProfile")
	var access:=root.get_node("Access")
	var nav:=scene.get_node("Navigation")
	var before:=[coach.lesson,coach.proof.duplicate(true),scene.run.elapsed_time,scene.run.primary_tier,scene.run.missile_charges,scene.run.passive_shields,scene.run.score]
	var legacy:Dictionary=banked.settings.duplicate(true)
	legacy.erase("primary_fire")
	legacy["secondary_fire"]={"key":KEY_SPACE,"mouse":MOUSE_BUTTON_LEFT}
	if action==&"secondary_fire":legacy["primary_fire"]=legacy.secondary_fire.duplicate(true)
	nav._pause()
	check(access.save(legacy),"Actual validated legacy conflicting firing settings")
	nav._resume();await process_frame;await process_frame
	var alias:StringName=scene.control_action(action)
	check(scene._core_bindings.conflict and InputMap.action_get_events(alias).is_empty() and access.binding_label(alias)=="Unbound","Actual legacy resolver leaves " + String(action) + " unbound")
	var word:="Primary" if action==&"primary_fire" else "Secondary"
	print("PRACTICE CONFLICT ",action," prompt=",coach._label.text)
	check("unbound" in coach._label.text.to_lower() and "Pause" in coach._label.text and "Settings" in coach._label.text and "Controls" in coach._label.text and word in coach._label.text,"Actual practice offers recovery from unbound "+word)
	await prompt_geometry("conflict_"+String(action))
	key(KEY_ESCAPE);await process_frame;await process_frame
	check(paused and nav.panel.visible,"Actual Escape opens practice pause for conflict")
	activate("Settings",true);await process_frame;await process_frame
	activate("Controls",true);await process_frame;await process_frame
	var binding:=nav.options.find_child("Binding"+String(action).to_pascal_case(),true,false) as Button
	check(binding!=null and binding.text=="Unbound","Actual Controls reports unbound action")
	if binding==null:return
	binding.grab_focus();await process_frame;key(KEY_ENTER);await process_frame
	check(nav.capture==String(action),"Actual focused Enter starts conflict binding capture")
	var new_key:Key=KEY_Z if action==&"primary_fire" else KEY_X
	key(new_key);await process_frame;await process_frame
	check(nav.capture.is_empty() and store.profile.settings.get(action,{}).get("key",0)==new_key,"Actual keyboard capture saves new nonconflicting key")
	key(KEY_ESCAPE);await process_frame;await process_frame
	key(KEY_ESCAPE);await process_frame;await process_frame
	check(not paused and access.binding_label(alias)!="Unbound" and access.binding_label(alias) in coach._label.text,"Actual resume refreshes repaired lesson without restart")
	check([coach.lesson,coach.proof,scene.run.elapsed_time,scene.run.primary_tier,scene.run.missile_charges,scene.run.passive_shields,scene.run.score]==before,"Recovery guidance and binding capture preserve flight state")
	if action==&"primary_fire":
		key_event(new_key,true);check(Input.is_action_pressed(alias),"Actual remapped primary input reaches existing action");key_event(new_key,false)
		key(KEY_ESCAPE);await process_frame;check(access.save(banked.settings),"Restore exact primary conflict fixture");key(KEY_ESCAPE);await process_frame;await process_frame

func wheel_primary_gesture()->void:
	for down in [true,false]:
		var event:=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_WHEEL_DOWN
		event.pressed=down
		event.factor=1.0
		Input.parse_input_event(event);Input.flush_buffered_events()

func wheel_primary_guidance(banked:Dictionary)->void:
	var store:=root.get_node("LocalProfile")
	var access:=root.get_node("Access")
	var nav:=scene.get_node("Navigation")
	var before:=[coach.lesson,coach.proof.duplicate(true),scene.run.elapsed_time,scene.run.primary_tier,scene.run.missile_charges,scene.run.passive_shields,scene.run.score]
	nav._pause();nav._settings("Controls");await process_frame
	var binding:=nav.options.find_child("BindingPrimaryFire",true,false) as Button
	binding.grab_focus();await process_frame;key(KEY_ENTER);await process_frame
	check(nav.capture=="primary_fire","Actual focused Primary capture")
	wheel_primary_gesture();await process_frame;await process_frame
	var alias:StringName=scene.control_action(&"primary_fire")
	var label:String=access.binding_label(alias)
	check(nav.capture.is_empty() and store.profile.settings.get("primary_fire",{}).get("mouse",0)==MOUSE_BUTTON_WHEEL_DOWN and "Mouse wheel down" in label,"Actual permitted Primary wheel capture retained")
	binding=nav.options.find_child("BindingPrimaryFire",true,false) as Button
	var honest_controls:bool="Wheel turns firing on/off in Toggle. Hold needs a held key or button." in binding.accessibility_description and "Wheel turns firing on/off in Toggle. Hold needs a held key or button." in binding.tooltip_text
	check(honest_controls,"Actual Controls distinguishes discrete wheel and held input")
	nav._menu(true);nav._resume();await process_frame
	check(not scene._cannon.toggle_mode_enabled(),"Actual Hold remains selected")
	var held_guidance:bool="Hold" in coach._label.text and "Mouse wheel" not in coach._label.text and "Space" in coach._label.text
	check(held_guidance,"Actual Hold lesson names held key not wheel")
	wheel_primary_gesture();await process_frame
	check(not scene._cannon.fire_held(),"Real wheel gesture is not a sustained Hold")
	key_event(KEY_SPACE,true);check(scene._cannon.fire_held(),"Actual Space remains a held firing input");key_event(KEY_SPACE,false)
	nav._pause();nav._settings("Controls");await process_frame
	var mode:=nav.options.find_child("PrimaryFireMode",true,false) as OptionButton
	mode.get_popup().index_pressed.emit(1)
	nav._menu(true);nav._resume();await process_frame
	check(scene._cannon.toggle_mode_enabled() and "Mouse wheel down" in coach._label.text and "start / stop" in coach._label.text,"Actual Toggle continues to name wheel")
	wheel_primary_gesture();await process_frame
	check(scene._cannon.fire_held(),"Real Primary wheel starts Toggle")
	wheel_primary_gesture();await process_frame
	check(not scene._cannon.fire_held(),"Real Primary wheel stops Toggle")
	nav._pause()
	check(access.save(banked.settings),"Restore exact original binding and Hold")
	nav._resume();await process_frame;await process_frame
	check([coach.lesson,coach.proof,scene.run.elapsed_time,scene.run.primary_tier,scene.run.missile_charges,scene.run.passive_shields,scene.run.score]==before and store.profile==banked,"Wheel guidance exercise preserves actual flight state and profile")
	print("C19 PRIMARY WHEEL controls=",honest_controls," hold=",held_guidance)

func capture_steering_wheel(action:String,index:MouseButton)->void:
	var nav:=scene.get_node("Navigation")
	var control:=nav.options.find_child("Binding"+action.to_pascal_case(),true,false) as Button
	control.grab_focus();await process_frame;key(KEY_ENTER);await process_frame
	check(nav.capture==action,"Actual focused steering capture "+action)
	for down in [true,false]:
		var event:=InputEventMouseButton.new()
		event.button_index=index;event.pressed=down;event.factor=1.0
		Input.parse_input_event(event);Input.flush_buffered_events()
	await process_frame;await process_frame
	check(nav.capture.is_empty() and root.get_node("LocalProfile").profile.settings.get(action,{}).get("mouse",0)==index,"Actual permitted steering wheel mapping retained "+action)

func steering_guidance(banked:Dictionary)->void:
	var store:=root.get_node("LocalProfile")
	var access:=root.get_node("Access")
	var nav:=scene.get_node("Navigation")
	var before:=[coach.lesson,coach.proof.duplicate(true),scene.run.primary_tier,scene.run.missile_charges,scene.run.passive_shields,scene.run.score]
	nav._pause();nav._settings("Controls");await process_frame
	await capture_steering_wheel("steer_left",MOUSE_BUTTON_WHEEL_DOWN)
	await capture_steering_wheel("steer_right",MOUSE_BUTTON_WHEEL_UP)
	var controls_ok:=true
	for direction in ["SteerLeft","SteerRight"]:
		var button:=nav.options.find_child("Binding"+direction,true,false) as Button
		controls_ok=controls_ok and "Steering needs a held key or button." in button.accessibility_description
	check(controls_ok,"Actual Controls distinguishes wheel from held steering")
	nav._menu(true);nav._resume();await process_frame
	var wheel_ok:bool="Mouse wheel" not in coach._label.text and "A" in coach._label.text
	check(wheel_ok,"Actual STEER prompt names only held controls")
	var at:float=scene._ship._distance
	wheel_primary_gesture();await process_frame
	for i in 12:scene._ship._physics_process(STEP)
	check(is_equal_approx(scene._ship._distance,at),"Real isolated wheel gesture does not sustain left steering")
	nav._pause()
	var legacy:Dictionary=banked.settings.duplicate(true)
	legacy["steer_left"]={"key":KEY_Z,"mouse":MOUSE_BUTTON_XBUTTON1}
	legacy["steer_right"]={"key":KEY_Z,"mouse":MOUSE_BUTTON_XBUTTON1}
	check(access.save(legacy),"Actual valid legacy opposing shared bindings")
	nav._settings("Controls");await process_frame
	var left:=nav.options.find_child("BindingSteerLeft",true,false) as Button
	var right:=nav.options.find_child("BindingSteerRight",true,false) as Button
	var conflict_controls:bool="Shared steering inputs cancel" in left.accessibility_description and "Shared steering inputs cancel" in right.accessibility_description
	check(conflict_controls,"Actual Controls warns of opposing shared binding")
	nav._menu(true);nav._resume();await process_frame
	var conflict_coach:bool="Shared steering inputs cancel" in coach._label.text and "mouse" in coach._label.text and "Controls" in coach._label.text
	check(conflict_coach,"Actual coach identifies impossible shared steering and mouse alternative")
	await prompt_geometry("steer_conflict")
	at=scene._ship._distance
	key_event(KEY_Z,true)
	check(Input.is_action_pressed("steer_left") and Input.is_action_pressed("steer_right"),"Actual held legacy input matches both actions")
	for i in 12:scene._ship._physics_process(STEP)
	check(is_equal_approx(scene._ship._distance,at),"Actual shared input cancels left/right")
	key_event(KEY_Z,false)
	move_mouse(scene._ship.position.x+18.0)
	for i in 2:scene._ship._physics_process(STEP)
	check(not is_equal_approx(scene._ship._distance,at),"Actual mouse steering still works")
	nav._pause()
	check(access.save(banked.settings),"Restore exact steering bindings")
	nav._resume();await process_frame;await process_frame
	check(before==[coach.lesson,coach.proof,scene.run.primary_tier,scene.run.missile_charges,scene.run.passive_shields,scene.run.score] and store.profile==banked,"Steering guidance preserves actual lesson, resources and profile")
	print("C20 STEERING wheel_controls=",controls_ok," wheel_coach=",wheel_ok," conflict_controls=",conflict_controls," conflict_coach=",conflict_coach)

func verify() -> void:
	root.size = Vector2i(540, 720)
	AudioServer.set_bus_mute(0, true)
	var store := root.get_node("LocalProfile")
	store.save_path = "user://c14-practice-%d.save" % OS.get_process_id()
	var profile: Dictionary = store.fresh_profile()
	profile.settings = {"UI scale": 175, "High contrast": true, "Reduced flash": true, "Reduced shake": true}
	profile.sector_records["orbital_defense"] = {"best_score": 440, "wide_best_score": 630}
	profile.owned_modules.append("plasma_spreader")
	profile.equipment.primary = "plasma_spreader"
	check(store.save_profile(profile) == OK and store.load_profile() == OK, "Persist original non-loaner setup")
	var banked: Dictionary = store.profile.duplicate(true)
	var context := root.get_node("LaunchContext")
	change_scene_to_file(BRIEFING)
	await scene_changed
	await process_frame
	check(current_scene.scene_file_path == BRIEFING and not current_scene is Sortie, "Reading internal briefing never launches a sortie")
	activate("Settings", true)
	await process_frame
	check(current_scene.options.has_node("OptionsPages"), "Existing accessible Settings opens from internal briefing")
	activate("Back", true)
	await process_frame
	check(current_scene.scene_file_path == BRIEFING and not context.has_meta(&"core_practice_seen"), "Settings Back does not mark or auto-start")
	activate("Learn rules in practice", true)
	await scene_changed
	scene = current_scene as Sortie
	coach = scene.get_node("PracticeCoach")
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	check(scene.is_core_practice() and scene.run.uses_core_rules() and scene._cannon.module_id == "pulse_cannon" and scene._secondary == "missile_burst",
		"Explicit practice opens guarded true Core with named loaner")
	check(scene.run.passive_shields == 0 and not scene.run.pending_unlocks and scene._terminal == null, "Practice starts with no bonus charges or qualification")
	await process_frame
	check(Rect2(Vector2.ZERO, root.get_visible_rect().size).encloses(coach._panel.get_global_rect()), "Large practice controls inside Classic client")

	if Scope.cyclic_active():await prompt_geometry("steer")
	if Scope.cyclic_active():await steering_guidance(banked)
	key_event(KEY_A, true)
	steps(24, true)
	key_event(KEY_A, false)
	check(coach.lesson == Coach.Lesson.AIM and coach.proof.has(&"moved"), "Actual keyboard flight reaches one lane marker")
	if Scope.cyclic_active():
		var access:=root.get_node("Access")
		var real_binding:String=access.binding_label(scene.control_action(&"primary_fire"))
		check("Hold" in coach._label.text and real_binding in coach._label.text,"Actual Hold lesson names current firing binding")
		var nav:=scene.get_node("Navigation")
		nav._pause();nav._settings("Controls");await process_frame
		var mode:=nav.options.find_child("PrimaryFireMode",true,false) as OptionButton
		mode.get_popup().index_pressed.emit(1)
		nav._menu(true);nav._resume();await process_frame
		check(scene._cannon.toggle_mode_enabled() and "Press" in coach._label.text and "start / stop" in coach._label.text and real_binding in coach._label.text,"Actual Toggle setting refreshes AIM prompt on resume")
		check(Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(coach._panel.get_global_rect()) and coach._panel.mouse_filter==Control.MOUSE_FILTER_IGNORE,"Remapped prompt fits Classic client and stays noninteractive")
		nav._pause();nav._settings("Controls");await process_frame
		mode=nav.options.find_child("PrimaryFireMode",true,false) as OptionButton
		mode.get_popup().index_pressed.emit(0)
		check(access.save(banked.settings),"Restore exact generated original settings")
		nav._menu(true);nav._resume();await process_frame
		check(not scene._cannon.toggle_mode_enabled() and "Hold" in coach._label.text,"Restored Hold setting refreshes actual AIM prompt")
		# Change the actual Accessibility control in the practice pause menu.
		for index in [0,1,2,3]:
			nav._pause();nav._settings("Accessibility");await process_frame
			var chooser:=nav.options.find_child("UIScale",true,false) as OptionButton
			chooser.get_popup().index_pressed.emit(index)
			await process_frame
			nav._menu(true);nav._resume();await process_frame
			check(store.profile.settings.get("UI scale",100)==[100,125,150,175][index],"Actual practice scale change")
			await prompt_geometry("actual_scale_"+str(index))
			await pause_pointer_check("actual_scale_"+str(index))
		check(access.save(banked.settings),"Restore exact scale fixture before lesson proof")



	if Scope.cyclic_active():await wheel_primary_guidance(banked)
	if Scope.cyclic_active():await conflict_guidance(&"primary_fire",banked)
	if Scope.cyclic_active():await prompt_geometry("aim")
	var fire := scene.control_action(&"primary_fire")
	move_mouse(360)
	steps(26, true)
	Input.action_press(fire)
	for _frame in 200:
		if coach.proof.has(&"primary_contacts"):
			break
		if coach._stationary_hit:
			for enemy in scene._waves.live_enemies:
				if enemy.spawn.id == &"moving_drone":
					move_mouse(enemy.position.x)
		steps(1, true)
	Input.action_release(fire)
	check(coach.lesson == Coach.Lesson.SECONDARY and coach._stationary_hit and coach._moving_hit, "Actual primary contacts reach both authored drones")
	if Scope.cyclic_active():await conflict_guidance(&"secondary_fire",banked)
	key(KEY_X)
	steps(1)
	check(coach.lesson == Coach.Lesson.SHIELD and coach.proof.has(&"secondary_spent"), "An actual secondary shot consumes a charge before teaching shield")
	if Scope.cyclic_active():
		key(KEY_ESCAPE);await process_frame;check(root.get_node("Access").save(banked.settings),"Restore exact secondary conflict fixture");key(KEY_ESCAPE);await process_frame;await process_frame
	move_mouse(360)
	steps(36, true)
	check(coach.lesson == Coach.Lesson.ABSORB and scene.run.passive_shields == 1, "Real falling shield pickup collected")
	check(coach._panel.find_children("*", "Button", true, false).is_empty() and coach._panel.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Flight instruction has no click targets")
	if Scope.cyclic_active():await prompt_geometry("shield_pickup")
	steps(50)
	check(coach._emitter.active and coach._emitter.charging and scene._bolts.is_empty(), "Visible shielded emitter warns without a click")
	Input.action_press(fire)
	var blocked := false
	for _frame in 35:
		steps(1)
		blocked = blocked or coach._emitter.blocked_until >= scene.run.elapsed_time
	Input.action_release(fire)
	check(blocked, "Real primary stream stops at shield and paints an impact")
	move_mouse(155)
	steps(65, true)
	check(coach.lesson == Coach.Lesson.ABSORB and scene.run.passive_shields == 1, "First automatic shot can be dodged without consuming the shield")
	for _frame in 150:
		if coach.lesson != Coach.Lesson.ABSORB: break
		steps(1)
	check(coach.lesson == Coach.Lesson.RANK_LOSS and scene.run.passive_shields == 0 and scene.run.primary_tier == 3, "Recurring live shot proves unchanged tier through shield")
	if Scope.cyclic_active():await prompt_geometry("shield_absorb")
	for _frame in 150:
		if coach.lesson != Coach.Lesson.RANK_LOSS: break
		steps(1)
	check(coach.lesson == Coach.Lesson.RECOVER and scene.run.primary_tier == 2, "Unshielded contact really lowers rank")
	if Scope.cyclic_active():await prompt_geometry("rank_loss")
	move_mouse(360)
	steps(44, true)
	check(coach.lesson == Coach.Lesson.RAIL and scene.run.primary_tier == 3, "Collect actual guaranteed sandbox upgrade for +1")
	if Scope.cyclic_active():await prompt_geometry("tier_recovered")
	for _frame in 60:
		if scene._waves.current_rail() == coach._rail(): break
		steps(1)
	check(scene._waves.current_rail() == coach._rail() and not scene._waves.rail_active(coach._rail()), "Real authored rail warning precedes active hitbox")
	for _frame in 200:
		if coach._rail_failed: break
		steps(1)
	check(coach._rail_failed and scene.run.primary_tier == 2 and not coach.proof.has(&"rail_safe"), "Unsafe pass costs a tier and retries without false credit")
	if Scope.cyclic_active():await prompt_geometry("rail_fail")
	move_mouse(155)
	steps(310, true)
	check(coach.lesson == Coach.Lesson.COMPLETE and coach.proof.has(&"rail_safe") and scene.run.primary_tier == 2 and scene.run.is_alive(),
		"Actual gap traversal survives full real rail interval")
	check(context.get_meta(&"core_practice_seen", {}) == {"version": 1, "status": "completed"}, "Completed beats retained only in versioned session status")
	if Scope.cyclic_active():
		var access:=root.get_node("Access")
		var nav:=scene.get_node("Navigation")
		nav._pause();nav._settings("Controls");await process_frame
		nav._capture("drill_pause");key(KEY_P);await process_frame
		nav._menu(true);nav._resume();await process_frame
		check(access.binding_label(&"drill_pause") in coach._label.text and "restart" in coach._label.text,"Actual completed lesson names remapped pause control")
		check(access.save(banked.settings),"Restore exact generated original bindings")
		nav._pause();nav._resume();await process_frame

	check(scene.run.pending_unlocks.is_empty() and store.load_profile() == OK and store.profile == banked, "No score, gear, ammo or completion is saved")

	var nav := scene.get_node("Navigation")
	nav._pause()
	var restart: Button = nav.options.find_children("*", "Button", true, false).filter(func(b: Button): return b.text == "Restart practice").front()
	restart.pressed.emit()
	scene._ship.set_physics_process(false)
	check(not paused and coach.lesson == Coach.Lesson.STEER and coach.proof.is_empty() and scene.run.primary_tier == 3, "Pause restart resets session-only state")
	nav._pause()
	var back: Button = nav.options.find_children("*", "Button", true, false).filter(func(b: Button): return b.text == "Back to practice briefing").front()
	back.pressed.emit()
	await scene_changed
	check(current_scene.scene_file_path == BRIEFING, "Return stops at briefing, no automatic combat")
	activate("Skip practice", true)
	await scene_changed
	check(current_scene.scene_file_path == context.TITLE and not current_scene is Sortie, "Briefing skip returns to ordinary title")
	var public_has_practice := current_scene.find_children("*", "Button", true, false).any(
		func(b: Button) -> bool: return "Learn rules" in b.text or "Learn to fly" in b.text)
	check(not public_has_practice and store.profile == banked, "No public tutorial or profile migration")
	current_scene.queue_free()
	var deadline := Time.get_ticks_msec() + 350
	while Time.get_ticks_msec() < deadline:
		await process_frame
	if failures == 0:
		print("Q16 hands-on practice timed source, shield impact, rail and pause passed")
		print("C14 optional briefing, all live Core practice beats, skip and no bank passed")
	quit(int(failures != 0))

func move_mouse(x: float) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = root.get_final_transform() * Vector2(x, 500)
	motion.relative = Vector2.RIGHT
	motion.screen_relative = Vector2.RIGHT
	root.push_input(motion)

func steps(count: int, steer := false) -> void:
	for _index in range(count):
		if steer:
			scene._ship._physics_process(STEP)
		scene._physics_process(STEP)
