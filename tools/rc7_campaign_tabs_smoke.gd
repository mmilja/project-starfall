extends SceneTree
## Actual exported RC7 UI with generated (not player) fixture. No gameplay changes.
const Store:=preload("res://profile/local_profile.gd")
const Scope:=preload("res://rc/private_scope.gd")
const Route:=preload("res://profile/campaign_route_contract.gd")
const FitView:=preload("res://rc/campaign_fit_view.gd")
const MODES:={"normal":"StartNormalRouteQualification","expert":"ExpertCampaign","bullet_campaign":"BulletHellCampaign","expert_bullet_campaign":"ExpertBulletHellCampaign"}
var failures:=0
var checks:=0
var comparison_alternates:=0
var comparison_beams:=0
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
func joy(button_index:JoyButton)->void:
	var event:=InputEventJoypadButton.new()
	event.device=0;event.button_index=button_index;event.pressed=true
	Input.parse_input_event(event);await process_frame
	event=InputEventJoypadButton.new()
	event.device=0;event.button_index=button_index;event.pressed=false
	Input.parse_input_event(event);await process_frame;await process_frame

func joy_activate(button:Button)->void:
	check(button!=null and button.is_visible_in_tree() and not button.disabled,"Controller action visible and enabled")
	if button==null or not button.is_visible_in_tree() or button.disabled:return
	button.grab_focus();await joy(JOY_BUTTON_A)

func keyboard_activate(button:Button)->void:
	check(button!=null and button.is_visible_in_tree() and not button.disabled,"Keyboard action visible and enabled")
	if button==null or not button.is_visible_in_tree() or button.disabled:return
	button.grab_focus()
	var event:=InputEventKey.new();event.keycode=KEY_ENTER;event.physical_keycode=KEY_ENTER;event.pressed=true
	Input.parse_input_event(event);await process_frame
	event=InputEventKey.new();event.keycode=KEY_ENTER;event.physical_keycode=KEY_ENTER;event.pressed=false
	Input.parse_input_event(event);await process_frame;await process_frame

func key(code:Key)->void:
	var event:=InputEventKey.new();event.keycode=code;event.physical_keycode=code;event.pressed=true
	Input.parse_input_event(event);await process_frame
	event=InputEventKey.new();event.keycode=code;event.physical_keycode=code;event.pressed=false
	Input.parse_input_event(event);await process_frame;await process_frame

func remap_pause(live:Node)->Dictionary:
	var original:Dictionary=live.profile.settings.duplicate(true)
	var remapped:=original.duplicate(true);remapped["drill_pause"]={"key":KEY_P}
	check(root.get_node("Access").save(remapped),"Fixture remaps pause")
	return original

func click(button:Button)->void:
	check(button!=null and button.is_visible_in_tree() and not button.disabled,"Visible enabled pointer action")
	if button==null or not button.is_visible_in_tree() or button.disabled:return
	# Synthetic pointer events use window coordinates, not logical canvas
	# coordinates. The native display preview can change the stretch transform.
	var point:=button.get_viewport().get_screen_transform()*button.get_global_transform_with_canvas()*(button.size*0.5)
	var motion:=InputEventMouseMotion.new();motion.position=point;motion.global_position=point
	Input.parse_input_event(motion);await process_frame
	var press:=InputEventMouseButton.new();press.button_index=MOUSE_BUTTON_LEFT;press.position=point;press.global_position=point;press.pressed=true
	Input.parse_input_event(press);await process_frame
	var release:=InputEventMouseButton.new();release.button_index=MOUSE_BUTTON_LEFT;release.position=point;release.global_position=point;release.pressed=false
	Input.parse_input_event(release);await process_frame;await process_frame

# Optional native panel-only evidence. The caller must pass an explicit
# output directory. Headless checks never depend on the renderer or image IO.
func capture_panel(name:String)->void:
	var folder:=OS.get_environment("RC7_UI_CAPTURE_DIR")
	if folder.is_empty() or DisplayServer.get_name()=="headless":return
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	var result:=DirAccess.make_dir_recursive_absolute(folder)
	check(result==OK and image!=null and not image.is_empty() and image.save_png(folder.path_join(name+".png"))==OK,"Native panel capture "+name)


func title_for()->Node:
	Route.open_normal_title(self,store);await scene_changed;await process_frame
	var title:=current_scene
	if title.options.has_node("Campaign"):
		await activate(title.options.get_node("Campaign"))
	check(title.campaign_tabs_control()!=null,"Campaign shown by actual focused UI action")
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
	var back:=menu.campaign_back_control() as Button
	check(back!=null and back.get_index()==2 and back.accessibility_name=="Back to main menu","Campaign Back immediately after mode tabs")
	var tabs:=menu.campaign_tabs_control() as Control
	var frame:Rect2=root.get_visible_rect()
	check(tabs!=null and not menu._menu_scroll.is_ancestor_of(tabs) and not menu._menu_scroll.is_ancestor_of(back),"Campaign tabs and Back outside body scroll")
	check(frame.encloses(tabs.get_global_rect()) and frame.encloses(back.get_global_rect()),"Campaign tabs and Back visible inside viewport")
	for tab:Button in tabs.get_children():caption_visible(tab)
	var count:=0
	var mode_names:={"normal":"Normal","expert":"Expert","bullet_campaign":"Bullet Hell","expert_bullet_campaign":"Expert Bullet Hell"}
	var campaign_glyph:=preload("res://rc/console_theme.gd").glyph("campaign")
	for key in MODES:
		var button:Button=menu.options.get_node(MODES[key])
		check(button.visible==(key==mode),"Selected mode only "+key)
		check(button.disabled==(key!="normal" and not known),"Unlock state "+key)
		check(button.text=="Start "+mode_names[key] and button.accessibility_name=="Start "+mode_names[key]+" campaign" and button.icon==campaign_glyph,"Campaign start uses consistent visible caption, accessible mode name and existing campaign glyph "+key)
		if button.visible:
			count+=1
			caption_visible(button)
	check(count==1,"Exactly one visible primary start")
	var replay_heading_count:=0
	for key in MODES:
		var heading:=menu.options.get_node_or_null("ReplayHeading"+key.to_pascal_case()) as Label
		check(heading!=null and heading.visible==(key==mode),"Exactly the selected mode shows its standalone replay restriction "+key)
		if heading!=null:
			check(heading.text=="Replay · no sector unlocks" and heading.accessibility_name=="Sector replay" and heading.accessibility_description=="Standalone replays do not unlock later campaign sectors.","Same concise replay restriction and exact accessible meaning "+key)
			if heading.visible:
				replay_heading_count+=1
				check(width.encloses(heading.get_global_rect()),"Actual selected replay heading fully visible within campaign body "+key)
	check(replay_heading_count==1,"One visible no-sector-unlocks heading in every campaign mode")
	var replay_prefix: String = "Replay" if mode=="normal" else ("ExpertReplay" if mode=="expert" else mode.to_pascal_case()+"Replay")
	for i in Route.CHAIN.size():
		var node:Button=menu.options.get_node(replay_prefix+Route.CHAIN[i].to_pascal_case())
		check(node.visible and node.disabled==(not known and (mode!="normal" or i>0)),"Visible replay state "+str(node.name))
		check(node.icon!=null and node.icon.get_size()==Vector2(100,100),"Distinct original sector art "+str(node.name))
		# Alternate mode replays are enabled only by a validated complete
		# six-sector campaign, so their current badge should say Cleared.
		var status: String="Cleared" if known else ("Unlocked" if mode=="normal" and i==0 else "Locked")
		check(node.text.get_slice("·",1).strip_edges()==status,"Accurate replay completion status "+str(node.name)+" expected="+status+" actual="+node.text)
func check_cards(shell:Node,normal:bool,scroll:ScrollContainer)->void:
	var frame_rect:Rect2=scroll.get_global_rect()
	var prefix:="Fit" if normal else "ExpertFit"
	for slot in ["Primary","Secondary","Utility"]:
		var card:=shell.find_child(slot+"EquipmentCard",true,false) as PanelContainer
		var picker:=shell.find_child(prefix+slot,true,false) as OptionButton
		check(card!=null and picker!=null and card.is_ancestor_of(picker),"Each actual selector belongs to its equipment card "+slot)
		if card==null or picker==null:continue
		var summary:Label=card.get_node("CardBody/RoleSummary")
		var icon:TextureRect=card.find_child("SlotIcon",true,false)
		check(not summary.text.is_empty() and icon.texture!=null,"Visible role and slot glyph "+slot)
		check(summary.get_index()>picker.get_index(),"Equipment selector precedes explanatory text "+slot)
		check(not picker.accessibility_name.is_empty() and not picker.accessibility_description.is_empty(),"Accessible selected equipment "+slot)
		check(picker.get_item_icon(picker.selected)!=null,"Selected actual module gear icon "+slot)
		var preview:=shell.find_child("FitPreview",true,false) as Control
		var module_label:String=preload("res://rc/campaign_fit_view.gd").module_label(picker.get_selected_metadata())
		check(module_label in preview.accessibility_description,"Preview announces visible catalog name "+slot)
		if slot=="Utility" and picker.item_count>1:
			var original_utility:=picker.selected
			var alternate:=-1
			for index in picker.item_count:
				if index!=original_utility and not picker.is_item_disabled(index):alternate=index;break
			# A fresh profile can list only disabled locked options. Never
			# forge their selection; exercise the real popup only if available.
			if alternate>=0:
				picker.get_popup().index_pressed.emit(alternate)
				check(picker.selected==alternate,"Actual selectable owned utility is fitted")
				var label:String=preload("res://rc/campaign_fit_view.gd").module_label(picker.get_selected_metadata())
				check(label in preview.accessibility_description,"Changing actual utility refreshes canonical accessible name")
				picker.get_popup().index_pressed.emit(original_utility)
				check(module_label in preview.accessibility_description,"Restored utility restores accessible name")

		var scale:int=root.get_node("LocalProfile").profile.settings.get("UI scale",100)
		check(picker.get_popup().get_theme_font_size("font_size")==roundi(18*scale/100.0),"Actual gear popup respects accessible UI scale "+slot)
		for control in [card]+card.find_children("*","Control",true,false):
			if not control.is_visible_in_tree():continue
			var rect:Rect2=control.get_global_rect()
			check(rect.position.x>=frame_rect.position.x-1.0 and rect.end.x<=frame_rect.end.x+1.0,"Equipment card control fits "+str(control.name))
		if slot=="Primary":continue
		var adapter_name:String="Fit"+slot+"Path" if normal else "Expert"+slot+"Path"
		var adapter:=shell.find_child(adapter_name,true,false) as OptionButton
		var group:=shell.find_child(adapter_name+"Cards",true,false)
		check(adapter!=null and group!=null and card.is_ancestor_of(adapter) and card.is_ancestor_of(group) and not adapter.visible,"Specialization belongs to same card; adapter hidden "+slot)
		if group!=null:
			for choice in group.find_children("*","Button",true,false):
				check(not choice.accessibility_name.is_empty() and not choice.accessibility_description.is_empty(),"Accessible specialization "+slot)
			for path in ["Stock","A","B"]:
				var choice:=group.get_node("Choice"+path+"/Select"+path) as Button
				var effect:=group.get_node("Choice"+path+"/Effect") as Label
				if choice.disabled:
					check(not choice.tooltip_text.is_empty() and choice.tooltip_text in effect.text,"Unavailable path reason visible without hover")
					var before_path:=adapter.selected
					choice.pressed.emit()
					check(adapter.selected==before_path,"Disabled specialization cannot change selected draft")
			if slot=="Utility":
				var original_utility:=picker.selected
				var original_path:=adapter.selected
				var engine_idx:=-1
				for i in picker.item_count:
					if picker.get_item_metadata(i)=="engine_accelerator" and not picker.is_item_disabled(i):engine_idx=i;break
				if engine_idx>=0:
					picker.get_popup().index_pressed.emit(engine_idx)
					var engine_effect:=group.get_node("ChoiceStock/Effect") as Label
					check(adapter.get_item_metadata(0)=="Stock" and adapter.get_item_text(0)=="Stock · Fixed steering" and not adapter.is_item_disabled(0),"Actual stock Engine caption and metadata")
					check(adapter.get_popup().get_item_tooltip(0)=="Fixed 25% faster steering; no rank specialization." and engine_effect.text.begins_with("Fixed steering\n") and "125% steering" in engine_effect.text,"Actual stock Engine tooltip and existing steering effect agree")
					picker.get_popup().index_pressed.emit(original_utility)
					if not adapter.is_item_disabled(original_path):adapter.select(original_path);adapter.item_selected.emit(original_path)
				var focus_idx:=-1
				for i in picker.item_count:
					if picker.get_item_metadata(i)=="reflection_lens" and not picker.is_item_disabled(i):focus_idx=i;break
				if focus_idx>=0:
					picker.get_popup().index_pressed.emit(focus_idx)
					var unavailable:=group.get_node("ChoiceStock/SelectStock") as Button
					var effect:=group.get_node("ChoiceStock/Effect") as Label
					check(unavailable.disabled and unavailable.tooltip_text in effect.text and effect.visible,"Actual owned Focus Lens exposes unavailable Stock reason")
					var before:=adapter.selected
					unavailable.pressed.emit()
					check(adapter.selected==before,"Actual disabled Focus path cannot be selected")
					if normal and scale==175:
						scroll.ensure_control_visible(effect);await process_frame;await process_frame
						check(scroll.get_global_rect().encloses(effect.get_global_rect()),"Actual unavailable reason fully visible at 175%")
						await capture_panel("hangar-unavailable-utility-175")
					picker.get_popup().index_pressed.emit(original_utility)
					if not adapter.is_item_disabled(original_path):adapter.select(original_path);adapter.item_selected.emit(original_path)

		if slot=="Secondary" and adapter!=null and group!=null:
			var a:Button=group.get_node("ChoiceA/SelectA")
			var stock:Button=group.get_node("ChoiceStock/SelectStock")
			if not a.disabled and not stock.disabled:
				var original:int=adapter.selected
				await activate(a)
				check(adapter.get_selected_metadata()=="A" and a.button_pressed and not stock.button_pressed,"Real keyboard selects A, one active path")
				await activate(stock)
				check(adapter.get_selected_metadata()=="Stock" and stock.button_pressed,"Real keyboard restores Stock")
				if original!=0:
					var chosen:String=adapter.get_item_metadata(original)
					await activate(group.get_node("Choice"+chosen+"/Select"+chosen))

	var compare:=shell.find_child("CompareEquippedFit",true,false) as Button
	var comparison:=shell.find_child("FitComparison",true,false) as Label
	check(compare!=null and comparison!=null and compare.text=="Compare with equipped" and not comparison.visible and "Collapsed" in compare.accessibility_description,"Equipment comparison is clearly collapsed")
	if compare!=null and comparison!=null:
		# Place the actual collapsed action at the lower edge so the first
		# comparison rows would otherwise be below the scroll viewport.
		compare.grab_focus();await process_frame;await process_frame
		scroll.scroll_vertical+=roundi(compare.get_global_rect().end.y-scroll.get_global_rect().end.y)
		await process_frame;await process_frame
		check(scroll.get_global_rect().grow(1.0).encloses(compare.get_global_rect()),"Actual comparison opener fully visible before disclosure")
		await activate(compare)
		await process_frame;await process_frame
		check(compare.text=="Hide comparison" and comparison.visible and "Expanded" in compare.accessibility_description and not comparison.text.is_empty(),"Actual comparison discloses expanded content")
		var compare_text_bounds:=comparison.get_global_rect()
		var compare_viewport:=scroll.get_global_rect()
		var first_height:=minf(compare_text_bounds.size.y,ceilf(2.0*comparison.get_theme_font("font").get_height(comparison.get_theme_font_size("font_size"))+comparison.get_theme_constant("line_spacing")))
		var open_begin:=Rect2(compare_text_bounds.position,Vector2(compare_text_bounds.size.x,first_height))
		check(compare_viewport.grow(1.0).encloses(open_begin) and compare.has_focus(),"Actual comparison automatically reveals its first two lines and keeps the opener focused")
		var fixed_launch:=shell.find_child("LaunchLiveRoute" if normal else "LaunchExpertStage",true,false) as Button
		if fixed_launch==null:fixed_launch=shell.find_child("LaunchFullBulletStage",true,false) as Button
		var fixed_back:=shell.find_child("BackToCampaign" if normal else "Back",true,false) as Button
		check(fixed_launch!=null and fixed_back!=null and not scroll.is_ancestor_of(fixed_launch) and not scroll.is_ancestor_of(fixed_back) and root.get_visible_rect().encloses(fixed_launch.get_global_rect()) and root.get_visible_rect().encloses(fixed_back.get_global_rect()),"Both fixed fitting actions remain visible after automatic disclosure")
		var first_scale:int=root.get_node("LocalProfile").profile.settings.get("UI scale",100)
		if normal and first_scale in [100,175]:await capture_panel("hangar-comparison-auto-%d"%first_scale)
		var rank:=shell.find_child("PreviewWeaponTier",true,false) as SpinBox
		var original_rank:=rank.value
		var primary:=shell.find_child(prefix+"Primary",true,false) as OptionButton
		var old_primary:=primary.selected
		var selected_id:String=primary.get_selected_metadata()
		var equipped_id:String=store.profile.equipment.primary
		var saved_profile:Dictionary=store.profile.duplicate(true)
		rank.value=30;await process_frame
		check(comparison.visible and not comparison.text.is_empty(),"Visible comparison refreshes on preview tier selection")
		var selected_sample:=FitView.representative_detail(selected_id,30)
		var equipped_sample:=FitView.representative_detail(equipped_id,30)
		check("Primary · preview tier 30" in comparison.text and "Secondary · Stock or rank 5 preview" in comparison.text and "Utility · Stock or rank 5 preview" in comparison.text,"Comparison groups exact primary/secondary/utility details")
		if selected_id==equipped_id:
			check(selected_sample==equipped_sample and "Shared sample: "+equipped_sample in comparison.text and comparison.text.count(equipped_sample)==1 and "Equipped = Selected: "+FitView.module_label(equipped_id) in comparison.text,"Identical primaries report exact equipped and selected authored sample once")
		else:
			check("Selected sample: "+selected_sample in comparison.text and "Equipped sample: "+equipped_sample in comparison.text,"Comparison shows exact selected and equipped authored samples")
		var equipped_draft:Dictionary=FitView.Fit.current_draft(store)
		var secondary:=shell.find_child(prefix+"Secondary",true,false) as OptionButton
		var secondary_path:=shell.find_child("FitSecondaryPath" if normal else "ExpertSecondaryPath",true,false) as OptionButton
		var utility:=shell.find_child(prefix+"Utility",true,false) as OptionButton
		var utility_path:=shell.find_child("FitUtilityPath" if normal else "ExpertUtilityPath",true,false) as OptionButton
		var chosen_draft:Dictionary=equipped_draft.duplicate(true)
		chosen_draft.gear.primary=selected_id
		chosen_draft.gear.secondary=secondary.get_selected_metadata()
		chosen_draft.gear.utility=utility.get_selected_metadata()
		chosen_draft.secondary_path=secondary_path.get_selected_metadata()
		chosen_draft.utility_path=utility_path.get_selected_metadata()
		check_comparison_slots(comparison.text,equipped_draft,chosen_draft,store.profile.owned_modules)
		var old_secondary:=secondary.selected
		for i in secondary.item_count:
			if i==old_secondary or secondary.is_item_disabled(i):continue
			secondary.get_popup().index_pressed.emit(i)
			check(secondary.selected==i,"Actual selectable secondary changes comparison")
			chosen_draft.gear.secondary=secondary.get_selected_metadata()
			chosen_draft.secondary_path=secondary_path.get_selected_metadata()
			chosen_draft.utility_path=utility_path.get_selected_metadata()
			check_comparison_slots(comparison.text,equipped_draft,chosen_draft,store.profile.owned_modules)
			secondary.get_popup().index_pressed.emit(old_secondary)
			chosen_draft.gear.secondary=secondary.get_selected_metadata()
			break
		var alternate:=-1
		for i in primary.item_count:
			if primary.is_item_disabled(i) or i==old_primary: continue
			if alternate<0: alternate=i
			if primary.get_item_metadata(i)=="threadbeam": alternate=i;break
		if alternate>=0:
			comparison_alternates+=1
			primary.get_popup().index_pressed.emit(alternate)
			check(primary.selected==alternate,"Actual owned alternate primary can be compared")
			var item_id:String=primary.get_selected_metadata()
			rank.value=4;await process_frame
			var detail_a:=FitView.representative_detail(item_id,4)
			if item_id==equipped_id:
				check(detail_a==FitView.representative_detail(equipped_id,4) and "Shared sample: "+detail_a in comparison.text and comparison.text.count(detail_a)==1,"Actual primary change matches equipped preview exactly once")
			else:
				check("Selected sample: "+detail_a in comparison.text and "Equipped sample: "+FitView.representative_detail(equipped_id,4) in comparison.text,"Actual primary change updates comparison samples")
			rank.value=5;await process_frame
			var detail_b:=FitView.representative_detail(item_id,5)
			check(("Shared sample: " if item_id==equipped_id else "Selected sample: ")+detail_b in comparison.text,"Actual rank change updates comparison sample")
			if item_id=="threadbeam":
				comparison_beams+=1
				check("0.550s ramp" in detail_a and "±45° lock" in detail_a and "0.500s ramp" in detail_b and "±40° lock" in detail_b,"Known Threadbeam ranks show distinct concrete preview characteristics")
			var scale:int=root.get_node("LocalProfile").profile.settings.get("UI scale",100)
			if normal and scale in [100,175]:
				scroll.ensure_control_visible(comparison);await process_frame;await process_frame
				var bounds:=scroll.get_global_rect()
				var text_bounds:=comparison.get_global_rect()
				check(text_bounds.position.x>=bounds.position.x-1.0 and text_bounds.end.x<=bounds.end.x+1.0 and text_bounds.intersects(bounds),"Expanded sample comparison fits horizontal scroller")
				await capture_panel("hangar-sample-comparison-%d"%scale)
				if scale==175:
					# Inspect both ends of a long accessible comparison without
					# moving the fixed launch/back controls out of the viewport.
					var launch:=shell.find_child("LaunchLiveRoute",true,false) as Button
					var back:=shell.find_child("BackToCampaign",true,false) as Button
					scroll.scroll_vertical+=roundi(comparison.get_global_rect().position.y-scroll.get_global_rect().position.y)
					await process_frame;await process_frame
					check(comparison.get_global_rect().position.y>=scroll.get_global_rect().position.y-1 and comparison.get_global_rect().position.y<scroll.get_global_rect().end.y,"Actual comparison opening is reachable at 175%")
					await capture_panel("hangar-comparison-start-175")
					scroll.scroll_vertical+=roundi(comparison.get_global_rect().end.y-scroll.get_global_rect().end.y)
					await process_frame;await process_frame
					check(comparison.get_global_rect().end.y<=scroll.get_global_rect().end.y+1 and comparison.get_global_rect().end.y>scroll.get_global_rect().position.y,"Actual comparison ending is reachable at 175%")
					check(launch!=null and back!=null and root.get_visible_rect().encloses(launch.get_global_rect()) and root.get_visible_rect().encloses(back.get_global_rect()) and not scroll.is_ancestor_of(launch) and not scroll.is_ancestor_of(back),"Both fixed fitting actions remain visible while reading comparison")
					await capture_panel("hangar-comparison-end-175")
			primary.get_popup().index_pressed.emit(old_primary)
		rank.value=original_rank
		check(store.profile==saved_profile and primary.selected==old_primary,"Preview comparisons leave profile and actual fitting unchanged")
		await activate(compare)
		check(compare.text=="Compare with equipped" and not comparison.visible and "Collapsed" in compare.accessibility_description,"Actual comparison collapses consistently")
		# A quick collapse may occur before deferred layout. It must not
		# produce a late scroll into now-hidden details.
		compare.grab_focus();await process_frame;await process_frame
		var before_rapid:int=scroll.scroll_vertical
		compare.pressed.emit();compare.pressed.emit()
		await process_frame;await process_frame;await process_frame
		check(not comparison.visible and compare.has_focus() and scroll.scroll_vertical==before_rapid,"Rapid open/collapse never scrolls to hidden comparison")



	var roadmap_scale:int=root.get_node("LocalProfile").profile.settings.get("UI scale",100)
	if normal and roadmap_scale==175:
		var roadmap:=shell.find_child("RecoveryRoadmap",true,false) as Button
		var panel:=shell.find_child("RecoveryRoadmapPanel",true,false) as VBoxContainer
		var opening_profile:Dictionary=store.profile.duplicate(true)
		check(roadmap!=null and panel!=null and not panel.visible,"Actual 175% recovery roadmap starts compact")
		if roadmap!=null and panel!=null:
			scroll.ensure_control_visible(roadmap);await process_frame;await process_frame
			await click(roadmap);await process_frame;await process_frame
			var first:=panel.find_child("Recovery_pulse_cannon",true,false) as Control
			var filter:=panel.find_child("RecoveryFilter",true,false) as OptionButton
			check(panel.visible and first!=null and scroll.get_global_rect().encloses(first.get_global_rect()) and roadmap.has_focus(),"Actual pointer roadmap open reveals first gear and retains focus at 175%")
			check(filter!=null and scroll.get_global_rect().encloses(filter.get_global_rect()),"Roadmap reveals filter with first gear")
			var launch:=shell.find_child("LaunchLiveRoute",true,false) as Button
			var back:=shell.find_child("BackToCampaign",true,false) as Button
			check(launch!=null and back!=null and root.get_visible_rect().encloses(launch.get_global_rect()) and root.get_visible_rect().encloses(back.get_global_rect()),"Actual 175% roadmap keeps fixed launch and back visible")
			await capture_panel("hangar-recovery-roadmap-175")
			await activate(roadmap)
			check(not panel.visible and store.profile==opening_profile,"Recovery roadmap collapse leaves exact profile unchanged")


func check_comparison_slots(text:String,equipped:Dictionary,selected:Dictionary,owned:Array)->void:
	var sections:=text.split("\n\n")
	check(sections.size()==3,"Comparison uses three separately readable slot groups")
	if sections.size()!=3:return
	var old_stock:=FitView._secondary_stock(equipped.gear.secondary)
	var new_stock:=FitView._secondary_stock(selected.gear.secondary)
	var a:="%s · %d charge%s"%[FitView._secondary_stats(equipped.gear.secondary,equipped.secondary_path),old_stock,"" if old_stock==1 else "s"]
	var b:="%s · %d charge%s"%[FitView._secondary_stats(selected.gear.secondary,selected.secondary_path),new_stock,"" if new_stock==1 else "s"]
	check_comparison_pair(sections[1],a,b,"secondary path and charge")
	a=FitView._utility_stats(equipped.gear.utility,equipped,owned)
	b=FitView._utility_stats(selected.gear.utility,selected,owned)
	check_comparison_pair(sections[2],a,b,"utility path")


