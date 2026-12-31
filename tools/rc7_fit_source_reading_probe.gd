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
	for index in 2:
		history.preset_slots[index]={"name":"Long Range Recovery Formation "+("A" if index==0 else "B"),"gear":history.equipment.duplicate(true),"style":history.equipped_style,"choices":history.appearance_choices.duplicate(true)}
	if not store._valid(history):printerr("Invalid generated preset fixture");quit(2);return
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
			var picker:=shell.find_child("FitSource",true,false) as OptionButton
			if picker==null:printerr("Missing FitSource");quit(2);return
			scroll.ensure_control_visible(picker);picker.grab_focus();await frames()
			for slot in 2:
				var index:=-1
				for p in picker.item_count:
					if picker.get_item_metadata(p)==slot:index=p
				if index<0:printerr("Missing saved preset");quit(2);return
				if input_method=="keyboard":await key_event(KEY_ENTER)
				else:await joy_event(JOY_BUTTON_A)
				var popup:=picker.get_popup()
				var opened:=popup.visible
				if opened:
					popup.set_focused_item(index);await frames()
					if input_method=="keyboard":await key_event(KEY_ENTER)
					else:await joy_event(JOY_BUTTON_A)
				await frames()
				var input_selected:bool=picker.get_selected_metadata()==slot
				if not input_selected:
					# Report actual popup input separately. This fallback calls
					# the real selection signal to isolate label layout.
					popup.hide();popup.index_pressed.emit(index);await frames()
				var name:String=history.preset_slots[slot].name
				var selected:=picker.get_item_text(picker.selected)
				var font:=picker.get_theme_font("font")
				var need:=font.get_string_size(selected,HORIZONTAL_ALIGNMENT_LEFT,-1,picker.get_theme_font_size("font_size")).x
				var style:=picker.get_theme_stylebox("normal")
				var arrow:=picker.get_theme_icon("arrow")
				var available:=picker.size.x-style.get_minimum_size().x-(arrow.get_width() if arrow!=null else 0)-picker.get_theme_constant("h_separation")
				var detail:=shell.find_child("FitSourceSelected",true,false) as Label
				var accessible:=name in picker.accessibility_description and name in picker.tooltip_text
				var visible_full:=need<=available or (detail!=null and detail.visible and name in detail.text and root.get_visible_rect().encloses(detail.get_global_rect()) and scroll.get_global_rect().encloses(detail.get_global_rect()) and detail.size.y>=detail.get_line_count()*detail.get_theme_font("font").get_height(detail.get_theme_font_size("font_size"))-1)
				var bounds:=scroll.get_global_rect().encloses(picker.get_global_rect()) and root.get_visible_rect().encloses(picker.get_global_rect())
				var arrangement:=picker.get_parent().get_parent().get_parent() as Control
				var arrangement_fits:=root.get_visible_rect().encloses(arrangement.get_global_rect())
				print("FIT SOURCE READ ",mode," ",input_method," scale=",scale," slot=",slot," popup=",opened," input_selected=",input_selected," metadata=",picker.get_selected_metadata()," need=",need," available=",available," visible=",visible_full," accessible=",accessible," bounds=",bounds," arrangement=",arrangement_fits," actual_rect=",picker.get_global_rect()," viewport=",root.get_visible_rect()," profile=",store.profile==history)
				var capture_dir:=OS.get_environment("RC7_UI_CAPTURE_DIR")
				if scale==175 and input_method=="keyboard" and not capture_dir.is_empty() and DisplayServer.get_name()!="headless":
					await RenderingServer.frame_post_draw
					var image:=root.get_texture().get_image()
					if image==null or image.is_empty() or image.save_png(capture_dir.path_join("fit-source-%d-%d-175.png"%[mode,slot]))!=OK:failed+=1
				if not opened or not input_selected or picker.get_selected_metadata()!=slot or not visible_full or not accessible or not bounds or not arrangement_fits or store.profile!=history:failed+=1

			if is_instance_valid(current_scene):current_scene.queue_free()
			await frames()
	print("FIT SOURCE READ failures=",failed)
	store.free();quit(failed)
