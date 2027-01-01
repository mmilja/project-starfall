extends "rc7_campaign_tabs_smoke.gd"
## Real campaign entry and accepted fatal contact followed by physical result
## navigation. The isolated T1 setup is a result-boundary fixture, not a balance
## sample or a simulated campaign completion.
const MODE_IDS:=["normal","expert","bullet_campaign","expert_bullet_campaign"]
const OPENER_IDS:=["StartNormalRouteQualification","ExpertCampaign","BulletHellCampaign","ExpertBulletHellCampaign"]
var cases:=0
func frames()->void:
	await process_frame;await process_frame;await process_frame;await process_frame
func action(button:Button,controller:bool)->void:
	if controller:await joy_activate(button)
	else:await keyboard_activate(button)
	await frames()
func quiet(scene:Node)->void:
	scene.set_physics_process(false);scene._ship.set_physics_process(false)
	var players:=scene.find_children("*","AudioStreamPlayer",true,false)+scene.find_children("*","AudioStreamPlayer2D",true,false)
	for p in players:p.stop()
	await frames();OS.delay_msec(75);await frames()
	for p in players:p.stream=null
func inspect(index:int,scale:int,controller:bool)->void:
	var title:=await title_for()
	await action(title.campaign_tabs_control().get_node("CampaignTab"+MODE_IDS[index].to_pascal_case()),controller)
	await action(title.options.get_node(OPENER_IDS[index]),controller)
	var shell:Node=current_scene if index==0 else title.get_node_or_null("ExpertJourneyBriefing" if index==1 else "FullBulletBriefing")
	check(is_instance_valid(shell),"Actual mode Hangar entered")
	if not is_instance_valid(shell):return
	var launch:=shell.find_child("LaunchLiveRoute" if index==0 else ("LaunchExpertStage" if index==1 else "LaunchFullBulletStage"),true,false) as Button
	var career:Dictionary=store.profile.duplicate(true)
	var live:=root.get_node("LocalProfile")
	var profile:Dictionary=live.profile.duplicate(true);var bytes:=FileAccess.get_file_as_bytes(live.save_path)
	await action(launch,controller)
	for i in 300:
		if current_scene!=null and current_scene.has_method("_show_results"):break
		await process_frame
	var scene:=current_scene
	var tag:="%d/%s/%s"%[scale,MODE_IDS[index],"controller" if controller else "keyboard"]
	check(scene!=null and scene.has_method("_show_results") and scene.sector_id=="orbital_defense","Actual Orbital sortie entry "+tag)
	if scene==null or not scene.has_method("_show_results"):return
	await quiet(scene)
	check(scene.run.is_alive() and scene.run.primary_tier>1,"Actual live entry before controlled terminal contact "+tag)
	# Exercise the exact established fatal-boundary pattern; never synthesize
	# a victory, reward, source receipt, or unlock.
	scene.run.primary_tier=1;scene.run.passive_shields=0
	scene._launch_terminal_bolt(scene._ship.position,Vector2.DOWN)
	scene._physics_process(1.0/60.0);await frames()
	var retry:=scene.get_node("%RetryButton") as Button
	var back:=scene.get_node("%DefeatReturnButton") as Button
	var result_title:=scene.get_node("%ResultTitle") as Label
	var viewport:=root.get_visible_rect()
	check(not scene.run.is_alive() and scene._defeat_menu.visible and result_title.text=="Sortie lost","Actual accepted terminal contact opens defeat Results "+tag)
	check(retry.has_focus() and retry.visible and back.visible and not scene.get_node("%NextSector").visible and not scene.get_node("%SaveRetry").visible,"Defeat enables only relevant fixed actions "+tag)
	check(viewport.grow(1.0).encloses(retry.get_global_rect()) and viewport.grow(1.0).encloses(back.get_global_rect()) and not retry.get_global_rect().intersects(back.get_global_rect()),"Both result actions fully visible and nonoverlapping "+tag)
	check(back.text=="Back to Campaign" and back.tooltip_text==back.text,"Visible Return caption matches target tooltip "+tag)
	caption_visible(back)
	# Use real focus traversal, not direct signal or arbitrary grab_focus.
	for i in 8:
		if back.has_focus():break
		if controller:
			var owner:=root.gui_get_focus_owner()
			var offset:=back.get_global_rect().get_center()-owner.get_global_rect().get_center()
			await joy(JOY_BUTTON_DPAD_RIGHT if absf(offset.x)>=absf(offset.y) and offset.x>0 else (JOY_BUTTON_DPAD_LEFT if absf(offset.x)>=absf(offset.y) else (JOY_BUTTON_DPAD_DOWN if offset.y>0 else JOY_BUTTON_DPAD_UP)))
		else:await key(KEY_TAB)
	check(back.has_focus(),"Native traversal can reach return action "+tag)
	if not back.has_focus():back.grab_focus();await frames()
	var witness:WeakRef=weakref(scene)
	if controller:await joy(JOY_BUTTON_A)
	else:await key(KEY_ENTER)
	await frames()
	var returned:=current_scene
	check(witness.get_ref()==null and returned!=null and returned.has_method("campaign_tabs_control"),"Actual Back retires sortie and returns to title "+tag)
	if returned==null or not returned.has_method("campaign_tabs_control"):return
	var tabs:Control=returned.campaign_tabs_control()
	var opener:=returned.options.get_node_or_null(OPENER_IDS[index]) as Button
	check(tabs!=null and tabs.get_node("CampaignTab"+MODE_IDS[index].to_pascal_case()).button_pressed and opener!=null and opener.has_focus() and opener.visible,"Actual Back restores original mode and action focus "+tag)
	check(store.profile==career and live.profile==profile and FileAccess.get_file_as_bytes(live.save_path)==bytes,"Defeat/return preserves permanent profile and preferences "+tag)
	print("RESULT RETURN ",tag," focus=",root.gui_get_focus_owner()," career=",store.profile==career)
	await quiet_title(returned)
	cases+=1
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
	for i in scales.size():
		root.size=sizes[i];await frames()
		var fixture:=original.duplicate(true);fixture["UI scale"]=scales[i]
		check(root.get_node("Access").save(fixture),"Isolated UI scale saved")
		for index in 4:await inspect(index,scales[i],(i+index)%2==1)
	check(root.get_node("Access").save(original),"Restore isolated original settings")
	check(cases==16 and store.profile==history,"Complete matrix; permanent history preserved")
	store.free();await frames()
	print("ACTUAL RESULT RETURN cases=",cases," checks=",checks," failures=",failures)
	quit(int(failures!=0))
