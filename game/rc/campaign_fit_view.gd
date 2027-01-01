extends RefCounted

## Shared current campaign presentation. This layer cannot verify,
## change ownership, save, or launch equipment; the calling mode owns that.
const Preview := preload("res://rc/fit_preview.gd")
const Fit := preload("res://profile/core_fit_contract.gd")
const Console := preload("res://rc/console_theme.gd")
const GearArt := preload("res://combat/pickup_presentation.gd")
const SecondaryArt := preload("res://art/vanguard/friendly_secondary_art.gd")
# Display only; these lists cannot grant or bind a reward. Normal mode's
# existing route authority determines whether a source is reachable.
const RECOVERY_ROUTES := {
	"orbital_defense": ["plasma_spreader","engine_accelerator","reflection_lens","crossline_cannon","warden_plasma_cannon","warden_missile_rack","warden_shield_core"],
	"dead_colony": ["sweep_disc","anchor_shot","rail_capacitor","induction_coil"],
	"crimson_nebula": ["threadbeam","flare_cannon"],
	"the_hive": ["interceptor_pod","quick_charge_cell","relay_pod"],
	"event_horizon": ["vector_lens","flux_regulator"],
	"final_armada": ["signal_dart"],
}
const BOSS_RECOVERY := ["warden_plasma_cannon","warden_missile_rack","warden_shield_core","induction_coil","flare_cannon","relay_pod","flux_regulator"]


static func preview_row(parent: BoxContainer, scale_percent: int, rank: int, on_rank: Callable = Callable(), compact:=false) -> Dictionary:
	# Current Hangars put the controls beside the fitted ship, then give every
	# equipment card the full page width. Older shells retain the prior row.
	var current:=compact and preload("res://rc/private_scope.gd").cyclic_active()
	# Keep the visual schematic shallow enough to expose the actual fitting
	# choices at the top of the scroll, without moving the fixed launch header.
	var arrangement: BoxContainer = HBoxContainer.new() if compact or scale_percent == 100 else VBoxContainer.new()
	arrangement.add_theme_constant_override("separation",14)
	parent.add_child(arrangement)
	var visual := VBoxContainer.new()
	visual.custom_minimum_size.x = 250 if current else (240 if compact or scale_percent==100 else 0)
	visual.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arrangement.add_child(visual)
	var heading := _label(visual,"Fitted ship",scale_percent)
	heading.add_theme_color_override("font_color",Console.CYAN)
	var fitted := Preview.new()
	fitted.name = "FitPreview"
	if current:fitted.configure_compact(scale_percent)
	visual.add_child(fitted)
	var controls:=visual
	var source_slot:VBoxContainer
	if compact:
		controls=VBoxContainer.new()
		controls.name="FitPreviewControls"
		controls.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		controls.add_theme_constant_override("separation",8)
		arrangement.add_child(controls)
		if current:
			source_slot=VBoxContainer.new()
			source_slot.name="FittingSourceControls"
			controls.add_child(source_slot)
			var fitting:=_label(source_slot,"Fitting source",scale_percent)
			fitting.add_theme_color_override("font_color",Console.CYAN)
		var title:=_label(controls,"Weapon tier · preview only" if current else "Preview only · weapon tier",scale_percent)
		title.add_theme_color_override("font_color",Console.CYAN)
	var spinner:SpinBox = preload("res://ui/menu_rank_spin_box.gd").new() if preload("res://rc/private_scope.gd").cyclic_active() else SpinBox.new()
	spinner.name = "PreviewWeaponTier"
	spinner.min_value = 1
	spinner.max_value = 30
	spinner.value = clampi(rank,1,30)
	if preload("res://rc/private_scope.gd").cyclic_active():
		spinner.tooltip_text="Art preview, tiers 1–30 across all modes. Changing this does not change your sortie entry tier."
		spinner.accessibility_name="Weapon tier artwork preview"
		spinner.accessibility_description=spinner.tooltip_text
		# The editable child, not the SpinBox parent, receives keyboard focus.
		var editor:=spinner.get_line_edit()
		editor.accessibility_name=spinner.accessibility_name
		editor.accessibility_description=spinner.accessibility_description
		editor.tooltip_text=spinner.tooltip_text
	controls.add_child(spinner)
	if not compact:_label(controls,"Preview only",scale_percent)
	var feature := _label(controls,"",scale_percent)
	fitted.tier_preview_changed.connect(func(value:String):feature.text=value)
	fitted.set_preview_tier(int(spinner.value))
	spinner.value_changed.connect(func(value:float):
		fitted.set_preview_tier(int(value))
		if on_rank.is_valid():on_rank.call(int(value)))
	var legend:=_label(controls,"Dashed = delayed fire",scale_percent)
	if current:
		legend.add_theme_color_override("font_color",Console.MUTED)
		legend.add_theme_font_size_override("font_size",roundi(14*scale_percent/100.0))
	var equipment:=VBoxContainer.new()
	equipment.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	(parent if compact else arrangement).add_child(equipment)
	if compact and not current:
		var fitting:=_label(controls,"Fitting source",scale_percent)
		fitting.add_theme_color_override("font_color",Console.CYAN)
	return {"preview":fitted,"equipment":equipment,"rank_control":spinner,"source_slot":source_slot if current else (controls if compact else equipment)}

## Shared, collapsed by default so the launch controls remain prominent.
static func recovery_roadmap(parent:BoxContainer,store:Node,scale_percent:int)->Button:
	var opener:=Button.new()
	opener.name="RecoveryRoadmap"
	var owned_count:=0
	for slot in Fit.Modules.SLOT_MODULES:
		for id in Fit.Modules.SLOT_MODULES[slot]:
			if id in store.profile.owned_modules:owned_count+=1
	var overview:="Equipment recovery · %d/22 owned"%owned_count
	opener.text=overview
	opener.accessibility_name="Equipment recovery"
	opener.accessibility_description=overview+(" · collapsed" if preload("res://rc/private_scope.gd").cyclic_active() else "")
	Console.ceramic_briefing_button(opener,false)
	opener.add_theme_font_size_override("font_size",int(18*scale_percent/100.0))
	parent.add_child(opener)
	var panel:=VBoxContainer.new()
	panel.name="RecoveryRoadmapPanel"
	panel.visible=false
	parent.add_child(panel)
	# The collapsed roadmap has no layout or texture work until requested.
	opener.pressed.connect(func():
		if panel.get_child_count()==0:_populate_recovery_roadmap(panel,store,scale_percent)
		panel.visible=not panel.visible
		opener.text="Hide equipment recovery" if panel.visible else overview
		if preload("res://rc/private_scope.gd").cyclic_active():
			opener.accessibility_description=overview+(" · expanded" if panel.visible else " · collapsed")
			if panel.visible:
				var ancestor:Node=opener.get_parent()
				while ancestor!=null and not ancestor is ScrollContainer:ancestor=ancestor.get_parent()
				var first:Control
				for row in panel.find_children("Recovery_*","HBoxContainer",true,false):
					if row.is_visible_in_tree():
						first=row as Control
						break
				if first==null:first=panel.find_child("RecoveryEmpty",true,false) as Control
				if ancestor is ScrollContainer and first!=null:reveal_disclosure_item(ancestor,opener,first,true))
	return opener


