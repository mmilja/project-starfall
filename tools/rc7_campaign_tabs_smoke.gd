extends SceneTree
## Actual exported RC7 UI with generated (not player) fixture. No gameplay changes.
const Store:=preload("res://profile/local_profile.gd")
const Scope:=preload("res://rc/private_scope.gd")
const Route:=preload("res://profile/campaign_route_contract.gd")
const MODES:={"normal":"StartNormalRouteQualification","expert":"ExpertCampaign","bullet_campaign":"BulletHellCampaign","expert_bullet_campaign":"ExpertBulletHellCampaign"}
var failures:=0
var checks:=0
var store:Node
func _initialize()->void:call_deferred("verify")
func check(ok:bool,detail:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("CAMPAIGN TABS FAIL ",detail)
func activate(button:Button)->void:
	check(button!=null and button.is_visible_in_tree() and not button.disabled,"Visible enabled action")
	if button==null or not button.is_visible_in_tree() or button.disabled:return
	button.grab_focus()
	var event:=InputEventAction.new();event.action=&"ui_accept";event.pressed=true
	Input.parse_input_event(event);await process_frame
	event=InputEventAction.new();event.action=&"ui_accept";event.pressed=false
	Input.parse_input_event(event);await process_frame;await process_frame
func title_for()->Node:
	Route.open_normal_title(self,store);await scene_changed;await process_frame
	var title:=current_scene
	if title.options.has_node("Campaign"):
		await activate(title.options.get_node("Campaign"))
	check(title.options.has_node("CampaignModeTabs"),"Campaign shown by actual focused UI action")
	return title
func caption_visible(tab:Button)->void:
	var minimum:float=tab.get_theme_font("font").get_string_size(tab.text,HORIZONTAL_ALIGNMENT_LEFT,-1,tab.get_theme_font_size("font_size")).x+tab.get_theme_stylebox("normal").get_minimum_size().x
	if tab.icon!=null:minimum+=tab.get_theme_constant("icon_max_width")+tab.get_theme_constant("h_separation")
	check(tab.text_overrun_behavior==TextServer.OVERRUN_NO_TRIMMING and tab.size.x>=minimum-1.0,"Full visible tab caption: "+tab.text)


func layout(menu:Node,mode:String,known:bool)->void:
	var width:Rect2=menu._menu_scroll.get_global_rect()
	for child in menu.options.get_children():
		if child is Control and child.visible:
			var area:Rect2=child.get_global_rect()
			check(area.position.x>=width.position.x-1.0 and area.end.x<=width.end.x+1.0,"Visible row fits horizontally: "+str(child.name))
	var count:=0
	for key in MODES:
		var button:Button=menu.options.get_node(MODES[key])
		check(button.visible==(key==mode),"Selected mode only "+key)
		check(button.disabled==(key!="normal" and not known),"Unlock state "+key)
		if button.visible:count+=1
	check(count==1,"Exactly one visible primary start")
	var replay_prefix: String = "Replay" if mode=="normal" else ("ExpertReplay" if mode=="expert" else mode.to_pascal_case()+"Replay")
	for i in Route.CHAIN.size():
		var node:Button=menu.options.get_node(replay_prefix+Route.CHAIN[i].to_pascal_case())
		check(node.visible and node.disabled==(not known and (mode!="normal" or i>0)),"Visible replay state "+str(node.name))
		check(node.icon!=null and node.icon.get_size()==Vector2(100,100),"Distinct original sector art "+str(node.name))
func verify()->void:
	if not Scope.cyclic_active():printerr("Expected isolated RC7 export");quit(2);return
	root.size=Vector2i(720,960)
	store=Store.new();store.save_path=Scope.campaign_path()
	for k in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(k,true)
	var history:Dictionary=store._read_valid(OS.get_environment("PERF_FIXTURE"))
	if history.is_empty():printerr("Missing generated historical profile");quit(2);return
	var live:=root.get_node("LocalProfile")
	for known in [false,true]:
		store.profile=history.duplicate(true) if known else store.fresh_profile()
		var before:Dictionary=store.profile.duplicate(true)
		for scale in [100,125,150,175]:
			live.profile.settings["UI scale"]=scale
			var menu:=await title_for()
			if not menu.options.has_node("CampaignModeTabs"):quit(1);return
			menu._settings("Audio");await process_frame;await process_frame
			for tab in menu.options.get_node("OptionsPages").get_children():caption_visible(tab)
			menu._private_open("campaign","CampaignTabNormal");await process_frame;await process_frame
			for mode in MODES:
				var tab:Button=menu.options.get_node("CampaignModeTabs/CampaignTab"+mode.to_pascal_case())
				await activate(tab)
				caption_visible(tab)
				check(tab.button_pressed and menu._campaign_mode==mode,"Actual focus activates mode tab "+mode)
				layout(menu,mode,known)
				if scale==100 and known and mode!="normal":
					await activate(menu.options.get_node(MODES[mode]))
					var panel:Node=menu.get_node_or_null("ExpertJourneyBriefing" if mode=="expert" else "FullBulletBriefing")
					check(panel!=null,"Visible real mode opens Hangar "+mode)
					if panel!=null:
						var launch:Button=panel.find_child("LaunchExpertStage" if mode=="expert" else "LaunchFullBulletStage",true,false)
						check(launch!=null and launch.get_index()==2,"Launch prominent before fitting controls")
						var back:Button=panel.find_children("*","Button",true,false).filter(func(b):return b.text=="Back")[0]
						await activate(back)
						check(menu.options.get_node(MODES[mode]).has_focus(),"Return focus to exact mode action")
			menu.queue_free();await process_frame;await process_frame
		check(store.profile==before,"Menu actions preserve career records")
		print("CAMPAIGN TABS "+("populated" if known else "fresh")+" complete scales=4")
	# Check actual Normal Hangar at default scale; opening does not launch a sortie.
	live.profile.settings["UI scale"]=100
	var menu:=await title_for()
	await activate(menu.options.get_node("StartNormalRouteQualification"))
	await process_frame
	var hangar:=current_scene
	check(hangar!=menu and hangar.options.has_node("LaunchLiveRoute"),"Visible Normal button opens exact Hangar")
	if hangar!=menu and hangar.options.has_node("LaunchLiveRoute"):
		check(hangar.options.get_node("LaunchLiveRoute").get_index()==2,"Normal launch immediately after title/status")
		for slot in ["Primary","Secondary","Utility"]:
			var picker:OptionButton=hangar.options.find_child("Fit"+slot,true,false)
			check(picker!=null and picker.get_item_icon(picker.selected)!=null,"Existing gear symbol used in "+slot)
		var opener:Button=hangar.options.get_node("RecoveryRoadmap")
		var panel:VBoxContainer=hangar.options.get_node("RecoveryRoadmapPanel")
		check(not panel.visible and panel.get_child_count()==0,"Collapsed recovery roadmap is not eagerly constructed")
		await activate(opener)
		check(panel.visible and panel.get_child_count()>22,"Recovery rows constructed on first actual open")
		var row_count:=panel.get_child_count()
		await activate(opener)
		check(not panel.visible,"Recovery roadmap collapses")
		await activate(opener)
		check(panel.visible and panel.get_child_count()==row_count,"Reopening does not duplicate rows")
	hangar.queue_free();await process_frame;await process_frame
	store.free();print("CAMPAIGN TABS checks=",checks," failures=",failures);quit(int(failures>0))
