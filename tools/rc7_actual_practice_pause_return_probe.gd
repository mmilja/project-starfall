extends "rc7_campaign_tabs_smoke.gd"
## Actual Extras training entry, real movement lesson, paused warning sample
## and accessibility save/rollback, native Return/re-entry/Skip.
const Coach:=preload("res://combat/core_practice_coach.gd")
var cases:=0
func frames()->void:
	await process_frame;await process_frame;await process_frame;await process_frame
func action(button:Button,kind:int)->void:
	match kind:
		0:await keyboard_activate(button)
		1:await joy_activate(button)
		2:await click(button)
	await frames()
func scroll_action(nav:Node,button:Button,kind:int)->void:
	if nav._menu_scroll.is_ancestor_of(button):nav._menu_scroll.ensure_control_visible(button);await frames()
	await action(button,kind)
func step(scene:Node,count:int)->void:
	for i in count:
		scene._ship._physics_process(1.0/60.0);scene._physics_process(1.0/60.0)
func held(code:Key,down:bool)->void:
	var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=down
	Input.parse_input_event(e);Input.flush_buffered_events();await process_frame
func quiet(scene:Node)->void:
	scene.set_physics_process(false);scene._ship.set_physics_process(false)
	var players:=scene.find_children("*","AudioStreamPlayer",true,false)+scene.find_children("*","AudioStreamPlayer2D",true,false)
	for p in players:p.stop()
	await frames();OS.delay_msec(75);await frames()
	for p in players:p.stream=null
func freeze(scene:Node,coach:Coach)->Array:
	return [coach.lesson,coach.proof.duplicate(true),scene.run.elapsed_time,scene.run.primary_tier,scene.run.missile_charges,scene.run.passive_shields,scene.run.score,scene._ship.position,scene._cannon.pulses.size()]
func inspect_prompt(scene:Node,coach:Coach,tag:String)->void:
	var bounds:=root.get_visible_rect()
	var rect:=coach._panel.get_global_rect()
	var readout:Control=scene.get_node("Overlay/Hud/Readout")
	var overlaps:=false
	for child in readout.get_children():
		if child is Control and child.is_visible_in_tree() and rect.intersects(child.get_global_rect()):overlaps=true
	check(bounds.grow(1.0).encloses(rect) and not overlaps and not rect.intersects(scene.get_node("Navigation").opener.get_global_rect()),"Actual prompt visible, independent of status strip and Pause "+tag)