# A newly mounted disclosure has stale item bounds until containers
# finish sorting. Scroll only enough to reveal its first item, without
# grabbing focus or moving the fixed outer actions. A rapid collapse
# or navigation away invalidates the deferred request.
static func reveal_disclosure_item(scroll:ScrollContainer,opener:Button,item:Control,require_opener_focus:=false,expected_filter_index:=-1)->void:
	if not is_instance_valid(scroll) or not is_instance_valid(opener) or not is_instance_valid(item):return
	var tree:=scroll.get_tree()
	if tree==null:return
	await tree.process_frame
	await tree.process_frame
	if not is_instance_valid(scroll) or not is_instance_valid(opener) or not is_instance_valid(item):return
	if require_opener_focus and not opener.has_focus():return
	if expected_filter_index>=0 and (not opener is OptionButton or opener.selected!=expected_filter_index):return
	if item.is_visible_in_tree() and opener.is_visible_in_tree() and scroll.is_ancestor_of(item) and scroll.is_ancestor_of(opener):
		scroll.ensure_control_visible(item)


# Explicit Down temporarily grants reading focus to the existing body.
# Restore its exact prior focus/accessibility scope on exit; Normal can
# reuse the scroll for other screens, so disconnect on opener teardown.
static func _install_comparison_reader(scroll:ScrollContainer,opener:Button,item:Label)->void:
	if not preload("res://rc/private_scope.gd").cyclic_active() or opener.has_meta("comparison_reader_installed"):return
	opener.set_meta("comparison_reader_installed",true)
	var live:=scroll.get_node_or_null("/root/LocalProfile")
	var scale:int=100 if live==null else live.profile.settings.get("UI scale",100)
	var step:=roundi(48*scale/100.0)
	var state:={"active":false,"original":{}}
	var restore:=func():
		if not state.active:return
		state.active=false
		if not is_instance_valid(scroll):return
		var old:Dictionary=state.original
		scroll.focus_mode=old.focus_mode
		scroll.draw_focus_border=old.border
		scroll.accessibility_name=old.name
		scroll.accessibility_description=old.description
	var read_input:=func(event:InputEvent):
		if not state.active or not is_instance_valid(opener) or not is_instance_valid(item) or not item.is_visible_in_tree() or not scroll.has_focus() or not event.is_pressed():return
		var direction:=int(event.is_action_pressed("ui_down",true))-int(event.is_action_pressed("ui_up",true))
		if direction==0:return
		var bounds:=scroll.get_global_rect()
		if direction>0:
			var missing:=ceili(item.get_global_rect().end.y-bounds.end.y)
			if missing>1:
				scroll.scroll_vertical+=mini(step,missing)
				scroll.accept_event();return
			# The real next action follows the shared comparison in every Hangar.
			var next:=opener.get_parent().get_node_or_null("RecoveryRoadmap") as Button
			scroll.accept_event()
			if next!=null and next.is_visible_in_tree() and not next.disabled:next.grab_focus()
			else:opener.grab_focus()
		else:
			var missing:=ceili(bounds.position.y-opener.get_global_rect().position.y)
			if missing>1:
				scroll.scroll_vertical-=mini(step,missing)
				scroll.accept_event();return
			scroll.accept_event();opener.grab_focus()
	var begin_input:=func(event:InputEvent):
		if not is_instance_valid(item) or not item.is_visible_in_tree() or not opener.has_focus() or not event.is_action_pressed("ui_down",true):return
		var missing:=ceili(item.get_global_rect().end.y-scroll.get_global_rect().end.y)
		if missing<=1:return
		state.original={"focus_mode":scroll.focus_mode,"border":scroll.draw_focus_border,"name":scroll.accessibility_name,"description":scroll.accessibility_description}
		state.active=true
		scroll.focus_mode=Control.FOCUS_ALL
		scroll.draw_focus_border=true
		scroll.accessibility_name="Equipment comparison details"
		scroll.accessibility_description="Use Up and Down to read details. Up at the start returns to the comparison. Down at the end returns to the next fitting action."
		scroll.grab_focus()
		scroll.scroll_vertical+=mini(step,missing)
		opener.accept_event()
	var hidden:=func():
		if state.active and not item.is_visible_in_tree():
			if is_instance_valid(opener) and opener.is_visible_in_tree() and scroll.has_focus():opener.grab_focus()
			restore.call()
	scroll.gui_input.connect(read_input)
	scroll.focus_exited.connect(restore)
	opener.gui_input.connect(begin_input)
	item.visibility_changed.connect(hidden)
	opener.tree_exiting.connect(func():
		if is_instance_valid(scroll):
			if scroll.gui_input.is_connected(read_input):scroll.gui_input.disconnect(read_input)
			if scroll.focus_exited.is_connected(restore):scroll.focus_exited.disconnect(restore)
		if is_instance_valid(item) and item.visibility_changed.is_connected(hidden):item.visibility_changed.disconnect(hidden)
		restore.call())


# Reveal the start of a long comparison without stealing opener focus.
# Do not move the fixed Launch/Back actions or reopen a collapsed disclosure.
static func ensure_comparison_reader(opener:Button,item:Label)->ScrollContainer:
	if not is_instance_valid(opener) or not is_instance_valid(item):return null
	var ancestor:Node=opener.get_parent()
	while ancestor!=null and not ancestor is ScrollContainer:ancestor=ancestor.get_parent()
	if not ancestor is ScrollContainer:return null
	var scroll:=ancestor as ScrollContainer
	_install_comparison_reader(scroll,opener,item)
	return scroll

