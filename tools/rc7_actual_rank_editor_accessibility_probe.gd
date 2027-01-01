extends "rc7_campaign_tabs_smoke.gd"
## Actual focused LineEdit, not just its unfocused SpinBox parent.
## Campaign ranks are artwork previews; Lab ranks are real entry settings.
func frames()->void:
	await process_frame;await process_frame;await process_frame;await process_frame
func pointer_focus(control:Control)->void:
	var point:=root.get_screen_transform()*control.get_global_transform_with_canvas()*(control.size*.5)
	var motion:=InputEventMouseMotion.new();motion.position=point;motion.global_position=point
	Input.parse_input_event(motion);await frames()
	for down in [true,false]:
		var e:=InputEventMouseButton.new();e.position=point;e.global_position=point;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down
		Input.parse_input_event(e);await frames()

func retire_menu(menu:Node)->void:
	var ref:WeakRef=weakref(menu)
	var players:=menu.find_children("*","AudioStreamPlayer",true,false)
	for p in players:p.stop()
	await frames();OS.delay_msec(75);await frames()
	for p in players:p.stream=null
	players.clear();menu.queue_free();await frames()
	check(ref.get_ref()==null,"Actual completed menu retires")

func read_editor(rank:SpinBox,scroll:ScrollContainer,preview:bool,tag:String)->void:
	var editor:=rank.get_line_edit()
	scroll.ensure_control_visible(rank);await frames()
	await pointer_focus(editor)
	check(root.gui_get_focus_owner()==editor and editor.has_focus(),"Physical transformed pointer focuses actual rank editor "+tag)
	check(scroll.get_global_rect().encloses(editor.get_global_rect()),"Focused editor completely visible "+tag)
	var role:="Weapon tier artwork preview" if preview else "Entry weapon tier"
	var context_ok:bool=editor.accessibility_name==role and editor.accessibility_name==rank.accessibility_name
	var desc:String=editor.accessibility_description
	var truthful:bool=desc==rank.accessibility_description and editor.tooltip_text==rank.tooltip_text and not desc.is_empty() and not editor.tooltip_text.is_empty()
	if preview:truthful=truthful and "preview" in desc.to_lower() and "does not change your sortie entry tier" in desc
	else:truthful=truthful and "test entry" in desc.to_lower() and ("1–%d"%int(rank.max_value)) in desc
	print("RANK EDITOR ",tag," role=",editor.accessibility_name," description=",desc," parent=",rank.accessibility_name," context=",context_ok," truthful=",truthful)
	check(context_ok,"Actual focused editor has correct context distinct from other rank kind "+tag)
	check(truthful,"Actual focused editor has truthful range and consequence help "+tag)
	check(rank.min_value==1 and rank.value>=rank.min_value and rank.value<=rank.max_value,"Original rank range remains valid "+tag)

