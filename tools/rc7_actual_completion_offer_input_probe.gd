extends "rc7_l42_four_modes_smoke.gd"
## Genuine full Normal campaign, actual keyboard/controller selection of both
## completed-campaign offers. No fixture unlocks or synthetic result controls.
var ui_checks:=0
func frames()->void:
	await process_frame;await process_frame;await process_frame;await process_frame
func check_ui(ok:bool,tag:String)->void:
	ui_checks+=1;check(ok,"ACTUAL COMPLETION OFFERS "+tag)
func input(controller:bool,accept:bool=true)->void:
	for down in [true,false]:
		var e:InputEvent
		if controller:
			e=InputEventJoypadButton.new();e.device=0;e.button_index=JOY_BUTTON_A if accept else JOY_BUTTON_B
		else:
			e=InputEventKey.new();e.keycode=KEY_ENTER if accept else KEY_ESCAPE;e.physical_keycode=e.keycode
		e.pressed=down;Input.parse_input_event(e);await process_frame
	await frames()
func action(button:Button,controller:bool)->void:
	check_ui(button!=null and button.is_visible_in_tree() and not button.disabled,"Actual action available")
	if button==null or not button.is_visible_in_tree() or button.disabled:return
	button.grab_focus();await frames();await input(controller)
func caption_fits(button:Button)->bool:
	var n:float=button.get_theme_font("font").get_string_size(button.text,HORIZONTAL_ALIGNMENT_LEFT,-1,button.get_theme_font_size("font_size")).x+button.get_theme_stylebox("normal").get_minimum_size().x
	if button.icon!=null:n+=button.get_theme_constant("icon_max_width")+button.get_theme_constant("h_separation")
	return button.size.x>=n-1.0 and root.get_visible_rect().grow(1.0).encloses(button.get_global_rect())
func verify()->void:
	if not Scope.cyclic_active():printerr("Expected current RC7 export");quit(2);return
	root.size=Vector2i(1280,720)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var initial:Dictionary=live.profile.settings.duplicate(true)
	var settings:=initial.duplicate(true);settings["UI scale"]=175
	check_ui(root.get_node("Access").save(settings),"Actual 175% UI scale saved before entry")
	await frames()
	DirAccess.make_dir_recursive_absolute(Scope.campaign_path().get_base_dir())
	var store:=fresh(Scope.campaign_path());set_integrated(store)
	for tag in ["starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(tag,true)
	Route.open_normal_title(self,store);await scene_changed;await frames()
	var menu:=current_scene
	if menu.options.has_node("Campaign"):await action(menu.options.get_node("Campaign"),false)
	await action(menu.options.get_node("StartNormalRouteQualification"),false)
	var session:Session=current_scene._normal_campaign
	var cleared:=0
	var scene:Sortie
	for i in Session.CHAIN.size():
		var route:String=Session.CHAIN[i]
		var preview:=current_scene.options.find_child("PreviewWeaponTier",true,false) as SpinBox
		var expected:int=session.briefing_entry_tier(store,route)
		check_ui(int(preview.value)==expected,"Actual current Normal briefing minimum/earned rank")
		session._diagnostic_seed=Seed.derive("%032x"%(1501+i),Seed.NORMAL)
		await action(current_scene.options.get_node("LaunchLiveRoute"),i%2==1)
		scene=current_scene as Sortie;await quiet(scene)
		check_ui(proof(scene,Dynamic.NormalRecipes[route]) and scene._normal_campaign==session and scene.run.primary_tier==expected,"Actual Normal source and rank")
		var row:=await actual(scene,i%2==1)
		await frames()
		check_ui(row.clear and row.seconds>=120 and scene._victory_saved,"Actual Normal sector clear "+route)
		print("ACTUAL COMPLETION SECTOR route=",route," seconds=",row.seconds," source_q=",row.source_q," tier=",row.end_tier," saved=",scene._victory_saved)
		if not scene._victory_saved:quit(1);return
		cleared+=1
		if i<5:
			var onward:=scene.get_node("%NextSector") as Button
			check_ui(onward.has_focus() and caption_fits(onward),"Actual Continue focused and readable")
			await input(i%2==0)
			check_ui(current_scene!=scene and current_scene._normal_campaign==session and current_scene._core_campaign_route==Session.CHAIN[i+1],"Actual native Continue enters next same-session Hangar")
	check_ui(session.attest_live_completion(store).get("qualification")==Session.RC2_RECORD_CLASS,"Actual Normal contiguous completion")
	# The harness enters through Route rather than PrivateCoreBoot; use the
	# same actual completion offer attachment called by the boot listener.
	check_ui(preload("res://rc/mode_offer.gd").attach(scene,store),"Actual production result offer attachment")
	await frames()
	var snapshot:Dictionary=store.profile.duplicate(true)
	var bytes:=FileAccess.get_file_as_bytes(store.save_path)
	var expert:=scene.find_child("StartExpertBriefing",true,false) as Button
	var bullet:=scene.find_child("StartBulletHellBriefing",true,false) as Button
	var back:=scene.get_node("%DefeatReturnButton") as Button
	check_ui(expert!=null and bullet!=null and expert.is_visible_in_tree() and bullet.is_visible_in_tree(),"Actual simultaneous independent unlock offers")
	if expert==null or bullet==null:quit(1);return
	check_ui(caption_fits(expert) and caption_fits(bullet) and caption_fits(back) and not expert.get_global_rect().intersects(bullet.get_global_rect()) and not expert.get_global_rect().intersects(back.get_global_rect()) and not bullet.get_global_rect().intersects(back.get_global_rect()),"Distinct fully visible simultaneous offer geometry at 175%")
	print("ACTUAL COMPLETION OFFER RECT expert=",expert.get_global_rect()," bullet=",bullet.get_global_rect()," back=",back.get_global_rect()," viewport=",root.get_visible_rect())
	var before_focus=store.get_meta("rc2_return_focus","")
	for pair in [[expert,"ExpertJourneyBriefing",false],[bullet,"FullBulletBriefing",true]]:
		var offer:Button=pair[0];var controller:bool=pair[2]
		await action(offer,controller)
		var panel:Node=scene.get_node_or_null(pair[1])
		check_ui(panel!=null and offer.focus_mode==Control.FOCUS_NONE,"Actual physical offer opens shared modal")
		if panel==null:quit(1);return
		var launch:=panel.find_child("LaunchExpertStage" if not controller else "LaunchFullBulletStage",true,false) as Button
		var close:=panel.find_child("Back",true,false) as Button
		var source:=panel.find_child("FitSource",true,false) as OptionButton
		check_ui(caption_fits(launch) and caption_fits(close) and not launch.disabled and source.has_focus(),"Actual shared Hangar actions visible and source focus")
		await action(close,not controller)
		check_ui(offer.has_focus() and not is_instance_valid(panel) and store.profile==snapshot and FileAccess.get_file_as_bytes(store.save_path)==bytes and store.get_meta("rc2_return_focus","")==before_focus,"Actual native Back closes offer without changing return metadata/profile")
	check_ui(root.get_node("Access").save(initial),"Restore only generated isolated settings")
	check_ui(live.profile==untouched,"Live settings/profile restored")
	await close_scene(current_scene);store.free()
	print("ACTUAL COMPLETION OFFER INPUT clears=",cleared," ui_checks=",ui_checks," failures=",failures)
	quit(int(failures>0))