static func reveal_comparison_start(opener:Button,item:Label)->void:
	var scroll:=ensure_comparison_reader(opener,item)
	if scroll==null:return
	var tree:=scroll.get_tree()
	if tree==null:return
	await tree.process_frame
	await tree.process_frame
	if not is_instance_valid(scroll) or not is_instance_valid(opener) or not is_instance_valid(item):return
	if not item.is_visible_in_tree() or not opener.is_visible_in_tree() or not scroll.is_ancestor_of(item) or not scroll.is_ancestor_of(opener):return
	if not opener.has_focus():return
	var bounds:=scroll.get_global_rect()
	var text_bounds:=item.get_global_rect()
	var font:=item.get_theme_font("font")
	var font_size:=item.get_theme_font_size("font_size")
	var opening_height:=minf(text_bounds.size.y,ceilf(2.0*font.get_height(font_size)+item.get_theme_constant("line_spacing")))
	var missing:=text_bounds.position.y+opening_height-bounds.end.y
	if missing>0.0:
		# The opener is directly before the comparison. Move only enough
		# to reveal the heading and first line, rather than jumping past it.
		scroll.scroll_vertical+=ceili(missing)


static func _populate_recovery_roadmap(panel:VBoxContainer,store:Node,scale_percent:int)->void:
	_label(panel,"Normal campaign · collect and clear, or choose intact boss salvage.",scale_percent)
	var filter:=OptionButton.new()
	filter.name="RecoveryFilter"
	filter.fit_to_longest_item=false
	if preload("res://rc/private_scope.gd").cyclic_active():filter.get_popup().add_theme_font_size_override("font_size",roundi(18*scale_percent/100.0))
	if preload("res://rc/private_scope.gd").cyclic_active():
		filter.accessibility_name="Filter equipment recovery"
		filter.tooltip_text="Show all, recoverable, owned or sector-locked equipment."
	filter.add_item("All equipment")
	filter.add_item("Recoverable now")
	filter.add_item("Owned")
	filter.add_item("Sector locked")
	panel.add_child(filter)
	var groups:Array=[]
	var high:bool=bool(store.profile.settings.get("High contrast",false))
	# The current career save is isolated from the live accessibility profile.
	if preload("res://rc/private_scope.gd").cyclic_active() and panel.is_inside_tree():
		var live:=panel.get_node_or_null("/root/LocalProfile")
		if live!=null:high=bool(live.profile.settings.get("High contrast",false))
	var normal=load("res://profile/normal_campaign_session.gd")
	for group in ["starter"]+RECOVERY_ROUTES.keys():
		var starter:bool=group=="starter"
		var accessible:bool=starter or normal.unlocked(store,group)
		var heading:=_label(panel,"Starter equipment" if starter else store.catalog.sectors[group].display_name,scale_percent)
		heading.add_theme_color_override("font_color",Color.WHITE if high else Console.CYAN)
		var group_rows:Array=[]
		groups.append({"heading":heading,"rows":group_rows})
		var ids:Array=store.STARTERS.values() if starter else RECOVERY_ROUTES[group]
		for id in ids:
			var row:=HBoxContainer.new()
			row.name="Recovery_"+id
			panel.add_child(row)
			var icon:=TextureRect.new()
			var frame:=AtlasTexture.new()
			frame.atlas=GearArt.gear_atlas()
			frame.region=Rect2(GearArt.gear_symbol_source(id))
			icon.texture=frame
			icon.custom_minimum_size=Vector2.ONE*int(28*scale_percent/100.0)
			icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.modulate=GearArt.gear_ink(id,high)
			row.add_child(icon)
			var owned:bool=id in store.profile.owned_modules
			var state:="Owned" if owned else ("Recoverable" if accessible else "Sector locked")
			var upgrade:=Fit.Modules.rig_upgrade_label(id)
			var cue:String=Fit.Modules.RECOVERY_CUE.get(id,"")
			var discoverable:bool=accessible or owned
			var detail:String=("\n"+cue+(" · choose salvage" if id in BOSS_RECOVERY else "")) if discoverable and not starter else ""
			var text:=_label(row,(module_label(id) if upgrade.is_empty() else upgrade+" upgrade")+" · "+state+detail,scale_percent)
			group_rows.append({"row":row,"state":2 if owned else (1 if accessible else 3)})
			text.size_flags_horizontal=Control.SIZE_EXPAND_FILL
			if high:text.add_theme_color_override("font_color",Color.WHITE)
			text.tooltip_text=Fit.Modules.ACQUISITION.get(id,"") if discoverable else "Unlock this Normal sector first."
			icon.tooltip_text=text.tooltip_text
			if preload("res://rc/private_scope.gd").cyclic_active():
				_read_only_recovery_focus(row,text.text,text.tooltip_text,high)
	var empty:Label=null
	if preload("res://rc/private_scope.gd").cyclic_active():
		empty=_label(panel,"",scale_percent)
		empty.name="RecoveryEmpty";empty.hide()
		_read_only_recovery_focus(empty,"No recovery entries","",high)
		if high:empty.add_theme_color_override("font_color",Color.WHITE)
	filter.item_selected.connect(func(index:int):
		var has_rows:=false
		var first:Control
		for group in groups:
			var any_visible:=false
			for info in group.rows:
				info.row.visible=index==0 or info.state==index
				if first==null and info.row.visible:first=info.row as Control
				any_visible=any_visible or info.row.visible
			group.heading.visible=any_visible
			has_rows=has_rows or any_visible
		if empty!=null:
			empty.text={1:"No gear recoverable in currently unlocked sectors.",2:"No owned equipment.",3:"No sector-locked equipment."}.get(index,"")
			empty.visible=not has_rows and index!=0
			if empty.visible:
				first=empty;empty.accessibility_name=empty.text
		if preload("res://rc/private_scope.gd").cyclic_active():
			_recovery_focus_order(panel,filter)
		if preload("res://rc/private_scope.gd").cyclic_active() and first!=null:
			var ancestor:Node=filter.get_parent()
			while ancestor!=null and not ancestor is ScrollContainer:ancestor=ancestor.get_parent()
			if ancestor is ScrollContainer:reveal_disclosure_item(ancestor,filter,first,true,index))
	if preload("res://rc/private_scope.gd").cyclic_active():_recovery_focus_order(panel,filter)

