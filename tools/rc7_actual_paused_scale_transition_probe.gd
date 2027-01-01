extends "rc7_campaign_tabs_smoke.gd"
## Real paused Settings -> native UI Scale picker -> resume, including
## failed saves and descending/repeated state, rather than direct scale calls.
func frames()->void:
	await process_frame;await process_frame;await process_frame;await process_frame
func run_facts(scene:Node)->Array:
	return [scene.run.elapsed_time,scene.run.primary_tier,scene.run.missile_charges,scene.run.passive_shields,scene.run.score,scene.run.core_unshielded_contacts]
func geometry(scene:Node)->Array:
	var strip:=scene.find_child("CoreStatusStrip",true,false) as Control
	var nav:=scene.get_node("Navigation")
	# The invisible VBox itself has no drawn surface; compare actual visible
	# status/Pause bounds and the existing reserved blank row minimum.
	var wave_label:=scene.get_node("%WaveStatus") as Label
	return [strip.get_global_rect(),nav.opener.get_global_rect(),wave_label.get_combined_minimum_size(),strip.custom_minimum_size,nav.opener.custom_minimum_size]
func retire(scene:Node)->void:
	var witness:WeakRef=weakref(scene)
	var players:=scene.find_children("*","AudioStreamPlayer",true,false)
	for p in players:p.stop()
	await frames();OS.delay_msec(75);await frames()
	for p in players:p.stream=null
	players.clear();scene.queue_free();await frames()
	check(witness.get_ref()==null,"Actual completed sortie retires")
func choose_scale(nav:Node,target:int,controller:bool)->void:
	var picker:=nav.options.find_child("UIScale",true,false) as OptionButton
	var scroll:ScrollContainer=nav._menu_scroll
	scroll.ensure_control_visible(picker);await frames()
	var index:int=root.get_node("Access").Preferences.UI_SCALES.find(target)
	check(index>=0,"Requested actual scale admitted")
	if controller:await joy_activate(picker)
	else:await keyboard_activate(picker)
	var popup:=picker.get_popup()
	check(popup.visible,"Actual UI scale popup visible")
	if not popup.visible:return
	popup.set_focused_item(index);await frames()
	if controller:await joy(JOY_BUTTON_A)
	else:await key(KEY_ENTER)
	await frames()
func check_current_geometry(scene:Node,percent:int,tag:String)->void:
	var strip:=scene.find_child("CoreStatusStrip",true,false) as Control
	var nav:=scene.get_node("Navigation")
	var preview:Button=nav.opener
	check(strip!=null and strip.custom_minimum_size==Vector2(252,32)*percent/100.0 and root.get_visible_rect().encloses(strip.get_global_rect()),"Actual HUD scale/minimum and visible bounds "+tag)
	check(preview.custom_minimum_size.x>=90*percent/100.0 and preview.custom_minimum_size.y>=44*percent/100.0-0.5 and root.get_visible_rect().encloses(preview.get_global_rect()),"Actual Pause minimum and visible bounds "+tag)
	check(not strip.get_global_rect().intersects(preview.get_global_rect()),"Actual Pause and resource strip do not overlap "+tag)
