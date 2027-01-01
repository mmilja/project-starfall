extends "rc7_actual_practice_pause_return_probe.gd"
## Actual Extras entry and complete training with physical keyboard/pointer
## input, automatic emitter/shield/rank/rail proofs and native return.
func mouse_aim(x:float)->void:
	var motion:=InputEventMouseMotion.new()
	motion.position=root.get_final_transform()*Vector2(x,500)
	motion.relative=Vector2.RIGHT;motion.screen_relative=Vector2.RIGHT
	root.push_input(motion)
func right_click()->void:
	var point:=root.get_screen_transform()*Vector2(360,650)
	for down in [true,false]:
		var e:=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_RIGHT;e.pressed=down;e.position=point;e.global_position=point
		Input.parse_input_event(e);Input.flush_buffered_events();await process_frame
func check_lesson(scene:Node,coach:Coach,wanted:int,tag:String)->void:
	check(coach.lesson==wanted,"Actual lesson reached "+tag)
	await inspect_prompt(scene,coach,tag)
	if coach._emitter.active:
		var top:float=coach._emitter.origin.y-15.0-coach.Emitter.SHIELD_RADIUS
		check(coach._panel.get_global_rect().end.y<top,"Actual instruction avoids shielded training emitter "+tag)
func inspect(scale:int,kind:int)->void:
	var live:=root.get_node("LocalProfile")
	var profile:Dictionary=live.profile.duplicate(true);var bytes:=FileAccess.get_file_as_bytes(live.save_path)
	var career:Dictionary=store.profile.duplicate(true)
	var context:=root.get_node("LaunchContext")
	if context.has_meta(&"core_practice_seen"):context.remove_meta(&"core_practice_seen")
	Route.open_normal_title(self,store);await scene_changed;await frames()
	var menu:=current_scene
	await action(menu.options.get_node("Extras"),kind)
	await action(menu.options.get_node("OptionalCorePractice"),(kind+1)%3)
	var briefing:=current_scene
	await action(briefing.options.get_node("LearnRulesInPractice"),kind)
	var scene:=current_scene
	check(scene.has_method("is_core_practice") and scene.is_core_practice(),"Actual Learn launches real practice")
	if not scene.has_method("is_core_practice"):return
	await quiet(scene)
	var coach:=scene.get_node("PracticeCoach") as Coach
	await check_lesson(scene,coach,Coach.Lesson.STEER,"steer/%d"%scale)
	await held(KEY_A,true);step(scene,24);await held(KEY_A,false)
	await check_lesson(scene,coach,Coach.Lesson.AIM,"aim/%d"%scale)
	mouse_aim(360);step(scene,26)
	await held(KEY_SPACE,true)
	check(Input.is_action_pressed(scene.control_action(&"primary_fire")),"Physical held Space reaches real primary binding")
	for i in 200:
		if coach.proof.has(&"primary_contacts"):break
		if coach._stationary_hit:
			for enemy in scene._waves.live_enemies:
				if enemy.spawn.id==&"moving_drone":mouse_aim(enemy.position.x)
		step(scene,1)
	await held(KEY_SPACE,false)
	await check_lesson(scene,coach,Coach.Lesson.SECONDARY,"secondary/%d"%scale)
	check(coach._stationary_hit and coach._moving_hit,"Real physical primary contacts both drones")
	if kind%2==0:await key(KEY_X)
	else:await right_click()
	step(scene,1)
	await check_lesson(scene,coach,Coach.Lesson.SHIELD,"shield/%d"%scale)
	check(coach.proof.has(&"secondary_spent"),"Actual spent secondary charge")
	mouse_aim(360);step(scene,36)
	await check_lesson(scene,coach,Coach.Lesson.ABSORB,"absorb/%d"%scale)
	check(scene.run.passive_shields==1,"Actual falling shield collected")
	step(scene,50)
	check(coach._emitter.active and coach._emitter.charging and scene._bolts.is_empty(),"Visible shield emitter charges before actual fire")
	await held(KEY_SPACE,true)
	var blocked:=false
	for i in 35:
		step(scene,1);blocked=blocked or coach._emitter.blocked_until>=scene.run.elapsed_time
	await held(KEY_SPACE,false)
	check(blocked,"Actual physical primary stream visibly blocked by training shield")
	mouse_aim(155);step(scene,65)
	check(coach.lesson==Coach.Lesson.ABSORB and scene.run.passive_shields==1,"Real pointer dodges first automatic practice shot")
	for i in 150:
		if coach.lesson!=Coach.Lesson.ABSORB:break
		step(scene,1)
	await check_lesson(scene,coach,Coach.Lesson.RANK_LOSS,"rank_loss/%d"%scale)
	check(scene.run.passive_shields==0 and scene.run.primary_tier==3,"Actual recurring shot consumes shield not rank")
	for i in 150:
		if coach.lesson!=Coach.Lesson.RANK_LOSS:break
		step(scene,1)
	await check_lesson(scene,coach,Coach.Lesson.RECOVER,"recover/%d"%scale)
	check(scene.run.primary_tier==2,"Real unshielded hit reduces rank")
	mouse_aim(360);step(scene,44)
	await check_lesson(scene,coach,Coach.Lesson.RAIL,"rail/%d"%scale)
	check(scene.run.primary_tier==3,"Actual falling recovery restores rank")
	for i in 60:
		if scene._waves.current_rail()==coach._rail():break
		step(scene,1)
	check(scene._waves.current_rail()==coach._rail() and not scene._waves.rail_active(coach._rail()),"Real authored rail warning precedes active hitbox")
	for i in 200:
		if coach._rail_failed:break
		step(scene,1)
	check(coach._rail_failed and scene.run.primary_tier==2 and not coach.proof.has(&"rail_safe"),"Actual unsafe rail fails and costs rank without false proof")
	mouse_aim(155);step(scene,310)
	await check_lesson(scene,coach,Coach.Lesson.COMPLETE,"complete/%d"%scale)
	check(coach.proof.size()==8 and coach.proof.has(&"rail_safe") and scene.run.is_alive() and scene.run.primary_tier==2,"All eight authentic lesson proofs retained")
	check(context.get_meta(&"core_practice_seen",{})=={"version":1,"status":"completed"} and "Practice complete" in coach._label.text,"Actual completion prompt and session-only marker")
	var nav:=scene.get_node("Navigation")
	if kind==2:await click(nav.opener)
	else:await key(KEY_ESCAPE)
	await frames()
	check(paused and nav.options.get_node("Resume").has_focus(),"Physical completion Pause focuses Resume")
	var witness:WeakRef=weakref(scene);var alias:StringName=scene.control_action(&"primary_fire")
	await action(nav.options.get_node("BackToPracticeBriefing"),(kind+1)%3)
	briefing=current_scene
	check(witness.get_ref()==null and not InputMap.has_action(alias) and not paused and briefing.options.get_node("LearnRulesInPractice").has_focus(),"Physical completed Return retires sortie and restores briefing focus")
	check(context.get_meta(&"core_practice_seen",{}).get("status")=="completed","Completed marker survives actual return")
	await action(briefing.options.get_node("SkipPractice"),kind)
	menu=current_scene
	check(menu.options.get_node("OptionalCorePractice").has_focus() and context.get_meta(&"core_practice_seen",{}).get("status")=="completed" and not context.has_meta(&"c25r_practice_return_store"),"Completed Skip returns exact Extras focus without overwriting completion")
	check(live.profile==profile and FileAccess.get_file_as_bytes(live.save_path)==bytes and store.profile==career,"Actual complete training and return never bank gear, score or progress")
	print("ACTUAL PRACTICE COMPLETION scale=",scale," checks=",checks," secondary=",("key" if kind%2==0 else "pointer"))
	await quiet_title(menu);cases+=1