# Read-only focus is navigation, never equipment selection or a claim.
static func _read_only_recovery_focus(row:Control,name:String,description:String,high:bool)->void:
	row.focus_mode=Control.FOCUS_ALL;row.mouse_filter=Control.MOUSE_FILTER_IGNORE
	row.accessibility_name=name;row.accessibility_description=description
	row.focus_entered.connect(row.queue_redraw);row.focus_exited.connect(row.queue_redraw)
	row.draw.connect(func():
		if row.has_focus():row.draw_rect(Rect2(Vector2(1,1),row.size-Vector2(2,2)),Color.WHITE if high else Console.CERAMIC_FOCUS,false,2.0))

static func _recovery_focus_order(panel:VBoxContainer,filter:OptionButton)->void:
	var available:Array[Control]=[]
	for child in panel.get_children():
		if child is Control and child.focus_mode==Control.FOCUS_ALL and (String(child.name).begins_with("Recovery_") or child.name=="RecoveryEmpty"):
			child.focus_neighbor_top=NodePath();child.focus_neighbor_bottom=NodePath();child.focus_previous=NodePath();child.focus_next=NodePath()
			if child.visible:available.append(child)
	filter.focus_neighbor_bottom=NodePath();filter.focus_next=NodePath()
	var previous:Control=filter
	for row in available:
		previous.focus_neighbor_bottom=previous.get_path_to(row);previous.focus_next=previous.get_path_to(row)
		row.focus_neighbor_top=row.get_path_to(previous);row.focus_previous=row.get_path_to(previous)
		previous=row

static func _label(box:BoxContainer,text:String,scale_percent:int)->Label:
	var label:=Label.new()
	label.text=text
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",int(16*scale_percent/100.0))
	box.add_child(label)
	return label

static var _equipment_icons:Dictionary={}

static func _equipment_icon(id:String)->AtlasTexture:
	if not _equipment_icons.has(id):
		var icon:=AtlasTexture.new()
		icon.atlas=GearArt.gear_atlas()
		icon.region=Rect2(GearArt.gear_symbol_source(id))
		_equipment_icons[id]=icon
	return _equipment_icons[id]

## One visual equipment card per actual slot, reused by every current mode.
## Selection signals and hidden specialization adapters remain authoritative.
static func equipment_card(parent:VBoxContainer,slot:String,scale:int)->VBoxContainer:
	var frame:=PanelContainer.new()
	frame.name=slot.capitalize()+"EquipmentCard"
	frame.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var face:=Console.box(Console.CERAMIC_PANEL,Console.CERAMIC_EDGE)
	face.content_margin_left=9
	face.content_margin_right=9
	face.content_margin_top=7
	face.content_margin_bottom=7
	face.set_corner_radius_all(3)
	frame.add_theme_stylebox_override("panel",face)
	parent.add_child(frame)
	var body:=VBoxContainer.new()
	body.name="CardBody"
	body.add_theme_constant_override("separation",5 if preload("res://rc/private_scope.gd").cyclic_active() else 6)
	frame.add_child(body)
	var heading:=HBoxContainer.new()
	body.add_child(heading)
	var icon:=TextureRect.new()
	icon.name="SlotIcon"
	icon.custom_minimum_size=Vector2.ONE*roundi(20*scale/100.0)
	icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
	icon.texture=Console.glyph({"primary":"aim","secondary":"ammo","utility":"shield"}[slot])
	heading.add_child(icon)
	var title:=_label(heading,{"primary":"Primary weapon","secondary":"Secondary weapon","utility":"Utility"}[slot],scale)
	title.add_theme_color_override("font_color",Console.CYAN)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var summary:=_label(body,"",scale)
	summary.name="RoleSummary"
	summary.add_theme_color_override("font_color",Console.TEXT)
	return body


static func refresh_equipment_cards(parent:Node,draft:Dictionary,rank:int)->void:
	var current:=preload("res://rc/private_scope.gd").cyclic_active()
	for slot:String in ["primary","secondary","utility"]:
		var frame:=parent.find_child(slot.capitalize()+"EquipmentCard",true,false)
		if frame==null:continue
		var summary:=frame.get_node("CardBody/RoleSummary") as Label
		var body:=summary.get_parent()
		var picker:OptionButton
		for child in body.get_children():
			if child is OptionButton and not String(child.name).ends_with("Path"):
				picker=child
				break
		if current and picker!=null and summary.get_index()<picker.get_index():
			body.move_child(summary,picker.get_index())
		var id:String=draft.gear.get(slot,"")
		if id not in Fit.Modules.active_slot(slot):
			summary.text="Unavailable saved module"
			if is_instance_valid(picker) and current:picker.accessibility_description=summary.text
			continue
		match slot:
			"primary":summary.text=Fit.Modules.EFFECTS.get(id,"")+"\nPreview: "+_primary_stats(id,rank)
			"secondary":summary.text=short_secondary_help(id)+" · %d charge%s"%[_secondary_stock(id),"" if _secondary_stock(id)==1 else "s"]
			"utility":summary.text=Fit.Modules.EFFECTS.get(id,"")
		if is_instance_valid(picker) and current:
			picker.accessibility_description=summary.text.replace("\n",". ")


static func owned_options(picker:OptionButton,slot:String,owned:Array,selected:String,scale:=100)->void:
	picker.clear()
	picker.fit_to_longest_item=false
	var current:=preload("res://rc/private_scope.gd").cyclic_active()
	if current:picker.accessibility_name={"primary":"Primary weapon","secondary":"Secondary weapon","utility":"Utility"}[slot]
	var icon_width:=roundi(24*scale/100.0) if current else 24
	picker.add_theme_constant_override("icon_max_width",icon_width)
	picker.get_popup().add_theme_constant_override("icon_max_width",icon_width)
	if current:picker.get_popup().add_theme_font_size_override("font_size",roundi(18*scale/100.0))
	for id in Fit.Modules.active_slot(slot):
		var unlocked:bool=id in owned
		picker.add_icon_item(_equipment_icon(id),module_label(id)+("" if unlocked else " · locked"))
		var last:=picker.item_count-1
		picker.set_item_metadata(last,id)
		picker.set_item_disabled(last,not unlocked)
		picker.get_popup().set_item_tooltip(last,Fit.Modules.EFFECTS.get(id,"") if unlocked else "See Equipment recovery.")
		if id==selected:picker.select(last)
	if selected not in Fit.Modules.active_slot(slot):
		picker.add_item("Unavailable saved module")
		var last:=picker.item_count-1
		picker.set_item_metadata(last,selected)
		picker.set_item_disabled(last,true)
		picker.select(last)