func transitions(scene:Node,tag:String,authority:Node)->void:
	scene.set_physics_process(false);scene._ship.set_physics_process(false);await frames()
	var nav:=scene.get_node("Navigation")
	var live:=root.get_node("LocalProfile");var access:=root.get_node("Access")
	var career:Dictionary=authority.profile.duplicate(true);var frozen:=run_facts(scene)
	var seen:Dictionary={100:geometry(scene)}
	check_current_geometry(scene,100,tag+" initial")
	var transitions_done:=0
	for target in [175,100,150,125,175,100]:
		var controller:bool=transitions_done%2==1
		var mark:="%s transition %d→%d"%[tag,live.profile.settings.get("UI scale",100),target]
		await click(nav.opener)
		check(paused and nav.panel.visible and nav.options.find_child("Resume",true,false).has_focus(),"Physical Pause retains actual Resume focus "+mark)
		if controller:await joy_activate(nav.options.find_child("Settings",true,false))
		else:await keyboard_activate(nav.options.find_child("Settings",true,false))
		await joy_activate(nav.options.find_child("OptionsPageAccessibility",true,false))
		var original:Dictionary=live.profile.duplicate(true);var bytes:=FileAccess.get_file_as_bytes(live.save_path)
		var old_geometry:=geometry(scene);var real_path:String=live.save_path
		# Exercise the identical actual picker callback under a reversible failed write.
		live.save_path="user://nonexistent-paused-scale-recovery/settings.save"
		await choose_scale(nav,target,controller)
		live.save_path=real_path
		var picker:=nav.options.find_child("UIScale",true,false) as OptionButton
		check(paused and nav.settings_open and picker.has_focus() and picker.get_item_text(picker.selected)=="%d%%"%original.settings.get("UI scale",100),"Failed scale change preserves actual picker focus/value "+mark)
		check(nav.message.visible and "Save failed" in nav.message.text and root.get_visible_rect().encloses(nav.message.get_global_rect()),"Actual failed save feedback visible "+mark)
		check(live.profile==original and FileAccess.get_file_as_bytes(real_path)==bytes and geometry(scene)==old_geometry and run_facts(scene)==frozen and authority.profile==career,"Failed scale is exact visual/profile/run rollback "+mark)
		# Repeat the identical native selection after the save path is restored.
		await choose_scale(nav,target,controller)
		picker=nav.options.find_child("UIScale",true,false) as OptionButton
		check(paused and nav.settings_open and picker.has_focus() and picker.get_item_text(picker.selected)=="%d%%"%target and nav._menu_scroll.get_global_rect().encloses(picker.get_global_rect()),"Successful rebuilt Settings restores actual visible picker focus "+mark)
		var expected:=original.duplicate(true);expected.settings["UI scale"]=target
		check(live.profile==expected and live._read_valid(real_path).settings==expected.settings and run_facts(scene)==frozen and authority.profile==career,"Actual scale save changes only requested setting "+mark)
		check_current_geometry(scene,target,mark+" paused")
		await keyboard_activate(nav.options.get_node("Back"))
		check(paused and not nav.settings_open and nav.options.find_child("Settings",true,false).has_focus(),"Actual Settings Back restores Pause Settings opener "+mark)
		await joy(JOY_BUTTON_B);await frames()
		check(not paused and nav.opener.is_visible_in_tree() and not nav.panel.visible and run_facts(scene)==frozen,"Actual controller resumes without advancing fixture state "+mark)
		check_current_geometry(scene,target,mark+" resumed")
		var actual:=geometry(scene)
		if seen.has(target):
			print("PAUSED SCALE PARITY ",mark," expected=",seen[target]," actual=",actual)
			check(actual==seen[target],"Repeated scale geometry is independent of prior larger/smaller scale "+mark)
		else:seen[target]=actual
		transitions_done+=1
	check(transitions_done==6 and authority.profile==career and run_facts(scene)==frozen,"Complete actual paused scale transitions "+tag)
func verify()->void:
	root.size=Vector2i(1280,720)
	if not Scope.cyclic_active():quit(2);return
	store=Store.new();store.save_path=Scope.campaign_path()
	for k in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(k,true)
	var live:=root.get_node("LocalProfile");var access:=root.get_node("Access")
	var original:Dictionary=live.profile.settings.duplicate(true)
	var initial:=original.duplicate(true);initial["UI scale"]=100
	store.profile=store.fresh_profile()
	check(access.save(initial),"Save actual initial scale")
	var title:=await title_for()
	await keyboard_activate(title.options.get_node("StartNormalRouteQualification"))
	var hangar:=current_scene
	await keyboard_activate(hangar.options.get_node("LaunchLiveRoute"));await frames()
	var scene:=current_scene
	if not scene.has_method("_show_results"):quit(2);return
	await transitions(scene,"Normal",store);await retire(scene)
	var boot:=preload("res://rc/private_boot.gd").new();boot.name="PrivateCoreBoot";root.add_child(boot);await scene_changed;await frames()
	boot.return_to_extras();await scene_changed;await frames()
	title=current_scene
	if title.options.has_node("Extras"):await keyboard_activate(title.options.get_node("Extras"))
	await keyboard_activate(title.options.get_node("TestLab"));await frames()
	var lab:=current_scene
	if lab==title:quit(2);return
	var loaner:Node=lab.store
	await keyboard_activate(lab.launch);await frames()
	scene=current_scene
	if not scene.has_method("is_private_lab") or not scene.is_private_lab():quit(2);return
	await transitions(scene,"Lab",loaner);await retire(scene)
	check(access.save(original),"Restore isolated original settings")
	boot.free();await frames();store.free();await frames()
	print("ACTUAL PAUSED SCALE TRANSITIONS cases=12 checks=",checks," failures=",failures)
	quit(int(failures!=0))
