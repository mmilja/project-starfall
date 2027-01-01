extends "rc7_campaign_tabs_smoke.gd"
func chosen(button:Button,controller:bool)->void:
	if controller:await joy_activate(button)
	else:await keyboard_activate(button)
func select_source(source:OptionButton,scroll:ScrollContainer,metadata:int,controller:bool)->void:
	var index:=-1
	for i in source.item_count:
		if source.get_item_metadata(i)==metadata:index=i
	check(index>=0 and not source.is_item_disabled(index),"Actual requested source available "+str(metadata))
	if index<0:return
	scroll.ensure_control_visible(source);await process_frame;await process_frame
	await chosen(source,controller)
	var popup:=source.get_popup()
	check(popup.visible,"Physical source popup open")
	if popup.visible:
		popup.set_focused_item(index);await process_frame
		if controller:await joy(JOY_BUTTON_A)
		else:await key(KEY_ENTER)
	await process_frame;await process_frame
	check(source.get_selected_metadata()==metadata,"Actual requested source selected")
# Functional evidence and native captures precede all cleanup. Stop the
# actual title mixer players, wait for the mixer, then clear the streams and
# retire the scene. The strict hosted error check and original count stay intact.
func retire_completed_menu(menu:Node)->bool:
	var witness:WeakRef=weakref(menu)
	var players:Array[Node]=menu.find_children("*","AudioStreamPlayer",true,false)
	for player in players:
		(player as AudioStreamPlayer).stop()
	for i in 4:await process_frame
	OS.delay_msec(75)
	for i in 4:await process_frame
	for player in players:
		(player as AudioStreamPlayer).stream=null
	players.clear()
	menu.queue_free()
	for i in 4:await process_frame
	return witness.get_ref()==null