static func fit_source(store:Node,carried:Dictionary,selected:int,last_draft:Dictionary={},scale:=100)->OptionButton:
	var picker:=OptionButton.new()
	picker.name="FitSource"
	picker.fit_to_longest_item=false
	var current:=preload("res://rc/private_scope.gd").cyclic_active()
	if current:picker.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	picker.accessibility_name="Fitting source"
	picker.accessibility_description="Choose equipped gear, a carried or last fit, or a saved preset."
	if current:
		picker.allow_reselect=true
		picker.accessibility_description="Choose a starting fit; select it again to restore its original values."
		picker.tooltip_text=picker.accessibility_description
		picker.get_popup().add_theme_font_size_override("font_size",roundi(18*scale/100.0))
	picker.add_item("Equipped gear")
	picker.set_item_metadata(0,-1)
	if not carried.is_empty():
		picker.add_item("Previous fit")
		picker.set_item_metadata(1,-2)
		if selected==-2:picker.select(1)
	if not last_draft.is_empty():
		picker.add_item("Last selected fit")
		var slot:=picker.item_count-1
		picker.set_item_metadata(slot,-3)
		if selected==-3:picker.select(slot)
	for index in store.profile.preset_slots.size():
		var preset:Variant=store.profile.preset_slots[index]
		if preset==null:continue
		picker.add_item(("%d · "%[index+1] if current else "Preset: ")+preset.name)
		var last:=picker.item_count-1
		picker.set_item_metadata(last,index)
		if selected==index:picker.select(last)
	return picker

# The current source picker shares a narrow row with the ship art. A long
# valid preset keeps its distinguished slot and real popup caption without
# expanding the entire Hangar. Full selected source is available visually
# only when clipped, and always through the original accessibility/tooltip.
static func attach_fit_source_details(parent:VBoxContainer,picker:OptionButton,scale:int)->void:
	if not preload("res://rc/private_scope.gd").cyclic_active():return
	var detail:=_label(parent,"",scale)
	detail.name="FitSourceSelected";detail.add_theme_color_override("font_color",Console.MUTED)
	detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL;detail.hide()
	var refresh:=func():
		if not is_instance_valid(picker) or not is_instance_valid(detail) or picker.selected<0:return
		var caption:=picker.get_item_text(picker.selected)
		picker.accessibility_description="Selected: "+caption+". Select it again to restore its original values."
		picker.tooltip_text=picker.accessibility_description
		var arrow:=picker.get_theme_icon("arrow")
		var available:=picker.size.x-picker.get_theme_stylebox("normal").get_minimum_size().x-(arrow.get_width() if arrow!=null else 0)-picker.get_theme_constant("h_separation")
		var width:=picker.get_theme_font("font").get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,picker.get_theme_font_size("font_size")).x
		detail.text=caption
		detail.visible=int(picker.get_item_metadata(picker.selected))>=0 and width>available
	picker.item_selected.connect(func(_index:int):refresh.call_deferred())
	picker.resized.connect(refresh,CONNECT_DEFERRED)
	refresh.call_deferred()

static func source_draft(store:Node,source:int,carried:Dictionary,last:Dictionary={})->Dictionary:
	if source==-3:return last.duplicate(true)
	if source==-2:return carried.duplicate(true)
	if source==-1:return Fit.current_draft(store)
	return Fit.preset_draft(store,source)

# Stock describes the actual fitted utility, not the absence of a path.
static func utility_stock_caption(id:String)->String:
	return "Fixed steering" if id==Fit.Utility.ENGINE else "No bonus"

## Derive disabled rows from the exact launch contract; never replace the
## selected path or rewrite carried gear when a pair becomes incompatible.
static func utility_options(picker: OptionButton, store: Node, route: String, draft: Dictionary) -> void:
	var utility: String = draft.gear.utility
	var chosen := draft.get("utility_path", "Stock") as String
	var descriptors: Array = Fit.UTILITY_LABELS.get(utility, ["Unavailable", "Unavailable"])
	for i in Fit.PATHS.size():
		var path: String = Fit.PATHS[i]
		var candidate := draft.duplicate(true)
		candidate.utility_path = path
		var proof := Fit.inspect(store, route, candidate, true)
		var desc: String = utility_stock_caption(utility) if i == 0 else descriptors[i-1]
		picker.set_item_disabled(i, not proof.ok)
		picker.set_item_text(i, path + " · " + desc + ("" if proof.ok else " · unavailable"))
		picker.get_popup().set_item_tooltip(i, utility_path_help(utility, path) if proof.ok else utility_incompatibility(candidate, proof.reason))
	picker.fit_to_longest_item = false
	picker.tooltip_text = utility_path_help(utility, chosen)

## The existing picker remains the single selection signal/metadata adapter.
## The player sees direct visible choices instead of opening a dropdown.
static func attach_path_cards(picker:OptionButton,scale_percent:int)->void:
	var parent:=picker.get_parent()
	var group:=VBoxContainer.new()
	group.name=picker.name+"Cards"
	group.add_theme_constant_override("separation",4)
	parent.add_child(group)
	parent.move_child(group,picker.get_index()+1)
	var heading:=_label(group,"Specialization · A/B rank 5 preview",scale_percent)
	heading.name="SpecializationHeading"
	heading.add_theme_color_override("font_color",Console.MUTED)
	picker.hide()
	picker.focus_mode=Control.FOCUS_NONE
	for i in Fit.PATHS.size():
		var row:=HBoxContainer.new()
		row.name="Choice"+Fit.PATHS[i]
		group.add_child(row)
		var button:=Button.new()
		button.name="Select"+Fit.PATHS[i]
		button.custom_minimum_size=Vector2(76,44)*scale_percent/100.0
		button.add_theme_font_size_override("font_size",int(16*scale_percent/100.0))
		button.toggle_mode=true
		Console.ceramic_briefing_button(button,false)
		row.add_child(button)
		var detail:=_label(row,"",scale_percent)
		detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		detail.name="Effect"
		button.pressed.connect(func():
			if picker.is_item_disabled(i):return
			picker.select(i)
			picker.item_selected.emit(i))
	picker.set_meta("path_cards",group)