func check_comparison_pair(section:String,equipped:String,selected:String,kind:String)->void:
	if equipped==selected:
		check("Equipped = Selected: "+equipped in section and section.count(equipped)==1,"Exact unchanged "+kind+" appears once")
	else:
		check("Equipped: "+equipped in section and "Selected: "+selected in section,"Both distinct "+kind+" values retain explicit owner")


func check_fixed_header(shell:Node,launch:Button,back:Button,scroll:ScrollContainer)->void:
	check(launch!=null and back!=null and not scroll.is_ancestor_of(launch) and not scroll.is_ancestor_of(back),"Launch and Back outside the fitting scroller")
	if launch==null or back==null:return
	var viewport:=root.get_visible_rect()
	var launch_before:=launch.get_global_rect()
	var back_before:=back.get_global_rect()
	check(viewport.encloses(launch_before) and viewport.encloses(back_before),"Both complete header actions visible within viewport")
	var preview:=shell.find_child("FitPreview",true,false) as Control
	var primary:=shell.find_child("PrimaryEquipmentCard",true,false) as Control
	check(preview!=null and primary!=null and primary.get_global_rect().position.y>=preview.get_global_rect().end.y and primary.size.x>scroll.size.x*.85,"Equipment cards use full-width row below preview")
	var rank:=shell.find_child("PreviewWeaponTier",true,false) as SpinBox
	var source:=shell.find_child("FitSource",true,false) as OptionButton
	check(preview!=null and not preview.accessibility_name.is_empty() and not preview.accessibility_description.is_empty(),"Fitting preview has accessible state")
	check(source!=null and rank!=null and source.get_global_rect().position.y<rank.get_global_rect().position.y,"Fitting source before artwork-only tier")
	check(source!=null and source.accessibility_name=="Fitting source" and source.allow_reselect and rank!=null and "preview" in rank.accessibility_name.to_lower(),"Fitting and artwork-only controls distinct")
	var original_rank:=rank.value
	rank.value=30
	check("Tier 30 artwork preview" in preview.accessibility_description,"Rank preview announces actual displayed tier")
	rank.value=original_rank
	check("Tier %d artwork preview"%roundi(original_rank) in preview.accessibility_description,"Restored preview announces original tier")
	await probe_rank_wheel(rank,scroll,back,func():return [preview.get("preview_tier"),preview.accessibility_description,source.get_selected_metadata(),primary.find_child("RoleSummary",true,false).text],"Hangar "+str(launch.name)+" scale "+str(root.get_node("LocalProfile").profile.settings.get("UI scale",100)))

	var scale:int=root.get_node("LocalProfile").profile.settings.get("UI scale",100)
	if scale==100:
		var primary_picker:=shell.find_child("FitPrimary",true,false) as OptionButton
		if primary_picker==null:primary_picker=shell.find_child("ExpertFitPrimary",true,false) as OptionButton
		check(primary_picker!=null and scroll.get_global_rect().encloses(primary_picker.get_global_rect()),"Primary selector visible without scrolling at default scale")

	scroll.scroll_vertical=int(scroll.get_v_scroll_bar().max_value)
	await process_frame;await process_frame
	check(launch.get_global_rect()==launch_before and back.get_global_rect()==back_before,"Header does not move while fitting body scrolls")
	scroll.scroll_vertical=0
	await process_frame


# Use the actual digit key with its text codepoint. A remapped pause
# shortcut must not intercept numeric entry in the genuine SpinBox editor.
func digit_seven()->void:
	var event:=InputEventKey.new();event.keycode=KEY_7;event.physical_keycode=KEY_7;event.unicode=55;event.pressed=true
	Input.parse_input_event(event);await process_frame
	event=InputEventKey.new();event.keycode=KEY_7;event.physical_keycode=KEY_7;event.pressed=false
	Input.parse_input_event(event);await process_frame;await process_frame

func check_rank_editor_pause(live:Node,scale:int,alternate:bool)->void:
	var prior:Dictionary=live.profile.settings.duplicate(true)
	var remapped:=prior.duplicate(true);remapped["drill_pause"]={"key":KEY_7};remapped["UI scale"]=scale
	check(root.get_node("Access").save(remapped),"Actual fixture remaps pause to digit 7")
	var saved:Dictionary=live.profile.settings.duplicate(true)
	var career:Dictionary=store.profile.duplicate(true)
	var menu:=await title_for()
	var shell:Node
	if alternate:
		await activate(menu.campaign_tabs_control().get_node("CampaignTabExpert"))
		await activate(menu.options.get_node("ExpertCampaign"))
		shell=menu.get_node_or_null("ExpertJourneyBriefing")
	else:
		await activate(menu.options.get_node("StartNormalRouteQualification"))
		shell=current_scene
	var tag:="%s %d%%"%["Expert" if alternate else "Normal",scale]
	check(is_instance_valid(shell) and (shell!=menu),"Actual fitting editor opens "+tag)
	if is_instance_valid(shell) and shell!=menu:
		var rank:=shell.find_child("PreviewWeaponTier",true,false) as SpinBox
		var status:=shell.find_child("FitStatus",true,false) as Label
		var source:=shell.find_child("FitSource",true,false) as OptionButton
		var primary:=shell.find_child("ExpertFitPrimary" if alternate else "FitPrimary",true,false) as OptionButton
		var entry_text:=status.text
		var original_gear:Variant=primary.get_selected_metadata()
		rank.value=4
		var editor:=rank.get_line_edit()
		editor.grab_focus();await process_frame;await process_frame
		editor.select_all()
		await digit_seven()
		var intact:=is_instance_valid(shell) and is_instance_valid(editor) and editor.is_inside_tree() and not shell.is_queued_for_deletion()
		check(intact,"Digit remapped to pause remains actual editor input "+tag)
		if intact:
			check(editor.text=="7","Actual digit edits tier value rather than canceling "+tag)
			await key(KEY_ENTER)
			check(is_instance_valid(shell) and int(rank.value)==7 and status.text==entry_text and primary.get_selected_metadata()==original_gear,"Actual preview rank commits without changing entry or gear "+tag)
			if scale==100:
				# Away from the editor the same remapped pause still closes.
				source.grab_focus();await process_frame
				await digit_seven()
			else:
				# ESC/B retain their explicit menu cancel priority while editing.
				editor.grab_focus();await process_frame
				if alternate:await joy(JOY_BUTTON_B)
				else:await key(KEY_ESCAPE)
			check(not is_instance_valid(shell) or shell.is_queued_for_deletion(),"Actual explicit/nonediting cancel still closes fitting "+tag)
	check(live.profile.settings==saved and store.profile==career,"Rank editing does not save/load/change career or settings "+tag)
	check(root.get_node("Access").save(prior),"Restore exact digit remap fixture")
	if is_instance_valid(current_scene):current_scene.queue_free()
	await process_frame;await process_frame

# Use the genuine wheel event in window coordinates, including motion
# for native pointer routing. A scrolling menu body takes precedence over
# a remapped gameplay pause on that same wheel.
func wheel_down_at(control:Control,fraction:Vector2,direction:MouseButton=MOUSE_BUTTON_WHEEL_DOWN)->void:
	var point:=control.get_viewport().get_screen_transform()*control.get_global_transform_with_canvas()*(control.size*fraction)
	var motion:=InputEventMouseMotion.new();motion.position=point;motion.global_position=point
	Input.parse_input_event(motion);await process_frame
	var event:=InputEventMouseButton.new();event.button_index=direction;event.position=point;event.global_position=point;event.factor=1.0;event.pressed=true
	Input.parse_input_event(event);await process_frame
	event=InputEventMouseButton.new();event.button_index=direction;event.position=point;event.global_position=point;event.pressed=false
	Input.parse_input_event(event);await process_frame;await process_frame


func probe_rank_wheel(rank:SpinBox,scroll:ScrollContainer,outside:Button,facts:Callable,tag:String)->void:
	var live:=root.get_node("LocalProfile")
	var editor:=rank.get_line_edit()
	var original_rank:=rank.value
	var original_pos:=scroll.scroll_vertical
	var original_focus:=root.gui_get_focus_owner()
	var original_profile:Dictionary=live.profile.duplicate(true)
	var original_bytes:=FileAccess.get_file_as_bytes(live.save_path)
	var original_career:Dictionary=store.profile.duplicate(true)
	var expected=facts.call()
	rank.value=clampf(10,rank.min_value+1,rank.max_value-1)
	await process_frame;await process_frame
	var midpoint:=rank.value
	for focused in [false,true]:
		for arrow in [false,true]:
			rank.value=midpoint
			if focused:editor.grab_focus()
			else:outside.grab_focus()
			await process_frame;await process_frame
			scroll.ensure_control_visible(rank);await process_frame;await process_frame
			var editor_before:=editor.text
			var actual_before=facts.call()
			var bounds:=scroll.get_global_rect()
			var target:Control=rank if arrow else editor
			var fraction:=Vector2(.97,.5) if arrow else Vector2(.5,.5)
			var point:=target.get_viewport().get_screen_transform()*target.get_global_transform_with_canvas()*(target.size*fraction)
			var motion:=InputEventMouseMotion.new();motion.position=point;motion.global_position=point
			Input.parse_input_event(motion);await process_frame;await process_frame
			var hover:=root.gui_get_hovered_control()
			var case_tag:=tag+" focus="+str(focused)+" arrow="+str(arrow)
			check(bounds.encloses(rank.get_global_rect()) and editor.has_focus()==focused and hover!=null and (hover==rank or rank.is_ancestor_of(hover)),"Actual visible hovered rank input and focus "+case_tag)
			var pos:=scroll.scroll_vertical;var bar:=scroll.get_v_scroll_bar();var maximum:=maxi(0,roundi(bar.max_value-bar.page));var room_down:=maximum-pos;var room_up:=pos
			var direction:MouseButton=MOUSE_BUTTON_WHEEL_DOWN if room_down>=room_up else MOUSE_BUTTON_WHEEL_UP
			await wheel_down_at(target,fraction,direction)
			print("RANK WHEEL ",case_tag," value=",midpoint,"->",rank.value," text=",editor_before,"->",editor.text," pos=",pos,"->",scroll.scroll_vertical," room=",maxi(room_down,room_up)," hovered=",hover)
			check(rank.value==midpoint and editor.text==editor_before and facts.call()==actual_before and editor.has_focus()==focused and live.profile==original_profile and FileAccess.get_file_as_bytes(live.save_path)==original_bytes and store.profile==original_career,"Actual rank wheel leaves reading/entry/selection and profile unchanged "+case_tag)
			if maxi(room_down,room_up)>=2:check(scroll.scroll_vertical>pos if direction==MOUSE_BUTTON_WHEEL_DOWN else scroll.scroll_vertical<pos,"Actual wheel over visible rank scrolls overflowing body "+case_tag)
	# Restore original preview/entry values and actual focus/layout so old suite stays exact.
	rank.value=original_rank
	if is_instance_valid(original_focus):original_focus.grab_focus()
	await process_frame;await process_frame
	scroll.scroll_vertical=original_pos;await process_frame;await process_frame
	check(rank.value==original_rank and facts.call()==expected and live.profile==original_profile and store.profile==original_career,"Rank wheel witness restores original state "+tag)

func check_pause_wheel_scroll(live:Node,destination:String)->void:
	var prior:Dictionary=live.profile.settings.duplicate(true)
	var remapped:=prior.duplicate(true);remapped["drill_pause"]={"mouse":MOUSE_BUTTON_WHEEL_DOWN};remapped["UI scale"]=175
	check(root.get_node("Access").save(remapped),"Actual fixture remaps pause to mouse wheel")
	var saved:Dictionary=live.profile.settings.duplicate(true)
	var career:Dictionary=store.profile.duplicate(true)
	var menu:=await title_for()
	var shell:Node
	var scroll:ScrollContainer
	var outside:Button
	if destination=="Settings":
		await activate(menu.campaign_back_control())
		await activate(menu.options.get_node("Settings"))
		await activate(menu.options.get_node("OptionsPages/OptionsPageAccessibility"))
		shell=menu;scroll=menu._menu_scroll;outside=menu.options.get_node("Back")
	elif destination=="Normal":
		await activate(menu.options.get_node("StartNormalRouteQualification"))
		shell=current_scene;scroll=shell._menu_scroll;outside=shell.options.get_node("BackToCampaign")
	else:
		await activate(menu.campaign_tabs_control().get_node("CampaignTabExpert"))
		await activate(menu.options.get_node("ExpertCampaign"))
		shell=menu.get_node_or_null("ExpertJourneyBriefing")
		if is_instance_valid(shell):
			scroll=shell.find_child("HangarBodyScroll",true,false);outside=shell.find_child("Back",true,false)
	check(is_instance_valid(shell) and is_instance_valid(scroll) and is_instance_valid(outside),"Actual scrollable menu opens "+destination)
	if is_instance_valid(scroll):
		scroll.scroll_vertical=0;await process_frame;await process_frame
		var bar:=scroll.get_v_scroll_bar()
		var before:=scroll.scroll_vertical
		check(bar.max_value>bar.page+1.0 and bar.max_value-bar.page>before,"Actual body has remaining scroll room "+destination)
		var primary:=shell.find_child("ExpertFitPrimary" if destination=="Expert" else "FitPrimary",true,false) as OptionButton
		var gear:Variant=primary.get_selected_metadata() if primary!=null else null
		var rank:=shell.find_child("PreviewWeaponTier",true,false) as SpinBox
		var preview_rank:float=rank.value if rank!=null else 0
		# Use the left edge of the actual body, not an interactive value
		# widget or an unrelated title region.
		await wheel_down_at(scroll,Vector2(.01,.5))
		var intact:bool=is_instance_valid(scroll) and scroll.is_visible_in_tree() and is_instance_valid(shell) and not shell.is_queued_for_deletion() and (destination!="Settings" or menu.settings_open)
		check(intact,"Wheel in actual scroller does not trigger pause cancel "+destination)
		if intact:
			check(scroll.scroll_vertical>before,"Actual wheel scrolls body "+destination)
			check((primary==null or primary.get_selected_metadata()==gear) and (rank==null or rank.value==preview_rank),"Scrolling preserves selected gear and preview rank "+destination)
			await wheel_down_at(outside,Vector2(.5,.5))
			check((destination=="Settings" and not menu.settings_open) or (destination!="Settings" and (not is_instance_valid(shell) or shell.is_queued_for_deletion())),"Remapped mouse pause still works outside scroll body "+destination)
	check(live.profile.settings==saved and store.profile==career,"Scroll input preserves saved profiles "+destination)
	check(root.get_node("Access").save(prior),"Restore exact mouse wheel remap fixture")
	if is_instance_valid(current_scene):current_scene.queue_free()
	await process_frame;await process_frame

# Enter is a valid gameplay pause binding and the ordinary keyboard
# accept action. Use actual Settings capture, then physical Enter on real
# focused menu buttons. The menu, not the flight shortcut, owns accept.
func check_accept_pause(live:Node,scale:int)->void:
	var prior:Dictionary=live.profile.settings.duplicate(true)
	live.profile.settings["UI scale"]=scale
	var career:Dictionary=store.profile.duplicate(true)
	var menu:=await title_for()
	await activate(menu.campaign_back_control())
	await activate(menu.options.get_node("Settings"))
	await activate(menu.options.get_node("OptionsPages/OptionsPageControls"))
	var binding:=menu.options.find_child("BindingDrillPause",true,false) as Button
	await keyboard_activate(binding)
	check(menu.capture=="drill_pause","Actual Pause binding capture opens")
	await key(KEY_ENTER)
	var mapped:bool=menu.capture.is_empty() and live.profile.settings.get("drill_pause",{}).get("key",0)==KEY_ENTER
	check(mapped,"Valid physical Enter captured as Pause through real Settings")
	if not mapped:
		check(root.get_node("Access").save(prior),"Restore rejected Enter fixture")
		current_scene.queue_free();await process_frame;await process_frame
		return
	var saved:Dictionary=live.profile.settings.duplicate(true)
	await keyboard_activate(menu.options.get_node("OptionsPages/OptionsPageAudio"))
	check(menu.settings_open and menu.settings_page=="Audio","Remapped Enter activates actual focused Settings tab %d%%"%scale)
	if menu.settings_open:
		await key(KEY_ESCAPE)
		check(not menu.settings_open,"Explicit Escape still leaves Settings with Enter remapped")
	# Test actual campaign action and actual fitting disclosure in both
	# shells. Use the existing UI accept helper only to restore the
	# fixture if the predecessor's physical Enter wrongly canceled.
	for alternate in [false,true]:
		menu=await title_for()
		var tag:="%s %d%%"%["Expert" if alternate else "Normal",scale]
		if alternate:await activate(menu.campaign_tabs_control().get_node("CampaignTabExpert"))
		var action:="ExpertCampaign" if alternate else "StartNormalRouteQualification"
		await keyboard_activate(menu.options.get_node(action))
		var shell:Node=menu.get_node_or_null("ExpertJourneyBriefing") if alternate else current_scene
		var opened:=is_instance_valid(shell) and shell!=menu
		check(opened,"Remapped Enter activates actual campaign start "+tag)
		if not opened:
			menu=await title_for()
			if alternate:await activate(menu.campaign_tabs_control().get_node("CampaignTabExpert"))
			await activate(menu.options.get_node(action))
			shell=menu.get_node_or_null("ExpertJourneyBriefing") if alternate else current_scene
		if is_instance_valid(shell) and shell!=menu:
			var compare:=shell.find_child("CompareEquippedFit",true,false) as Button
			var detail:=shell.find_child("FitComparison",true,false) as Label
			var status:=shell.find_child("FitStatus",true,false) as Label
			var entry_text:=status.text
			await keyboard_activate(compare)
			var intact:=is_instance_valid(shell) and not shell.is_queued_for_deletion() and is_instance_valid(detail)
			check(intact and detail.visible,"Remapped Enter activates actual fitting comparison "+tag)
			if intact:
				check(status.text==entry_text,"Accept action leaves actual entry unchanged "+tag)
				if alternate:await joy(JOY_BUTTON_B)
				else:await key(KEY_ESCAPE)
				check(not is_instance_valid(shell) or shell.is_queued_for_deletion(),"Explicit ESC/B still leaves actual fitting "+tag)
		check(live.profile.settings==saved and store.profile==career,"Menu accept leaves career and settings unchanged "+tag)
	check(root.get_node("Access").save(prior),"Restore exact Enter remap fixture")
	if is_instance_valid(current_scene):current_scene.queue_free()
	await process_frame;await process_frame

# Tab and navigation keys are valid bindings too. Verify their normal UI
# role in the real Campaign, Settings, and both fitting shells.
func check_navigation_pause(live:Node,code:Key,scale:int,destination:String)->void:
	var prior:Dictionary=live.profile.settings.duplicate(true)
	var remapped:=prior.duplicate(true);remapped["drill_pause"]={"key":code};remapped["UI scale"]=scale
	check(root.get_node("Access").save(remapped),"Actual fixture remaps pause to navigation key")
	var saved:Dictionary=live.profile.settings.duplicate(true)
	var career:Dictionary=store.profile.duplicate(true)
	var menu:=await title_for()
	var shell:Node=menu
	var focused:Control
	if destination=="Campaign":
		focused=menu.campaign_tabs_control().get_node("CampaignTabNormal") if code==KEY_TAB else menu.options.get_node("StartNormalRouteQualification")
	elif destination=="Settings":
		await activate(menu.campaign_back_control())
		await activate(menu.options.get_node("Settings"))
		focused=menu.options.get_node("OptionsPages/OptionsPageDisplay")
	elif destination=="Normal":
		await activate(menu.options.get_node("StartNormalRouteQualification"));shell=current_scene
		focused=shell.find_child("FitSource",true,false) as Control
	else:
		await activate(menu.campaign_tabs_control().get_node("CampaignTabExpert"))
		await activate(menu.options.get_node("ExpertCampaign"))
		shell=menu.get_node_or_null("ExpertJourneyBriefing")
		if is_instance_valid(shell):focused=shell.find_child("FitSource",true,false) as Control
	var tag:="%s %d%% %s"%[destination,scale,OS.get_keycode_string(code)]
	check(is_instance_valid(focused),"Actual navigation starting focus "+tag)
	if is_instance_valid(focused):
		focused.grab_focus();await process_frame
		var expected:=focused.find_next_valid_focus() if code==KEY_TAB else focused.find_valid_focus_neighbor(SIDE_BOTTOM)
		check(is_instance_valid(expected) and expected!=focused,"Actual next focus exists "+tag)
		await key(code)
		var intact:bool=is_instance_valid(shell) and not shell.is_queued_for_deletion() and is_instance_valid(focused) and focused.is_inside_tree() and (destination!="Settings" or menu.settings_open) and (destination!="Campaign" or menu.campaign_tabs_control()!=null)
		check(intact,"Remapped navigation key does not cancel actual menu "+tag)
		if intact:
			check(is_instance_valid(expected) and expected.has_focus(),"Actual navigation focus advances "+tag)
			await key(KEY_ESCAPE)
			check((destination=="Settings" and not menu.settings_open) or (destination=="Campaign" and menu.campaign_tabs_control()==null) or (destination in ["Normal","Expert"] and (not is_instance_valid(shell) or shell.is_queued_for_deletion())),"Explicit Escape still cancels "+tag)
	check(live.profile.settings==saved and store.profile==career,"Navigation preserves profiles "+tag)
	check(root.get_node("Access").save(prior),"Restore actual navigation remap fixture")
	if is_instance_valid(current_scene):current_scene.queue_free()
	await process_frame;await process_frame

# Left click can be assigned to flight pause after changing primary fire's
# mouse binding; it must still activate actual interactive menu controls.
func check_pointer_pause(live:Node,scale:int,destination:String)->void:
	var prior:Dictionary=live.profile.settings.duplicate(true)
	var remapped:=prior.duplicate(true);remapped["primary_fire"]={"mouse":MOUSE_BUTTON_XBUTTON1};remapped["drill_pause"]={"mouse":MOUSE_BUTTON_LEFT};remapped["UI scale"]=scale
	check(root.get_node("Access").save(remapped),"Actual fixture assigns pause to left mouse")
	var saved:Dictionary=live.profile.settings.duplicate(true)
	var career:Dictionary=store.profile.duplicate(true)
	var menu:=await title_for()
	var shell:Node=menu
	if destination=="Settings":
		await activate(menu.campaign_back_control());await activate(menu.options.get_node("Settings"))
		await click(menu.options.get_node("OptionsPages/OptionsPageAudio"))
		check(menu.settings_open and menu.settings_page=="Audio","Remapped pointer activates real Audio settings tab %d%%"%scale)
		if menu.settings_open:await key(KEY_ESCAPE)
	elif destination=="Campaign":
		await click(menu.campaign_tabs_control().get_node("CampaignTabExpert"))
		check(menu.campaign_tabs_control()!=null and menu._campaign_mode=="expert","Remapped pointer activates actual Campaign tab %d%%"%scale)
		if menu.campaign_tabs_control()!=null:await key(KEY_ESCAPE)
	else:
		if destination=="Expert":
			await activate(menu.campaign_tabs_control().get_node("CampaignTabExpert"));await activate(menu.options.get_node("ExpertCampaign"))
			shell=menu.get_node_or_null("ExpertJourneyBriefing")
		else:
			await activate(menu.options.get_node("StartNormalRouteQualification"));shell=current_scene
		if is_instance_valid(shell) and shell!=menu:
			var compare:=shell.find_child("CompareEquippedFit",true,false) as Button
			var detail:=shell.find_child("FitComparison",true,false) as Label
			var scroll:=shell.find_child("HangarBodyScroll",true,false) as ScrollContainer if destination=="Expert" else shell._menu_scroll as ScrollContainer
			scroll.ensure_control_visible(compare);await process_frame;await process_frame
			await click(compare)
			var intact:=is_instance_valid(shell) and not shell.is_queued_for_deletion() and is_instance_valid(detail)
			check(intact and detail.visible,"Remapped pointer opens actual fitting comparison %s %d%%"%[destination,scale])
			if intact:await key(KEY_ESCAPE)
		else:check(false,"Pointer remap actual fitting opened")
	check(live.profile.settings==saved and store.profile==career,"Pointer navigation preserves profiles")
	check(root.get_node("Access").save(prior),"Restore actual pointer remap fixture")
	if is_instance_valid(current_scene):current_scene.queue_free()
	await process_frame;await process_frame

# Auditioning is an explicit current-settings action. Native bus state,
# settings bytes and gameplay are independent of the preview player.
func audio_bus_facts()->Array:
	var facts:Array=[]
	for name in ["Music","Effects","Warning Signals"]:
		var bus:=AudioServer.get_bus_index(name)
		facts.append([bus,AudioServer.get_bus_volume_db(bus),AudioServer.is_bus_mute(bus)])
	return facts

func check_pinned_display_action(menu:Node,scale:int)->void:
	if not menu.display.available():return
	var apply:=menu.options.find_child("ApplyDisplay",true,false) as Button
	var tabs:=menu.options.get_node("OptionsPages") as Control
	var back:=menu.options.get_node("Back") as Button
	var scroll:ScrollContainer=menu._menu_scroll
	var viewport:=root.get_visible_rect()
	check(apply!=null and not scroll.is_ancestor_of(apply),"Actual native Apply is outside Display scroller at %d%%"%scale)
	if apply==null:return
	var rect:=apply.get_global_rect()
	var tabs_rect:=tabs.get_global_rect()
	var back_rect:=back.get_global_rect()
	check(viewport.encloses(rect) and viewport.encloses(tabs_rect) and viewport.encloses(back_rect) and not rect.intersects(tabs_rect) and not rect.intersects(back_rect),"Native Apply, tabs and Back all visibly distinct at %d%%"%scale)
	check("Keep saves" in apply.accessibility_description and "Revert restores" in apply.accessibility_description,"Native Apply explains reversible preview")
	caption_visible(apply)
	var before:int=scroll.scroll_vertical
	var draft:Dictionary=menu.display_draft.duplicate(true)
	var live:=root.get_node("LocalProfile")
	var settings:Dictionary=live.profile.settings.duplicate(true)
	scroll.scroll_vertical=roundi(scroll.get_v_scroll_bar().max_value)
	await process_frame;await process_frame
	check(apply.get_global_rect()==rect and tabs.get_global_rect()==tabs_rect and back.get_global_rect()==back_rect and menu.display_draft==draft and live.profile.settings==settings,"Display scroll preserves fixed navigation, native proposal and profile at %d%%"%scale)
	if scale in [100,175]:await capture_panel("settings-display-fixed-bottom-%d"%scale)
	scroll.scroll_vertical=before
	await process_frame;await process_frame


