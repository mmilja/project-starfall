extends SceneTree
const Store:=preload("res://profile/local_profile.gd")
const Scope:=preload("res://rc/private_scope.gd")
const Route:=preload("res://profile/campaign_route_contract.gd")
var store:Node
var checks:=0
var failures:=0
func _initialize()->void:verify.call_deferred()
func check(ok:bool,detail:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("AUDITION FAIL ",detail)
func frames()->void:
	await process_frame;await process_frame;await process_frame;await process_frame
func key(code:Key)->void:
	for down in [true,false]:
		var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=down
		Input.parse_input_event(e);await process_frame
	await frames()
func activate(b:Button)->void:
	b.grab_focus();await frames();await key(KEY_ENTER)
func buses()->Array:
	var facts:Array=[]
	for name in ["Music","Effects","Warning Signals"]:
		var i:=AudioServer.get_bus_index(name);facts.append([i,AudioServer.get_bus_volume_db(i),AudioServer.is_bus_mute(i)])
	return facts
func open_page(page:String)->Node:
	Route.open_normal_title(self,store);await scene_changed;await frames()
	var menu:=current_scene
	if not menu.options.has_node("Settings"):
		if menu.campaign_back_control()!=null:await activate(menu.campaign_back_control())
		elif menu.options.has_node("Back"):await activate(menu.options.get_node("Back"))
	if not menu.options.has_node("Settings"):return null
	await activate(menu.options.get_node("Settings"))
	await activate(menu.options.get_node("OptionsPages/OptionsPage"+page))
	return menu

func physical(code:Key,down:bool)->void:
	var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=down
	Input.parse_input_event(e);Input.flush_buffered_events()
func mouse_button_near(control:Control,down:bool,offset:=Vector2.ZERO)->void:
	var p:=control.get_viewport().get_screen_transform()*control.get_global_transform_with_canvas()*(control.size*.5+offset)
	var motion:=InputEventMouseMotion.new();motion.position=p;motion.global_position=p
	Input.parse_input_event(motion);Input.flush_buffered_events()
	var e:=InputEventMouseButton.new();e.button_index=MOUSE_BUTTON_LEFT;e.position=p;e.global_position=p;e.pressed=down
	Input.parse_input_event(e);Input.flush_buffered_events()
func muted_case(menu:Node,slot:String,stale:bool,tag:String)->void:
	var live:=root.get_node("LocalProfile")
	var audio:Node=menu.options.find_child("AudioAudition",true,false)
	var button:=menu.options.find_child(slot+"Audition",true,false) as Button
	var status:=menu.options.find_child(slot+"AuditionStatus",true,false) as Label
	var fixed:=menu.options.get_node("Back") as Button
	var scroll:ScrollContainer=menu._menu_scroll
	button.grab_focus();await frames();scroll.ensure_control_visible(button);await frames()
	var bar:=scroll.get_v_scroll_bar()
	var target:=clampi(scroll.scroll_vertical+roundi(button.get_global_rect().end.y-scroll.get_global_rect().end.y),0,maxi(0,roundi(bar.max_value-bar.page)))
	scroll.scroll_vertical=target;await frames()
	var before:=scroll.scroll_vertical
	var body:=scroll.get_global_rect()
	check(button.has_focus() and body.grow(1).encloses(button.get_global_rect()) and not status.visible,"Genuine muted sample initially hidden and focused "+tag)
	var settings:Dictionary=live.profile.duplicate(true);var bytes:=FileAccess.get_file_as_bytes(live.save_path);var old_buses:=buses();var career:Dictionary=store.profile.duplicate(true)
	var old_count:int=audio.play_count
	physical(KEY_ENTER,true);physical(KEY_ENTER,false)
	check(status.visible and "muted" in status.text and audio.play_count==old_count,"Physical muted audition opens real silent status "+tag)
	var before_deferred:=scroll.scroll_vertical
	if stale:
		mouse_button_near(fixed,true)
		var physical_focus:=fixed.has_focus()
		mouse_button_near(fixed,false,Vector2(0,-fixed.size.y))
		if not fixed.has_focus():fixed.grab_focus()
		print("AUDIO STALE FOCUS physical=",physical_focus," current=",root.gui_get_focus_owner()," before=",before_deferred)
		check(fixed.has_focus() and current_scene==menu,"Actual pinned Back owns focus before deferred reveal "+tag)
		before_deferred=scroll.scroll_vertical
	await frames()
	print("AUDIO REVEAL ",tag," scroll=",before," / ",before_deferred," -> ",scroll.scroll_vertical," body=",scroll.get_global_rect()," button=",button.get_global_rect()," status=",status.get_global_rect()," focus=",root.gui_get_focus_owner())
	if stale:check(current_scene==menu and menu.settings_open and fixed.has_focus() and status.visible and scroll.scroll_vertical==before_deferred,"Deferred muted status must not move viewport after user changed fixed focus "+tag)
	else:check(button.has_focus() and scroll.get_global_rect().encloses(status.get_global_rect()),"Stable actual focused audition reveals full mute reason "+tag)
	check(live.profile==settings and FileAccess.get_file_as_bytes(live.save_path)==bytes and buses()==old_buses and audio.play_count==old_count and store.profile==career,"Mute audition changes no profile bytes, bus gains, play count or career "+tag)
func verify()->void:
	root.size=Vector2i(720,960)
	if not Scope.cyclic_active():quit(2);return
	store=Store.new();store.save_path=Scope.campaign_path()
	for k in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(k,true)
	var history:Dictionary=store._read_valid(OS.get_environment("PERF_FIXTURE"))
	if history.is_empty():quit(2);return
	store.profile=history.duplicate(true)
	var live:=root.get_node("LocalProfile");var access:=root.get_node("Access")
	var original:Dictionary=live.profile.settings.duplicate(true)
	for scale in [100,125,150,175]:
		for slot in ["Effects","WarningSignals"]:
			for stale in [false,true]:
				var fixture:=original.duplicate(true);fixture["UI scale"]=scale;fixture["Music"]=50;fixture["Effects"]=0;fixture["Warning Signals"]=0
				check(access.save(fixture),"Save actual muted settings fixture")
				var menu:=await open_page("Audio")
				if menu==null:quit(2);return
				await muted_case(menu,slot,stale,"%d/%s/stale=%s"%[scale,slot,stale])
				menu.queue_free();await frames()
	check(access.save(original),"Restore exact original live settings")
	store.free();print("TARGET AUDITION checks=",checks," failures=",failures);quit(int(failures!=0))