static func refresh_path_cards(picker:OptionButton,draft:Dictionary,utility:bool,owned:Array=[])->void:
	if not picker.has_meta("path_cards"):return
	var group:VBoxContainer=picker.get_meta("path_cards")
	var id:String=draft.gear.utility if utility else draft.gear.secondary
	var labels:Array=(Fit.UTILITY_LABELS if utility else Fit.SECONDARY_LABELS).get(id,["Unavailable","Unavailable"])
	for i in Fit.PATHS.size():
		var path:String=Fit.PATHS[i]
		var row:=group.get_node("Choice"+path)
		var button:Button=row.get_child(0)
		var label:Label=row.get_child(1)
		var candidate:=draft.duplicate(true)
		candidate["utility_path" if utility else "secondary_path"]=path
		var selected:bool=picker.selected==i
		button.set_pressed_no_signal(selected)
		button.text=path+(" ✓" if selected else "")
		button.disabled=picker.is_item_disabled(i)
		button.accessibility_name=("%s specialization: %s"%["Utility" if utility else "Secondary weapon",path])
		var caption:String=utility_stock_caption(id) if utility and i==0 else ("Standard pattern" if i==0 else labels[i-1])
		var value:String=_utility_stats(id,candidate,owned) if utility else _secondary_stats(id,path)
		var prefix:=module_label(id)+" "+path
		value=value.trim_prefix(prefix).strip_edges()
		label.text=caption+("\n"+value if not value.is_empty() else "")
		if button.disabled:
			label.text=caption+" · unavailable"
			button.tooltip_text=picker.get_popup().get_item_tooltip(i)
			if preload("res://rc/private_scope.gd").cyclic_active() and not button.tooltip_text.is_empty():label.text+="\n"+button.tooltip_text
			label.tooltip_text=button.tooltip_text
		else:
			button.tooltip_text=utility_path_help(id,path) if utility else label.text
			label.tooltip_text=button.tooltip_text
		button.accessibility_description=label.text.replace("\n",". ")+(". "+button.tooltip_text if not button.tooltip_text.is_empty() and button.tooltip_text not in label.text else "")
		label.add_theme_color_override("font_color",Console.MUTED if button.disabled else (Console.CYAN if selected else Console.TEXT))
static func refresh_comparison_disclosure(button:Button,expanded:bool)->void:
	if button==null:return
	button.text="Hide comparison" if expanded else "Compare with equipped"
	button.accessibility_name="Equipment comparison"
	button.accessibility_description="Expanded. Hide comparison." if expanded else "Collapsed. Show comparison."

static func module_label(id: String) -> String:
	return Fit.Utility.LABELS.get(id, id.replace("_", " ").capitalize())

static func utility_incompatibility(draft: Dictionary, fallback: String) -> String:
	# Translate only the authoritative first denial. Do not mask an
	# unavailable fit or appearance with a later compatibility warning.
	match fallback:
		"Focus Lens cannot alter Threadbeam's actual ray":
			return "Focus Lens changes projectile spread. It cannot change Threadbeam’s ray."
		"Vector Lens cannot steer Threadbeam's actual ray":
			return "Vector Lens steers projectiles. It cannot change Threadbeam’s ray."
		"Induction admits only stock Burst, Rack, Rail or Signal Dart, never their ranked streams":
			return "Induction Coil needs Stock Missile Burst, Warden Rack, Rail Capacitor or Signal Dart."
		"Shield Carrier A opens a fourth slot; rejected. Retrieval B retains the cap of three.":
			return "Choose B for easier shield pickup collection. Shield capacity stays at three."
		"This utility has no admitted Core role for that path. Select its candidate A/B or a compatible stock utility.":
			if draft.utility_path=="Stock" and draft.gear.utility==Fit.Utility.SHIELD:
				return "Choose B for easier shield pickup collection. Shield capacity stays at three."
			if draft.utility_path=="Stock" and draft.gear.utility in Fit.UTILITY_PATHS:
				return "Choose A or B to use " + module_label(draft.gear.utility) + " in Core."
	return fallback

static func utility_path_help(id: String, path: String) -> String:
	if path == "Stock":
		return "Fixed 25% faster steering; no rank specialization." if id==Fit.Utility.ENGINE else "Neutral fit. No utility bonus; shields come from pickups."
	var first := path == "A"
	match id:
		Fit.Utility.RIG: return "Reach weapon upgrades from farther away." if first else "Reach ammo and score pickups from farther away."
		Fit.Utility.ENGINE: return "Faster steering even while firing." if first else "Faster transit after firing recovery; slower steering during fire."
		Fit.Utility.Focus.ID: return "Tighten your projectile spread." if first else "Widen projectile spread as the utility ranks up."
		Fit.Utility.Vector.ID: return "Bias projectiles with your sideways motion." if first else "Bias projectiles against your motion at higher utility ranks."
		Fit.Utility.SHIELD: return "Collect shield pickups from farther away. No extra slot."
		Fit.Utility.Induction.ID:
			if preload("res://rc/private_scope.gd").cyclic_active():return "At higher utility ranks, fast Stock shots have a shorter travel cap than B." if first else "At higher utility ranks, slower Stock shots have a longer travel cap than A."
			return "Compatible stock secondary shots fly faster but lose reach at higher ranks." if first else "Compatible stock secondary shots gain reach but slow down at higher ranks."
		Fit.Utility.FLUX: return "Weapon upgrades fall more slowly as the utility ranks up." if first else "Weapon upgrades fall faster at higher ranks."
		Fit.Utility.SUPPLY: return "Secondary ammo falls more slowly." if first else "Secondary ammo falls faster and gains pickup reach as the utility ranks up."
	return "No Core utility effect."