func verify()->void:
	if not Scope.cyclic_active():quit(2);return
	store=Store.new();store.save_path=Scope.campaign_path()
	for k in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(k,true)
	var history:Dictionary=store._read_valid(OS.get_environment("PERF_FIXTURE"))
	if history.is_empty():quit(2);return
	store.profile=history.duplicate(true);var career:Dictionary=store.profile.duplicate(true)
	var live:=root.get_node("LocalProfile");var access:=root.get_node("Access")
	var initial:Dictionary=live.profile.settings.duplicate(true)
	var scales:=[100,125,150,175]
	var sizes:=[Vector2i(540,720),Vector2i(1280,720),Vector2i(1024,768),Vector2i(1920,1080)]
	var hangars:=0;var labs:=0
	var specs:=[["normal","StartNormalRouteQualification",""],["expert","ExpertCampaign","ExpertJourneyBriefing"],["bullet_campaign","BulletHellCampaign","FullBulletBriefing"],["expert_bullet_campaign","ExpertBulletHellCampaign","FullBulletBriefing"]]
	for i in scales.size():
		root.size=sizes[i];await frames()
		var settings:=initial.duplicate(true);settings["UI scale"]=scales[i]
		check(access.save(settings),"Save actual scale fixture")
		var profile:Dictionary=live.profile.duplicate(true);var bytes:=FileAccess.get_file_as_bytes(live.save_path)
		for spec in specs:
			var title:=await title_for()
			await keyboard_activate(title.campaign_tabs_control().get_node("CampaignTab"+String(spec[0]).to_pascal_case()))
			await keyboard_activate(title.options.get_node(String(spec[1])))
			var shell:=current_scene if spec[0]=="normal" else title.get_node_or_null(String(spec[2]))
			if shell==null:quit(2);return
			var rank:=shell.find_child("PreviewWeaponTier",true,false) as SpinBox
			var node:=rank.get_parent_control()
			while node!=null and not node is ScrollContainer:node=node.get_parent_control()
			var scroll:=node as ScrollContainer
			if scroll==null:quit(2);return
			var before:float=rank.value
			await read_editor(rank,scroll,true,"Hangar %s/%d"%[spec[0],scales[i]])
			check(rank.max_value==30 and rank.value==before and live.profile==profile and FileAccess.get_file_as_bytes(live.save_path)==bytes and store.profile==career,"Preview metadata and physical focus change no stored selection or profile")
			hangars+=1
			await retire_menu(current_scene)
	var boot:=preload("res://rc/private_boot.gd").new();boot.name="PrivateCoreBoot";root.add_child(boot);await scene_changed;await frames()
	var boot_career:Dictionary=boot._store.profile.duplicate(true)
	for i in scales.size():
		root.size=sizes[i];await frames()
		var settings:=initial.duplicate(true);settings["UI scale"]=scales[i]
		check(access.save(settings),"Save actual Lab scale fixture")
		boot.return_to_extras();await scene_changed;await frames()
		var title:=current_scene
		if title.options.has_node("Extras"):await keyboard_activate(title.options.get_node("Extras"))
		await keyboard_activate(title.options.get_node("TestLab"))
		await frames()
		var lab:=current_scene
		if lab==title:quit(2);return
		var profile:Dictionary=live.profile.duplicate(true);var bytes:=FileAccess.get_file_as_bytes(live.save_path)
		var loaner:Dictionary=lab.store.profile.duplicate(true)
		var scroll:=lab.page.get_parent() as ScrollContainer
		for mode_index in lab.mode.item_count:
			scroll.ensure_control_visible(lab.mode);await frames()
			await keyboard_activate(lab.mode)
			var popup:PopupMenu=lab.mode.get_popup()
			if not popup.visible:quit(2);return
			popup.set_focused_item(mode_index);await frames();await key(KEY_ENTER)
			var expected:String=lab.mode.get_item_metadata(mode_index)
			check(lab.mode.get_selected_metadata()==expected,"Actual Lab mode selected "+expected)
			var tier_before:float=lab.rank.value
			await read_editor(lab.rank,scroll,false,"Lab %s/%d"%[expected,scales[i]])
			check(lab.rank.max_value==preload("res://rc/test_lab.gd").current_rank_cap(expected) and lab.rank.value==tier_before and live.profile==profile and FileAccess.get_file_as_bytes(live.save_path)==bytes and lab.store.profile==loaner and boot._store.profile==boot_career,"Actual entry role and mode range leave profiles untouched")
			labs+=1
		await retire_menu(lab)
	check(access.save(initial),"Restore isolated original settings")
	check(hangars==16 and labs==20 and store.profile==career and boot._store.profile==boot_career,"Complete actual Hangar and Lab editor matrix")
	boot.free();await frames();store.free();await frames()
	print("RANK EDITOR ACCESSIBILITY hangars=",hangars," labs=",labs," checks=",checks," failures=",failures)
	quit(int(failures!=0))
