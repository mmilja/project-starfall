extends SceneTree
const Store:=preload("res://profile/local_profile.gd")
const Scope:=preload("res://rc/private_scope.gd")
const Route:=preload("res://profile/campaign_route_contract.gd")
const Fit:=preload("res://profile/core_fit_contract.gd")
const Console:=preload("res://rc/console_theme.gd")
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
func check(ok:bool,tag:String)->void:
	print("C18 ROADMAP CHECK ",ok," ",tag)
	if not ok:failed+=1
func open_hangar(mode:int)->Dictionary:
	var tabs:=["Normal","Expert","BulletCampaign","ExpertBulletCampaign"]
	var starts:=["StartNormalRouteQualification","ExpertCampaign","BulletHellCampaign","ExpertBulletHellCampaign"]
	Route.open_normal_title(self,store);await scene_changed;await frames()
	var menu:=current_scene
	if menu.options.has_node("Campaign"):await activate(menu.options.get_node("Campaign"))
	if mode>0:await activate(menu.campaign_tabs_control().get_node("CampaignTab"+tabs[mode]))
	await activate(menu.options.get_node(starts[mode]))
	var shell:Node=current_scene if mode==0 else menu.get_node_or_null("ExpertJourneyBriefing" if mode==1 else "FullBulletBriefing")
	if not is_instance_valid(shell):return {}
	var launch:=shell.find_child("LaunchLiveRoute" if mode==0 else ("LaunchExpertStage" if mode==1 else "LaunchFullBulletStage"),true,false) as Button
	var prefix:="Fit" if mode==0 else "ExpertFit"
	var gear:Dictionary={}
	for slot in ["primary","secondary","utility"]:
		gear[slot]=(shell.find_child(prefix+slot.capitalize(),true,false) as OptionButton).get_selected_metadata()
	return {"shell":shell,"menu":menu,"launch":launch,"gear":gear}


func physical(code:Key,down:bool)->void:
	var e:=InputEventKey.new();e.keycode=code;e.physical_keycode=code;e.pressed=down
	Input.parse_input_event(e);Input.flush_buffered_events()
func verify()->void:
	root.size=Vector2i(720,960)
	if not Scope.cyclic_active():quit(2);return
	store=Store.new();store.save_path=Scope.campaign_path()
	for k in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(k,true)
	var history:Dictionary=store._read_valid(OS.get_environment("PERF_FIXTURE"))
	if history.is_empty():quit(2);return
	store.profile=history.duplicate(true)
	var live:=root.get_node("LocalProfile")
	var original:Dictionary=live.profile.settings.duplicate(true)
	var settings:=original.duplicate(true);settings["UI scale"]=175
	check(root.get_node("Access").save(settings),"Save isolated UI fixture")
	for mode in 4:
		for stale in [false,true]:
			var row:=await open_hangar(mode)
			if row.is_empty():check(false,"Missing real Hangar");continue
			var shell:Node=row.shell
			var scroll:ScrollContainer=shell._menu_scroll if mode==0 else shell.find_child("HangarBodyScroll",true,false)
			var opener:=shell.find_child("RecoveryRoadmap",true,false) as Button
			var panel:=shell.find_child("RecoveryRoadmapPanel",true,false) as Control
			var snapshot:Dictionary=store.profile.duplicate(true)
			opener.grab_focus();await frames();scroll.ensure_control_visible(opener);await frames()
			var bar:=scroll.get_v_scroll_bar()
			scroll.scroll_vertical=clampi(scroll.scroll_vertical+roundi(opener.get_global_rect().end.y-scroll.get_global_rect().end.y),0,maxi(0,roundi(bar.max_value-bar.page)))
			await frames()
			check(opener.has_focus() and not panel.visible and scroll.get_global_rect().grow(1).encloses(opener.get_global_rect()),"Actual collapsed roadmap opener visible")
			physical(KEY_ENTER,true);physical(KEY_ENTER,false)
			check(panel.visible,"Physical Enter opens actual roadmap")
			if stale:row.launch.grab_focus()
			var prev:int=scroll.scroll_vertical
			await frames()
			var first:Control
			for c in panel.find_children("Recovery_*","Control",true,false):
				if c.is_visible_in_tree():first=c;break
			check(first!=null and store.profile==snapshot and panel.visible,"Actual disclosure and career unchanged")
			var ok:bool=scroll.scroll_vertical==prev and row.launch.has_focus() if stale else first!=null and scroll.get_global_rect().encloses(first.get_global_rect()) and opener.has_focus()
			check(ok,"Actual deferred reveal respects fixed focus or exposes first row")
			print("C18 ROADMAP mode=",mode," stale=",stale," scroll=",prev,"->",scroll.scroll_vertical," ok=",ok)
			if is_instance_valid(current_scene):current_scene.queue_free()
			await frames()
	check(root.get_node("Access").save(original),"Restore isolated settings")
	print("RC7 ROADMAP FOCUS failures=",failed)
	store.free();quit(failed)
