extends SceneTree
const Store:=preload("res://profile/local_profile.gd")
const Scope:=preload("res://rc/private_scope.gd")
const Route:=preload("res://profile/campaign_route_contract.gd")
var store:Node
var failed:=0
func _initialize()->void:call_deferred("verify")
func frames()->void:
	await process_frame;await process_frame;await process_frame;await process_frame
func key_event(code:Key)->void:
	for down in [true,false]:
		var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=down
		Input.parse_input_event(e);await process_frame
	await frames()
func joy_event(code:JoyButton)->void:
	for down in [true,false]:
		var e:=InputEventJoypadButton.new();e.device=0;e.button_index=code;e.pressed=down
		Input.parse_input_event(e);await process_frame
	await frames()
func activate(b:BaseButton)->void:
	b.grab_focus();await frames();await key_event(KEY_ENTER)
func choose(p:OptionButton,id:String)->void:
	for i in p.item_count:
		if p.get_item_metadata(i)==id and not p.is_item_disabled(i):p.get_popup().index_pressed.emit(i);return
func interval(scroll:ScrollContainer,label:Control)->Vector2:
	var b:=scroll.get_global_rect();var t:=label.get_global_rect()
	return Vector2(clampf(b.position.y-t.position.y,0,t.size.y),clampf(b.end.y-t.position.y,0,t.size.y))
func verify()->void:
	root.size=Vector2i(720,960)
	if not Scope.cyclic_active():quit(2);return
	store=Store.new();store.save_path=Scope.campaign_path()
	for k in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(k,true)
	var history:Dictionary=store._read_valid(OS.get_environment("PERF_FIXTURE"))
	if history.is_empty():quit(2);return
	store.profile=history.duplicate(true)
	var live:=root.get_node("LocalProfile");var args:=OS.get_cmdline_user_args();var scale:=int(args[0]) if not args.is_empty() else 175
	if scale not in [100,125,150,175]:quit(2);return
	live.profile.settings["UI scale"]=scale
	var mode_names:=["Normal","Expert","BulletCampaign","ExpertBulletCampaign"]
	var start_names:=["StartNormalRouteQualification","ExpertCampaign","BulletHellCampaign","ExpertBulletHellCampaign"]
	for mode in 4:
		for input_method in ["keyboard","controller"]:
			Route.open_normal_title(self,store);await scene_changed;await frames()
			var menu:=current_scene
			if menu.options.has_node("Campaign"):await activate(menu.options.get_node("Campaign"))
			if mode>0:await activate(menu.campaign_tabs_control().get_node("CampaignTab"+mode_names[mode]))
			await activate(menu.options.get_node(start_names[mode]))
			var shell:Node=current_scene if mode==0 else menu.get_node_or_null("ExpertJourneyBriefing" if mode==1 else "FullBulletBriefing")
			if not is_instance_valid(shell):printerr("MISSING HANGAR ",mode);quit(2);return
			var normal:=mode==0
			var scroll:ScrollContainer=shell._menu_scroll if normal else shell.find_child("HangarBodyScroll",true,false)
			var roadmap:=shell.find_child("RecoveryRoadmap",true,false) as Button
			var panel:=shell.find_child("RecoveryRoadmapPanel",true,false) as VBoxContainer
			if not panel.visible:await activate(roadmap)
			var filter:=panel.find_child("RecoveryFilter",true,false) as OptionButton
			filter.grab_focus();await frames();scroll.ensure_control_visible(filter);await frames()
			filter.get_popup().index_pressed.emit(0);await frames()
			var rows=panel.find_children("Recovery_*","HBoxContainer",true,false).filter(func(row):return row.is_visible_in_tree())
			var launch:=shell.find_child("LaunchLiveRoute",true,false) as Button
			if launch==null:launch=shell.find_child("LaunchSortie",true,false) as Button
			var back:=shell.find_child("BackToCampaign",true,false) as Button
			if back==null:back=shell.find_child("Back",true,false) as Button
			var fixed:Array=[]
			for button in [launch,back]:
				if button!=null:fixed.append([button,button.get_global_rect()])
			var seen:Dictionary={};var focused:Array[String]=[]
			for step in 30:
				for row in rows:
					if scroll.get_global_rect().encloses(row.get_global_rect()):seen[row.name]=true
					if row.has_focus() and String(row.name) not in focused:focused.append(String(row.name))
				if focused.size()==rows.size():break
				if input_method=="keyboard":await key_event(KEY_DOWN)
				else:await joy_event(JOY_BUTTON_DPAD_DOWN)
			var expected:Array[String]=[]
			for row in rows:expected.append(String(row.name))
			var reverse_ok:=true
			for i in range(rows.size()-2,-1,-1):
				if input_method=="keyboard":await key_event(KEY_UP)
				else:await joy_event(JOY_BUTTON_DPAD_UP)
				if not rows[i].has_focus():reverse_ok=false;break
			if input_method=="keyboard":await key_event(KEY_UP)
			else:await joy_event(JOY_BUTTON_DPAD_UP)
			var fixed_ok:=true
			for entry in fixed:
				if entry[0].get_global_rect()!=entry[1]:fixed_ok=false
			print("ROADMAP READ ",mode," ",input_method," scale=",scale," seen=",seen.size()," total=",rows.size()," focus=",focused.size()," reverse=",reverse_ok," filter=",filter.has_focus()," fixed=",fixed_ok," profile=",store.profile==history)
			if seen.size()!=22 or rows.size()!=22 or focused!=expected or not reverse_ok or not filter.has_focus() or filter.selected!=0 or not fixed_ok or store.profile!=history:failed+=1
			if is_instance_valid(current_scene):current_scene.queue_free()
			await frames()
	print("ROADMAP READ failures=",failed)
	store.free();quit(failed)