func check_decorative_effects_guidance(menu:Node,scale:int)->void:
	var picker:=menu.options.find_child("GameplayEffects",true,false) as OptionButton
	check(picker!=null and picker.accessibility_name=="Decorative effects" and picker.item_count==2 and picker.get_item_metadata(0)=="Standard" and picker.get_item_metadata(1)=="Low","Decorative effects has contextual name and exact original options")
	if picker==null:return
	var card:=picker.get_parent().get_parent() as PanelContainer
	var help:=card.find_child("SettingHelp",true,false) as Label
	var label:=card.find_child("SettingLabel",true,false) as Label
	check(label!=null and label.text=="Decorative effects" and help!=null and help.text=="Low reduces decoration; attack warnings stay." and picker.accessibility_description==help.text,"Actual visible and accessible Low-effects explanation preserves warning promise")
	var scroll:ScrollContainer=menu._menu_scroll
	var before:int=scroll.scroll_vertical
	var live:=root.get_node("LocalProfile")
	var settings:Dictionary=live.profile.settings.duplicate(true)
	scroll.ensure_control_visible(card);await process_frame;await process_frame
	check(help!=null and scroll.get_global_rect().encloses(help.get_global_rect()) and scroll.get_global_rect().encloses(picker.get_global_rect()),"Actual Decorative effects helpful text and picker both readable at %d%%"%scale)
	if scale in [100,175]:await capture_panel("settings-decorative-effects-%d"%scale)
	check(live.profile.settings==settings,"Reading actual effects help never changes saved settings")
	scroll.scroll_vertical=before
	await process_frame;await process_frame


func check_audio_audition(live:Node,scale:int)->void:
	var original:Dictionary=live.profile.settings.duplicate(true)
	var values:=original.duplicate(true)
	values["UI scale"]=scale
	values["Effects"]=70
	values.erase("Warning Signals")
	check(root.get_node("Access").save(values),"Save isolated audition fixture")
	var career:Dictionary=store.profile.duplicate(true)
	var menu:=await title_for()
	await activate(menu.campaign_back_control())
	await activate(menu.options.get_node("Settings"))
	await activate(menu.options.get_node("OptionsPages/OptionsPageAudio"))
	var audition:Node=menu.options.find_child("AudioAudition",true,false)
	var effects:=menu.options.find_child("EffectsAudition",true,false) as Button
	var warning:=menu.options.find_child("WarningSignalsAudition",true,false) as Button
	var effect_status:=menu.options.find_child("EffectsAuditionStatus",true,false) as Label
	var warning_status:=menu.options.find_child("WarningSignalsAuditionStatus",true,false) as Label
	var effects_slider:=menu.options.find_child("Effects",true,false) as HSlider
	var warning_slider:=menu.options.find_child("WarningSignals",true,false) as HSlider
	check(audition!=null and effects!=null and warning!=null and effect_status!=null and warning_status!=null,"Actual Audio page exposes explicit two-bus auditions")
	if audition!=null and effects!=null and warning!=null and effect_status!=null and warning_status!=null:
		check(audition.get("play_count")==0 and not effect_status.visible and not warning_status.visible,"Opening Audio never autoplays")
		var warning_hint:=warning_slider.get_parent().get_parent().get_parent().find_child("SettingHelp",true,false) as Label
		var warning_readout:=warning_slider.get_parent().get_node("SettingReadout") as Label
		check(warning_slider.value==effects_slider.value and not live.profile.settings.has("Warning Signals") and warning_hint!=null and warning_hint.text=="Follows Effects until adjusted." and warning_slider.accessibility_description==warning_hint.text and warning_readout.text=="70%","Actual audition layout retains saved inherited Warning volume and visible linkage/readout")
		check(menu.options.find_child("MusicAudition",true,false)==null,"Already-playing music does not add a redundant audition control")
		var untouched:Dictionary=live.profile.duplicate(true)
		var bytes:=FileAccess.get_file_as_bytes(live.save_path)
		check(not bytes.is_empty(),"Actual audition fixture has saved settings bytes")
		var buses:=audio_bus_facts()
		var tabs:=menu.options.get_node("OptionsPages") as Control
		var back:=menu.options.get_node("Back") as Button
		var tabs_rect:=tabs.get_global_rect()
		var back_rect:=back.get_global_rect()
		for button in [effects,warning]:
			menu._menu_scroll.ensure_control_visible(button);await process_frame;await process_frame
			caption_visible(button)
			check(menu._menu_scroll.get_global_rect().encloses(button.get_global_rect()) and button.is_visible_in_tree() and button.text in ["Preview shield impact","Preview warning"] and "Does not save" in button.accessibility_description,"Actual audition full caption and accessible purpose at %d%%"%scale)
			button.grab_focus();await process_frame
		check(audition.get("play_count")==0,"Focus and scrolling never autoplay an audition")
		check(root.get_visible_rect().encloses(tabs_rect) and root.get_visible_rect().encloses(back_rect) and tabs.get_global_rect()==tabs_rect and back.get_global_rect()==back_rect and not menu._menu_scroll.is_ancestor_of(tabs) and not menu._menu_scroll.is_ancestor_of(back),"Both audition controls scroll with fixed Settings navigation")
		menu._menu_scroll.ensure_control_visible(effects);await process_frame;await process_frame
		if scale==100:await keyboard_activate(effects)
		else:await click(effects)
		var player:=audition.get("player") as AudioStreamPlayer
		check(player!=null and player.bus==&"Effects" and audition.get("last_bus")==&"Effects" and audition.get("play_count")==1,"Actual shield-impact preview reaches Effects bus once")
		if scale==175:await capture_panel("settings-audition-effects-175")
		menu._menu_scroll.ensure_control_visible(warning);await process_frame;await process_frame
		if scale==100:await joy_activate(warning)
		else:await click(warning)
		check(player!=null and audition.get("player")==player and player.bus==&"Warning Signals" and audition.get("last_bus")==&"Warning Signals" and audition.get("play_count")==2,"Actual warning preview uses same bounded player on Warning bus")
		check(live.profile==untouched and FileAccess.get_file_as_bytes(live.save_path)==bytes and audio_bus_facts()==buses and store.profile==career,"Audition alone changes no profile bytes, bus gains or mute")
		await capture_panel("settings-audition-audio-%d"%scale)
		effects_slider.drag_started.emit()
		for level in [66,50,45,20,12,5,0]:effects_slider.value=level
		check(audition.get("play_count")==2 and live.profile==untouched and FileAccess.get_file_as_bytes(live.save_path)==bytes and warning_slider.value==0 and warning_readout.text=="0%" and warning_hint.text=="Follows Effects until adjusted.","Multiple actual slider preview updates remain unsaved and do not audition")
		effects_slider.drag_ended.emit(true)
		await process_frame
		check(audition.get("play_count")==2 and warning_slider.value==0 and AudioServer.is_bus_mute(AudioServer.get_bus_index("Effects")) and AudioServer.is_bus_mute(AudioServer.get_bus_index("Warning Signals")),"Linked mute and slider release never autoplay")
		untouched=live.profile.duplicate(true);bytes=FileAccess.get_file_as_bytes(live.save_path);buses=audio_bus_facts()
		menu._menu_scroll.ensure_control_visible(effects);await process_frame;await process_frame
		await click(effects)
		check(audition.get("play_count")==2 and audition.get("last_bus")==&"" and player!=null and player.stream==null and effect_status.visible and menu._menu_scroll.get_global_rect().encloses(effect_status.get_global_rect()) and "muted" in effect_status.text,"Muted Effects audition stays silent and states why")
		menu._menu_scroll.ensure_control_visible(warning);await process_frame;await process_frame
		await click(warning)
		check(audition.get("play_count")==2 and audition.get("last_bus")==&"" and player!=null and player.stream==null and warning_status.visible and menu._menu_scroll.get_global_rect().encloses(warning_status.get_global_rect()) and "muted" in warning_status.text,"Muted Warning audition stays silent and states why")
		check(live.profile==untouched and FileAccess.get_file_as_bytes(live.save_path)==bytes and audio_bus_facts()==buses,"Muted preview does not unmute or save anything")
		if scale==175:await capture_panel("settings-audition-muted-175")
		warning_slider.value=65
		await process_frame
		check(audition.get("play_count")==2 and effect_status.visible and not warning_status.visible and live.profile.settings.get("Effects")==0 and live.profile.settings.get("Warning Signals")==65 and warning_readout.text=="65%" and warning_hint.text=="Independent of effects." and warning_slider.accessibility_description==warning_hint.text and AudioServer.is_bus_mute(AudioServer.get_bus_index("Effects")) and not AudioServer.is_bus_mute(AudioServer.get_bus_index("Warning Signals")),"Independent Warning adjustment clears only its obsolete mute explanation")
		untouched=live.profile.duplicate(true);bytes=FileAccess.get_file_as_bytes(live.save_path);buses=audio_bus_facts()
		menu._menu_scroll.ensure_control_visible(warning);await process_frame;await process_frame
		await activate(warning)
		check(audition.get("play_count")==3 and player!=null and player.bus==&"Warning Signals" and audition.get("last_bus")==&"Warning Signals" and audio_bus_facts()==buses and live.profile==untouched and FileAccess.get_file_as_bytes(live.save_path)==bytes,"Independent audible warning preview leaves Effects muted and profile unchanged")
		var follow:=menu.options.find_child("WarningSignalsFollowEffects",true,false) as Button
		check(follow!=null and follow.text=="Follow Effects" and "without resetting" in follow.accessibility_description,"Independent warning exposes a dedicated re-link with clear purpose")
		if follow!=null:
			menu._menu_scroll.ensure_control_visible(follow);await process_frame;await process_frame
			caption_visible(follow)
			check(menu._menu_scroll.get_global_rect().encloses(follow.get_global_rect()),"Re-link control fully visible at %d%%"%scale)
			await capture_panel("settings-warning-relink-independent-%d"%scale)
			var path:String=live.save_path
			var previous:Dictionary=live.profile.duplicate(true)
			var previous_bytes:=FileAccess.get_file_as_bytes(path)
			var previous_buses:=audio_bus_facts()
			live.save_path="user://nonexistent-settings-drag-directory/settings.save"
			await click(follow)
			live.save_path=path
			check(live.profile==previous and FileAccess.get_file_as_bytes(path)==previous_bytes and audio_bus_facts()==previous_buses and follow.text=="Follow Effects" and warning_slider.value==65 and menu.message.visible and menu.message.text=="Save failed. Try again." and root.gui_get_focus_owner()==follow,"Failed warning re-link preserves data, audio, caption, focus and reports error")
			if scale==100:await keyboard_activate(follow)
			else:await joy_activate(follow)
			var expected:=previous.duplicate(true)
			expected.settings.erase("Warning Signals")
			check(live.profile==expected and live.profile.settings.get("Effects")==0 and warning_slider.value==0 and warning_readout.text=="0%" and warning_hint.text=="Follows Effects until adjusted." and follow.text=="Following Effects" and root.gui_get_focus_owner()==follow and not menu.message.visible and FileAccess.get_file_as_bytes(path)!=previous_bytes and AudioServer.is_bus_mute(AudioServer.get_bus_index("Warning Signals")) and audition.get("play_count")==3 and store.profile==career,"Re-link removes only Warning override, restores linked mute, preserves focus, no autoplay")
			menu._menu_scroll.ensure_control_visible(follow);await process_frame;await process_frame
			await capture_panel("settings-warning-relink-linked-%d"%scale)
			var linked_bytes:=FileAccess.get_file_as_bytes(path)
			await activate(follow)
			check(live.profile==expected and FileAccess.get_file_as_bytes(path)==linked_bytes and audition.get("play_count")==3,"Already linked action remains idempotent and silent")
			effects_slider.value=40
			await process_frame
			# HSlider.value_changed supplies a float, and Access preserves valid numeric types.
			expected.settings["Effects"]=40.0
			check(live.profile==expected and not live.profile.settings.has("Warning Signals"),"Later Effects change writes only the exact float slider value; actual type=%s value=%s"%[type_string(typeof(live.profile.settings.get("Effects"))),live.profile.settings.get("Effects")])
			check(warning_slider.value==40 and warning_readout.text=="40%" and follow.text=="Following Effects","Later Effects change reaches inherited Warning slider and caption; actual value=%s readout=%s caption=%s"%[warning_slider.value,warning_readout.text,follow.text])
			check(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Warning Signals")) and audition.get("play_count")==3,"Later Effects change reaches inherited Warning bus without autoplay; mute=%s play_count=%s"%[AudioServer.is_bus_mute(AudioServer.get_bus_index("Warning Signals")),audition.get("play_count")])
		await activate(menu.options.get_node("OptionsPages/OptionsPageControls"))
		check(not is_instance_valid(audition) and not is_instance_valid(player),"Leaving Audio frees actual preview player")
		await activate(menu.options.get_node("OptionsPages/OptionsPageAudio"))
		var reentered:Node=menu.options.find_child("AudioAudition",true,false)
		check(reentered!=null and reentered.get("play_count")==0,"Returning to Audio creates fresh silent audition owner")
		var reopened_follow:=menu.options.find_child("WarningSignalsFollowEffects",true,false) as Button
		var reopened_warning:=menu.options.find_child("WarningSignals",true,false) as HSlider
		check(reopened_follow!=null and reopened_follow.text=="Following Effects" and reopened_warning!=null and reopened_warning.value==40 and not live.profile.settings.has("Warning Signals"),"Reopened actual Audio retains inherited Warning state and value")
	check(store.profile==career,"Auditions preserve exact campaign profile")
	check(root.get_node("Access").save(original),"Restore exact generated audition settings")
	if is_instance_valid(current_scene):current_scene.queue_free()
	await process_frame;await process_frame

func _menu_score_child(host:Node)->Node:
	if not is_instance_valid(host):return null
	for child in host.get_children():
		if child.get_script()!=null and child.get_script().resource_path=="res://rc/starfall_soundtrack.gd":return child
	return null

func _wait_menu_cursor(score:Node)->bool:
	var deadline:=Time.get_ticks_msec()+1800
	while is_instance_valid(score) and score._menu_cursor<.15 and Time.get_ticks_msec()<deadline:
		OS.delay_msec(30);await process_frame
	return is_instance_valid(score) and score._menu_cursor>=.15

func check_menu_score_handoff()->void:
	if DisplayServer.get_name()=="headless":return
	var career_before:Dictionary=store.profile.duplicate(true)
	var live:=root.get_node("LocalProfile")
	var settings_before:Dictionary=live.profile.settings.duplicate(true)
	var menu:=await title_for()
	var score:=_menu_score_child(menu)
	check(score!=null and score.current_key=="menu" and score._handoff_role_value==1,"Native actual title owns menu score")
	if score==null:return
	check(await _wait_menu_cursor(score),"Native real menu playhead advances")
	var prior:float=score._menu_cursor
	var duration:float=score.players[score.active].stream.get_length()
	var old_player:AudioStreamPlayer=score.players[score.active]
	await activate(menu.campaign_tabs_control().get_node("CampaignTabNormal"))
	await activate(menu.options.get_node("StartNormalRouteQualification"))
	await process_frame
	var hangar:=current_scene
	var hanger_score:=_menu_score_child(hangar)
	check(hangar!=menu and hanger_score!=null and not is_instance_valid(old_player),"Actual Normal Hangar retires previous menu player")
	if hanger_score==null:return
	check(hanger_score._started_from>.05 and absf(wrapf(hanger_score._started_from-prior,-duration*.5,duration*.5))<2.0,"Actual Normal Hangar resumes menu phrase")
	prior=float(hanger_score._menu_cursor)
	old_player=hanger_score.players[hanger_score.active]
	await activate(hangar.options.get_node("BackToCampaign"));await process_frame
	menu=current_scene;score=_menu_score_child(menu)
	check(score!=null and not is_instance_valid(old_player) and score._started_from>.05 and absf(wrapf(score._started_from-prior,-duration*.5,duration*.5))<2.0,"Actual Hangar Back resumes rather than restarts menu")
	if score==null:return
	if menu.campaign_tabs_control()==null:await activate(menu.options.get_node("Campaign"))
	for mode in ["expert","bullet_campaign","expert_bullet_campaign"]:
		await activate(menu.campaign_tabs_control().get_node("CampaignTab"+mode.to_pascal_case()))
		var playback:AudioStreamPlayback=score.players[score.active].get_stream_playback()
		await activate(menu.options.get_node(MODES[mode]))
		var panel:=menu.get_node_or_null("ExpertJourneyBriefing" if mode=="expert" else "FullBulletBriefing")
		check(panel!=null and _menu_score_child(menu)==score and score.players[score.active].get_stream_playback()==playback,"Alternate Hangar retains exact menu audio "+mode)
		if panel==null:break
		await activate(panel.find_child("Back",true,false) as Button)
		check(current_scene==menu and _menu_score_child(menu)==score and score.players[score.active].get_stream_playback()==playback,"Alternate Hangar Back retains menu audio "+mode)
		playback=null
	await activate(menu.campaign_tabs_control().get_node("CampaignTabNormal"))
	await activate(menu.options.get_node("StartNormalRouteQualification"))
	hangar=current_scene;hanger_score=_menu_score_child(hangar)
	if hanger_score==null:return
	old_player=hanger_score.players[hanger_score.active]
	await activate(hangar.options.get_node("LaunchLiveRoute"));await process_frame;await process_frame
	var sortie:=current_scene
	check(sortie!=hangar and sortie.has_node("Music") and not is_instance_valid(old_player),"Actual launch retires menu player")
	if sortie==hangar or not sortie.has_node("Music"):return
	sortie.set_physics_process(false);sortie._ship.set_physics_process(false)
	var combat_score:Node=sortie.get_node("Music").director
	check(combat_score!=null and combat_score._handoff_role_value==2 and combat_score.current_key=="orbital_defense" and combat_score._started_from==0.0,"Actual launch starts sector score at opening, not menu cursor")
	if combat_score==null:return
	var playback:AudioStreamPlayback=combat_score.players[combat_score.active].get_stream_playback()
	sortie.run.advance(.3)
	var restart:=InputEventAction.new();restart.action=&"drill_restart";restart.pressed=true
	Input.parse_input_event(restart);await process_frame
	restart=InputEventAction.new();restart.action=&"drill_restart";restart.pressed=false
	Input.parse_input_event(restart);await process_frame;await process_frame
	sortie.set_physics_process(false);sortie._ship.set_physics_process(false)
	check(sortie.run.elapsed_time<.3 and combat_score.current_key=="orbital_defense" and combat_score.players[combat_score.active].get_stream_playback()==playback,"Actual Retry keeps current sector music, never a menu cue")
	playback=null
	var nav:=sortie.get_node("Navigation")
	await click(nav.opener)
	check(paused and nav.panel.visible and _menu_score_child(nav)==null,"Actual pause menu has no second title theme")
	if not paused:return
	old_player=combat_score.players[combat_score.active]
	await activate(nav.options.get_node("BackToCampaign"));await process_frame
	menu=current_scene;score=_menu_score_child(menu)
	check(not paused and score!=null and not is_instance_valid(old_player) and score.current_key=="menu" and score._started_from==0.0,"Actual return after combat starts fresh menu and retires sector player")
	check(store.profile==career_before and live.profile.settings==settings_before,"Audio route actions preserve profiles")
	if score!=null:score.silence();OS.delay_msec(75);await process_frame
	if is_instance_valid(current_scene):current_scene.queue_free()
	await process_frame;await process_frame

# The existing accessibility disclosure must actually reveal the warning
# artwork, not just toggle visibility below the scroll viewport. Use real
# title/settings navigation and the same three input methods at every scale.
func check_warning_disclosure_reveal(live:Node)->void:
	var prior:Dictionary=live.profile.settings.duplicate(true)
	var career:Dictionary=store.profile.duplicate(true)
	for scale in [100,125,150,175]:
		live.profile.settings["UI scale"]=scale
		for kind in ["keyboard","controller","pointer"]:
			Route.open_normal_title(self,store);await scene_changed;await process_frame
			var menu:=current_scene
			await activate(menu.options.get_node("Settings"))
			await activate(menu.options.get_node("OptionsPages/OptionsPageAccessibility"))
			var button:=menu.options.find_child("WarningSampleToggle",true,false) as Button
			var sample:=menu.options.find_child("RailPreview",true,false) as Control
			var scroll:=menu._menu_scroll as ScrollContainer
			button.grab_focus();await process_frame;await process_frame
			scroll.ensure_control_visible(button);await process_frame;await process_frame
			var initial:int=scroll.scroll_vertical
			var bounds:=scroll.get_global_rect()
			scroll.scroll_vertical=maxi(0,roundi(initial+button.get_global_rect().end.y-bounds.end.y+2))
			await process_frame;await process_frame
			initial=scroll.scroll_vertical
			var settings:Dictionary=live.profile.settings.duplicate(true)
			var navigation_before:Rect2=menu.options.get_node("OptionsPages").get_global_rect()
			var back_before:Rect2=menu.options.get_node("Back").get_global_rect()
			var tag:="%d%% %s"%[scale,kind]
			check(bounds.encloses(button.get_global_rect()),"Actual warning opener visible before expanding "+tag)
			match kind:
				"keyboard":await keyboard_activate(button)
				"controller":await joy_activate(button)
				"pointer":await click(button)
			await process_frame;await process_frame
			check(sample.is_visible_in_tree() and bounds.encloses(sample.get_global_rect()) and button.has_focus(),"Actual warning artwork fully revealed without losing focus "+tag)
			check(bounds.encloses(button.get_global_rect()) and menu.options.get_node("OptionsPages").get_global_rect()==navigation_before and menu.options.get_node("Back").get_global_rect()==back_before,"Warning disclosure preserves the opener and pinned navigation "+tag)
			if scale==175 and kind=="controller":await capture_panel("settings-warning-reveal-175")
			match kind:
				"keyboard":await keyboard_activate(button)
				"controller":await joy_activate(button)
				"pointer":await click(button)
			check(not sample.is_visible_in_tree() and button.has_focus(),"Warning disclosure collapses with actual opener focus "+tag)
			# Model an immediate open/close of the same visible control
			# before the deferred layout callback can run.
			var before_rapid:int=scroll.scroll_vertical
			button.pressed.emit();button.pressed.emit()
			await process_frame;await process_frame
			check(not sample.is_visible_in_tree() and scroll.scroll_vertical==before_rapid,"Rapid collapse cannot trigger deferred reveal "+tag)
			# A player can immediately navigate to a different actual action
			# during the layout wait. Do not steal its viewport or focus.
			button.grab_focus();await process_frame;await process_frame
			var before_other:int=scroll.scroll_vertical
			button.pressed.emit()
			var pinned_back:=menu.options.get_node("Back") as Button
			pinned_back.grab_focus();await process_frame;await process_frame
			check(sample.is_visible_in_tree() and pinned_back.has_focus() and scroll.scroll_vertical==before_other,"New focus invalidates queued warning reveal "+tag)
			button.pressed.emit()
			check(live.profile.settings==settings and store.profile==career,"Warning disclosure does not change settings or campaign "+tag)
			menu.queue_free();await process_frame;await process_frame
	live.profile.settings=prior

func check_settings_binding_layout(live:Node)->void:
	var original:Dictionary=live.profile.settings.duplicate(true)
	var career:Dictionary=store.profile.duplicate(true)
	var access:=root.get_node("Access")
	var media_key:Key=KEY_MEDIAPREVIOUS
	var long_key:Key=OS.find_keycode_from_string("On-screen keyboard")
	check(long_key!=0 and access.Preferences._valid_key(media_key) and access.Preferences._valid_key(long_key),"Actual engine supports both long remap fixture keys")
	for scale in [100,125,150,175]:
		var settings:Dictionary=original.duplicate(true)
		settings["UI scale"]=scale
		settings.erase("secondary_fire")
		check(access.save(settings),"Save generated actual binding layout fixture")
		Route.open_normal_title(self,store);await scene_changed;await process_frame
		var menu:=current_scene
		await keyboard_activate(menu.options.get_node("Settings"))
		await keyboard_activate(menu.options.get_node("OptionsPages/OptionsPageControls"))
		var binding:=menu.options.find_child("BindingSecondaryFire",true,false) as Button
		check((binding.get_parent() is HBoxContainer)==(scale<=125),"Ordinary fitting label retains existing settings row direction")
		var scroll:=menu._menu_scroll as ScrollContainer
		binding.grab_focus();await process_frame;await process_frame
		await keyboard_activate(binding)
		check(menu.capture=="secondary_fire","Actual secondary control enters binding capture")
		var pointer:=InputEventMouseButton.new();pointer.button_index=MOUSE_BUTTON_XBUTTON2;pointer.pressed=true
		Input.parse_input_event(pointer);await process_frame;await process_frame
		pointer=InputEventMouseButton.new();pointer.button_index=MOUSE_BUTTON_XBUTTON2;pointer.pressed=false
		Input.parse_input_event(pointer);await process_frame
		check(menu.capture.is_empty() and live.profile.settings.get("secondary_fire",{}).get("mouse",0)==MOUSE_BUTTON_XBUTTON2,"Actual mouse side button binding is saved")
		for code:Key in [media_key,long_key]:
			binding=menu.options.find_child("BindingSecondaryFire",true,false) as Button
			await keyboard_activate(binding)
			check(menu.capture=="secondary_fire","Actual remap capture reopened")
			await key(code)
			binding=menu.options.find_child("BindingSecondaryFire",true,false) as Button
			scroll.ensure_control_visible(binding);await process_frame;await process_frame
			var actual:String=access.binding_label(&"secondary_fire")
			var tag:="%d%% %s"%[scale,OS.get_keycode_string(code)]
			var viewport:=root.get_visible_rect()
			var bounds:=scroll.get_global_rect()
			check(menu.capture.is_empty() and live.profile.settings.secondary_fire=={"key":code,"mouse":MOUSE_BUTTON_XBUTTON2},"Actual valid keyboard plus mouse mapping saved "+tag)
			check(binding.has_focus() and viewport.encloses(bounds) and viewport.encloses(binding.get_global_rect()) and bounds.encloses(binding.get_global_rect()),"Long actual binding keeps body and focused button inside Classic viewport "+tag)
			check(viewport.encloses(menu.options.get_node("OptionsPages").get_global_rect()) and viewport.encloses(menu.options.get_node("Back").get_global_rect()),"Long binding never expands pinned navigation "+tag)
			check(binding.text.replace("\n"," ")==actual and binding.accessibility_name=="Secondary weapon" and actual in binding.accessibility_description and actual in binding.tooltip_text,"Full genuine binding stays visible and accessible without changing identifiers "+tag)
			var widest:=0.0
			for line in binding.text.split("\n"):
				widest=maxf(widest,binding.get_theme_font("font").get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,binding.get_theme_font_size("font_size")).x)
			check(binding.size.x>=widest+binding.get_theme_stylebox("normal").get_minimum_size().x-1.0,"Every actual binding text line fits without ellipsis "+tag)
			if scale==125 and code==media_key:await capture_panel("settings-long-binding-125")
			if scale==175 and code==long_key:await capture_panel("settings-long-binding-175")
		check(store.profile==career,"Actual binding changes no campaign records")
		menu.queue_free();await process_frame;await process_frame
	check(access.save(original),"Restore exact generated original binding fixture")