func verify()->void:
	if not Scope.cyclic_active():quit(2);return
	root.size=Vector2i(720,960)
	store=Store.new();store.save_path=Scope.campaign_path()
	for k in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(k,true)
	var history:Dictionary=store._read_valid(OS.get_environment("PERF_FIXTURE"))
	if history.is_empty():quit(2);return
	store.profile=history.duplicate(true)
	var equipped:Dictionary=FitView.Fit.current_draft(store)
	var stale:Dictionary=equipped.duplicate(true)
	stale.gear.primary="retired_primary_fixture"
	store.profile.preset_slots[0]={"name":"Retired primary fixture","gear":stale.gear,"style":stale.style,"choices":stale.choices}
	check(store._valid(store.profile),"Valid historical fixture plus retired saved module")
	var career:Dictionary=store.profile.duplicate(true)
	var live:=root.get_node("LocalProfile")
	var original:Dictionary=live.profile.settings.duplicate(true)
	var cases:=0
	var retired:=0
	var modes:=[["expert","ExpertCampaign","ExpertJourneyBriefing","LaunchExpertStage"],["bullet_campaign","BulletHellCampaign","FullBulletBriefing","LaunchFullBulletStage"],["expert_bullet_campaign","ExpertBulletHellCampaign","FullBulletBriefing","LaunchFullBulletStage"]]
	for scale in [100,125,150,175]:
		var settings:Dictionary=original.duplicate(true);settings["UI scale"]=scale
		check(root.get_node("Access").save(settings),"Save actual fixture")
		var profile:Dictionary=live.profile.duplicate(true)
		var bytes:=FileAccess.get_file_as_bytes(live.save_path)
		for spec in modes:
			var controller:bool=scale in [125,175]
			var tag:="%d/%s"%[scale,spec[0]]
			var menu:=await title_for()
			await chosen(menu.campaign_tabs_control().get_node("CampaignTab"+String(spec[0]).to_pascal_case()),controller)
			var opener:=menu.options.get_node(String(spec[1])) as Button
			await chosen(opener,controller)
			var shell:=menu.get_node_or_null(String(spec[2]))
			if shell==null:quit(2);return
			var scroll:=shell.find_child("HangarBodyScroll",true,false) as ScrollContainer
			var source:=shell.find_child("FitSource",true,false) as OptionButton
			var primary:=shell.find_child("ExpertFitPrimary",true,false) as OptionButton
			var compare:=shell.find_child("CompareEquippedFit",true,false) as Button
			var detail:=shell.find_child("FitComparison",true,false) as Label
			var art:=shell.find_child("FitPreview",true,false)
			var summary:=shell.find_child("PrimaryEquipmentCard",true,false).find_child("RoleSummary",true,false) as Label
			var status:=shell.find_child("FitStatus",true,false) as Label
			var launch:=shell.find_child(String(spec[3]),true,false) as Button
			var back:=shell.find_child("Back",true,false) as Button
			await select_source(source,scroll,-1,controller)
			check(not launch.disabled and art._valid,"Actual equipped fit enabled "+tag)
			scroll.ensure_control_visible(compare);await process_frame;await process_frame
			await chosen(compare,controller);await process_frame;await process_frame
			var old_text:=detail.text
			var old_art:String=art.accessibility_description
			var old_summary:=summary.text
			check(detail.visible and not old_text.is_empty() and not old_art.is_empty() and not old_summary.is_empty(),"Actual old valid comparison shown "+tag)
			await select_source(source,scroll,0,controller)
			var actual_draft:Dictionary=FitView.Fit.preset_draft(store,0)
			var denial:Dictionary=FitView.Fit.inspect(store,"orbital_defense",actual_draft,true)
			check(primary.get_selected_metadata()=="retired_primary_fixture" and primary.is_item_disabled(primary.selected) and launch.disabled and not denial.ok and status.text==denial.reason and detail.visible,"New locked metadata, actual first denial and comparison visible "+tag)
			var art_ok:bool=art._draft.gear==actual_draft.gear and not art._valid and art.accessibility_description=="Unavailable fitting."
			var info_ok:bool=summary.text=="Unavailable saved module" and primary.accessibility_description=="Unavailable saved module"
			var comparison_ok:bool=detail.text!=old_text and "Comparison unavailable" in detail.text and status.text in detail.text
			check(art_ok,"Actual preview reflects locked fit "+tag)
			check(info_ok,"Actual role and accessibility reflect locked fit "+tag)
			check(comparison_ok,"Actual comparison not stale "+tag)
			check(root.get_visible_rect().encloses(launch.get_global_rect()) and root.get_visible_rect().encloses(back.get_global_rect()) and store.profile==career and live.profile==profile and FileAccess.get_file_as_bytes(live.save_path)==bytes and current_scene==menu,"Fixed actions and profiles untouched "+tag)
			if scale==175:await capture_panel("alternate-stale-"+String(spec[0]))
			print("C25 LOCKED FIT scale=",scale," mode=",spec[0]," art=",art_ok," info=",info_ok," comparison=",comparison_ok)
			await select_source(source,scroll,-1,controller)
			check(not launch.disabled and art._valid and art.accessibility_description==old_art and summary.text==old_summary and detail.text==old_text and store.profile==career,"Actual Equipped restores admitted fit "+tag)
			if controller:await joy(JOY_BUTTON_B)
			else:await key(KEY_ESCAPE)
			await process_frame;await process_frame
			check(menu.get_node_or_null(String(spec[2]))==null and opener.has_focus() and current_scene==menu and store.profile==career,"Actual Back restores original campaign opener "+tag)
			cases+=1
			if await retire_completed_menu(menu):retired+=1
			else:failures+=1;printerr("Actual completed menu did not retire")
	check(root.get_node("Access").save(original),"Restore exact isolated original")
	check(cases==12 and store.profile==career,"Twelve actual locked source cases")
	store.free()
	for i in 4:await process_frame
	print("C25 LOCKED FIT RETIREMENT cases=",cases," retired=",retired)
	print("C25 LOCKED FIT cases=",cases," checks=",checks," failures=",failures)
	quit(int(failures!=0))