## Compare the same representative volley at the selected preview tier.
## Do not convert a single volley into DPS, or promise a live entry tier.
static func compare_at_rank(equipped: Dictionary, draft: Dictionary, rank: int, owned:Array=[]) -> String:
	var old: Dictionary = equipped.gear
	var new: Dictionary = draft.gear
	var old_model := Preview.TierVisual.describe(old.primary, rank)
	var new_model := old_model if old.primary == new.primary else Preview.TierVisual.describe(new.primary, rank)
	var a := _primary_stats_from_model(old_model)
	var b := _primary_stats_from_model(new_model)
	var stock_a := _secondary_stock(old.secondary)
	var stock_b := _secondary_stock(new.secondary)
	if preload("res://rc/private_scope.gd").cyclic_active():
		# Group by slot and name both sides when they differ; a shared value
		# is shown once. Keep the exact authored sample/stats, not a DPS claim.
		var current_rows:Array[String]=["Primary · preview tier %d"%rank]
		if old.primary==new.primary:
			current_rows.append("Equipped = Selected: %s · %s"%[module_label(old.primary),a])
			current_rows.append("Shared sample: "+_representative_detail(old_model))
		else:
			current_rows.append("Equipped: %s · %s"%[module_label(old.primary),a])
			current_rows.append("Equipped sample: "+_representative_detail(old_model))
			current_rows.append("Selected: %s · %s"%[module_label(new.primary),b])
			current_rows.append("Selected sample: "+_representative_detail(new_model))
		current_rows.append("")
		current_rows.append("Secondary · Stock or rank 5 preview")
		var secondary_a:=" %s · %d charge%s"%[_secondary_stats(old.secondary,equipped.get("secondary_path","Stock")),stock_a,"" if stock_a==1 else "s"]
		var secondary_b:=" %s · %d charge%s"%[_secondary_stats(new.secondary,draft.get("secondary_path","Stock")),stock_b,"" if stock_b==1 else "s"]
		_append_comparison_pair(current_rows,secondary_a,secondary_b)
		current_rows.append("")
		current_rows.append("Utility · Stock or rank 5 preview")
		_append_comparison_pair(current_rows," "+_utility_stats(old.utility,equipped,owned)," "+_utility_stats(new.utility,draft,owned))
		return "\n".join(current_rows)
	var rows: Array[String] = [
		"Equipped → Selected · preview tier %d" % rank,
		"%s → %s" % [module_label(old.primary), module_label(new.primary)],
		"Pattern: %s → %s" % [a, b],
		"Secondary stock: %d → %d" % [stock_a,stock_b],
		"Path stats · Stock or rank 5 preview",
		"%s → %s" % [_secondary_stats(old.secondary,equipped.get("secondary_path","Stock")), _secondary_stats(new.secondary,draft.get("secondary_path","Stock"))],
		"Utility: %s → %s" % [_utility_stats(old.utility,equipped,owned),_utility_stats(new.utility,draft,owned)]]
	return "\n".join(rows)


static func _append_comparison_pair(rows:Array[String],equipped:String,selected:String)->void:
	if equipped==selected:
		rows.append("Equipped = Selected:"+equipped)
	else:
		rows.append("Equipped:"+equipped)
		rows.append("Selected:"+selected)


# Display the same authored sample shown in the schematic. It is not the
# next live volley: fitting modifiers, target, cadence and damage may vary.
static func representative_detail(id: String, rank: int) -> String:
	return _representative_detail(Preview.TierVisual.describe(id, rank))


static func _representative_detail(model: Dictionary) -> String:
	if model.has("beam"):
		var beam: Dictionary = model.beam
		if beam.is_empty(): return "Base beam"
		var parts: Array[String] = ["%.3fs ramp" % float(beam.ramp),
			"±%.0f° lock" % rad_to_deg(acos(clampf(float(beam.aim_cos), -1.0, 1.0)))]
		if int(beam.reach_delta) > 0: parts.append("+%dpx reach" % int(beam.reach_delta))
		if float(beam.hold_bonus) > 1.0: parts.append("+%.0f%% held" % (100.0 * (float(beam.hold_bonus) - 1.0)))
		if float(beam.grace) > 0.0: parts.append("%dms reacquire" % roundi(float(beam.grace) * 1000.0))
		return " · ".join(parts)
	var events: Array = model.events
	if events.is_empty(): return "Unavailable"
	var min_angle: float = rad_to_deg(float(events[0].angle))
	var max_angle := min_angle
	var min_offset: float = float(events[0].offset)
	var max_offset := min_offset
	var last := 0.0
	for event in events:
		var angle := rad_to_deg(float(event.angle))
		var offset := float(event.offset)
		min_angle = minf(min_angle, angle); max_angle = maxf(max_angle, angle)
		min_offset = minf(min_offset, offset); max_offset = maxf(max_offset, offset)
		last = maxf(last, float(event.delay))
	var heading := "%+.1f° to %+.1f°" % [min_angle, max_angle]
	if is_equal_approx(min_angle, max_angle):
		heading = "Straight" if is_zero_approx(min_angle) else "%+.1f° heading" % min_angle
	var timing := "Immediate" if is_zero_approx(last) else "last +%dms" % roundi(last * 1000.0)
	return "%s · %.0fpx lane span · %s" % [heading, max_offset - min_offset, timing]

