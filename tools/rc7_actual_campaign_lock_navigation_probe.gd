extends "rc7_campaign_tabs_smoke.gd"
## Real fresh-profile locked campaign and replay actions. Actual keyboard and
## controller acceptance must not advance, prepare a source or modify a profile.
const MODE_IDS:=["normal","expert","bullet_campaign","expert_bullet_campaign"]
const OPENER_IDS:=["StartNormalRouteQualification","ExpertCampaign","BulletHellCampaign","ExpertBulletHellCampaign"]
const PREFIXES:=["Replay","ExpertReplay","BulletCampaignReplay","ExpertBulletCampaignReplay"]
var cases:=0
var denials:=0
func frames()->void:
	await process_frame;await process_frame;await process_frame;await process_frame
func check_lock(menu:Node,button:Button,tag:String,career:Dictionary,saved:Dictionary,bytes:PackedByteArray)->void:
	var scroll:ScrollContainer=menu._menu_scroll
	scroll.ensure_control_visible(button);await frames()
	check(button.disabled and button.is_visible_in_tree() and scroll.get_global_rect().grow(1.0).encloses(button.get_global_rect()),"Actual locked action visible and disabled "+tag)
	var minimum:float=button.get_theme_font("font").get_string_size(button.text,HORIZONTAL_ALIGNMENT_LEFT,-1,button.get_theme_font_size("font_size")).x+button.get_theme_stylebox("normal").get_minimum_size().x
	if button.icon!=null:minimum+=button.get_theme_constant("icon_max_width")+button.get_theme_constant("h_separation")
	check(button.size.x>=minimum-1.0,"Actual available width holds full caption "+tag)
	button.grab_focus();await frames()
	check(button.has_focus(),"Locked action explanatory focus retained "+tag)
	await key(KEY_ENTER);await frames();await joy(JOY_BUTTON_A);await frames()
	var live:=root.get_node("LocalProfile")
	check(current_scene==menu and button.has_focus() and button.disabled and menu.panel.visible and menu.get_node_or_null("ExpertJourneyBriefing")==null and menu.get_node_or_null("FullBulletBriefing")==null,"Native accepts do not open locked mode or replay "+tag)
	check(store.profile==career and live.profile==saved and FileAccess.get_file_as_bytes(live.save_path)==bytes and not store.has_meta("rc2_return_page") and not store.has_meta("rc2_return_focus"),"Denied action never modifies profile or return authority "+tag)
	denials+=1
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
		var fixture:=original.duplicate(true);fixture["UI scale"]=scales[i]
		check(root.get_node("Access").save(fixture),"Isolated UI scale saved")
		var saved:Dictionary=live.profile.duplicate(true);var bytes:=FileAccess.get_file_as_bytes(live.save_path)
		var menu:=await title_for()
		var tabs:Control=menu.campaign_tabs_control()
		for index in 4:
			var tab:=tabs.get_node("CampaignTab"+MODE_IDS[index].to_pascal_case()) as Button
			if i%2==0:await keyboard_activate(tab)
			else:await joy_activate(tab)
			await frames()
			check(tab.button_pressed,"Actual mode tab selected "+MODE_IDS[index])
			var opener:=menu.options.get_node(OPENER_IDS[index]) as Button
			if index==0:
				check(not opener.disabled and not menu.options.get_node("ReplayOrbitalDefense").disabled,"Fresh Normal entry and first replay alone available")
			else:
				var detail:=opener.get_parent().get_child(opener.get_index()+1) as Label
				check(detail!=null and detail.is_visible_in_tree() and detail.text==("Clear Normal to unlock." if index in [1,2] else "Clear Expert to unlock."),"Visible locked mode names actual prerequisite "+MODE_IDS[index])
				await check_lock(menu,opener,"%d/%s"%[scales[i],MODE_IDS[index]],career,saved,bytes)
			for route in Route.CHAIN:
				if index==0 and route=="orbital_defense":continue
				var replay:=menu.options.get_node(PREFIXES[index]+String(route).to_pascal_case()) as Button
				check("Locked" in replay.text,"Actual replay label explicitly locked "+route)
				await check_lock(menu,replay,"%d/%s/%s"%[scales[i],MODE_IDS[index],route],career,saved,bytes)
			cases+=1
		var witness:WeakRef=weakref(menu)
		var players:=menu.find_children("*","AudioStreamPlayer",true,false)
		for p in players:p.stop()
		await frames();OS.delay_msec(75);await frames()
		for p in players:p.stream=null
		players.clear();menu.queue_free();await frames()
		check(witness.get_ref()==null,"Actual title retired")
	check(root.get_node("Access").save(original),"Restore isolated original settings")
	check(cases==16 and denials==104 and store.profile==career,"Complete lock and denial inventory; profile unchanged")
	store.free();await frames()
	print("ACTUAL CAMPAIGN LOCK NAVIGATION cases=",cases," denials=",denials," checks=",checks," failures=",failures)
	quit(int(failures!=0))