func check_settings_reset_actions(live:Node)->void:
	var original:Dictionary=live.profile.settings.duplicate(true)
	var career:Dictionary=store.profile.duplicate(true)
	var access:=root.get_node("Access")
	var scales:=[100,125,150,175]
	var pages:=["Controls","Accessibility","Audio"]
	for i in scales.size():
		var scale:int=scales[i]
		for j in pages.size():
			var page:String=pages[j]
			var settings:Dictionary=original.duplicate(true)
			settings.merge({"UI scale":scale,"High contrast":true,"Reduced flash":true,"Reduced shake":true,"Warning outlines":true,"Background Brightness":55,"Background Motion":false,"Gameplay Effects":"Low","Music":25,"Effects":42,"Warning Signals":13,"Primary fire mode":"Toggle","secondary_fire":{"key":KEY_MEDIAPREVIOUS,"mouse":MOUSE_BUTTON_XBUTTON2}},true)
			check(access.save(settings),"Save generated exact page reset fixture")
			var before:Dictionary=live.profile.settings.duplicate(true)
			var expected:Dictionary=access.Preferences.page_reset(before,page)
			var save_path:String=live.save_path
			var bytes:=FileAccess.get_file_as_bytes(save_path)
			Route.open_normal_title(self,store);await scene_changed;await process_frame
			var menu:=current_scene
			await activate(menu.options.get_node("Settings"))
			await activate(menu.options.get_node("OptionsPages/OptionsPage"+page))
			var reset_name:String=("Restore "+page+" defaults").to_pascal_case()
			var reset:=menu.options.find_child(reset_name,true,false) as Button
			var scroll:=menu._menu_scroll as ScrollContainer
			reset.grab_focus();await process_frame;await process_frame
			scroll.ensure_control_visible(reset);await process_frame;await process_frame
			var tag:="%d%% %s"%[scale,page]
			live.save_path="user://nonexistent-reset-rejection-fixture/settings.save"
			match (i+j)%3:
				0:await keyboard_activate(reset)
				1:await joy_activate(reset)
				2:await click(reset)
			live.save_path=save_path
			await process_frame;await process_frame
			check(reset.has_focus() and menu.settings_open and menu.settings_page==page and live.profile.settings==before and FileAccess.get_file_as_bytes(save_path)==bytes,"Actual failed reset preserves focus, save bytes and settings "+tag)
			check(scroll.get_global_rect().encloses(reset.get_global_rect()) and menu.message.visible and menu.message.text=="Save failed. Try again." and root.get_visible_rect().encloses(menu.message.get_global_rect()) and menu.message.get_theme_color("font_color")==preload("res://rc/console_theme.gd").AMBER,"Actual failed reset preserves visible pointer retry and pinned error "+tag)
			if scale==175 and page=="Accessibility":await capture_panel("settings-reset-failed-175")
			match (i+j)%3:
				0:await keyboard_activate(reset)
				1:await joy_activate(reset)
				2:await click(reset)
			await process_frame;await process_frame
			reset=menu.options.find_child(reset_name,true,false) as Button
			scroll=menu._menu_scroll as ScrollContainer
			var viewport:=root.get_visible_rect()
			check(reset.has_focus() and viewport.encloses(reset.get_global_rect()) and scroll.get_global_rect().encloses(reset.get_global_rect()),"Actual saved reset preserves visible initiating action "+tag)
			check(menu.message.visible and menu.message.text==page+" defaults restored." and viewport.encloses(menu.message.get_global_rect()) and not scroll.is_ancestor_of(menu.message) and menu.message.get_theme_color("font_color")==preload("res://rc/console_theme.gd").CYAN,"Actual page reset confirms success in pinned feedback "+tag)
			check(menu.settings_open and menu.settings_page==page and live.profile.settings==expected and live._read_valid(save_path).settings==expected and store.profile==career,"Page-only reset retains exact settings/save and career "+tag)
			if scale==175 and page=="Accessibility":await capture_panel("settings-reset-success-175")
			menu.queue_free();await process_frame;await process_frame
	check(access.save(original),"Restore exact generated original reset fixture")

func comparison_interval(scroll:ScrollContainer,item:Control)->Vector2:
	var b:=scroll.get_global_rect();var t:=item.get_global_rect()
	return Vector2(clampf(b.position.y-t.position.y,0,t.size.y),clampf(b.end.y-t.position.y,0,t.size.y))
func comparison_read_action(controller:bool,down:bool)->void:
	if controller:await joy(JOY_BUTTON_DPAD_DOWN if down else JOY_BUTTON_DPAD_UP)
	else:await key(KEY_DOWN if down else KEY_UP)
func reading_scroll_state(scroll:ScrollContainer)->Array:
	return [scroll.focus_mode,scroll.draw_focus_border,scroll.accessibility_name,scroll.accessibility_description]
func select_owned_comparison_gear(picker:OptionButton,id:String)->void:
	for i in picker.item_count:
		if picker.get_item_metadata(i)==id and not picker.is_item_disabled(i):picker.get_popup().index_pressed.emit(i);return

func check_hangar_keyboard_reading(live:Node)->void:
	var original:Dictionary=live.profile.settings.duplicate(true)
	var career:Dictionary=store.profile.duplicate(true)
	var tabs:=["CampaignTabNormal","CampaignTabExpert","CampaignTabBulletCampaign","CampaignTabExpertBulletCampaign"]
	var actions:=["StartNormalRouteQualification","ExpertCampaign","BulletHellCampaign","ExpertBulletHellCampaign"]
	for mode in 4:
		for controller in [false,true]:
			var settings:Dictionary=original.duplicate(true);settings["UI scale"]=175
			if not controller:settings["drill_pause"]={"key":KEY_DOWN}
			check(root.get_node("Access").save(settings),"Save actual comparison reading fixture")
			var saved:Dictionary=live.profile.settings.duplicate(true)
			var menu:=await title_for()
			await activate(menu.campaign_tabs_control().get_node(tabs[mode]))
			await activate(menu.options.get_node(actions[mode]))
			var shell:Node=current_scene if mode==0 else menu.get_node_or_null("ExpertJourneyBriefing" if mode==1 else "FullBulletBriefing")
			var tag:="mode %d %s"%[mode,"controller" if controller else "keyboard"]
			check(is_instance_valid(shell) and shell!=menu,"Actual fitting opened "+tag)
			if not is_instance_valid(shell) or shell==menu:continue
			var prefix:="Fit" if mode==0 else "ExpertFit"
			var primary:=shell.find_child(prefix+"Primary",true,false) as OptionButton
			var secondary:=shell.find_child(prefix+"Secondary",true,false) as OptionButton
			var utility:=shell.find_child(prefix+"Utility",true,false) as OptionButton
			select_owned_comparison_gear(primary,"threadbeam");select_owned_comparison_gear(secondary,"interceptor_pod");select_owned_comparison_gear(utility,"engine_accelerator")
			var rank:=shell.find_child("PreviewWeaponTier",true,false) as SpinBox;rank.value=30
			var compare:=shell.find_child("CompareEquippedFit",true,false) as Button
			var detail:=shell.find_child("FitComparison",true,false) as Label
			var status:=shell.find_child("FitStatus",true,false) as Label
			var facts:Array=[primary.get_selected_metadata(),secondary.get_selected_metadata(),utility.get_selected_metadata(),rank.value,status.text]
			var scroll:ScrollContainer=shell._menu_scroll if mode==0 else shell.find_child("HangarBodyScroll",true,false)
			var launch:=shell.find_child("LaunchLiveRoute" if mode==0 else "LaunchExpertStage",true,false) as Button
			if launch==null:launch=shell.find_child("LaunchFullBulletStage",true,false) as Button
			var back:=shell.find_child("BackToCampaign" if mode==0 else "Back",true,false) as Button
			var fixed:Array=[launch.get_global_rect(),back.get_global_rect()]
			var old_scroll:=reading_scroll_state(scroll)
			scroll.ensure_control_visible(compare);await process_frame;await process_frame
			await activate(compare);await process_frame;await process_frame
			var first:=comparison_interval(scroll,detail);var covered:=first.y
			check(detail.visible and compare.has_focus() and first.x<=1 and covered<detail.size.y-1 and reading_scroll_state(scroll)==old_scroll,"Actual long comparison starts visible without focus theft "+tag)
			for i in 24:
				if covered>=detail.size.y-1:break
				await comparison_read_action(controller,true)
				var current:=comparison_interval(scroll,detail)
				check(scroll.has_focus() and scroll.draw_focus_border and current.x<=covered+1,"Actual Down reads contiguous comparison text with visible focus "+tag)
				if current.x>covered+1:break
				covered=maxf(covered,current.y)
			check(covered>=detail.size.y-1,"Actual keyboard/controller reaches comparison ending without skipped text "+tag)
			await comparison_read_action(controller,true)
			var roadmap:=shell.find_child("RecoveryRoadmap",true,false) as Button
			check(roadmap.has_focus() and reading_scroll_state(scroll)==old_scroll,"Down at end returns to next actual fitting action "+tag)
			compare.grab_focus();await process_frame;await process_frame
			await comparison_read_action(controller,true)
			for i in 24:
				if compare.has_focus():break
				await comparison_read_action(controller,false)
			check(compare.has_focus() and reading_scroll_state(scroll)==old_scroll,"Up at beginning restores original comparison/action focus "+tag)
			await comparison_read_action(controller,true)
			if scroll.has_focus():await key(KEY_TAB)
			check(not scroll.has_focus() and reading_scroll_state(scroll)==old_scroll,"Tab exits reading and restores normal focus contract "+tag)
			check([primary.get_selected_metadata(),secondary.get_selected_metadata(),utility.get_selected_metadata(),rank.value,status.text]==facts and [launch.get_global_rect(),back.get_global_rect()]==fixed,"Comparison reading preserves actual fitting and fixed actions "+tag)
			var panel:=shell.find_child("RecoveryRoadmapPanel",true,false) as VBoxContainer
			if not panel.visible:await activate(roadmap)
			var roadmap_rows:Array=[]
			for child in panel.get_children():
				if String(child.name).begins_with("Recovery_"):roadmap_rows.append(String(child.name))
			check(roadmap_rows.size()==22 and roadmap_rows.slice(0,3)==["Recovery_pulse_cannon","Recovery_missile_burst","Recovery_standard_shield"],"Exact original starter equipment order and full roadmap "+tag)
			var filter:=panel.find_child("RecoveryFilter",true,false) as OptionButton
			for index in [2,3]:
				filter.get_popup().index_pressed.emit(0);filter.grab_focus();await process_frame;await process_frame
				scroll.ensure_control_visible(filter);await process_frame;await process_frame
				var bounds:=scroll.get_global_rect()
				scroll.scroll_vertical=maxi(0,roundi(scroll.scroll_vertical+filter.get_global_rect().end.y-bounds.end.y+2));await process_frame;await process_frame
				filter.get_popup().index_pressed.emit(index);await process_frame;await process_frame;await process_frame;await process_frame
				var result:Control
				for row in panel.find_children("Recovery_*","HBoxContainer",true,false):
					if row.is_visible_in_tree():result=row as Control;break
				if result==null:result=panel.find_child("RecoveryEmpty",true,false) as Control
				bounds=scroll.get_global_rect()
				check(filter.selected==index and filter.has_focus() and result!=null and result.is_visible_in_tree() and bounds.encloses(result.get_global_rect()) and bounds.encloses(filter.get_global_rect()),"Actual filtered row or empty result visible, filter focused "+tag)
			check(store.profile==career and live.profile.settings==saved and [launch.get_global_rect(),back.get_global_rect()]==fixed,"Reading and filtering preserve profiles and pinned actions "+tag)
			if controller:await joy(JOY_BUTTON_B)
			else:await key(KEY_ESCAPE)
			check(not is_instance_valid(shell) or shell.is_queued_for_deletion(),"Explicit cancel still leaves actual fitting "+tag)
			if is_instance_valid(current_scene):current_scene.queue_free()
			await process_frame;await process_frame
	check(root.get_node("Access").save(original),"Restore exact original reading fixture")

func lab_held_confirm_return(button:Button,controller:bool,tag:String)->void:
	var prior:=current_scene
	var focused:=root.gui_get_focus_owner()
	if focused!=null:focused.release_focus()
	var held:InputEvent
	var release:InputEvent
	if controller:
		var a:=InputEventJoypadButton.new();a.device=0;a.button_index=JOY_BUTTON_A;a.pressed=true;held=a
		var b:=InputEventJoypadButton.new();b.device=0;b.button_index=JOY_BUTTON_A;b.pressed=false;release=b
	else:
		var a:=InputEventKey.new();a.keycode=KEY_ENTER;a.physical_keycode=KEY_ENTER;a.pressed=true;held=a
		var b:=InputEventKey.new();b.keycode=KEY_ENTER;b.physical_keycode=KEY_ENTER;b.pressed=false;release=b
	Input.parse_input_event(held);await process_frame
	check(current_scene==prior and Input.is_action_pressed("ui_accept"),"Actual confirmation is held before pointer Back "+tag)
	await click(button)
	var lab:=current_scene
	check(lab!=prior and lab.has_method("_launch") and Input.is_action_pressed("ui_accept"),"Actual pointer Back returns with hardware confirmation still held "+tag)
	if lab!=prior and lab.has_method("_launch"):
		check(lab.launch.has_focus() and not lab.launch.disabled and not lab._launch_pending and root.get_node("Access")._confirm_held,"Actual return restores Launch and fresh-confirm guard "+tag)
		# Only the intended return focus can prove protection against held
		# relaunch. On the baseline Mode focus, avoid opening its popup.
		if lab.launch.has_focus():
			var repeated:=held.duplicate() as InputEvent
			if repeated is InputEventKey:repeated.echo=true
			Input.parse_input_event(repeated);await process_frame;await process_frame
			check(current_scene==lab and not lab._launch_pending,"Held repeated confirmation cannot relaunch "+tag)
	Input.parse_input_event(release);await process_frame;await process_frame;await process_frame
	check(current_scene==lab and not Input.is_action_pressed("ui_accept") and not root.get_node("Access")._confirm_held,"Actual confirmation release does not launch and clears guard "+tag)
	if current_scene==lab and lab.has_method("_launch"):check(not lab._launch_pending,"No pending admission after release "+tag)

func select_actual_fit_source(menu:Node,metadata:int)->void:
	var source:=menu.options.find_child("FitSource",true,false) as OptionButton
	var index:=-1
	for i in source.item_count:
		if source.get_item_metadata(i)==metadata:index=i
	check(index>=0,"Actual source metadata available "+str(metadata))
	if index<0:return
	menu._menu_scroll.ensure_control_visible(source);await process_frame;await process_frame
	check(root.get_visible_rect().encloses(source.get_global_rect()),"Actual source picker visible")
	await keyboard_activate(source)
	var popup:=source.get_popup()
	check(popup.visible,"Physical keyboard opens stale-preset picker")
	if popup.visible:popup.set_focused_item(index);await process_frame;await key(KEY_ENTER)
	await process_frame;await process_frame
	check(source.get_selected_metadata()==metadata,"Actual popup selects requested source metadata")

func check_stale_preset_reason(live:Node)->void:
	var previous:Dictionary=store.profile.duplicate(true)
	var settings:Dictionary=live.profile.settings.duplicate(true)
	store.profile=store.fresh_profile()
	store.profile.preset_slots[0]={"name":"Stale fit","gear":{"primary":"threadbeam","secondary":"missile_burst","utility":"reflection_lens"},"style":"orbital_standard","choices":{}}
	check(store._valid(store.profile) and "threadbeam" not in store.profile.owned_modules and "reflection_lens" not in store.profile.owned_modules,"Valid generated stale preset with unowned gear")
	var fixture:Dictionary=store.profile.duplicate(true)
	var title:=await title_for()
	await activate(title.options.get_node("StartNormalRouteQualification"))
	var hangar:=current_scene
	check(hangar!=title and hangar.options.find_child("FitSource",true,false)!=null,"Actual Normal stale-preset Hangar")
	if hangar==title or hangar.options.find_child("FitSource",true,false)==null:store.profile=previous;return
	await select_actual_fit_source(hangar,0)
	var launch:=hangar.options.find_child("LaunchLiveRoute",true,false) as Button
	var status:=hangar.options.find_child("FitStatus",true,false) as Label
	var primary:=hangar.options.find_child("FitPrimary",true,false) as OptionButton
	var utility:=hangar.options.find_child("FitUtility",true,false) as OptionButton
	check(hangar._fit_draft.gear==fixture.preset_slots[0].gear and primary.get_selected_metadata()=="threadbeam" and utility.get_selected_metadata()=="reflection_lens" and primary.is_item_disabled(primary.selected) and utility.is_item_disabled(utility.selected) and launch.disabled,"Actual stale choices remain locked, launch denied")
	var denial:Dictionary=FitView.Fit.inspect(store,"orbital_defense",hangar._fit_draft,true)
	check(not denial.ok and denial.reason=="Unavailable or unowned primary: threadbeam. Select explicitly.","Actual first ownership admission denial")
	print("STALE FIT reason=",denial.reason," status=",status.text)
	check(status.text==denial.reason and status.is_visible_in_tree(),"Actual Hangar displays first admission failure rather than later utility issue")
	await capture_panel("stale-preset-first-denial")
	check(store.profile==fixture and live.profile.settings==settings,"Actual stale fit preserves profile and settings")
	await select_actual_fit_source(hangar,-1)
	check(not launch.disabled and hangar._fit_draft.gear==FitView.Fit.current_draft(store).gear and store.profile==fixture and live.profile.settings==settings,"Actual current equipped source restores launch without modifying stale preset")
	store.profile=previous

func rig_loaner_expected(path:String)->String:
	return "Reach weapon upgrades from farther away.\nRank 5 preview: (+8px weapon, +2px ammo/score) · weapon fall 140px/s" if path=="A" else "Reach ammo and score pickups from farther away.\nRank 5 preview: (+2px weapon, +8px ammo/score) · ammo fall 245px/s"