static func _secondary_stats(id:String,path:String)->String:
	var model:=SecondaryArt.preview(id,path,1 if path=="Stock" else 5)
	var value:String=module_label(id)+" "+path
	var f:Dictionary=model.get("firing",{})
	match id:
		"missile_burst":
			if not model.is_empty():
				value+=" (±%d°, %dpx/s center)"%[int(model.rows[2].angle),int(model.rows[1].speed)]
				if preload("res://rc/private_scope.gd").cyclic_active():value+=" · %dpx/s outer"%int(model.rows[0].speed)
		"sweep_disc":
			value+=" (%dpx reach)"%int(model.get("reach",0))
			if preload("res://rc/private_scope.gd").cyclic_active():value+=" · %dpx/s travel"%int(model.get("speed",0))
		"warden_missile_rack":
			if preload("res://rc/private_scope.gd").cyclic_active():
				var delay:=float(f.get("guidance_delay",0))
				var turn:=float(f.get("turn_rate",INF))
				value+=" (±%d° lock, %s) · %dpx/s · %s"%[int(f.get("half_angle",0)),"immediate guidance" if is_zero_approx(delay) else "%.2fs guidance delay"%delay,int(f.get("speed",0)),"uncapped turn" if is_inf(turn) else "%d°/s turn cap"%roundi(rad_to_deg(turn))]
			else:value+=" (±%d° lock, %.2fs guidance)"%[int(f.get("half_angle",0)),float(f.get("guidance_delay",0))]
		"relay_pod":
			value+=" (%dpx ahead, %.2fs delay)"%[int(f.get("anchor",0)),float(f.get("delay",0))]
			if preload("res://rc/private_scope.gd").cyclic_active():value+=" · ±%.1f° fan"%rad_to_deg(float(f.get("spread",0)))
		"rail_capacitor":
			value+=" (%dpx/s, %.2fs delay)"%[int(f.get("speed",0)),float(f.get("lead",0))]
			if preload("res://rc/private_scope.gd").cyclic_active() and float(f.get("lead",0))>0.0:value+=" · position and aim fixed on press"
		"interceptor_pod":
			value+=(" (%dpx, ±%d°, up to %d bolts)" if preload("res://rc/private_scope.gd").cyclic_active() else " (%dpx, ±%d°, %d bolts)")%[int(f.get("range",0)),roundi(rad_to_deg(float(f.get("half_angle",0)))),int(f.get("cap",0))]
		"signal_dart":
			value+=" (%.1fs mark, %dpx/s)"%[float(f.get("mark_seconds",0)),int(f.get("speed",0))]
			if preload("res://rc/private_scope.gd").cyclic_active():value+=" · %d impact damage · +%d next eligible primary hit"%[int(f.get("on_launch_damage",0)),int(f.get("max_bonus",0))]
		"anchor_shot":
			value+=" (%dpx ahead, %.2fs arm)"%[int(f.get("distance",0)),float(f.get("arm",0))]
			if preload("res://rc/private_scope.gd").cyclic_active():
				value+=" · %.2fs active · %s%dpx line"%[float(f.get("active",0)),"up to " if f.get("bounded",false) else "",int(2.0*float(f.get("half_length",0)))]
	return value

static func _utility_stats(id:String,draft:Dictionary,owned:Array=[])->String:
	var path:String=draft.get("utility_path","Stock")
	var label:=module_label(id)+" "+path
	if path not in Fit.UTILITY_PATHS.get(id,[]):return label+" (unavailable)"
	if path=="Stock":return label+" (%d%% steering)"%roundi(Fit.Utility.ENGINE_A[0]*100) if id==Fit.Utility.ENGINE else label
	if id in [Fit.Utility.Focus.ID,Fit.Utility.Vector.ID] and draft.gear.primary=="threadbeam":return label+" (incompatible)"
	if id==Fit.Utility.Induction.ID and (draft.get("secondary_path","Stock")!="Stock" or not Fit.Utility.Induction.supports(draft.gear.secondary)):return label+" (incompatible)"
	match id:
		Fit.Utility.ENGINE:
			var transit:float=Fit.Utility.ENGINE_A[4] if path=="A" else Fit.Utility.ENGINE_B[4]
			var firing:float=Fit.Utility.ENGINE_A[4] if path=="A" else Fit.Utility.ENGINE_B_FIRING[4]
			label+=" (%d%% transit, %d%% firing)"%[roundi(transit*100),roundi(firing*100)]
		Fit.Utility.RIG:
			label+=" (+%dpx weapon, +%dpx ammo/score)"%([Fit.Utility.REACH[4],2] if path=="A" else [2,Fit.Utility.REACH[4]])
			if path=="A":label+= " · weapon fall %dpx/s"%int(Fit.Utility.FLUX_A[4]) if Fit.Utility.FLUX in owned else " · Flux upgrade recoverable"
			else:label+= " · ammo fall %dpx/s"%int(Fit.Utility.SUPPLY_B[4]) if Fit.Utility.SUPPLY in owned else " · Supply upgrade recoverable"
		Fit.Utility.Focus.ID:
			label+=(" (%d%% pattern-width factor)" if preload("res://rc/private_scope.gd").cyclic_active() else " (%d%% pattern width)")%roundi(Fit.Utility.Focus.width(5,path)*100)
		Fit.Utility.Vector.ID:label+=" (%+.0f° heading at right steering)"%rad_to_deg(Fit.Utility.Vector.bias(5,path,1.0))
		Fit.Utility.SHIELD:label+=" (+%dpx shield reach)"%Fit.Utility.SHIELD_REACH_B[4]
		Fit.Utility.Induction.ID:
			var t:=Fit.Utility.Induction.snapshot(draft.gear.secondary,5,path)
			label+=(" (%dpx/s, %dpx travel cap)" if preload("res://rc/private_scope.gd").cyclic_active() else " (%dpx/s, %dpx reach)")%[int(t.speed),int(t.range)]
		Fit.Utility.FLUX:label+=" (%dpx/s weapon pickup)"%int((Fit.Utility.FLUX_A if path=="A" else Fit.Utility.FLUX_B)[4])
		Fit.Utility.SUPPLY:label+=" (%dpx/s ammo pickup)"%int((Fit.Utility.SUPPLY_A if path=="A" else Fit.Utility.SUPPLY_B)[4])
	return label


static func _primary_stats(id: String, rank: int) -> String:
	return _primary_stats_from_model(Preview.TierVisual.describe(id,rank))


static func _primary_stats_from_model(model: Dictionary) -> String:
	if model.has("beam"):
		return "tracking beam"
	var events: Array = model.events
	if events.is_empty(): return "unavailable"
	var delayed := 0
	var forks := 0
	for event in events:
		delayed += int(float(event.delay) > 0.0)
		forks += int(float(event.split) >= 0.0)
	var label := "%d shot%s" % [events.size(), "" if events.size()==1 else "s"]
	if delayed: label += ", %d delayed" % delayed
	if forks: label += ", %d split" % forks
	return label

static func _secondary_stock(id: String) -> int:
	return 1 if id in ["sweep_disc", "warden_missile_rack", "rail_capacitor", "interceptor_pod"] else 2

static func short_secondary_help(id: String) -> String:
	match id:
		"missile_burst": return "Three missiles in a fan."
		"sweep_disc": return "A disc cuts out and swings back."
		"warden_missile_rack": return "A missile locks onto one visible target."
		"relay_pod": return "Deploys ahead, then fires three pulses."
		"rail_capacitor": return "Pierces one ordinary enemy, stops on bosses."
		"interceptor_pod": return "Clears nearby bolts in front of you."
		"signal_dart": return "Marks one enemy or boss part for one eligible primary follow-up. Dart deals no damage." if preload("res://rc/private_scope.gd").cyclic_active() else "Marks a target for a follow-up primary hit."
		"anchor_shot": return "An armed line catches the first enemy crossing."
	return "Unavailable."