func inspect(scale:int,kind:int)->void:
	var live:=root.get_node("LocalProfile")
	var profile:Dictionary=live.profile.duplicate(true)
	var career:Dictionary=store.profile.duplicate(true)
	var access:=root.get_node("Access")
	var context:=root.get_node("LaunchContext")
	if context.has_meta(&"core_practice_seen"):context.remove_meta(&"core_practice_seen")
	Route.open_normal_title(self,store);await scene_changed;await frames()
	var menu:=current_scene
	await action(menu.options.get_node("Extras"),kind)
	await action(menu.options.get_node("OptionalCorePractice"),(kind+1)%3)
	var briefing:=current_scene
	check(briefing.scene_file_path=="res://ui/c14_practice_briefing.tscn" and not context.has_meta(&"core_practice_seen"),"Actual Extras enters optional briefing only")
	await action(briefing.options.get_node("LearnRulesInPractice"),kind)
	var scene:=current_scene
	check(scene.has_method("is_core_practice") and scene.is_core_practice(),"Actual Learn launches real practice")
	if not scene.has_method("is_core_practice"):return
	await quiet(scene)
	var coach:=scene.get_node("PracticeCoach") as Coach
	check(coach.lesson==Coach.Lesson.STEER and coach.proof.is_empty() and scene.run.primary_tier==3,"Actual fresh practice uses STEER and loaner")
	await inspect_prompt(scene,coach,str(scale)+"/steer")
	await held(KEY_A,true);step(scene,24);await held(KEY_A,false);await frames()
	check(coach.lesson==Coach.Lesson.AIM and coach.proof.has(&"moved"),"Actual movement physically advances lesson")
	await inspect_prompt(scene,coach,str(scale)+"/aim")
	var nav:=scene.get_node("Navigation")
	if kind==2:await click(nav.opener)
	else:await key(KEY_ESCAPE)
	await frames()
	check(paused and nav.panel.visible and nav.options.get_node("Resume").has_focus(),"Actual pause after movement")
	var frozen:=freeze(scene,coach)
	await action(nav.options.get_node("Settings"),kind)
	await action(nav.options.find_child("OptionsPageAccessibility",true,false), (kind+1)%3)
	var hc:=nav.options.find_child("HighContrast",true,false) as CheckButton
	var outline:=nav.options.find_child("WarningOutlines",true,false) as CheckButton
	var opener:=nav.options.find_child("WarningSampleToggle",true,false) as Button
	var sample:Control=nav.options.find_child("RailPreview",true,false)
	var sample_hc:=nav.options.find_child("PreviewHighContrast",true,false) as CheckButton
	var sample_outline:=nav.options.find_child("PreviewWarningOutlines",true,false) as CheckButton
	var sample_brightness:=nav.options.find_child("PreviewBrightness",true,false) as HSlider
	var readout:=nav.options.find_child("WarningPreviewBrightnessReadout",true,false) as Label
	var strip:Control=scene._core_status
	await scroll_action(nav,outline,kind)
	check(outline.button_pressed and live.profile.settings["Warning outlines"] and not strip.high_contrast,"Actual saved outline affects only intended preference")
	var saved:Dictionary=live.profile.duplicate(true);var bytes:=FileAccess.get_file_as_bytes(live.save_path)
	await scroll_action(nav,opener,(kind+1)%3)
	check(sample.visual["Warning outlines"] and not sample.visual["High contrast"] and sample_outline.button_pressed and not sample_hc.button_pressed and sample_brightness.value==70 and opener.has_focus(),"Actual first sample open reflects real current saved settings")
	await scroll_action(nav,sample_hc,kind)
	await scroll_action(nav,sample_outline,(kind+1)%3)
	nav._menu_scroll.ensure_control_visible(sample_brightness);await frames();sample_brightness.grab_focus();await frames();await key(KEY_LEFT);await frames()
	var independent:Dictionary=sample.visual.duplicate(true)
	check(sample_hc.button_pressed and not sample_outline.button_pressed and independent["High contrast"] and not independent["Warning outlines"] and sample_brightness.value<70 and readout.text=="Sample brightness · %d%%"%roundi(sample_brightness.value),"Physical sample controls change independent visible preview")
	check(live.profile==saved and FileAccess.get_file_as_bytes(live.save_path)==bytes and not strip.high_contrast and freeze(scene,coach)==frozen and store.profile==career,"Actual sample cannot mutate paused run, saved settings or HUD")
	var path:String=live.save_path
	live.save_path="user://nonexistent-cycle10-practice-save/settings.save"
	await scroll_action(nav,hc,kind)
	live.save_path=path
	check(not hc.button_pressed and nav.message.text=="Save failed. Try again." and nav.message.visible and root.get_visible_rect().encloses(nav.message.get_global_rect()) and hc.has_focus(),"Actual failed contrast save rolls back and explains failure")
	check(live.profile==saved and FileAccess.get_file_as_bytes(path)==bytes and sample.visual==independent and not strip.high_contrast and freeze(scene,coach)==frozen,"Failed save cannot affect preview or HUD")
	await scroll_action(nav,hc,(kind+1)%3)
	check(hc.button_pressed and live.profile.settings["High contrast"] and strip.high_contrast and sample.visual==independent and not nav.message.visible and freeze(scene,coach)==frozen,"Actual saved contrast refreshes paused HUD without overwriting sample")
	await scroll_action(nav,opener,kind);check(not sample.is_visible_in_tree(),"Actual sample hides")
	await scroll_action(nav,opener,(kind+1)%3);check(sample.is_visible_in_tree() and sample.visual==independent and sample_hc.button_pressed and not sample_outline.button_pressed,"Actual sample reopens independently")
	await action(nav.options.get_node("Back"),kind)
	check(paused and not nav.settings_open and nav.options.get_node("Settings").has_focus(),"Actual Settings Back restores pause action")
	await joy(JOY_BUTTON_B);await frames()
	check(not paused and not nav.panel.visible and strip.high_contrast and freeze(scene,coach)==frozen and not is_instance_valid(sample),"Actual resume retains lesson, HUD, clock and retires preview")
	await inspect_prompt(scene,coach,str(scale)+"/resumed")
	check(access.save(profile.settings),"Restore isolated original after practice settings experiment")
	await key(KEY_ESCAPE);await frames()
	var back:Button=nav.options.get_node("BackToPracticeBriefing")
	var witness:WeakRef=weakref(scene)
	var alias:StringName=scene.control_action(&"primary_fire")
	await action(back,(kind+1)%3)
	briefing=current_scene
	check(witness.get_ref()==null and not InputMap.has_action(alias) and briefing.scene_file_path=="res://ui/c14_practice_briefing.tscn" and briefing.options.get_node("LearnRulesInPractice").has_focus() and not paused and not context.has_meta(&"core_practice_seen"),"Actual partial lesson exit returns briefing without marking completion")
	await action(briefing.options.get_node("LearnRulesInPractice"),kind)
	scene=current_scene;await quiet(scene);coach=scene.get_node("PracticeCoach") as Coach
	check(coach.lesson==Coach.Lesson.STEER and coach.proof.is_empty() and scene.run.primary_tier==3 and scene.run.passive_shields==0,"Actual re-entry starts fresh lesson, no carried progress")
	nav=scene.get_node("Navigation")
	await key(KEY_ESCAPE);await frames()
	await action(nav.options.get_node("BackToPracticeBriefing"),kind)
	briefing=current_scene
	await action(briefing.options.get_node("SkipPractice"),(kind+1)%3)
	menu=current_scene
	check(menu.options.get_node("OptionalCorePractice").has_focus() and context.get_meta(&"core_practice_seen",{})=={"version":1,"status":"skipped"} and not context.has_meta(&"c25r_practice_return_store") and store.profile==career and live.profile==profile,"Actual skip returns original Extras focus; only session-only skipped status")
	print("ACTUAL PRACTICE PAUSE RETURN scale=",scale," checks=",checks," lesson_restart=",true)
	await quiet_title(menu);cases+=1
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
	store.profile=store.fresh_profile()
	var career:Dictionary=store.profile.duplicate(true)
	var live:=root.get_node("LocalProfile")
	var original:Dictionary=live.profile.settings.duplicate(true)
	var scales:=[100,125,150,175];var sizes:=[Vector2i(540,720),Vector2i(1280,720),Vector2i(1024,768),Vector2i(1920,1080)]
	for i in scales.size():
		root.size=sizes[i];await frames()
		var fixture:=original.duplicate(true);fixture["UI scale"]=scales[i];fixture["High contrast"]=false;fixture["Warning outlines"]=false;fixture["Background Brightness"]=70
		check(root.get_node("Access").save(fixture),"Isolated UI scale and accessibility fixture saved")
		await inspect(scales[i],i%3)
	check(root.get_node("Access").save(original),"Restore isolated original settings")
	check(cases==4 and store.profile==career,"Complete practice lifecycle matrix; permanent history preserved")
	store.free();await frames()
	print("ACTUAL PRACTICE PAUSE RETURN cases=",cases," checks=",checks," failures=",failures)
	quit(int(failures!=0))