func verify()->void:
	if not Scope.cyclic_active():printerr("Expected isolated RC7 export");quit(2);return
	root.size=Vector2i(720,960)
	store=Store.new();store.save_path=Scope.campaign_path()
	for k in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(k,true)
	var history:Dictionary=store._read_valid(OS.get_environment("PERF_FIXTURE"))
	if history.is_empty():printerr("Missing generated historical profile");quit(2);return
	var live:=root.get_node("LocalProfile")
	store.profile=history.duplicate(true)
	await check_menu_score_handoff()
	await check_warning_disclosure_reveal(live)
	await check_settings_binding_layout(live)
	await check_settings_reset_actions(live)
	await check_hangar_keyboard_reading(live)
	for scale in [100,175]:
		for alternate in [false,true]:
			await check_rank_editor_pause(live,scale,alternate)
	for destination in ["Settings","Normal","Expert"]:
		await check_pause_wheel_scroll(live,destination)
	for scale in [100,175]:await check_accept_pause(live,scale)
	for scale in [100,175]:await check_audio_audition(live,scale)
	for scale in [100,175]:
		for destination in ["Campaign","Settings","Normal","Expert"]:
			await check_navigation_pause(live,KEY_TAB,scale,destination)
			await check_pointer_pause(live,scale,destination)
		await check_navigation_pause(live,KEY_DOWN,scale,"Campaign")
	var mapping_before:Dictionary={}
	for action in root.get_node("Access").ACTIONS:
		mapping_before[action]=InputMap.action_get_events(action).duplicate()
	var a:=InputEventJoypadButton.new();a.button_index=JOY_BUTTON_A;a.device=0;a.pressed=true
	var b:=InputEventJoypadButton.new();b.button_index=JOY_BUTTON_B;b.device=0;b.pressed=true
	check(a.is_action("ui_accept") and b.is_action("ui_cancel"),"Real A/B map to UI accept and cancel")
	for action in mapping_before:
		check(not a.is_action(action) and not b.is_action(action),"No controller menu event bound to combat "+action)
	for scale in [100,175]:
		live.profile.settings["UI scale"]=scale
		Route.open_normal_title(self,store);await scene_changed;await process_frame
		var identity:=current_scene
		check(identity.options.has_node("BuildIdentity") and identity.options.get_node("BuildIdentity").get_index()>identity.options.get_node("ExitGame").get_index(),"Build identity stays subordinate to main actions")
		await capture_panel("main-title-%d"%scale)
		if scale==100:await joy_activate(identity.options.get_node("Campaign"))
		else:await keyboard_activate(identity.options.get_node("Campaign"))
		check(identity.campaign_tabs_control()!=null,"Actual A or Enter opens campaign")
		var pause_before:=remap_pause(live)
		await key(KEY_ESCAPE)
		check(identity.options.has_node("Campaign") and identity.options.get_node("Campaign").has_focus(),"Escape returns from Campaign independent of custom pause binding")
		check(root.get_node("Access").save(pause_before),"Restore exact fixture settings")
		await activate(identity.options.get_node("Campaign"))
		await joy(JOY_BUTTON_B)
		check(identity.options.has_node("Campaign") and identity.options.get_node("Campaign").has_focus(),"Controller B returns to main menu with focus")
		identity._settings("Controls");await process_frame;await process_frame
		var firing:=identity.options.find_child("PrimaryFireMode",true,false) as OptionButton
		check("Hold: keep pressed." in firing.accessibility_description and "Toggle: press to start or stop." in firing.accessibility_description,"Visible accessible firing behavior")
		check(not firing.get_parent().find_children("SettingHelp","Label",true,false).is_empty(),"Firing guidance is not hover-only")
		if scale==175:await capture_panel("settings-firing-help-175")
		var bindings:Dictionary=live.profile.settings.duplicate(true)
		identity._capture("primary_fire")
		check(identity.capture=="primary_fire","Binding capture active")
		check(identity.message.visible and identity._menu_scroll.is_ancestor_of(identity.message),"Binding feedback remains visible near the actual binding row")
		await joy(JOY_BUTTON_A)
		check(identity.capture=="primary_fire" and live.profile.settings==bindings,"A during capture never binds or activates a second action")
		await joy(JOY_BUTTON_B)
		check(identity.capture.is_empty() and live.profile.settings==bindings,"B cancels capture without modifying saved mappings")
		check(not identity.message.visible and identity.message.get_parent()==identity.options,"Capture cancellation clears and restores pinned feedback slot")
		var binding:=identity.options.find_child("BindingPrimaryFire",true,false) as Button
		identity._menu_scroll.ensure_control_visible(binding);await process_frame;await process_frame
		var original_mapping:String=root.get_node("Access").binding_label(&"primary_fire")
		await click(binding)
		var cancel:=identity.options.get_node("Back") as Button
		check(identity.capture=="primary_fire" and cancel.text=="Cancel binding","Actual mouse capture exposes pointer cancellation")
		if scale==175:await capture_panel("settings-binding-cancel-175")
		var point:=cancel.get_viewport().get_screen_transform()*cancel.get_global_transform_with_canvas()*(cancel.size*0.5)
		var mouse:=InputEventMouseButton.new();mouse.button_index=MOUSE_BUTTON_LEFT;mouse.position=point;mouse.global_position=point;mouse.pressed=true
		Input.parse_input_event(mouse);await process_frame
		check(identity.capture.is_empty() and identity.settings_open and cancel.text=="Back" and binding.has_focus(),"Mouse-down cancels capture, restores original action and binding focus")
		mouse=InputEventMouseButton.new();mouse.button_index=MOUSE_BUTTON_LEFT;mouse.position=point;mouse.global_position=point;mouse.pressed=false
		Input.parse_input_event(mouse);await process_frame;await process_frame
		check(identity.settings_open and live.profile.settings==bindings and root.get_node("Access").binding_label(&"primary_fire")==original_mapping,"Cancel release cannot navigate or modify mapping")
		# When run against a predecessor, failed cancellation can rebuild the
		# settings page; restore the fixture and reacquire its real control.
		if not is_instance_valid(binding) or not identity.capture.is_empty():
			check(root.get_node("Access").save(bindings),"Restore fixture after failed predecessor cancellation")
			identity._settings("Controls");await process_frame;await process_frame
			binding=identity.options.find_child("BindingPrimaryFire",true,false) as Button
			identity._menu_scroll.ensure_control_visible(binding);await process_frame;await process_frame
		# Verify normal binding remains possible after the cancellation.
		await click(binding)
		var side:=InputEventMouseButton.new();side.button_index=MOUSE_BUTTON_XBUTTON1;side.pressed=true
		Input.parse_input_event(side);await process_frame;await process_frame
		side=InputEventMouseButton.new();side.button_index=MOUSE_BUTTON_XBUTTON1;side.pressed=false
		Input.parse_input_event(side);await process_frame
		check(identity.capture.is_empty() and int(live.profile.settings.get("primary_fire",{}).get("mouse",0))==MOUSE_BUTTON_XBUTTON1 and "Mouse side button 1" in root.get_node("Access").binding_label(&"primary_fire"),"Genuine side-button binding still saves after capture cancellation")
		check(root.get_node("Access").save(bindings),"Restore exact generated original settings")
		identity._settings("Controls");await process_frame;await process_frame
		await capture_panel("settings-controls-%d"%scale)
		await click(identity.options.get_node("Back"))
		check(not identity.settings_open,"Ordinary Back still navigates on pointer release")
		identity._settings("Controls");await process_frame;await process_frame
		if scale==175:
			identity._settings("Audio");await process_frame;await process_frame
			var saved_audio:Dictionary=live.profile.settings.duplicate(true)
			var music:=identity.options.find_child("Music",true,false) as HSlider
			var previous:=music.value
			var path:String=live.save_path
			live.save_path="user://nonexistent-settings-drag-directory/settings.save"
			music.value=22.0 if previous!=22.0 else 23.0
			live.save_path=path
			await process_frame;await process_frame
			check(identity.message.visible and root.get_visible_rect().encloses(identity.message.get_global_rect()) and not identity._menu_scroll.is_ancestor_of(identity.message) and music.value==previous,"Native-scale failure is pinned and rolls back")
			await capture_panel("settings-save-failure-175")
			music.value=25.0 if previous!=25.0 else 26.0
			check(not identity.message.visible and identity.message.text.is_empty(),"Retry clears pinned save failure")
			check(root.get_node("Access").save(saved_audio),"Restore generated audio settings")
		# Actual saved high-contrast control recolors this page immediately,
		# preserving the independently adjusted warning preview and focus.
		identity._settings("Accessibility");await process_frame;await process_frame
		await check_decorative_effects_guidance(identity,scale)
		if scale==175:
			var prior_settings:Dictionary=live.profile.settings.duplicate(true)
			var original_save_path:String=live.save_path
			for picker_name in ["UIScale","GameplayEffects"]:
				var picker:=identity.options.find_child(picker_name,true,false) as OptionButton
				var previous_index:int=picker.selected
				var next_index:int=(previous_index+1)%picker.item_count
				picker.grab_focus();await process_frame
				live.save_path="user://nonexistent-settings-drag-directory/settings.save"
				picker.select(next_index);picker.item_selected.emit(next_index)
				live.save_path=original_save_path
				await process_frame;await process_frame
				check(identity.options.find_child(picker_name,true,false)==picker and picker.selected==previous_index and picker.has_focus(),"Failed accessibility save preserves actual control and selection "+picker_name)
				check(identity.message.visible and identity.message.text=="Save failed. Try again." and root.get_visible_rect().encloses(identity.message.get_global_rect()) and live.profile.settings==prior_settings,"Failed accessibility save feedback and rollback "+picker_name)
				if picker_name=="UIScale":await capture_panel("settings-accessibility-failure-175")
				if picker_name=="GameplayEffects":
					picker.select(next_index);picker.item_selected.emit(next_index)
					check(not identity.message.visible and identity.message.text.is_empty(),"Effects retry clears pinned feedback")
					check(root.get_node("Access").save(prior_settings),"Restore exact accessibility fixture")
		var saved_contrast:Dictionary=live.profile.settings.duplicate(true)
		var hc:=identity.options.find_child("HighContrast",true,false) as CheckButton
		var warning_button:=identity.options.find_child("WarningSampleToggle",true,false) as Button
		check(warning_button.text=="Preview warnings" and warning_button.accessibility_description.begins_with("Collapsed"),"Warning disclosure announces collapsed state")
		await activate(warning_button)
		var sample_slider:=identity.options.find_child("PreviewBrightness",true,false) as HSlider
		var sample=identity.options.find_child("RailPreview",true,false)
		check(sample_slider.accessibility_name=="Warning preview brightness" and not sample_slider.accessibility_description.is_empty(),"Independent warning brightness has an accessible name")
		var sample_readout:=identity.options.find_child("WarningPreviewBrightnessReadout",true,false) as Label
		check(warning_button.text=="Hide warning preview" and warning_button.accessibility_description.begins_with("Expanded") and sample.is_visible_in_tree(),"Warning disclosure announces genuine expanded state")
		check(sample_readout!=null and sample_readout.is_visible_in_tree() and sample_readout.text=="Sample brightness · %d%%"%roundi(sample_slider.value),"Sample brightness has visible numeric caption")
		sample_slider.value=45
		if scale in [100,175]:
			sample_slider.grab_focus();await process_frame;await process_frame
			await key(KEY_RIGHT)
			check(sample_slider.value>45 and sample.visual["Background Brightness"]==sample_slider.value and sample_slider.has_focus(),"Actual keyboard changes independent sample brightness")
			check(sample_readout!=null and sample_readout.text=="Sample brightness · %d%%"%roundi(sample_slider.value),"Keyboard sample brightness updates visible value")
			var prior:float=sample_slider.value
			await joy(JOY_BUTTON_DPAD_LEFT)
			check(sample_slider.value<prior and sample.visual["Background Brightness"]==sample_slider.value and sample_slider.has_focus(),"Actual controller changes independent sample brightness")
			check(sample_readout!=null and sample_readout.text=="Sample brightness · %d%%"%roundi(sample_slider.value),"Controller sample brightness updates visible value")
			if sample_readout!=null:
				identity._menu_scroll.ensure_control_visible(sample_readout)
				await process_frame;await process_frame
				var bounds:Rect2=identity._menu_scroll.get_global_rect()
				check(bounds.encloses(sample_readout.get_global_rect()) and bounds.encloses(sample_slider.get_global_rect()),"Actual sample caption and slider both visible at scale %d"%scale)
				await capture_panel("settings-warning-preview-%d"%scale)
		if scale==100:await keyboard_activate(warning_button)
		else:await joy_activate(warning_button)
		check(not sample.is_visible_in_tree() and warning_button.text=="Preview warnings" and warning_button.accessibility_description.begins_with("Collapsed"),"Actual warning disclosure closes with correct state")
		await activate(warning_button)
		check(sample.is_visible_in_tree(),"Actual warning disclosure reopens")
		check(live.profile.settings==saved_contrast,"Sample interactions do not change saved preferences")
		sample_slider.value=45
		var sample_before:Dictionary=sample.visual.duplicate(true)
		for enabled in [true,false]:
			if hc.button_pressed!=enabled:await activate(hc)
			else:hc.grab_focus();await process_frame
			check(live.profile.settings.get("High contrast",false)==enabled and hc.has_focus(),"Actual contrast save preserves focused control")
			for role in {"SettingLabel":preload("res://rc/console_theme.gd").TEXT,"SettingHelp":preload("res://rc/console_theme.gd").MUTED,"SettingReadout":preload("res://rc/console_theme.gd").CYAN,"SettingSectionLabel":preload("res://rc/console_theme.gd").CYAN}:
				var labels:Array=identity.options.find_children(role,"Label",true,false)
				check(not labels.is_empty(),"Actual settings contrast label class exists "+role)
				for label in labels:
					check(label.get_theme_color("font_color")==(Color.WHITE if enabled else {"SettingLabel":preload("res://rc/console_theme.gd").TEXT,"SettingHelp":preload("res://rc/console_theme.gd").MUTED,"SettingReadout":preload("res://rc/console_theme.gd").CYAN,"SettingSectionLabel":preload("res://rc/console_theme.gd").CYAN}[role]),"Actual contrast changes current label "+role)
			check(is_instance_valid(sample) and sample.visual==sample_before and sample_slider.value==45,"Contrast does not rebuild or overwrite independent preview")
			check(sample_readout!=null and sample_readout.get_theme_color("font_color")==(Color.WHITE if enabled else preload("res://rc/console_theme.gd").TEXT),"Live contrast recolors visible sample brightness caption without changing sample")
		check(root.get_node("Access").save(saved_contrast),"Restore exact generated settings after contrast check")
		identity._settings("Display");await process_frame;await process_frame
		await check_pinned_display_action(identity,scale)
		await capture_panel("settings-display-%d"%scale)
		if scale==100:
			for middle in [125,150]:
				live.profile.settings["UI scale"]=middle
				identity._settings("Display");await process_frame;await process_frame
				await check_pinned_display_action(identity,middle)
				identity._settings("Accessibility");await process_frame;await process_frame
				await check_decorative_effects_guidance(identity,middle)
			live.profile.settings["UI scale"]=scale
			identity._settings("Display");await process_frame;await process_frame
		if scale==100 and identity.display.available():
			# The fixed portrait layout may exceed the CI desktop's usable
			# area. Preview must start with a genuinely restorable native
			# window, otherwise the runtime correctly chooses a safe fallback.
			var layout_size:=root.size
			var layout_position:=root.position
			var saved:Dictionary=live.profile.settings.duplicate(true)
			var original:Dictionary=identity.display.effective()
			var safe:Dictionary=identity.display.default_config()
			safe.frame_cap=original.frame_cap
			safe.vsync=original.vsync
			var placed:bool=await identity.display._apply(safe)
			var previous:Dictionary=identity.display.effective()
			check(placed and identity.display._matches(previous,previous.screen),"Native preview starts from a restorable work-area window")
			check(live.profile.settings==saved,"Native test fixture placement does not save settings")
			identity._settings("Display");await process_frame;await process_frame
			var cap:=identity.options.find_child("DisplayFrameCap",true,false) as OptionButton
			var apply:Button=identity.options.find_child("ApplyDisplay",true,false)
			check(cap!=null and cap.item_count>1 and apply!=null and not apply.disabled,"Native reversible display controls available")
			if cap!=null and cap.item_count>1 and apply!=null and not apply.disabled:
				var choice:=(cap.selected+1)%cap.item_count
				var next_cap:int=cap.get_item_metadata(choice)
				cap.select(choice);cap.item_selected.emit(choice)
				check(next_cap!=previous.frame_cap and identity.display_draft.frame_cap==next_cap,"Native frame limit proposal genuinely changes")
				await joy_activate(apply)
				var until:=Time.get_ticks_msec()+7000
				while (not identity.display.previewing or identity.display.busy) and Time.get_ticks_msec()<until:await process_frame
				check(identity.display.previewing and not identity.display.busy and Engine.max_fps==next_cap,"Native Apply enters reversible preview")
				await joy(JOY_BUTTON_B)
				until=Time.get_ticks_msec()+7000
				while (identity.display.previewing or identity.display.busy) and Time.get_ticks_msec()<until:await process_frame
				var restored:Dictionary=identity.display.effective()
				check(not identity.display.previewing and not identity.display.busy and restored==previous and live.profile.settings==saved,"Native B reverts preview without saving")
				if restored!=previous:print("Native display expected=",previous," actual=",restored," message=",identity.display.message)
				if restored==previous and not identity.display.previewing and not identity.display.busy:
					var native_remap:=saved.duplicate(true);native_remap["drill_pause"]={"key":KEY_ENTER}
					check(root.get_node("Access").save(native_remap),"Native display fixture remaps Pause to Enter")
					var native_saved:Dictionary=live.profile.settings.duplicate(true)
					identity._settings("Display");await process_frame;await process_frame
					cap=identity.options.find_child("DisplayFrameCap",true,false) as OptionButton
					apply=identity.options.find_child("ApplyDisplay",true,false) as Button
					cap.select(choice);cap.item_selected.emit(choice)
					await joy_activate(apply)
					until=Time.get_ticks_msec()+7000
					while (not identity.display.previewing or identity.display.busy) and Time.get_ticks_msec()<until:await process_frame
					check(identity.display.previewing and not identity.display.busy,"Native actual confirmation available with Enter remapped")
					if identity.display.previewing:
						await keyboard_activate(identity.options.get_node("Revert") as Button)
						check(not identity.display.previewing,"Native remapped Enter activates actual focused Revert")
						# Unchanged predecessor needs ordinary B to restore safely.
						if identity.display.previewing:await joy(JOY_BUTTON_B)
					until=Time.get_ticks_msec()+7000
					while (identity.display.previewing or identity.display.busy) and Time.get_ticks_msec()<until:await process_frame
					var reverted_with_enter:bool=not identity.display.previewing and not identity.display.busy and identity.display.effective()==previous and live.profile.settings==native_saved
					check(reverted_with_enter,"Native Enter Revert restores display without saving")
					if reverted_with_enter:
						# Independently exercise Keep with the same remapped key,
						# then restore the original actual window and test profile.
						identity._settings("Display");await process_frame;await process_frame
						cap=identity.options.find_child("DisplayFrameCap",true,false) as OptionButton
						apply=identity.options.find_child("ApplyDisplay",true,false) as Button
						cap.select(choice);cap.item_selected.emit(choice)
						await joy_activate(apply)
						until=Time.get_ticks_msec()+7000
						while (not identity.display.previewing or identity.display.busy) and Time.get_ticks_msec()<until:await process_frame
						check(identity.display.previewing and not identity.display.busy,"Native actual Keep confirmation available with Enter remapped")
						if identity.display.previewing:
							await keyboard_activate(identity.options.get_node("KeepDisplaySettings") as Button)
							check(not identity.display.previewing and not identity.display.busy and live.profile.settings.get("display",{}).get("frame_cap",-1)==next_cap,"Native remapped Enter activates actual focused Keep and saves chosen setting")
							if identity.display.previewing:await joy(JOY_BUTTON_B)
						until=Time.get_ticks_msec()+7000
						while (identity.display.previewing or identity.display.busy) and Time.get_ticks_msec()<until:await process_frame
						var restored_fixture:bool=await identity.display._apply(previous)
						check(restored_fixture and identity.display._matches(previous,previous.screen),"Restore actual prior display after native Keep")
					check(root.get_node("Access").save(saved),"Restore exact native Enter remap fixture")
					check(identity.display.effective()==previous and live.profile.settings==saved,"Native Enter fixture leaves original display and settings unchanged")
			# Physical left-click on actual native display confirmation must
			# deliver both halves of GUI input when remapped to flight Pause.
			var pointer_remap:=saved.duplicate(true);pointer_remap["primary_fire"]={"mouse":MOUSE_BUTTON_XBUTTON1};pointer_remap["drill_pause"]={"mouse":MOUSE_BUTTON_LEFT}
			check(root.get_node("Access").save(pointer_remap),"Native display fixture remaps Pause to left mouse")
			var pointer_saved:Dictionary=live.profile.settings.duplicate(true)
			for keep in [false,true]:
				identity._settings("Display");await process_frame;await process_frame
				var pointer_cap:=identity.options.find_child("DisplayFrameCap",true,false) as OptionButton
				var pointer_apply:=identity.options.find_child("ApplyDisplay",true,false) as Button
				var pointer_choice:=(pointer_cap.selected+1)%pointer_cap.item_count
				var pointer_next:int=pointer_cap.get_item_metadata(pointer_choice)
				pointer_cap.select(pointer_choice);pointer_cap.item_selected.emit(pointer_choice)
				check(root.get_visible_rect().encloses(pointer_apply.get_global_rect()) and not identity._menu_scroll.is_ancestor_of(pointer_apply),"Native pointer Apply remains visible outside scroll")
				await process_frame;await process_frame
				await click(pointer_apply)
				var pointer_until:=Time.get_ticks_msec()+7000
				while (not identity.display.previewing or identity.display.busy) and Time.get_ticks_msec()<pointer_until:await process_frame
				check(identity.display.previewing and not identity.display.busy,"Native actual pointer Apply starts preview")
				if identity.display.previewing:
					await click(identity.options.get_node("KeepDisplaySettings" if keep else "Revert") as Button)
					check(not identity.display.previewing,"Native remapped pointer activates "+("Keep" if keep else "Revert"))
					if identity.display.previewing:await joy(JOY_BUTTON_B)
				pointer_until=Time.get_ticks_msec()+7000
				while (identity.display.previewing or identity.display.busy) and Time.get_ticks_msec()<pointer_until:await process_frame
				if keep:
					check(live.profile.settings.get("display",{}).get("frame_cap",-1)==pointer_next and identity.display.effective().frame_cap==pointer_next,"Native actual pointer Keep commits selected cap")
					check(await identity.display._apply(previous),"Restore prior fixture display after pointer Keep")
				else:
					check(identity.display.effective()==previous and live.profile.settings==pointer_saved,"Actual pointer Revert restores without saving")
			check(root.get_node("Access").save(saved),"Restore exact native pointer fixture")
			check(identity.display.effective()==previous and live.profile.settings==saved,"Native pointer fixture leaves profile and display unchanged")
			# Restore the portrait geometry for all original layout assertions.
			root.size=layout_size
			root.position=layout_position
			await process_frame;await process_frame
			check(root.size==layout_size,"Native display test restores portrait layout fixture")
		identity.queue_free();await process_frame;await process_frame
	for known in [false,true]:
		store.profile=history.duplicate(true) if known else store.fresh_profile()
		var before:Dictionary=store.profile.duplicate(true)
		for scale in [100,125,150,175]:
			live.profile.settings["UI scale"]=scale
			var menu:=await title_for()
			if menu.campaign_tabs_control()==null:quit(1);return
			menu._settings("Controls");await process_frame;await process_frame
			for item in menu.options.find_children("*","OptionButton",true,false):
				check(item.get_popup().get_theme_font_size("font_size")==roundi(18*scale/100.0),"Settings popup follows accessible UI scale")
			var firing:=menu.options.find_child("PrimaryFireMode",true,false) as OptionButton
			check(firing.item_count==2 and firing.get_item_metadata(0)=="Hold" and firing.get_item_metadata(1)=="Toggle","Actual primary firing domain order")
			menu._settings("Accessibility");await process_frame;await process_frame
			var scale_picker:=menu.options.find_child("UIScale",true,false) as OptionButton
			var scale_items:Array[String]=[]
			for i in scale_picker.item_count:scale_items.append(scale_picker.get_item_text(i))
			check(scale_items==["100%","125%","150%","175%"] and scale_picker.get_item_text(scale_picker.selected)=="%d%%"%scale,"Actual scale choices and persisted selection")
			var decorative:=menu.options.find_child("GameplayEffects",true,false) as OptionButton
			check(decorative.item_count==2 and decorative.get_item_metadata(0)=="Standard" and decorative.get_item_metadata(1)=="Low","Actual decorative effect domain order")
			menu._settings("Audio");await process_frame;await process_frame
			var actual_tab_ids:Array[String]=[]
			var actual_tab_text:Array[String]=[]
			for tab in menu.options.get_node("OptionsPages").get_children():
				actual_tab_ids.append(str(tab.name));actual_tab_text.append(tab.text);caption_visible(tab)
			check(actual_tab_ids==["OptionsPageDisplay","OptionsPageControls","OptionsPageAccessibility","OptionsPageAudio"],"Canonical Settings tab identity and order")
			check(actual_tab_text==["Display","Controls","Accessibility","Audio"],"Canonical Settings tab captions and order")
			menu._private_open("campaign","CampaignTabNormal");await process_frame;await process_frame
			for mode in MODES:
				var tab:Button=menu.campaign_tabs_control().get_node("CampaignTab"+mode.to_pascal_case())
				await activate(tab)
				caption_visible(tab)
				check(tab.button_pressed and menu._campaign_mode==mode,"Actual focus activates mode tab "+mode)
				layout(menu,mode,known)
				if known and scale in [100,175]:await capture_panel("campaign-replay-status-%s-%d"%[mode,scale])
				var pinned_tabs:Rect2=menu.campaign_tabs_control().get_global_rect()
				var pinned_back:Rect2=menu.campaign_back_control().get_global_rect()
				menu._menu_scroll.scroll_vertical=int(menu._menu_scroll.get_v_scroll_bar().max_value)
				await process_frame;await process_frame
				check(menu.campaign_tabs_control().get_global_rect()==pinned_tabs and menu.campaign_back_control().get_global_rect()==pinned_back,"Campaign header remains fixed during deep body scroll")
				if known and mode!="normal":
					await activate(menu.options.get_node(MODES[mode]))
					var panel:Node=menu.get_node_or_null("ExpertJourneyBriefing" if mode=="expert" else "FullBulletBriefing")
					check(panel!=null,"Visible real mode opens Hangar "+mode)
					if panel!=null:
						var launch:Button=panel.find_child("LaunchExpertStage" if mode=="expert" else "LaunchFullBulletStage",true,false)
						check(launch!=null and launch.get_index()==2,"Launch prominent before fitting controls")
						var scroll:ScrollContainer=panel.find_children("*","ScrollContainer",true,false)[0]
						var back:Button=panel.find_child("Back",true,false)
						check(back!=null and back.text=="Back to Campaign" and back.accessibility_name==back.text,"Actual alternate-mode Hangar names its Campaign destination")
						if back!=null:caption_visible(back)
						if launch!=null:
							caption_visible(launch)
							check(launch.text=="Launch sortie" and launch.icon==preload("res://rc/console_theme.gd").glyph("forward"),"Alternative Hangar launch retains the shared forward action glyph "+mode)
						var surface:ColorRect=panel.find_child("HangarSurface",true,false)
						check(surface!=null and surface.color.a==1.0 and surface.get_global_rect()==root.get_visible_rect() and surface.mouse_filter==Control.MOUSE_FILTER_STOP,"Opaque full-viewport surface blocks mouse through")
						check(not menu.panel.visible and not menu.panel.is_visible_in_tree(),"Current opaque Hangar hides only its menu underlay")
						check(not menu.is_processing_input() and menu.options.get_node(MODES[mode]).focus_mode==Control.FOCUS_NONE and menu.campaign_back_control().focus_mode==Control.FOCUS_NONE and tab.focus_mode==Control.FOCUS_NONE,"Underlying mode input and pinned header focus suspended")
						if scale in [100,175]:await capture_panel("hangar-%s-entry-%d"%[mode,scale])
						await check_fixed_header(panel,launch,back,scroll)
						await check_cards(panel,false,scroll)
						if scale in [100,175]:await capture_panel("hangar-%s-%d"%[mode,scale])

						if mode=="expert_bullet_campaign":
							var cancel:=InputEventAction.new();cancel.action=&"ui_cancel";cancel.pressed=true
							Input.parse_input_event(cancel);await process_frame
							cancel=InputEventAction.new();cancel.action=&"ui_cancel";cancel.pressed=false
							Input.parse_input_event(cancel);await process_frame;await process_frame
						elif mode=="bullet_campaign":await click(back)
						else:await activate(back)
						check(menu.panel.visible and menu.panel.is_visible_in_tree(),"Actual Back restores original menu visibility")
						check(menu.is_processing_input() and menu.options.get_node(MODES[mode]).has_focus() and menu.campaign_back_control().focus_mode!=Control.FOCUS_NONE and tab.focus_mode!=Control.FOCUS_NONE,"Return restores input, pinned controls and exact mode action focus")
			await activate(menu.campaign_tabs_control().get_node("CampaignTabNormal"))
			menu._menu_scroll.scroll_vertical=int(menu._menu_scroll.get_v_scroll_bar().max_value)
			await process_frame;await process_frame
			await activate(menu.campaign_back_control())
			check(menu.options.has_node("Campaign") and menu.options.get_node("Campaign").has_focus(),"Pinned Back returns from deep scroll with correct focus")
			await activate(menu.options.get_node("Campaign"))
			await activate(menu.options.get_node("StartNormalRouteQualification"))
			var normal_hangar:=current_scene
			check(normal_hangar!=menu and normal_hangar.options.has_node("LaunchLiveRoute"),"Actual Normal Hangar at every scale")
			if normal_hangar!=menu and normal_hangar.options.has_node("LaunchLiveRoute"):
				if known and scale in [100,175]:await capture_panel("hangar-normal-entry-%d"%scale)
				var normal_launch:Button=normal_hangar.options.get_node("LaunchLiveRoute")
				check(normal_launch.text=="Launch sortie" and normal_launch.icon==preload("res://rc/console_theme.gd").glyph("forward"),"Normal Hangar uses the same forward launch action glyph as alternate modes")
				caption_visible(normal_launch)
				await check_fixed_header(normal_hangar.options,normal_launch,normal_hangar.options.get_node("BackToCampaign"),normal_hangar._menu_scroll)
				await check_cards(normal_hangar.options,true,normal_hangar._menu_scroll)
				if known and scale in [100,175]:await capture_panel("hangar-normal-%d"%scale)

			current_scene.queue_free();await process_frame;await process_frame
		check(store.profile==before,"Menu actions preserve career records")
		print("CAMPAIGN TABS "+("populated" if known else "fresh")+" complete scales=4")
	# The populated fixture exposes all real standalone replays. Their initial
	# preview is the actual authored entry, even when the previous view was T30.
	live.profile.settings["UI scale"]=100
	var base_ranks:Array=preload("res://profile/campaign_rank_carry.gd").NORMAL_BASE
	for i in Route.CHAIN.size():
		var replay_menu:=await title_for()
		var route:String=Route.CHAIN[i]
		await activate(replay_menu.options.get_node("Replay"+route.to_pascal_case()))
		var replay:=current_scene
		var preview:=replay.options.find_child("PreviewWeaponTier",true,false) as SpinBox
		var status:=replay.options.get_node("FitStatus") as Label
		check(int(preview.value)==base_ranks[i] and "entry T%d / 20"%base_ranks[i] in status.text,"Actual route preview and visible status use true entry "+route)
		preview.value=30
		check("entry T%d / 20"%base_ranks[i] in status.text and "Art preview" in preview.tooltip_text,"T30 art-only view does not change entry")
		if i==Route.CHAIN.size()-1:
			preview.value=base_ranks[i]
			await capture_panel("normal-final-armada-entry")
			preview.value=30
			await activate(replay.options.get_node("LaunchLiveRoute"));await process_frame;await process_frame
			check(current_scene!=replay and current_scene.run.primary_tier==base_ranks[i] and current_scene.run.primary_tier_cap==20,"Actual Final Armada launch uses entry T9 despite preview T30")
		else:
			await activate(replay.options.get_node("BackToCampaign"));await process_frame
			check(current_scene.options.get_node("Replay"+route.to_pascal_case()).has_focus(),"Replay Back restores original focus")
		current_scene.queue_free();await process_frame;await process_frame
	# Check actual Normal Hangar at default scale.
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
		var source:=hangar.options.find_child("FitSource",true,false) as OptionButton
		var secondary_path:=hangar.options.find_child("FitSecondaryPath",true,false) as OptionButton
		var original_fit:Dictionary=hangar._fit_draft.duplicate(true)
		var changed_path:=(secondary_path.selected+1)%secondary_path.item_count
		secondary_path.select(changed_path);secondary_path.item_selected.emit(changed_path)
		check(hangar._fit_draft.secondary_path!=original_fit.secondary_path,"Modify an actual fitting path before reselection")
		# Exercise the PopupMenu's real OptionButton selection connection,
		# rather than emitting the downstream item_selected directly.
		source.get_popup().index_pressed.emit(source.selected)
		check(hangar._fit_draft==original_fit,"Reselect current fitting source restores its draft")
		var opener:Button=hangar.options.find_child("RecoveryRoadmap",true,false)
		var panel:VBoxContainer=hangar.options.find_child("RecoveryRoadmapPanel",true,false)
		check(not panel.visible and panel.get_child_count()==0,"Collapsed recovery roadmap is not eagerly constructed")
		var contrast:bool=live.profile.settings.get("High contrast",false)
		live.profile.settings["High contrast"]=true
		await activate(opener)
		check(panel.visible and panel.get_child_count()>22,"Recovery rows constructed on first actual open")
		var recovery:=panel.find_child("Recovery_pulse_cannon",true,false)
		check(recovery!=null and recovery.get_child(0).modulate==Color.WHITE and recovery.get_child(1).get_theme_color("font_color")==Color.WHITE,"Recovery uses live high contrast, not isolated career settings")
		await process_frame;await process_frame
		check(recovery!=null and hangar._menu_scroll.get_global_rect().encloses((recovery as Control).get_global_rect()) and opener.has_focus(),"Actual roadmap open reveals first gear while retaining focus at 100%")
		check(root.get_visible_rect().encloses(hangar.options.get_node("LaunchLiveRoute").get_global_rect()) and root.get_visible_rect().encloses(hangar.options.get_node("BackToCampaign").get_global_rect()),"Actual roadmap open keeps fixed actions visible")
		await capture_panel("hangar-recovery-roadmap-100")
		live.profile.settings["High contrast"]=contrast
		var filter:=panel.get_node("RecoveryFilter") as OptionButton
		var empty:=panel.get_node("RecoveryEmpty") as Label
		check(filter.accessibility_name=="Filter equipment recovery" and not filter.tooltip_text.is_empty(),"Recovery filter explains its purpose")
		for index in [1,2,3]:
			filter.get_popup().index_pressed.emit(index)
			var visible_count:=0
			for row in panel.find_children("Recovery_*","HBoxContainer",true,false):
				var id:String=row.name.trim_prefix("Recovery_")
				var owned:bool=id in store.profile.owned_modules
				check(row.visible==(not owned if index==1 else (owned if index==2 else false)),"Populated recovery filter uses actual unlocked ownership "+id)
				if row.visible:visible_count+=1
			check(empty.visible==(visible_count==0) and (not empty.visible or not empty.text.is_empty()),"Recovery filter has clear empty feedback")
		filter.get_popup().index_pressed.emit(0)
		check(not empty.visible,"All equipment hides empty placeholder")
		var row_count:=panel.get_child_count()
		await activate(opener)
		check(not panel.visible,"Recovery roadmap collapses")
		await activate(opener)
		check(panel.visible and panel.get_child_count()==row_count,"Reopening does not duplicate rows")
		await activate(opener)
		var draft:Dictionary=hangar._fit_draft.duplicate(true)
		await activate(hangar.options.find_child("Settings",true,false))
		check(hangar.settings_open and hangar._menu_scroll.get_parent()==hangar.options and hangar._menu_scroll.has_node("SettingsBody/PageContent") and not hangar._menu_scroll.has_node("HangarBody") and not hangar._menu_scroll.is_ancestor_of(hangar.options.get_node("OptionsPages")),"Settings replaces Hangar scroller body and keeps navigation pinned")
		await activate(hangar.options.get_node("Back"))
		check(not hangar.settings_open and hangar._fit_draft==draft and hangar.options.find_child("Settings",true,false).has_focus(),"Hangar restored after Settings with exact fit and focus")
		await process_frame;await process_frame
		check(hangar._menu_scroll.get_global_rect().grow(1.0).encloses(hangar.options.find_child("Settings",true,false).get_global_rect()),"Actual Settings Back reveals the restored deep focused control")
		var custom_pause:=remap_pause(live)
		await activate(hangar.options.find_child("Settings",true,false))
		await key(KEY_P)
		check(current_scene==hangar and not hangar.settings_open and hangar._fit_draft==draft and hangar.options.find_child("Settings",true,false).has_focus(),"Custom pause returns Settings to same fitting")
		await process_frame;await process_frame
		check(hangar._menu_scroll.get_global_rect().grow(1.0).encloses(hangar.options.find_child("Settings",true,false).get_global_rect()),"Actual remapped Pause reveals the restored deep focused control")
		check(root.get_node("Access").save(custom_pause),"Restore exact fixture settings")

		# The returned Settings control is deep in the body and now visible.
		# Reposition the independent layout/wheel check at its original
		# top-of-list starting state; retain its default-scale assertion.
		hangar._menu_scroll.scroll_vertical=0
		await process_frame;await process_frame
		await check_fixed_header(hangar.options,hangar.options.get_node("LaunchLiveRoute"),hangar.options.get_node("BackToCampaign"),hangar._menu_scroll)
	# Independent authored anchor values, not just a self-match to the label formatter.
	check(FitView.representative_detail("threadbeam",3)=="Base beam","Base Threadbeam does not invent advanced stats")
	var late:=FitView.representative_detail("threadbeam",30)
	check("0.317s ramp" in late and "+44px reach" in late and "+48% held" in late and "100ms reacquire" in late,"Tier 30 Threadbeam actual authored traits")
	check("Straight" in FitView.representative_detail("pulse_cannon",3) and "-24.0° to +24.0°" in FitView.representative_detail("plasma_spreader",3),"Equal preview families show different authored geometry")
	# Run through the actual Normal launcher. The result presentation fixture
	# does not bank or invent a qualified completion; exercise only controls.
	var career_before:Dictionary=store.profile.duplicate(true)
	await activate(hangar.options.get_node("LaunchLiveRoute"))
	await process_frame;await process_frame
	var sortie:=current_scene
	check(sortie!=hangar and sortie.has_method("_show_results"),"Actual exported Normal sortie")
	if sortie!=hangar and sortie.has_method("_show_results"):
		sortie.set_physics_process(false);sortie._ship.set_physics_process(false)
		var custom_pause:=remap_pause(live)
		await key(KEY_ESCAPE)
		check(not paused and not sortie.get_node("Navigation").panel.visible,"Escape does not acquire a new unpaused-flight binding")
		check(root.get_node("Access").save(custom_pause),"Restore exact fixture settings")
		var before_enter:Dictionary=live.profile.settings.duplicate(true)
		var enter_remap:=before_enter.duplicate(true);enter_remap["drill_pause"]={"key":KEY_ENTER}
		check(root.get_node("Access").save(enter_remap),"Fixture remaps actual flight Pause to Enter")
		await key(KEY_ENTER)
		var enter_nav:=sortie.get_node("Navigation")
		check(paused and enter_nav.panel.visible,"Remapped Enter still pauses real unpaused flight")
		if paused:
			await keyboard_activate(enter_nav.options.find_child("Settings",true,false) as Button)
			check(paused and enter_nav.settings_open,"Remapped Enter activates actual paused Settings rather than resuming")
			if paused and enter_nav.settings_open:await key(KEY_ESCAPE)
			if paused:await joy(JOY_BUTTON_B)
			check(not paused,"Explicit cancel resumes actual flight after menu accept")
		check(root.get_node("Access").save(before_enter),"Restore exact Enter flight fixture")
		# The new menu ownership does not acquire Tab/left-click in active flight.
		var tab_remap:=before_enter.duplicate(true);tab_remap["drill_pause"]={"key":KEY_TAB}
		check(root.get_node("Access").save(tab_remap),"Actual sortie remaps Pause to Tab")
		await key(KEY_TAB)
		check(paused and enter_nav.panel.visible,"Remapped Tab still pauses real unpaused flight")
		if paused:await key(KEY_ESCAPE)
		check(not paused,"Explicit Escape resumes after Tab pause")
		var pointer_remap:=before_enter.duplicate(true);pointer_remap["drill_pause"]={"mouse":MOUSE_BUTTON_LEFT};pointer_remap["primary_fire"]={"mouse":MOUSE_BUTTON_XBUTTON1}
		check(root.get_node("Access").save(pointer_remap),"Actual sortie remaps Pause to left mouse")
		var flight_click:=InputEventMouseButton.new();flight_click.button_index=MOUSE_BUTTON_LEFT;flight_click.pressed=true
		Input.parse_input_event(flight_click);await process_frame
		flight_click=InputEventMouseButton.new();flight_click.button_index=MOUSE_BUTTON_LEFT;flight_click.pressed=false
		Input.parse_input_event(flight_click);await process_frame;await process_frame
		check(paused and enter_nav.panel.visible,"Remapped left mouse still pauses real unpaused flight")
		if paused:await joy(JOY_BUTTON_B)
		check(not paused,"Explicit B resumes after pointer pause")
		check(root.get_node("Access").save(before_enter),"Restore exact new flight input fixtures")
		# Explicit samples in paused settings must never invoke combat or
		# change the accepted run resources, timing, or campaign record.
		var audition_original:Dictionary=live.profile.settings.duplicate(true)
		var audible_settings:=audition_original.duplicate(true);audible_settings["Effects"]=70;audible_settings["Warning Signals"]=50
		check(root.get_node("Access").save(audible_settings),"Save isolated audible pause fixture")
		var audio_nav:=sortie.get_node("Navigation")
		audio_nav._pause();await process_frame;await process_frame
		await activate(audio_nav.options.find_child("Settings",true,false))
		await activate(audio_nav.options.find_child("OptionsPageAudio",true,false))
		var paused_audition:Node=audio_nav.options.find_child("AudioAudition",true,false)
		var paused_effect:=audio_nav.options.find_child("EffectsAudition",true,false) as Button
		var paused_warning:=audio_nav.options.find_child("WarningSignalsAudition",true,false) as Button
		var flight_facts:Array=[sortie.run.elapsed_time,sortie.run.primary_tier,sortie.run.missile_charges,sortie.run.passive_shields,sortie.run.score,sortie.run.core_unshielded_contacts]
		var campaign_snapshot:Dictionary=store.profile.duplicate(true)
		var settings_snapshot:Dictionary=live.profile.duplicate(true)
		check(paused and paused_audition!=null and paused_effect!=null and paused_warning!=null,"Actual paused Audio settings offer explicit audition")
		if paused_audition!=null and paused_effect!=null and paused_warning!=null:
			audio_nav._menu_scroll.ensure_control_visible(paused_effect);await process_frame;await process_frame
			await click(paused_effect)
			audio_nav._menu_scroll.ensure_control_visible(paused_warning);await process_frame;await process_frame
			await joy_activate(paused_warning)
			check(paused_audition.get("play_count")==2 and paused_audition.get("last_bus")==&"Warning Signals" and paused,"Actual paused previews reach isolated player without resuming flight")
			check(flight_facts==[sortie.run.elapsed_time,sortie.run.primary_tier,sortie.run.missile_charges,sortie.run.passive_shields,sortie.run.score,sortie.run.core_unshielded_contacts] and campaign_snapshot==store.profile and settings_snapshot==live.profile,"Paused audio auditions do not change run, profile or campaign")
			# The same reset action is also reachable inside a real paused sortie.
			var expected_reset:Dictionary=root.get_node("Access").Preferences.page_reset(settings_snapshot.settings,"Audio")
			var reset_audio:=audio_nav.options.find_child("RestoreAudioDefaults",true,false) as Button
			await joy_activate(reset_audio);await process_frame;await process_frame
			reset_audio=audio_nav.options.find_child("RestoreAudioDefaults",true,false) as Button
			check(reset_audio.has_focus() and audio_nav._menu_scroll.get_global_rect().encloses(reset_audio.get_global_rect()) and audio_nav.message.text=="Audio defaults restored.","Actual paused Audio reset preserves focused visible action and confirmation")
			check(paused and flight_facts==[sortie.run.elapsed_time,sortie.run.primary_tier,sortie.run.missile_charges,sortie.run.passive_shields,sortie.run.score,sortie.run.core_unshielded_contacts] and campaign_snapshot==store.profile and live.profile.settings==expected_reset,"Actual paused Audio reset changes only intended settings, never run or career")
		await key(KEY_ESCAPE)
		check(not is_instance_valid(paused_audition),"Leaving paused Audio retires the isolated audition")
		if paused:await joy(JOY_BUTTON_B)
		var restore_audition:bool=root.get_node("Access").save(audition_original)
		check(not paused and restore_audition,"Restore pause audition fixture and actual flight")
		var before_ammo:int=sortie.run.missile_charges
		await joy(JOY_BUTTON_A);await joy(JOY_BUTTON_B)
		check(sortie.run.missile_charges==before_ammo and not paused,"Active flight A/B does not spend charge or pause")
		for scale in [100,125,150,175]:
			live.profile.settings["UI scale"]=scale
			var nav:=sortie.get_node("Navigation")
			# Mirror the actual accessibility settings save, which updates both
			# the flight HUD and its independent Pause opener at the chosen scale.
			sortie.apply_ui_scale();nav.apply_pause_scale();sortie._show_loadout();await process_frame;await process_frame
			var strip:=sortie.find_child("CoreStatusStrip",true,false) as Control
			check(strip!=null and strip.mouse_filter==Control.MOUSE_FILTER_IGNORE and strip.accessibility_name=="Flight status","Visible noninteractive accessible HUD")
			if strip!=null:
				check(strip.custom_minimum_size==Vector2(252,32)*scale/100.0 and root.get_visible_rect().encloses(strip.get_global_rect()),"HUD fits current scale")
				check("Weapon tier %d of %d"%[sortie.run.primary_tier,sortie.run.primary_tier_cap] in strip.accessibility_description and "secondary charges" in strip.accessibility_description and "shields" in strip.accessibility_description,"HUD announces current exact resources")
			var pause_opener:Button=nav.opener
			check(pause_opener.is_visible_in_tree() and pause_opener.custom_minimum_size.x>=90*scale/100.0 and pause_opener.custom_minimum_size.y>=44*scale/100.0-0.5 and root.get_visible_rect().encloses(pause_opener.get_global_rect()),"Actual in-flight Pause target is large enough and fully visible at %d%%"%scale)
			caption_visible(pause_opener)
			check(pause_opener.accessibility_name=="Pause" and pause_opener.accessibility_description=="Pause the current sortie." and pause_opener.focus_mode==Control.FOCUS_NONE and pause_opener.action_mode==BaseButton.ACTION_MODE_BUTTON_PRESS,"Pause target keeps existing pointer-on-press authority and clear accessible purpose")
			if strip!=null:check(not strip.get_global_rect().intersects(pause_opener.get_global_rect()),"Pause target does not overlap flight resource strip at %d%%; opener=%s strip=%s"%[scale,pause_opener.get_global_rect(),strip.get_global_rect()])
			if scale in [100,175]:await capture_panel("flight-hud-%d"%scale)
			if scale in [100,175]:await click(pause_opener)
			else:nav._pause();await process_frame;await process_frame
			check(paused and nav.panel.visible,"Actual pause panel opens")
			var resume:Button=nav.options.find_child("Resume",true,false)
			if resume==null:
				for button in nav.options.find_children("*","Button",true,false):
					if button.text=="Resume":resume=button;break
			check(resume!=null and resume.has_focus() and root.get_visible_rect().encloses(resume.get_global_rect()),"Pause Resume is clearly visible and focused")
			if scale in [100,175]:await capture_panel("flight-pause-%d"%scale)
			if scale in [100,175] and strip!=null:
				var prior:bool=strip.high_contrast
				var resources:PackedInt32Array=strip._visual_state.slice(0,6)
				var clock:float=sortie.run.elapsed_time
				var previous_settings:Dictionary=live.profile.settings.duplicate(true)
				await activate(nav.options.find_child("Settings",true,false))
				await activate(nav.options.find_child("OptionsPageAccessibility",true,false))
				var hc:=nav.options.find_child("HighContrast",true,false) as CheckButton
				check(hc!=null and hc.button_pressed==prior,"Paused Settings starts from the actual HUD contrast")
				var original_path:String=live.save_path
				live.save_path="user://nonexistent-settings-drag-directory/settings.save"
				await activate(hc)
				live.save_path=original_path
				check(hc.button_pressed==prior and strip.high_contrast==prior and strip._visual_state[6]==int(prior) and live.profile.settings==previous_settings,"Failed paused contrast save rolls back existing HUD and control")
				if scale==175:await click(hc)
				else:await activate(hc)
				check(hc.button_pressed!=prior and strip.high_contrast!=prior and strip._visual_state[6]==int(not prior),"Saved contrast immediately refreshes actual paused HUD")
				check(strip._visual_state.slice(0,6)==resources and sortie.run.elapsed_time==clock,"Contrast refresh changes no flight resources or clock")
				await activate(nav.options.get_node("Back"))
				await joy(JOY_BUTTON_B)
				check(not paused and strip.high_contrast!=prior and strip._visual_state[6]==int(not prior),"Resumed combat shows new contrast without a hit or pickup")
				if scale==175:await capture_panel("flight-hud-contrast-175")
				nav._pause();await process_frame;await process_frame
				await activate(nav.options.find_child("Settings",true,false))
				await activate(nav.options.find_child("OptionsPageAccessibility",true,false))
				hc=nav.options.find_child("HighContrast",true,false) as CheckButton
				await activate(hc)
				check(strip.high_contrast==prior and strip._visual_state[6]==int(prior),"Restore contrast using actual paused control")
				await activate(nav.options.get_node("Back"))
			await joy(JOY_BUTTON_B)
			check(not paused and not nav.panel.visible,"Controller B resumes paused sortie")
		for scale in [100,125,150,175]:
			live.profile.settings["UI scale"]=scale
			sortie.apply_ui_scale();sortie._show_results()
			await process_frame;await process_frame
			if scale in [100,175]:await capture_panel("result-layout-fixture-%d"%scale)
			var retry:=sortie.get_node("%RetryButton") as Button
			var back:=sortie.get_node("%DefeatReturnButton") as Button
			var detail:=sortie.get_node("%FinalScore").get_parent().get_node("ResultsProgress") as ScrollContainer
			check(detail!=null and detail.find_child("RunRank",true,false)!=null,"Resource and recovery details use their own scroll")
			var viewport:=Rect2(Vector2.ZERO,root.get_visible_rect().size)
			var before:=retry.get_global_rect()
			check(viewport.encloses(before) and viewport.encloses(back.get_global_rect()) and retry.has_focus(),"Visible Retry and Back with valid default focus")
			caption_visible(retry);caption_visible(back)
			check(not retry.get_global_rect().intersects(back.get_global_rect()),"Result actions never overlap")
			if detail!=null:
				if scale==100:
					check(detail.get_v_scroll_bar().max_value<=detail.get_v_scroll_bar().page+1.0,"Ordinary resource and recovery lines fit without vertical scroll at 100%")
				detail.scroll_vertical=int(detail.get_v_scroll_bar().max_value);await process_frame
				check(retry.get_global_rect()==before and not detail.is_ancestor_of(retry),"Scrolling details never moves Retry")
				# Actual current result contains only existing unrecovered gear.
				# No receipt, ownership, or reward is produced by opening details.
				var remaining_ids:Array=[]
				for id in FitView.RECOVERY_ROUTES.get(sortie.sector_id,[]):
					if id not in store.profile.owned_modules:remaining_ids.append(id)
				if not remaining_ids.is_empty():
					var more:=detail.find_child("RemainingRecovery",true,false) as Button
					var rows:=detail.find_child("RemainingRecoveryItems",true,false) as VBoxContainer
					check(more!=null and rows!=null and not rows.visible and rows.get_child_count()==0,"Actual result provides collapsed lazy recovery disclosure instead of hover-only names")
					if more!=null and rows!=null:
						var snapshot:Dictionary=store.profile.duplicate(true)
						detail.scroll_vertical=0;retry.grab_focus();await process_frame;await process_frame
						for read_step in 30:
							if more.has_focus():break
							if scale in [100,150]:await key(KEY_DOWN)
							else:await joy(JOY_BUTTON_DPAD_DOWN)
						check(more.has_focus(),"Actual Down navigation reaches recovery disclosure at %d%%"%scale)
						detail.ensure_control_visible(more);await process_frame;await process_frame
						caption_visible(more)
						check(detail.get_global_rect().encloses(more.get_global_rect()) and "Collapsed." in more.accessibility_description,"Actual recovery action fits and announces collapsed state")
						check("Show " in more.text and str(remaining_ids.size()) in more.text,"Collapsed recovery action names count and action")
						if scale==100:await keyboard_activate(more)
						elif scale==125:await joy_activate(more)
						else:await click(more)
						check(rows.visible and more.button_pressed and rows.get_child_count()==remaining_ids.size() and "Expanded." in more.accessibility_description,"Actual keyboard/controller/pointer disclosure shows existing remaining gear")
						await process_frame;await process_frame
						var first_recovery:Control=rows.get_child(0) as Control if rows.get_child_count()>0 else null
						check(first_recovery!=null and detail.get_global_rect().encloses(first_recovery.get_global_rect()) and detail.get_global_rect().encloses(more.get_global_rect()) and more.has_focus(),"Actual open reveals first recovery and retains visible focus at %d%%"%scale)
						check("Hide " in more.text and str(remaining_ids.size()) in more.text,"Expanded recovery action names count and action")
						caption_visible(more)
						var result_modules:=preload("res://profile/core_fit_contract.gd").Modules
						for id in remaining_ids:
							var row:=rows.get_node_or_null("Remaining_"+id)
							var upgrade:String=result_modules.rig_upgrade_label(id)
							var expected:String=FitView.module_label(id) if upgrade.is_empty() else upgrade+" upgrade"
							var icon:=row.get_child(0) as TextureRect if row!=null else null
							var label:=row.get_child(1) as Label if row!=null else null
							check(icon!=null and icon.texture is AtlasTexture and label!=null and label.text==expected,"Original gear icon and actual recovery identity "+id)
						check(store.profile==snapshot and retry.get_global_rect()==before and viewport.encloses(back.get_global_rect()),"Expanded recoveries never bank gear or move fixed actions")
						var room:float=detail.get_v_scroll_bar().max_value-detail.get_v_scroll_bar().page-detail.scroll_vertical
						if scale==175 and room>1.0:
							var previous_scroll:=detail.scroll_vertical
							await joy(JOY_BUTTON_DPAD_DOWN)
							check(detail.has_focus() and detail.scroll_vertical>previous_scroll,"Controller enters and scrolls the actual expanded recovery list")
						if scale in [100,175]:await capture_panel("result-remaining-recovery-%d"%scale)
						if room>1.0:
							for read_step in 30:
								if detail.get_v_scroll_bar().max_value-detail.get_v_scroll_bar().page-detail.scroll_vertical<=1:break
								if scale in [100,150]:await key(KEY_DOWN)
								else:await joy(JOY_BUTTON_DPAD_DOWN)
							check(detail.scroll_vertical>=detail.get_v_scroll_bar().max_value-detail.get_v_scroll_bar().page-1,"Actual expanded end reachable")
							if scale in [100,150]:await key(KEY_DOWN)
							else:await joy(JOY_BUTTON_DPAD_DOWN)
							check(more.has_focus(),"Down at expanded end returns to disclosure")
						more.grab_focus();await process_frame;await process_frame
						await activate(more)
						check(not rows.visible and not more.button_pressed and "Collapsed." in more.accessibility_description,"Actual recovery disclosure collapses again")
						check(store.profile==snapshot and retry.get_global_rect()==before and viewport.encloses(back.get_global_rect()),"Collapse preserves exact profile and pinned actions")
						if detail.scroll_vertical>1:
							var collapsed_scroll:=detail.scroll_vertical
							if scale in [100,150]:await key(KEY_UP)
							else:await joy(JOY_BUTTON_DPAD_UP)
							check(detail.has_focus() and detail.scroll_vertical<collapsed_scroll,"Up from disclosure reads earlier resources")
						more.grab_focus();await process_frame;await process_frame
						detail.ensure_control_visible(more);await process_frame;await process_frame
						var stale_scroll:=detail.scroll_vertical
						more.button_pressed=true;retry.grab_focus();await process_frame;await process_frame;await process_frame
						check(retry.has_focus() and detail.scroll_vertical==stale_scroll,"Deferred reveal respects moved fixed focus")
						more.button_pressed=false;await process_frame;await process_frame
						detail.scroll_vertical=0;retry.grab_focus();await process_frame

			if scale==175 and detail!=null:
				preload("res://rc/results_progress.gd").render(detail.get_parent(),{"tier":3,"peak":3,"ammo":2,"ammo_cap":2,"shield":0,"shield_cap":3,"spent":0},["plasma_spreader","engine_accelerator","reflection_lens","crossline_cannon","warden_plasma_cannon","warden_missile_rack","warden_shield_core"],[],[],[],true,false,false,scale,false,int(detail.custom_minimum_size.y))
				detail=sortie.get_node("%FinalScore").get_parent().get_node("ResultsProgress") as ScrollContainer
				await process_frame;await process_frame
				var bar:=detail.get_v_scroll_bar()
				check(bar.max_value>bar.page and detail.focus_mode==Control.FOCUS_ALL and not detail.accessibility_name.is_empty(),"Long result details have real accessible scroll focus")
				retry.grab_focus()
				for i in 8:
					if detail.has_focus():break
					await key(KEY_TAB)
				check(detail.has_focus(),"Keyboard Tab reaches long result details")
				await key(KEY_DOWN)
				var first_scroll:=detail.scroll_vertical
				check(first_scroll>0,"Keyboard scrolls long result details")
				await joy(JOY_BUTTON_DPAD_DOWN)
				check(detail.scroll_vertical>first_scroll,"Controller scrolls long result details")
				for i in 24:
					if detail.scroll_vertical==0:break
					await key(KEY_UP)
				check(detail.scroll_vertical==0,"Keyboard returns to top of result details")
				await key(KEY_UP)
				check(not detail.has_focus() and (retry.has_focus() or back.has_focus()),"Up at top returns focus to fixed result actions")
				check(retry.get_global_rect()==before and viewport.encloses(back.get_global_rect()),"Long result scrolling preserves fixed actions")
				await capture_panel("result-long-details-175")
				sortie._show_results();await process_frame;await process_frame
			var advance:=sortie.get_node("%NextSector") as Button
			var save:=sortie.get_node("%SaveRetry") as Button
			for preferred:Button in [advance,save]:
				preferred.show();sortie._private_result_actions();sortie._focus_visible_result_action();await process_frame;await process_frame
				check(preferred.has_focus() and viewport.encloses(preferred.get_global_rect()) and preferred.pressed.has_connections(),"Actual Continue / Save control fixed, focused and connected")
				caption_visible(preferred);caption_visible(retry);caption_visible(back)
				check(viewport.encloses(retry.get_global_rect()) and viewport.encloses(back.get_global_rect()),"Onward action preserves Retry and Back bounds")
				preferred.hide()
			# Presentation-only stubs exercise the same dynamically entered mode
			# offer controls without forging unlocks or a bank receipt.
			for offer_name in ["StartExpertBriefing","ExpertReplay","StartBulletHellBriefing","StartExpertBulletBriefing"]:
				var offer:=Button.new();offer.name=offer_name;retry.get_parent().add_child(offer)
				await process_frame;await process_frame
				caption_visible(offer)
				check(viewport.encloses(offer.get_global_rect()) and viewport.encloses(back.get_global_rect()),"Dynamic result offer and return remain readable and within viewport")
				offer.free()
			check(store.profile==career_before,"Result presentation cannot mutate campaign records")
	sortie.queue_free();await process_frame;await process_frame
	# Practice briefing is a menu; keyboard Escape and controller B return
	# to the same actual Extras focus, without changing any input binding.
	live.profile.settings["UI scale"]=100
	for use_controller in [false,true]:
		Route.open_normal_title(self,store);await scene_changed;await process_frame
		var practice_title:=current_scene
		# The actual title can restore a prior campaign/Extras subpage.
		if not practice_title.options.has_node("Extras") and not practice_title.options.has_node("OptionalCorePractice"):
			await activate(practice_title.campaign_back_control())
		if practice_title.options.has_node("Extras"):
			await activate(practice_title.options.get_node("Extras"))
		await activate(practice_title.options.get_node_or_null("OptionalCorePractice"))
		await process_frame;await process_frame
		check(current_scene!=practice_title and current_scene.internal_practice_briefing,"Actual practice briefing entered")
		if use_controller:await joy(JOY_BUTTON_B)
		else:
			var custom_pause:=remap_pause(live)
			var escape:=InputEventKey.new();escape.keycode=KEY_ESCAPE;escape.physical_keycode=KEY_ESCAPE;escape.pressed=true
			Input.parse_input_event(escape);await process_frame
			escape=InputEventKey.new();escape.keycode=KEY_ESCAPE;escape.physical_keycode=KEY_ESCAPE;escape.pressed=false
			Input.parse_input_event(escape);await process_frame;await process_frame
			check(root.get_node("Access").save(custom_pause),"Restore exact fixture settings")
		check(current_scene.options.has_node("OptionalCorePractice") and current_scene.options.get_node("OptionalCorePractice").has_focus(),"Practice cancel restores Extras focus")
		current_scene.queue_free();await process_frame;await process_frame
	# The real boot's Lab store is separate and never inherits the campaign fit.
	var boot:=preload("res://rc/private_boot.gd").new();boot.name="PrivateCoreBoot";root.add_child(boot)
	await scene_changed;await process_frame
	# Real full-sector and boss-only launches return to the same transient
	# menu fitting, without bank/record or isolated packet changes.
	live.profile.settings["UI scale"]=100
	var ordinary_title:=current_scene
	if ordinary_title.options.has_node("Extras"):await activate(ordinary_title.options.get_node("Extras"))
	await activate(ordinary_title.options.get_node("TestLab"))
	await process_frame;await process_frame
	var ordinary:=current_scene
	check(ordinary.mode.has_focus() and not ordinary._launch_pending,"Fresh actual Lab enters with Mode focus")
	if ordinary.calibration.button_pressed:await activate(ordinary.calibration)
	ordinary._select_metadata(ordinary.mode,"Expert");ordinary._mode_changed()
	ordinary.sector.select(1);ordinary.sector.item_selected.emit(1)
	ordinary.rank.value=12
	ordinary.pickers.primary.select(1);ordinary.pickers.primary.item_selected.emit(1)
	var ordinary_profile:Dictionary=ordinary.store.profile.duplicate(true)
	for boss_only in [false,true]:
		if ordinary.boss.button_pressed!=boss_only:await activate(ordinary.boss)
		var ordinary_draft:Dictionary=ordinary.draft()
		var ordinary_route:String=ordinary.sector.get_selected_metadata()
		check(not ordinary.launch.disabled,"Real ordinary Lab fitting available")
		if boss_only:
			await keyboard_activate(ordinary.launch)
			if current_scene==ordinary:await scene_changed
		else:ordinary.launch.pressed.emit();await scene_changed
		await process_frame
		var actual:=current_scene
		check(actual.is_private_lab() and actual._private_lab_mode_label=="Expert" and actual.sector_id==ordinary_route and actual.run.primary_tier==12 and actual._private_lab_boss_only==boss_only and actual._lab_packet_spec.is_empty(),"Actual ordinary/boss Lab launch preserves selected mode and tier")
		check(actual._core_record_probe_store.profile==ordinary_profile,"Ordinary Lab launch never writes profile")
		var actual_nav:=actual.get_node("Navigation")
		actual_nav._pause();await process_frame;await process_frame
		var return_action:Button
		for candidate in actual_nav.options.find_children("*","Button",true,false):
			if candidate.text=="Back to Test Lab":return_action=candidate;break
		check(return_action!=null,"Actual ordinary Lab pause return")
		if return_action!=null:await lab_held_confirm_return(return_action,boss_only,"boss-only" if boss_only else "ordinary")
		else:actual.leave_normal_campaign()
		await process_frame;await process_frame
		ordinary=current_scene
		check(ordinary.launch.has_focus() and not ordinary._launch_pending and root.get_visible_rect().encloses(ordinary.launch.get_global_rect()),"Actual ordinary and boss return restores pinned Launch focus")
		check(ordinary.mode.get_selected_metadata()=="Expert" and ordinary.sector.get_selected_metadata()==ordinary_route and ordinary.rank.value==12 and ordinary.draft()==ordinary_draft and ordinary.boss.button_pressed==boss_only and not ordinary.isolate.button_pressed and not ordinary.calibration.button_pressed,"Ordinary/boss return restores exact transient menu selections")
		check(ordinary.store.profile==ordinary_profile and ordinary.packet_preview.is_empty() and not ordinary._packet_load_pending,"Ordinary return stays nonbanking and does not prepare an isolated packet")
	# Verify the actual separate boss-only source before describing dense modes.
	for mode_name in ["Normal","Bullet Hell","Expert","Expert Bullet Hell"]:
		ordinary._select_metadata(ordinary.mode,mode_name);ordinary.mode.item_selected.emit(ordinary.mode.selected)
		if ordinary.boss.button_pressed:await keyboard_activate(ordinary.boss)
		check(not ordinary.boss_hint.visible,"Unselected uncalibrated boss hint hidden "+mode_name)
		ordinary.page.get_parent().ensure_control_visible(ordinary.boss);await process_frame;await process_frame
		await keyboard_activate(ordinary.boss)
		var expected_expert:bool=mode_name in ["Expert","Expert Bullet Hell"]
		var dense:bool=mode_name in ["Bullet Hell","Expert Bullet Hell"]
		var text_expected:String=("Uses the Expert boss fixture, without full-sector Bullet Hell pressure." if expected_expert else "Uses the Normal boss fixture, without full-sector Bullet Hell pressure.") if dense else "Practice the sector boss without earlier waves."
		check(not ordinary.boss.disabled and ordinary.boss.button_pressed and ordinary.boss.tooltip_text==text_expected and ordinary.boss.accessibility_description==text_expected and ordinary.boss_hint.visible==dense,"Actual selected boss-only disclosure "+mode_name)
		if dense and ordinary.boss_hint.visible:
			ordinary.page.get_parent().ensure_control_visible(ordinary.boss_hint);await process_frame;await process_frame
			check(ordinary.page.get_parent().get_global_rect().encloses(ordinary.boss_hint.get_global_rect()),"Actual dense boss source disclosure visible")
			await capture_panel("boss-only-source-"+mode_name.to_lower().replace(" ","-")+"-100")
		await keyboard_activate(ordinary.launch)
		if current_scene==ordinary:await scene_changed
		await process_frame;await process_frame
		var actual:=current_scene
		var expected_path:String="res://combat/expert_foundry_overseer.tscn" if expected_expert else "res://combat/foundry_sentinel.tscn"
		# Wait for the original two-second warning and the actual normal mount.
		for tick in 180:
			if actual._terminal!=null:break
			await physics_frame
		check(actual._terminal!=null and actual._terminal.scene_file_path==expected_path,"Actual visible mounted boss matches existing fixture source "+mode_name)
		check(actual.is_private_lab() and actual._private_lab_mode_label==mode_name and actual._private_lab_boss_only and not actual._full_bullet_lab and actual._private_rc2_recipe.is_empty() and actual._waves.private_lab_terminal_only and actual._waves.wave_index==actual.encounter.waves.size()-1,"Actual separate boss source, not dense full-sector encounter "+mode_name)
		print("LAB BOSS SOURCE ",mode_name," path=",actual.encounter.waves[-1].terminal_encounter.resource_path," terminal=",actual._terminal.scene_file_path if actual._terminal!=null else "pending")
		check(actual.encounter.waves[-1].terminal_encounter.resource_path==expected_path and actual.run.primary_tier==12 and actual.run.primary_tier_cap==(30 if expected_expert else 20) and (actual._expert_foundation!=null if expected_expert else actual._normal_campaign!=null) and actual.private_strategy_manifest().is_empty(),"Exact authored boss source and current rank domain "+mode_name)
		check(actual._core_record_probe_store.profile==ordinary_profile,"Actual boss-only profile untouched "+mode_name)
		var actual_nav:=actual.get_node("Navigation")
		actual_nav._pause();await process_frame;await process_frame
		var return_action:Button
		for candidate in actual_nav.options.find_children("*","Button",true,false):
			if candidate.text=="Back to Test Lab":return_action=candidate;break
		check(return_action!=null,"Actual boss-only return "+mode_name)
		if return_action!=null:await keyboard_activate(return_action)
		else:actual.leave_normal_campaign()
		await process_frame;await process_frame
		ordinary=current_scene
		check(ordinary.mode.get_selected_metadata()==mode_name and ordinary.rank.value==12 and ordinary.boss.button_pressed and ordinary.boss_hint.visible==dense and ordinary.launch.has_focus() and ordinary.store.profile==ordinary_profile and ordinary.packet_preview.is_empty(),"Actual return retains selection and disclosure "+mode_name)
	ordinary._select_metadata(ordinary.mode,"Expert");ordinary.mode.item_selected.emit(ordinary.mode.selected)
	ordinary.store.remove_meta(ordinary.ORDINARY_DRAFT_META)
	await activate(ordinary.launch.get_parent().get_child(0));await process_frame
	var lab_settings_before:Dictionary=live.profile.settings.duplicate(true)
	for scale in [100,125,150,175]:
		var lab_settings:=lab_settings_before.duplicate(true)
		lab_settings["UI scale"]=scale
		lab_settings["High contrast"]=scale==175
		check(root.get_node("Access").save(lab_settings),"Save actual generated Lab contrast and scale fixture")
		var title:=current_scene
		if title.options.has_node("Extras"):await activate(title.options.get_node("Extras"))
		await activate(title.options.get_node("TestLab"))
		await process_frame;await process_frame
		var lab:=current_scene
		check(lab!=title and lab.has_method("draft") and lab.has_method("_launch"),"Actual Test Lab entry")
		if lab==title:break
		check(lab.mode.has_focus() and not lab._launch_pending,"Fresh actual Lab Mode focus at scale "+str(scale))
		check(Scope.lab_store(lab.store) and lab.store!=store,"Actual Lab remains isolated from career")
		await probe_rank_wheel(lab.rank,lab.page.get_parent() as ScrollContainer,lab.launch.get_parent().get_child(0) as Button,func():return [lab.rank.value,lab.mode.get_selected_metadata(),lab.sector.get_selected_metadata(),lab.draft().duplicate(true),lab.packet_preview.duplicate(true),lab.store.profile.duplicate(true),lab._launch_pending,lab.launch.disabled],"Lab scale "+str(scale))
		check(lab.seed_text.max_length==10 and lab.seed_text.accessibility_description=="Whole number from 1 to 999999999.","Actual seed field domain and full accessibility description")
		var original_seed_text:String=lab.seed_text.text
		for boundary in [["0",false],["1",true],["999999999",true],["bad",false]]:
			lab.seed_text.text=boundary[0]
			check(lab._seed_valid()==boundary[1],"Actual seed input boundary "+boundary[0])
		lab.seed_text.text=original_seed_text
		var seed_contract:=preload("res://rc/encounter_lab.gd")
		for boundary in [[0,false],[1,true],[999999999,true],[1000000000,false]]:
			check(not seed_contract.attempt_seed("Normal",boundary[0]).is_empty()==boundary[1],"Independent exact compiler seed boundary")
		var original_mode:int=lab.mode.selected
		var original_rank:float=lab.rank.value
		for index in lab.mode.item_count:
			lab.mode.get_popup().index_pressed.emit(index);await process_frame;await process_frame
			var mode_name:String=lab.mode.get_item_metadata(index)
			check(lab.rank.max_value==(30 if mode_name in ["Expert","Expert Bullet Hell"] else 20),"Actual current Lab rank domain "+mode_name)
		lab.mode.get_popup().index_pressed.emit(original_mode);lab.rank.value=original_rank
		await process_frame;await process_frame
		# Enter the real Lab with the saved high-contrast preference, not
		# a separate preview sample. All contextual copy must follow it.
		var lab_theme:=preload("res://rc/console_theme.gd")
		for pair in [["LabTitle",lab_theme.CYAN],["LabPracticeBadge",lab_theme.MUTED],["LabBossHint",lab_theme.MUTED],["LabPacketHint",lab_theme.MUTED],["LabSectionLab",lab_theme.CYAN],["LabSectionRank",lab_theme.CYAN],["LabSectionHangar",lab_theme.CYAN]]:
			var copy:=lab.find_child(pair[0],true,false) as Label
			check(copy!=null and copy.get_theme_color("font_color")==(Color.WHITE if scale==175 else pair[1]),"Real Lab contextual copy follows contrast "+String(pair[0]))
		for item in [lab.mode,lab.sector,lab.packet]+lab.pickers.values():
			check(item.get_popup().get_theme_font_size("font_size")==roundi(18*scale/100.0),"Actual Lab popup follows accessible UI scale")
		for i in lab.sector.item_count:
			var route:String=Route.CHAIN[i]
			check(lab.sector.get_item_metadata(i)==route and lab.sector.get_item_text(i)==lab.store.catalog.sectors[route].display_name,"Lab actual sector labels preserve ID")
		var loaner_contract=preload("res://profile/core_fit_contract.gd")
		var loaner_view=preload("res://rc/campaign_fit_view.gd")
		var lab_profile_before:Dictionary=lab.store.profile.duplicate(true)
		var initial_draft:Dictionary=lab.draft()
		var lab_scroll:=lab.page.get_parent() as ScrollContainer
		var gear_labels:Dictionary=lab.get("gear_effects") if lab.get_property_list().any(func(row):return row.name=="gear_effects") else {}
		var path_labels:Dictionary=lab.get("path_effects") if lab.get_property_list().any(func(row):return row.name=="path_effects") else {}
		check(gear_labels.size()==3 and path_labels.size()==2,"Actual loaner and selected path effect labels exist")
		for slot in ["primary","secondary","utility"]:
			var picker:OptionButton=lab.pickers[slot]
			for i in picker.item_count:
				var module_id:String=picker.get_item_metadata(i)
				check(picker.get_item_text(i)==loaner_view.module_label(module_id),"Lab module caption matches catalog")
				check(picker.get_item_icon(i)!=null and picker.get_popup().get_item_tooltip(i)==loaner_contract.Modules.EFFECTS.get(module_id,""),"Actual loaner uses original gear icon and catalog tooltip")
			var original:int=picker.selected
			var detail:Label=gear_labels.get(slot)
			for choice in [(original+1)%picker.item_count,original]:
				picker.get_popup().index_pressed.emit(choice)
				var module_id:String=picker.get_selected_metadata()
				var expected:String=loaner_contract.Modules.EFFECTS.get(module_id,"")
				if slot=="secondary":
					var charges:int=loaner_view._secondary_stock(module_id)
					expected=loaner_view.short_secondary_help(module_id)+" · %d charge%s"%[charges,"" if charges==1 else "s"]
				check(picker.selected==choice and detail!=null and detail.visible and detail.text==expected and picker.accessibility_description==expected and picker.tooltip_text==expected,"Actual selectable loaner updates visible and accessible role")
			if detail!=null:
				lab_scroll.ensure_control_visible(detail);await process_frame;await process_frame
				check(lab_scroll.get_global_rect().encloses(detail.get_global_rect()),"Loaner selected effect fully readable at "+str(scale))
		if scale in [100,175]:await capture_panel("test-lab-loaner-%d"%scale)
		check(lab.draft()==initial_draft and lab.store.profile==lab_profile_before and not lab._packet_load_pending,"Loaner selection restore does not change profile or prepare source")
		for slot in ["secondary","utility"]:
			var picker:OptionButton=lab.pickers[slot+"_path"]
			var original:int=picker.selected
			for choice in [(original+1)%picker.item_count,original]:
				picker.get_popup().index_pressed.emit(choice)
				var path:String=picker.get_selected_metadata()
				var module_id:String=lab.pickers[slot].get_selected_metadata()
				var expected:String=loaner_view._secondary_stats(module_id,path) if slot=="secondary" else loaner_view.utility_path_help(module_id,path)
				if slot=="utility" and module_id==loaner_contract.Utility.RIG and path in ["A","B"]:
					expected=rig_loaner_expected(path)
				if slot=="utility":
					var raw:Dictionary=loaner_contract.inspect(lab.store,lab.sector.get_selected_metadata(),lab.draft(),true)
					if not raw.ok:expected="Unavailable. "+loaner_view.utility_incompatibility(lab.draft(),raw.reason)
					elif module_id!=loaner_contract.Utility.RIG and path in ["A","B"]:
						expected+="\nRank 5 preview: "+loaner_view._utility_stats(module_id,lab.draft(),lab.store.profile.owned_modules).trim_prefix(loaner_view.module_label(module_id)+" "+path).strip_edges()
				var detail:Label=path_labels.get(slot)
				check(picker.selected==choice and picker.accessibility_description==expected and detail!=null and detail.visible and detail.text==expected,"Actual selected Lab specialization explains shared effect")
		check(lab.draft()==initial_draft and lab.store.profile==lab_profile_before and not lab._packet_load_pending,"Loaner path restore preserves exact fit/profile/source boundary")
		# Current Lab exposes all three path choices directly using the
		# same original adapter; actual keyboard/pointer choices need no popup.
		var direct_paths:Dictionary=lab.get("path_buttons") if lab.get_property_list().any(func(row):return row.name=="path_buttons") else {}
		check(direct_paths.size()==2,"Direct specialization controls exist for both equipment slots")
		for slot in ["secondary","utility"]:
			var picker:OptionButton=lab.pickers[slot+"_path"]
			var buttons:Array=direct_paths.get(slot,[])
			check(buttons.size()==3 and not picker.visible and picker.focus_mode==Control.FOCUS_NONE,"Direct choices replace duplicate popup "+slot)
			if buttons.size()!=3:continue
			var initial:int=picker.selected
			var alternate:Button
			var alternate_index:int=-1
			for i in buttons.size():
				var path:String=loaner_contract.PATHS[i]
				var button:Button=buttons[i]
				var allowed:=true
				if slot=="utility":
					var draft:Dictionary=lab.draft()
					draft.utility_path=path
					allowed=loaner_contract.inspect(lab.store,lab.sector.get_selected_metadata(),draft,true).ok
				check(button.is_visible_in_tree() and button.disabled==(not allowed) and button.button_pressed==(initial==i) and not button.accessibility_description.is_empty(),"Direct choice matches actual path and availability "+slot+" "+path)
				check(button.accessibility_name.ends_with(path) and button.tooltip_text in button.accessibility_description,"Direct choice announces actual path effect "+path)
				if allowed and initial!=i and alternate==null:alternate=button;alternate_index=i
			if alternate!=null:
				lab_scroll.ensure_control_visible(alternate);await process_frame;await process_frame
				caption_visible(alternate)
				check(lab_scroll.get_global_rect().encloses(alternate.get_global_rect()),"Actual direct path action fits at "+str(scale))
				if scale<=125:await keyboard_activate(alternate)
				else:await click(alternate)
				check(picker.selected==alternate_index and alternate.button_pressed and not buttons[initial].button_pressed and not picker.get_popup().visible,"Actual direct path action switches without opening popup "+slot)
				check(path_labels[slot].text==picker.accessibility_description,"Selected effect remains visible after direct path change "+slot)
				var original:Button=buttons[initial]
				lab_scroll.ensure_control_visible(original);await process_frame;await process_frame
				if not original.disabled:await activate(original)
				else:picker.select(initial);picker.item_selected.emit(initial)
				check(picker.selected==initial and original.button_pressed,"Direct choice restores original fitting "+slot)
		check(lab.draft()==initial_draft and lab.store.profile==lab_profile_before and not lab._packet_load_pending,"Direct choices preserve exact nonbanking profile and source boundary")
		# Both components are actual current nonbanking loaners. Teach the
		# rank-five pickup timing as well as reach for either direct Rig path.
		var rig_picker:OptionButton=lab.pickers.utility
		var rig_path:OptionButton=lab.pickers.utility_path
		var rig_original_utility:=rig_picker.selected
		var rig_original_path:=rig_path.selected
		check("flux_regulator" in lab.store.profile.owned_modules and "quick_charge_cell" in lab.store.profile.owned_modules,"Both Rig timing components are actual Lab loaners")
		for i in rig_picker.item_count:
			if rig_picker.get_item_metadata(i)==loaner_contract.Utility.RIG:
				rig_picker.get_popup().index_pressed.emit(i);break
		for i in [1,2]:
			var path:String=loaner_contract.PATHS[i]
			var direct:Button=lab.path_buttons.utility[i]
			lab_scroll.ensure_control_visible(direct);await process_frame;await process_frame
			check(not direct.disabled and lab_scroll.get_global_rect().encloses(direct.get_global_rect()),"Actual loaned Rig path selectable and visible "+path)
			if scale in [100,150]:await keyboard_activate(direct)
			else:await click(direct)
			var detail:Label=lab.path_effects.utility
			var expected:=rig_loaner_expected(path)
			check(rig_path.get_selected_metadata()==path and direct.button_pressed and detail.text==expected and rig_path.tooltip_text==expected and rig_path.accessibility_description==expected and direct.tooltip_text==expected and direct.accessibility_description==expected,"Actual loaned Rig "+path+" shows its distinct reach and rank-five timing")
			lab_scroll.ensure_control_visible(detail);await process_frame;await process_frame
			check(lab_scroll.get_global_rect().encloses(detail.get_global_rect()),"Actual loaned Rig effect fully readable "+path)
			if scale==175:await capture_panel("test-lab-rig-"+path+"-175")
			check(lab.store.profile==lab_profile_before and not lab._packet_load_pending and lab.packet_preview.is_empty(),"Actual Rig selection only changes prospective practice fitting")
		rig_picker.get_popup().index_pressed.emit(rig_original_utility)
		rig_path.get_popup().index_pressed.emit(rig_original_path)
		check(lab.draft()==initial_draft and lab.store.profile==lab_profile_before,"Actual Rig selection restores exact original draft and profile")
		if direct_paths.has("utility") and direct_paths.utility.size()==3:
			var utility:OptionButton=lab.pickers.utility
			var previous_utility:int=utility.selected
			var previous_path:int=lab.pickers.utility_path.selected
			for i in utility.item_count:
				if utility.get_item_metadata(i)==loaner_contract.Utility.RIG:
					utility.get_popup().index_pressed.emit(i);break
			var stock:Button=direct_paths.utility[0]
			lab_scroll.ensure_control_visible(stock);await process_frame;await process_frame
			await keyboard_activate(stock)
			check(lab.pickers.utility_path.get_selected_metadata()=="Stock" and loaner_contract.inspect(lab.store,lab.sector.get_selected_metadata(),lab.draft(),true).ok,"Actual Rig Stock choice valid before selecting Shield")
			for i in utility.item_count:
				if utility.get_item_metadata(i)==loaner_contract.Utility.SHIELD:
					utility.get_popup().index_pressed.emit(i);break
			await process_frame;await process_frame
			var raw:Dictionary=loaner_contract.inspect(lab.store,lab.sector.get_selected_metadata(),lab.draft(),true)
			var expected_denial:="Choose B for easier shield pickup collection. Shield capacity stays at three."
			var selected_effect:Label=lab.path_effects.utility
			check(not raw.ok and raw.reason=="This utility has no admitted Core role for that path. Select its candidate A/B or a compatible stock utility.","Actual Shield Stock authority denial unchanged")
			check(stock.disabled and stock.button_pressed and lab.pickers.utility_path.get_selected_metadata()=="Stock" and lab.launch.disabled and lab.status.text==expected_denial,"Actual Shield Stock stays selected and explains the one admitted path")
			check(selected_effect.text=="Unavailable. "+expected_denial and lab.pickers.utility_path.tooltip_text==selected_effect.text and lab.pickers.utility_path.accessibility_description==selected_effect.text and stock.accessibility_description==selected_effect.text,"Actual unavailable selected Shield Stock effect agrees with authority and accessibility")
			lab_scroll.ensure_control_visible(selected_effect);await process_frame;await process_frame
			check(lab_scroll.get_global_rect().encloses(selected_effect.get_global_rect()),"Actual Shield Stock denial detail fully visible")
			if scale==175:await capture_panel("test-lab-shield-stock-175")
			var unavailable:Button=direct_paths.utility[1]
			var retrieval:Button=direct_paths.utility[2]
			check(unavailable.disabled and not retrieval.disabled and "Unavailable." in unavailable.accessibility_description and "cap" in unavailable.tooltip_text.to_lower(),"Shield A cannot be chosen while B remains available with a clear reason")
			var untouched:int=lab.pickers.utility_path.selected
			unavailable.pressed.emit()
			check(lab.pickers.utility_path.selected==untouched,"Disabled direct path action cannot mutate the adapter")
			# Selecting Shield changes the preceding wrapping effect/status
			# copy and can move the HFlow row. Wait for the actual containers
			# to reflow before using its pointer hitbox, then prove it is on
			# screen. Do not silently fall back to a synthetic activation.
			await process_frame;await process_frame
			lab_scroll.ensure_control_visible(retrieval);await process_frame;await process_frame
			var retrieval_rect:=retrieval.get_global_rect()
			check(lab_scroll.get_global_rect().encloses(retrieval_rect) and root.get_visible_rect().encloses(retrieval_rect),"Shield retrieval pointer target is visible at %d%% rect=%s scroll=%s"%[scale,retrieval_rect,lab_scroll.get_global_rect()])
			await click(retrieval)
			var selected_retrieval:String=lab.pickers.utility_path.get_selected_metadata()
			var retrieval_proof:Dictionary=loaner_contract.inspect(lab.store,lab.sector.get_selected_metadata(),lab.draft(),true)
			check(retrieval.has_focus(),"Actual Shield retrieval pointer focuses B at %d%% rect=%s"%[scale,retrieval_rect])
			check(selected_retrieval=="B","Actual Shield retrieval pointer selects B at %d%% selected=%s"%[scale,selected_retrieval])
			check(retrieval.button_pressed,"Actual Shield retrieval B is pressed at %d%% selected=%s"%[scale,selected_retrieval])
			check(retrieval_proof.ok,"Actual Shield retrieval choice is admitted by unchanged fitting checks at %d%% selected=%s reason=%s"%[scale,selected_retrieval,retrieval_proof.reason])
			check(selected_effect.text=="Collect shield pickups from farther away. No extra slot.\nRank 5 preview: (+8px shield reach)" and lab.pickers.utility_path.tooltip_text==selected_effect.text and lab.pickers.utility_path.accessibility_description==selected_effect.text,"Actual B selection clears denial and explains its admitted effect")
			print("LAB SHIELD CHOICE scale=",scale," denied=",not raw.ok," restored=",retrieval_proof.ok)
			if scale in [100,175]:await capture_panel("test-lab-direct-paths-%d"%scale)
			utility.select(previous_utility);utility.item_selected.emit(previous_utility)
			lab.pickers.utility_path.select(previous_path);lab.pickers.utility_path.item_selected.emit(previous_path)
			check(lab.draft()==initial_draft and lab.store.profile==lab_profile_before,"Direct path restriction test restores exact initial draft")
		check(lab.launch.accessibility_name=="Launch test" and not lab.launch.accessibility_description.is_empty() and lab.launch.tooltip_text==lab.launch.accessibility_description,"Actual fixed Launch action exposes readiness accessibly")
		var second:OptionButton=lab.pickers.secondary
		var original_second:int=second.selected
		var original_paths:Array=[lab.pickers.secondary_path.get_selected_metadata(),lab.pickers.utility_path.get_selected_metadata()]
		for choice in [original_second,(original_second+1)%second.item_count]:
			second.select(choice);second.item_selected.emit(choice)
			var contract=preload("res://profile/core_fit_contract.gd")
			var captions:Array=contract.SECONDARY_LABELS.get(second.get_selected_metadata(),["Unavailable","Unavailable"])
			for i in contract.PATHS.size():
				check(lab.pickers.secondary_path.get_item_metadata(i)==contract.PATHS[i] and lab.pickers.utility_path.get_item_metadata(i)==contract.PATHS[i],"Lab fitting path identity retained")
				if i>0:check(captions[i-1] in lab.pickers.secondary_path.get_item_text(i),"Lab secondary path describes selected module")
			check([lab.pickers.secondary_path.get_selected_metadata(),lab.pickers.utility_path.get_selected_metadata()]==original_paths,"Lab label refresh does not change choices")
		second.select(original_second);second.item_selected.emit(original_second)
		var utility:OptionButton=lab.pickers.utility
		var original_utility:int=utility.selected
		var engine_index:=-1
		for i in utility.item_count:
			if utility.get_item_metadata(i)=="engine_accelerator":engine_index=i;break
		if engine_index>=0:
			utility.select(engine_index);utility.item_selected.emit(engine_index)
			check(lab.pickers.utility_path.get_item_metadata(0)=="Stock" and lab.pickers.utility_path.get_item_text(0)=="Stock · Fixed steering" and lab.pickers.utility_path.get_popup().get_item_tooltip(0)=="Fixed 25% faster steering; no rank specialization.","Actual Lab stock Engine exact existing effect")
			check([lab.pickers.secondary_path.get_selected_metadata(),lab.pickers.utility_path.get_selected_metadata()]==original_paths,"Lab stock caption preserves path selection")
			utility.select(original_utility);utility.item_selected.emit(original_utility)
		for choice in [original_utility,(original_utility+1)%utility.item_count]:
			utility.select(choice);utility.item_selected.emit(choice)
			var contract=preload("res://profile/core_fit_contract.gd")
			var captions:Array=contract.UTILITY_LABELS.get(utility.get_selected_metadata(),["Unavailable","Unavailable"])
			for i in [1,2]:
				check(captions[i-1] in lab.pickers.utility_path.get_item_text(i),"Lab utility path describes selected module")
				check(not lab.pickers.utility_path.get_popup().get_item_tooltip(i).is_empty(),"Lab utility explains selected path effect")
			check([lab.pickers.secondary_path.get_selected_metadata(),lab.pickers.utility_path.get_selected_metadata()]==original_paths,"Lab utility label refresh preserves choices")
		utility.select(original_utility);utility.item_selected.emit(original_utility)
		check(lab.draft()==initial_draft,"Lab temporary caption check restores exact draft")
		check(not lab.boss.disabled or (lab.boss_hint.visible and lab.boss_hint.text==lab.boss.tooltip_text and lab.boss.accessibility_description==lab.boss_hint.text),"Unavailable boss-only option visibly explains reason")
		var saved_mode:int=lab.mode.selected
		var saved_calibration:bool=lab.calibration.button_pressed
		var saved_isolate:bool=lab.isolate.button_pressed
		if saved_isolate:await activate(lab.isolate)
		for index in lab.mode.item_count:
			if lab.mode.get_item_metadata(index)=="Bullet Hell ×2":
				lab.mode.select(index);lab.mode.item_selected.emit(index);break
		if not lab.calibration.button_pressed:await activate(lab.calibration)
		check(lab.boss.disabled and lab.boss_hint.visible and "calibration off" in lab.boss_hint.text and "other than Bullet Hell ×2" in lab.boss_hint.text,"Combined restrictions accurately explain both changes needed")
		check("Calibrated L42" in lab.status.text and "full warnings" in lab.status.text and "double eligible shots" in lab.status.text and "L42 (finite comparison)" in lab.status.accessibility_description and "slower companion" in lab.status.accessibility_description and lab._pressure_revision()==20,"Calibrated stress retains exact revision and visibly discloses both mechanics")
		var stress_tip:String=lab.status.tooltip_text
		var stress_access:String=lab.status.accessibility_description
		var stress_rank:float=lab.rank.value
		var stress_profile:Dictionary=lab.store.profile.duplicate(true)
		check(not lab.launch.disabled,"Actual calibrated stress fixture ready")
		lab.launch.pressed.emit()
		check(lab._launch_pending and lab.status.text=="Preparing test…" and lab.status.tooltip_text==lab.status.text and lab.status.accessibility_description==lab.status.text and lab.launch.disabled and lab.launch.tooltip_text==lab.status.text and lab.launch.accessibility_description==lab.status.text,"Actual pending stress status visible and accessible")
		lab.rank.value=stress_rank-1 if stress_rank>=lab.rank.max_value else stress_rank+1
		await process_frame;await process_frame;await process_frame
		check(current_scene==lab and not lab._launch_pending and not lab.launch.disabled and lab.status.tooltip_text==stress_tip and lab.status.accessibility_description==stress_access and lab.store.profile==stress_profile,"Cancelled actual stress launch restores exact readiness and profile")
		lab.rank.value=stress_rank
		if scale==175:await capture_panel("lab-stress-calibrated-175")
		await activate(lab.calibration)
		check(lab.boss.disabled and lab.boss_hint.visible and "experimental pressure test" in lab.boss_hint.text,"Stress mode boss-only limitation visible")
		check("Bullet Hell ×2" in lab.status.text and "double eligible shots" in lab.status.text,"Uncalibrated stress explains eligible companion shots")
		if lab.calibration.button_pressed!=saved_calibration:await activate(lab.calibration)
		lab.mode.select(saved_mode);lab.mode.item_selected.emit(saved_mode)
		if lab.mode.get_selected_metadata()!="Bullet Hell ×2":
			if not lab.calibration.button_pressed:await activate(lab.calibration)
			check(lab.calibration.text=="Calibrated encounters" and lab.calibration.accessibility_name==lab.calibration.text and "L42 (finite comparison)" in lab.calibration.tooltip_text and lab.calibration.accessibility_description==lab.calibration.tooltip_text and lab.boss.disabled and lab.boss_hint.visible and "Turn off calibrated encounters" in lab.boss_hint.text and lab._pressure_revision()==20,"Calibration toggle and restriction use the same term and retain exact revision")
			check("Calibrated L42" in lab.status.text and "full warnings" in lab.status.text and "L42 (finite comparison)" in lab.status.accessibility_description,"Ordinary calibrated readiness preserves visible full warnings and accessible revision")
			lab.calibration.grab_focus();await process_frame;await process_frame
			check(Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(lab.calibration.get_global_rect()),"Focused calibration control visible at every scale")
			if scale in [100,175]:await capture_panel("lab-calibration-caption-%d"%scale)
			await activate(lab.calibration)
			check(not lab.boss.disabled and not lab.boss_hint.visible and lab._pressure_revision()==0,"Ordinary uncalibrated mode allows boss-only and retains revision zero")
			if lab.calibration.button_pressed!=saved_calibration:await activate(lab.calibration)
		if lab.isolate.button_pressed!=saved_isolate:await activate(lab.isolate)
		check(not lab._packet_load_pending,"Mode and calibration caption checks never prepare a source")

		var launch:Button=lab.launch
		check(Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(launch.get_global_rect()) and not lab.page.is_ancestor_of(launch),"Visible fixed Lab launch action scale=%d rect=%s viewport=%s"%[scale,launch.get_global_rect(),root.get_visible_rect()])
		var back_action:Button=launch.get_parent().get_child(0)
		caption_visible(launch);caption_visible(back_action)
		check(Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(back_action.get_global_rect()) and not lab.page.is_ancestor_of(back_action) and not launch.get_global_rect().intersects(back_action.get_global_rect()),"Both Lab actions remain distinctly visible and pinned")
		if scale in [100,175]:await capture_panel("test-lab-%d"%scale)
		var lab_before:Dictionary=lab.store.profile.duplicate(true)
		if lab.isolate.button_pressed:await activate(lab.isolate)
		var lab_reveal_settings:Dictionary=live.profile.settings.duplicate(true)
		lab.isolate.grab_focus();await process_frame;await process_frame
		lab_scroll.ensure_control_visible(lab.isolate);await process_frame;await process_frame
		# Arrange the real disclosure at the bottom of the viewport when
		# possible, exactly as with normal keyboard/controller navigation.
		var lab_bounds:=lab_scroll.get_global_rect()
		lab_scroll.scroll_vertical=maxi(0,roundi(lab_scroll.scroll_vertical+lab.isolate.get_global_rect().end.y-lab_bounds.end.y+2))
		await process_frame;await process_frame
		if scale in [100,150]:await keyboard_activate(lab.isolate)
		elif scale==125:await joy_activate(lab.isolate)
		else:await click(lab.isolate)
		await process_frame;await process_frame
		lab_bounds=lab_scroll.get_global_rect()
		check(lab.isolate.has_focus() and lab_bounds.encloses(lab.seed_text.get_global_rect()) and lab_bounds.encloses(lab.load_packets.get_global_rect()),"Actual isolated setup reveals seed and Load row without stealing focus at %d%%"%scale)
		if scale==175:await capture_panel("test-lab-isolated-disclosure-175")
		check(live.profile.settings==lab_reveal_settings and lab.store.profile==lab_before,"Opening isolated setup preserves profiles")
		lab.load_packets.grab_focus();await process_frame;await process_frame
		var seed_frame:Rect2=lab.page.get_global_rect()
		var load_before:Rect2=lab.load_packets.get_global_rect()
		caption_visible(lab.load_packets)
		check(Rect2(Vector2.ZERO,root.get_visible_rect().size).encloses(load_before) and load_before.position.x>=seed_frame.position.x and load_before.end.x<=seed_frame.end.x and not lab.seed_text.get_global_rect().intersects(load_before),"Focused explicit Load action fits beside seed at every scale")
		check(lab.load_packets.text=="Load encounters" and lab.load_packets.accessibility_name=="Load encounters" and lab.packet.text=="Load encounters first" and lab.packet.item_count==0 and lab.packet.selected==-1 and lab.packet.accessibility_name=="Encounter" and lab.packet_hint.text=="Choose a seed, then load encounters.","Empty isolated encounter explicitly shows what to load without a fake row")
		check(lab.packet.size.x>=lab.packet.get_theme_font("font").get_string_size(lab.packet.text,HORIZONTAL_ALIGNMENT_LEFT,-1,lab.packet.get_theme_font_size("font_size")).x+lab.packet.get_theme_stylebox("normal").get_minimum_size().x+32.0,"Empty encounter placeholder fits its selector")
		if scale in [100,175]:await capture_panel("test-lab-isolated-ready-%d"%scale)
		check(lab.packet_preview.is_empty() and lab.packet.disabled and lab.launch.disabled and not lab._packet_load_pending,"Switching to isolated mode never compiles a source before explicit Load")
		lab.sector.select(1);lab.sector.item_selected.emit(1)
		check(lab.packet_preview.is_empty() and lab.launch.disabled,"Sector selection does not compile stale encounter preview")
		lab.sector.select(0);lab.sector.item_selected.emit(0)
		check(lab.calibration.text=="Calibrated encounters" and "L42 (finite comparison)" in lab.calibration.tooltip_text and lab.calibration.accessibility_description==lab.calibration.tooltip_text,"Calibrated encounters consistent visible caption retains L42 finite comparison identity")
		for bad in ["","abc","0","-1"]:
			lab.seed_text.text=bad;lab.seed_text.text_changed.emit(bad)
			check(lab.load_packets.disabled and lab.packet.disabled and lab.launch.disabled and "valid encounter seed" in lab.status.text,"Invalid input visibly rejected")
			check("whole number" in lab.load_packets.accessibility_description and lab.load_packets.tooltip_text==lab.load_packets.accessibility_description and lab.launch.accessibility_description==lab.status.text,"Unavailable Load and Launch explain valid seed before action")
			check(lab.packet.text=="Enter a valid seed first" and lab.packet.item_count==0 and lab.packet.selected==-1 and "valid seed" in lab.packet.accessibility_description,"Invalid seed explains empty encounter selector without fake metadata")
			check(lab.packet.size.x>=lab.packet.get_theme_font("font").get_string_size(lab.packet.text,HORIZONTAL_ALIGNMENT_LEFT,-1,lab.packet.get_theme_font_size("font_size")).x+lab.packet.get_theme_stylebox("normal").get_minimum_size().x+32.0,"Empty encounter placeholder fits its selector")
			var generation:int=lab._packet_load_generation
			lab.seed_text.text_submitted.emit(bad);await process_frame;await process_frame
			check(lab._packet_load_generation==generation and not lab._packet_load_pending and lab.packet_preview.is_empty(),"Invalid submitted seed never prepares a source")
		lab.seed_text.text="2";lab.seed_text.text_changed.emit("2")
		lab.load_packets.pressed.emit()
		check(lab._packet_load_pending and lab.load_packets.disabled and lab.packet.disabled and lab.launch.disabled,"Explicit Load shows preparing before source work")
		check(lab.status.text=="Preparing encounter list…" and lab.status.tooltip_text==lab.status.text and lab.status.accessibility_description==lab.status.text and lab.launch.accessibility_description==lab.status.text,"Actual loading status visible and accessible")
		check(lab.packet.text=="Preparing encounters…" and lab.packet.item_count==0 and lab.packet.selected==-1 and lab.packet_hint.text=="Preparing the encounter list…","Pending encounter preparation visibly explains disabled empty selector")
		check(lab.packet.size.x>=lab.packet.get_theme_font("font").get_string_size(lab.packet.text,HORIZONTAL_ALIGNMENT_LEFT,-1,lab.packet.get_theme_font_size("font_size")).x+lab.packet.get_theme_stylebox("normal").get_minimum_size().x+32.0,"Empty encounter placeholder fits its selector")
		caption_visible(lab.load_packets)
		check(is_equal_approx(lab.load_packets.get_global_rect().size.x,load_before.size.x),"Preparing caption reserves same seed row width")
		lab.seed_text.text="3";lab.seed_text.text_changed.emit("3")
		await process_frame;await process_frame;await process_frame
		check(not lab._packet_load_pending and lab.packet_preview.is_empty() and lab.packet.disabled and lab.launch.disabled,"Changed seed cancels stale load request")
		check(lab.load_packets.text=="Load encounters" and lab.packet.text=="Load encounters first" and lab.packet.item_count==0 and lab.packet.selected==-1 and lab.packet_hint.text=="Choose a seed, then load encounters.","Invalidated preview restores the empty explained selector")
		lab.load_packets.grab_focus();await process_frame;await process_frame
		lab_scroll.ensure_control_visible(lab.load_packets);await process_frame;await process_frame
		lab_bounds=lab_scroll.get_global_rect()
		lab_scroll.scroll_vertical=maxi(0,roundi(lab_scroll.scroll_vertical+lab.load_packets.get_global_rect().end.y-lab_bounds.end.y+2))
		await process_frame;await process_frame
		check(lab_bounds.encloses(lab.load_packets.get_global_rect()),"Actual Load action visible before preparation")
		if scale in [100,150]:await keyboard_activate(lab.load_packets)
		elif scale==125:await joy_activate(lab.load_packets)
		else:await click(lab.load_packets)
		await process_frame;await process_frame;await process_frame
		check(not lab._packet_load_pending and not lab.packet_preview.is_empty() and lab.packet.item_count>0 and not lab.packet.disabled and not lab.launch.disabled,"Explicit load produces selectable exact current source")
		lab_bounds=lab_scroll.get_global_rect()
		check(lab.load_packets.has_focus() and lab_bounds.encloses(lab.packet.get_global_rect()) and lab_bounds.encloses(lab.packet_hint.get_global_rect()),"Actual explicit Load reveals authentic selector and repeatability hint without moving focus at %d%%"%scale)
		check(live.profile.settings==lab_reveal_settings and lab.store.profile==lab_before,"Explicit loaded selector reveal preserves profiles")
		if scale==175:await capture_panel("test-lab-load-reveal-175")
		var preview:Dictionary=lab.packet_preview
		check(lab.packet.item_count==preview.get("rows",[]).size(),"Exactly one player-facing label per original packet row")
		check(lab.load_packets.text=="Load encounters" and lab.packet.text==lab.packet.get_item_text(lab.packet.selected) and lab.packet_hint.text=="Same seed, same encounter · practice only" and lab.packet_hint.tooltip_text=="%d quarter-points · exact repeat · practice only"%lab.packet.get_selected_metadata().debit_q and lab.packet_hint.accessibility_description==lab.packet_hint.tooltip_text,"Loaded encounter restores real row label and retains diagnostic quarter-points")
		for i in lab.packet.item_count:
			var row:Dictionary=lab.packet.get_item_metadata(i)
			check(row==preview.rows[i],"Human-readable packet label preserves exact metadata")
			var wave:=String(row.wave).replace("_"," ").strip_edges()
			var variant:=String(row.variant).replace("_"," ").strip_edges()
			var expected:=wave.capitalize() if variant.is_empty() or variant.to_lower()==wave.to_lower() else "%s · %s"%[wave.capitalize(),variant.capitalize()]
			check(lab.packet.get_item_text(i)==expected,"Original distinct packet variant preserved without raw or duplicated label")
		lab.load_packets.pressed.emit()
		check(is_same(preview,lab.packet_preview) and not lab._packet_load_pending,"Reload same exact preview does not rebuild")
		if scale==175 and not lab.packet_preview.is_empty():
			await probe_rank_wheel(lab.rank,lab.page.get_parent() as ScrollContainer,lab.launch.get_parent().get_child(0) as Button,func():return [lab.rank.value,lab.mode.get_selected_metadata(),lab.sector.get_selected_metadata(),lab.draft().duplicate(true),lab.packet_preview.duplicate(true),lab.packet.get_selected_metadata().duplicate(true),lab.store.profile.duplicate(true),lab._launch_pending,lab.launch.disabled],"Lab loaded scale 175")
		if not lab.packet_preview.is_empty():
			lab.load_packets.grab_focus();await process_frame;await process_frame
			caption_visible(lab.load_packets)
			if scale in [100,175]:await capture_panel("test-lab-loaded-encounter" if scale==100 else "test-lab-loaded-encounter-175")
		if scale==100 and not lab.packet_preview.is_empty():
			lab.launch.pressed.emit()
			check(lab._launch_pending and lab.launch.disabled,"Actual Launch shows preparation and prevents duplicate input")
			caption_visible(lab.launch)
			lab.rank.value+=1
			await process_frame;await process_frame;await process_frame
			check(current_scene==lab and not lab._launch_pending and not lab.launch.disabled,"Changed rank cancels stale launch before admission")
			var expected_wave=lab.packet.get_selected_metadata().wave
			var expected_rank:int=int(lab.rank.value)
			lab.launch.pressed.emit();await scene_changed;await process_frame
			var sortie_lab:=current_scene
			check(sortie_lab.is_private_lab() and sortie_lab._lab_packet_spec.number==3 and sortie_lab._lab_packet_spec.row.wave==expected_wave and sortie_lab.run.primary_tier==expected_rank and lab_before==sortie_lab._core_record_probe_store.profile,"Actual selected exact packet and rank launch, nonbanking profile")
			live.profile.settings["UI scale"]=175
			sortie_lab.apply_ui_scale();sortie_lab._show_lab_packet_result(false)
			await process_frame;await process_frame
			var repeat:=sortie_lab.get_node("%RetryButton") as Button
			var return_button:=sortie_lab.get_node("%DefeatReturnButton") as Button
			var viewport:=root.get_visible_rect()
			check(repeat.text=="Repeat encounter" and return_button.text=="Back to Test Lab" and repeat.tooltip_text=="Repeat the same seed, packet and fitting.","Actual isolated result names precise repeat and return actions")
			caption_visible(repeat);caption_visible(return_button)
			check(viewport.encloses(repeat.get_global_rect()) and viewport.encloses(return_button.get_global_rect()) and not repeat.get_global_rect().intersects(return_button.get_global_rect()),"Isolated Lab result actions fit at 175%")
			var practice_progress:=sortie_lab.get_node("%FinalScore").get_parent().get_node("ResultsProgress")
			var practice_text:=PackedStringArray()
			for label in practice_progress.find_children("*","Label",true,false):practice_text.append(label.text)
			check("Practice only · no permanent rewards" in practice_text and "Permanent recovery" not in practice_text and practice_progress.find_child("RemainingRecovery",true,false)==null,"Actual practice result keeps one no-rewards fact without implying gear banking")
			check(sortie_lab._core_record_probe_store.profile==lab_before,"Practice-only presentation does not bank any result gear")
			check("seed 3" in sortie_lab.get_node("%FinalScore").text and String(expected_wave) in sortie_lab.get_node("%FinalScore").text,"Isolated result describes exact seed and wave")
			await capture_panel("lab-result-175")
			var exact_draft:Dictionary=sortie_lab._lab_packet_draft.duplicate(true)
			repeat.pressed.emit();await scene_changed;await process_frame;await process_frame
			sortie_lab=current_scene
			check(sortie_lab.is_private_lab() and sortie_lab._lab_packet_spec.number==3 and sortie_lab._lab_packet_spec.row.wave==expected_wave and sortie_lab.run.primary_tier==expected_rank and sortie_lab._lab_packet_draft==exact_draft and lab_before==sortie_lab._core_record_probe_store.profile,"Actual Repeat preserves exact lab seed, packet, rank, draft and nonbanking profile")
			live.profile.settings["UI scale"]=100;sortie_lab.apply_ui_scale()
			var lab_nav:=sortie_lab.get_node("Navigation")
			lab_nav._pause();await process_frame;await process_frame
			var lab_return:Button
			for control in lab_nav.options.find_children("*","Button",true,false):
				if control.text=="Back to Test Lab":lab_return=control;break
			check(lab_return!=null,"Lab pause names its real destination")
			if lab_return!=null:await joy_activate(lab_return)
			else:sortie_lab.leave_normal_campaign()
			await process_frame;await process_frame
			lab=current_scene;launch=lab.launch
			check(launch.has_focus() and not lab._launch_pending and root.get_visible_rect().encloses(launch.get_global_rect()),"Actual repeated isolated encounter return restores Launch focus")
			check(lab.isolate.button_pressed and lab.seed_text.text=="3" and lab.packet.get_selected_metadata().wave==expected_wave and int(lab.rank.value)==expected_rank,"Actual return restores current exact packet selection")
		# Current Test Lab must use the same remapped Pause/Back contract as
		# every other menu without stealing editing, Accept or scroll input.
		if scale in [100,125,150,175]:
			var lab_input_settings:Dictionary=live.profile.settings.duplicate(true)
			var lab_input_profile:Dictionary=lab.store.profile.duplicate(true)
			var digit_map:=lab_input_settings.duplicate(true);digit_map["drill_pause"]={"key":KEY_7}
			check(root.get_node("Access").save(digit_map),"Lab actual fixture remaps Pause to digit")
			lab.seed_text.grab_focus();await process_frame;await process_frame
			var saved_seed:String=lab.seed_text.text
			lab.seed_text.select_all();await digit_seven()
			check(current_scene==lab and lab.seed_text.text=="7","Lab remapped Pause digit remains actual seed editor input")
			lab.seed_text.text=saved_seed;lab.seed_text.text_changed.emit(saved_seed)
			var saved_rank:float=lab.rank.value
			var rank_editor:LineEdit=lab.rank.get_line_edit()
			rank_editor.grab_focus();await process_frame;await process_frame
			rank_editor.select_all();await digit_seven()
			check(current_scene==lab and rank_editor.text=="7","Lab remapped Pause digit remains actual rank editor input")
			await key(KEY_ENTER)
			check(current_scene==lab and int(lab.rank.value)==7,"Lab genuine rank editor commits value under Pause remap")
			lab.rank.value=saved_rank
			var enter_map:=lab_input_settings.duplicate(true);enter_map["drill_pause"]={"key":KEY_ENTER}
			check(root.get_node("Access").save(enter_map),"Lab actual fixture remaps Pause to Enter")
			var isolated_before:bool=lab.isolate.button_pressed
			await keyboard_activate(lab.isolate)
			check(current_scene==lab and lab.isolate.button_pressed!=isolated_before,"Lab focused Accept toggles actual encounter control under Pause remap")
			await keyboard_activate(lab.isolate)
			check(current_scene==lab and lab.isolate.button_pressed==isolated_before,"Lab focused Accept restores encounter control")
			var pointer_map:=lab_input_settings.duplicate(true);pointer_map["primary_fire"]={"mouse":MOUSE_BUTTON_XBUTTON1};pointer_map["drill_pause"]={"mouse":MOUSE_BUTTON_LEFT}
			check(root.get_node("Access").save(pointer_map),"Lab actual fixture remaps Pause to pointer")
			var lab_input_scroll:=lab.page.get_parent() as ScrollContainer
			lab_input_scroll.ensure_control_visible(lab.isolate);await process_frame;await process_frame
			await click(lab.isolate)
			check(current_scene==lab and lab.isolate.button_pressed!=isolated_before,"Lab pointer activates actual encounter control under Pause remap")
			await click(lab.isolate)
			check(current_scene==lab and lab.isolate.button_pressed==isolated_before,"Lab pointer restores encounter control")
			if scale==175:
				var wheel_map:=lab_input_settings.duplicate(true);wheel_map["drill_pause"]={"mouse":MOUSE_BUTTON_WHEEL_DOWN}
				check(root.get_node("Access").save(wheel_map),"Lab actual fixture remaps Pause to wheel")
				lab.mode.grab_focus();lab_input_scroll.scroll_vertical=0;await process_frame;await process_frame
				var wheel_before:int=lab_input_scroll.scroll_vertical
				await wheel_down_at(lab_input_scroll,Vector2(0.03,0.6))
				check(current_scene==lab and lab_input_scroll.scroll_vertical>wheel_before,"Lab wheel scroll takes priority over remapped Pause in its overflowing body")
			# An open real picker still owns Escape before menu cancellation.
			lab.mode.grab_focus();await process_frame
			lab.mode.show_popup();await process_frame;await process_frame
			check(lab.mode.get_popup().visible,"Actual Lab picker popup visible before explicit Escape")
			await key(KEY_ESCAPE)
			check(current_scene==lab and not lab.mode.get_popup().visible,"Lab physical Escape closes picker before returning")
			var p_map:=lab_input_settings.duplicate(true);p_map["drill_pause"]={"key":KEY_P}
			check(root.get_node("Access").save(p_map),"Lab actual fixture remaps Pause to nonediting key")
			lab.mode.grab_focus();await process_frame
			await key(KEY_P)
			var returned:bool=current_scene!=lab and current_scene.options.has_node("TestLab") and current_scene.options.get_node("TestLab").has_focus()
			check(returned,"Lab remapped nonediting Pause returns to Extras and restores actual opener focus")
			check(root.get_node("Access").save(lab_input_settings),"Restore exact Lab input remap fixture")
			if returned:
				await activate(current_scene.options.get_node("TestLab"));await process_frame;await process_frame
				lab=current_scene;launch=lab.launch
			check(live.profile.settings==lab_input_settings and lab.store.profile==lab_input_profile,"Lab remapped navigation leaves profile and settings unchanged")
		var back:Button=launch.get_parent().get_child(0)
		if scale==175:await joy(JOY_BUTTON_B)
		else:await activate(back)
		await process_frame;await process_frame
		check(current_scene!=lab and current_scene.options.has_node("TestLab") and current_scene.options.get_node("TestLab").has_focus(),"Actual Lab Back restores Extras focus")
	check(root.get_node("Access").save(lab_settings_before),"Restore exact generated Lab settings after contrast fixtures")
	await check_stale_preset_reason(live)
	check(not ResourceLoader.has_cached("res://rc/art/flight_console.svg"),"Legacy artwork remains unloaded after current UI paths")
	current_scene.queue_free();await process_frame;await process_frame
	boot.free()
	check(comparison_alternates>0 and comparison_beams>0,"Real owned alternates and Threadbeam comparison were exercised")
	print("CAMPAIGN SAMPLE COMPARISON alternates=",comparison_alternates," beams=",comparison_beams)
	store.free();print("CAMPAIGN TABS checks=",checks," failures=",failures);quit(int(failures>0))
