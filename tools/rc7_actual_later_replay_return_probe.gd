extends "rc7_campaign_tabs_smoke.gd"
## Real later-sector replay from all four modes. Physical Pause/Back must
## restore the exact deep-scrolled route card and retire the live aliases.
const MODE_IDS:=["normal","expert","bullet_campaign","expert_bullet_campaign"]
const PREFIXES:=["Replay","ExpertReplay","BulletCampaignReplay","ExpertBulletCampaignReplay"]
const Carry:=preload("res://profile/campaign_rank_carry.gd")
var cases:=0
func frames()->void:
	await process_frame;await process_frame;await process_frame;await process_frame
func action(button:Button,kind:int)->void:
	match kind:
		0:await keyboard_activate(button)
		1:await joy_activate(button)
		2:await click(button)
	await frames()
func quiet(scene:Node)->void:
	scene.set_physics_process(false);scene._ship.set_physics_process(false)
	var players:=scene.find_children("*","AudioStreamPlayer",true,false)+scene.find_children("*","AudioStreamPlayer2D",true,false)
	for p in players:p.stop()
	await frames();OS.delay_msec(75);await frames()
	for p in players:p.stream=null
func inspect(index:int,route:String,scale:int,kind:int)->void:
	var title:=await title_for()
	await action(title.campaign_tabs_control().get_node("CampaignTab"+MODE_IDS[index].to_pascal_case()),kind)
	var opener_name:String=PREFIXES[index]+route.to_pascal_case()
	var opener:=title.options.get_node(opener_name) as Button
	title._menu_scroll.ensure_control_visible(opener);await frames()
	check(opener.visible and not opener.disabled and title._menu_scroll.get_global_rect().grow(1.0).encloses(opener.get_global_rect()),"Actual later replay action visible and owned")
	await action(opener,(kind+1)%3)
	var shell:Node=current_scene if index==0 else title.get_node_or_null("ExpertJourneyBriefing" if index==1 else "FullBulletBriefing")
	check(is_instance_valid(shell),"Actual replay Hangar opened")
	if not is_instance_valid(shell):return
	var launch:=shell.find_child("LaunchLiveRoute" if index==0 else ("LaunchExpertStage" if index==1 else "LaunchFullBulletStage"),true,false) as Button
	var preview:=shell.find_child("PreviewWeaponTier",true,false) as SpinBox
	var expected:int=(Carry.EXPERT_BASE if index in [1,3] else Carry.NORMAL_BASE)[Route.CHAIN.find(route)]
	var cap:int=30 if index in [1,3] else 20
	var fit_status:=shell.find_child("FitStatus",true,false) as Label
	var tag:="%d/%s/%s"%[scale,MODE_IDS[index],route]
	check(int(preview.value)==expected and "entry T%d / %d"%[expected,cap] in fit_status.text and not launch.disabled,"Actual later replay has truthful fixed entry tier "+tag)
	var career:Dictionary=store.profile.duplicate(true)
	var live:=root.get_node("LocalProfile")
	var profile:Dictionary=live.profile.duplicate(true);var bytes:=FileAccess.get_file_as_bytes(live.save_path)
	await action(launch,(kind+2)%3)
	var scene:=current_scene
	check(scene!=null and scene.has_method("_show_results") and scene.sector_id==route and scene.run.primary_tier==expected and scene.run.primary_tier_cap==cap,"Actual later replay source/cap/rank launched "+tag)
	if scene==null or not scene.has_method("_show_results"):return
	await quiet(scene)
	var origin:Dictionary=scene._normal_campaign.origin() if index==0 else scene._expert_journey.origin()
	check(origin.kind=="standalone" and origin.mode==MODE_IDS[index],"Actual replay never becomes live campaign origin "+tag)
	var nav:=scene.get_node("Navigation")
	if kind==2:await click(nav.opener)
	else:await key(KEY_ESCAPE)
	await frames()
	check(paused and nav.panel.visible and nav.options.get_node("Resume").has_focus(),"Actual replay pause action "+tag)
	var back:Button=nav.options.get_node("BackToCampaign")
	var witness:WeakRef=weakref(scene)
	var alias:StringName=scene.control_action(&"primary_fire")
	var secondary:StringName=scene.control_action(&"secondary_fire")
	await action(back,(kind+1)%3)
	var returned:=current_scene
	check(not paused and witness.get_ref()==null and not InputMap.has_action(alias) and not InputMap.has_action(secondary) and returned.has_method("campaign_tabs_control"),"Actual Back retires live sortie and aliases "+tag)
	if not returned.has_method("campaign_tabs_control"):return
	var tab:=returned.campaign_tabs_control().get_node("CampaignTab"+MODE_IDS[index].to_pascal_case()) as Button
	var card:=returned.options.get_node(opener_name) as Button
	var scroll:ScrollContainer=returned._menu_scroll
	var bounds:=scroll.get_global_rect()
	check(tab.button_pressed and card.has_focus() and card.visible and not card.disabled,"Actual Back restores original mode/replay focus "+tag)
	check(bounds.grow(1.0).encloses(card.get_global_rect()) and root.get_visible_rect().grow(1.0).encloses(card.get_global_rect()),"Restored actual focused card visible without additional input "+tag)
	check(store.profile==career and live.profile==profile and FileAccess.get_file_as_bytes(live.save_path)==bytes,"Replay abandonment and Back bank nothing "+tag)
	print("ACTUAL LATER REPLAY RETURN ",tag," focus=",card.has_focus()," card=",card.get_global_rect()," body=",bounds," scroll=",scroll.scroll_vertical)
	await quiet_title(returned);cases+=1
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
	var routes:=["dead_colony","crimson_nebula","the_hive","final_armada"]
	for i in scales.size():
		root.size=sizes[i];await frames()
		var fixture:=original.duplicate(true);fixture["UI scale"]=scales[i]
		check(root.get_node("Access").save(fixture),"Isolated UI scale saved")
		for index in ([0,1,2,3] if i==3 else [i,(i+2)%4]):await inspect(index,routes[i],scales[i],(i+index)%3)
	check(root.get_node("Access").save(original),"Restore isolated original settings")
	check(cases==10 and store.profile==history,"Complete matrix; permanent history preserved")
	store.free();await frames()
	print("ACTUAL LATER REPLAY RETURN cases=",cases," checks=",checks," failures=",failures)
	quit(int(failures!=0))
