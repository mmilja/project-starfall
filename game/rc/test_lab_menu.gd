extends CanvasLayer
const Lab := preload("res://rc/test_lab.gd")
const Fit := preload("res://profile/core_fit_contract.gd")
const Normal := preload("res://profile/normal_campaign_session.gd")
const EncounterLab:=preload("res://rc/encounter_lab.gd")
const ThemeRC := preload("res://rc/console_theme.gd")
const Scope := preload("res://rc/private_scope.gd")
const FitView := preload("res://rc/campaign_fit_view.gd")
var store: Node
var mode: OptionButton
var sector: OptionButton
var rank: SpinBox
var calibration:CheckButton
var boss: CheckButton
var boss_hint:Label
var isolate:CheckButton
var seed_text:LineEdit
var packet:OptionButton
var packet_controls:VBoxContainer
var packet_hint:Label
var load_packets:Button
var packet_preview:Dictionary={}
var _packet_preview_key:Array=[]
var _packet_load_pending:=false
var _packet_load_generation:=0
var _launch_pending:=false
const ORDINARY_DRAFT_META:=&"starfall_lab_ordinary_menu_draft"
const RETURN_FOCUS_META:=&"starfall_lab_return_launch_focus"
const PACKET_CACHE_META:=&"starfall_lab_packet_preview_cache"
const PACKET_CACHE_LIMIT:=4
var pickers := {}
var gear_effects:Dictionary={}
var path_effects:Dictionary={}
var path_buttons:Dictionary={}
var _path_validity_key:Array=[]
var _loaner_copy_key:Array=[]
var status: Label
var launch: Button
var page: VBoxContainer

func _ready() -> void:
	store = get_node("/root/PrivateCoreBoot").lab_store()
	if store == null:
		get_tree().quit(2)
		return
	var base := ColorRect.new();base.color=Color("08131f");add_child(base);base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ThemeRC.backdrop(base,Scope.cyclic_active())
	var frame := VBoxContainer.new()
	frame.add_theme_constant_override("separation", 10)
	base.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = 28
	frame.offset_top = 20
	frame.offset_right = -28
	frame.offset_bottom = -20
	var scale: int = get_node("/root/LocalProfile").profile.settings.get("UI scale",100)
	ThemeRC.apply(frame, scale,Scope.cyclic_active())
	var title := Label.new()
	title.name="LabTitle"
	title.text = "Test Lab" if Scope.cyclic_active() else "TEST LAB"
	title.add_theme_font_size_override("font_size", roundi(28 * scale / 100.0))
	title.add_theme_color_override("font_color", _lab_copy_color(ThemeRC.CYAN))
	frame.add_child(title)
	var badge := Label.new()
	badge.name="LabPracticeBadge"
	badge.text = "Practice · no progress or records" if Scope.cyclic_active() else "Practice only · no campaign progress or records"
	badge.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	badge.add_theme_color_override("font_color", _lab_copy_color(ThemeRC.MUTED))
	frame.add_child(badge)
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.add_child(scroll)
	page = VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 8)
	scroll.add_child(page)
	_section("Encounter", "lab", scale)
	mode = _choice("Mode",Lab.MENU_MODES)
	sector = _choice("Sector",Normal.CHAIN)
	calibration=CheckButton.new();calibration.text=_calibration_name()+" calibrated encounters";calibration.button_pressed=Lab.selected_calibration() in [19,20];page.add_child(calibration)
	if Scope.cyclic_active():
		calibration.text="Calibrated encounters" if Lab.selected_calibration()==20 else "Calibrated "+_calibration_name()
		calibration.tooltip_text=_calibration_name()+" calibrated encounters · full warnings · practice only."
		calibration.accessibility_name=calibration.text
		calibration.accessibility_description=calibration.tooltip_text
	boss = CheckButton.new();boss.text="Boss only";page.add_child(boss)
	if Scope.cyclic_active():
		boss_hint=Label.new();boss_hint.name="LabBossHint";boss_hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;boss_hint.add_theme_color_override("font_color",_lab_copy_color(ThemeRC.MUTED));page.add_child(boss_hint)
	isolate=CheckButton.new();isolate.text="Isolated encounter";page.add_child(isolate)
	packet_controls=VBoxContainer.new();packet_controls.add_theme_constant_override("separation",6);page.add_child(packet_controls)
	var seed_label:=Label.new();seed_label.text="Repeatable seed (1–%d)"%EncounterLab.MAX_SEED;seed_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;packet_controls.add_child(seed_label)
	var seed_row:=HFlowContainer.new();packet_controls.add_child(seed_row)
	seed_text=LineEdit.new();seed_text.text="1";seed_text.max_length=str(EncounterLab.MAX_SEED).length()+(1 if Scope.cyclic_active() else 0);seed_text.custom_minimum_size.x=125;seed_text.size_flags_horizontal=Control.SIZE_EXPAND_FILL;seed_row.add_child(seed_text)
	load_packets=Button.new();load_packets.text="Load encounters" if Scope.cyclic_active() else "Load packets";ThemeRC.action(load_packets,scale,"secondary","restart",Scope.cyclic_active());seed_row.add_child(load_packets)
	if Scope.cyclic_active():
		# Reserve both captions up front, avoiding a clipped or shifting row.
		ThemeRC.require_full_caption(load_packets,"Preparing encounters…")
	packet=OptionButton.new();packet.fit_to_longest_item=false;packet_controls.add_child(packet)
	if Scope.cyclic_active():packet.get_popup().add_theme_font_size_override("font_size",roundi(18*scale/100.0))
	packet_hint=Label.new();packet_hint.name="LabPacketHint";packet_hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;packet_hint.add_theme_color_override("font_color",_lab_copy_color(ThemeRC.MUTED));packet_controls.add_child(packet_hint)
	packet_controls.hide()
	_section("Entry weapon tier", "rank", scale)
	rank=preload("res://ui/menu_rank_spin_box.gd").new() if Scope.cyclic_active() else SpinBox.new();rank.min_value=1;rank.max_value=Lab.current_rank_cap(mode.get_selected_metadata());rank.value=3;rank.step=1;page.add_child(rank)
	_section("Loaner equipment", "hangar", scale)
	for slot in ["primary","secondary","utility"]:
		pickers[slot] = _choice(slot.capitalize(),Fit.Modules.active_slot(slot))
		if Scope.cyclic_active():gear_effects[slot]=_effect_label("LoanerEffect"+slot.capitalize())
	pickers.secondary_path = _choice("Secondary path",Fit.PATHS)
	if Scope.cyclic_active():
		_add_path_buttons("secondary",pickers.secondary_path,scale)
		path_effects.secondary=_effect_label("LoanerSecondaryPathEffect")
	pickers.utility_path = _choice("Utility path",Fit.PATHS)
	if Scope.cyclic_active():
		_add_path_buttons("utility",pickers.utility_path,scale)
		path_effects.utility=_effect_label("LoanerUtilityPathEffect")
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_color_override("font_color", ThemeRC.AMBER)
	frame.add_child(status)
	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 8)
	frame.add_child(actions)
	launch = Button.new()
	launch.text = "Launch test"
	ThemeRC.action(launch, scale, "primary", "forward",Scope.cyclic_active())
	actions.add_child(launch)
	launch.pressed.connect(_request_launch if Scope.cyclic_active() else _launch)
	var back := Button.new()
	back.text = "Back to Extras"
	ThemeRC.action(back, scale, "back", "back",Scope.cyclic_active())
	actions.add_child(back)
	actions.move_child(back, 0)
	launch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if Scope.cyclic_active():
		rank.accessibility_name="Entry weapon tier"
		seed_text.accessibility_name="Repeatable encounter seed"
		seed_text.accessibility_description="Whole number from 1 to %d."%EncounterLab.MAX_SEED
		packet.accessibility_name="Encounter"
		load_packets.accessibility_name="Load encounters"
		launch.accessibility_name="Launch test"
		status.accessibility_name="Test readiness"
		# Ellipsis removes the text from minimum-size calculation. Both actual
		# actions must reserve their captions; the flow can wrap at large scales.
		back.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		ThemeRC.require_full_caption(back)
		ThemeRC.require_full_caption(launch,"Preparing test…")
	back.pressed.connect(func():get_node("/root/PrivateCoreBoot").return_to_extras())
	mode.item_selected.connect(func(_i):_mode_changed())
	calibration.toggled.connect(func(_enabled):_mode_changed())
	sector.item_selected.connect(func(_i):_selection_changed())
	isolate.toggled.connect(func(enabled):
		if enabled:boss.set_pressed_no_signal(false)
		_refresh_boss_hint()
		packet_controls.visible=enabled
		_selection_changed()
		# Expanding the current isolated encounter setup must expose the
		# actual seed/load row, not just toggle it below the scroll viewport.
		if enabled and Scope.cyclic_active() and isolate.has_focus():
			_reveal_packet_control(load_packets,_packet_load_generation,isolate))
	boss.toggled.connect(func(enabled):
		if enabled:
			isolate.set_pressed_no_signal(false);packet_controls.hide()
			if Scope.cyclic_active():_invalidate_packet_preview()
		_refresh_boss_hint()
		_refresh())
	seed_text.text_changed.connect(func(_value):
		_invalidate_packet_preview()
		_refresh())
	seed_text.text_submitted.connect(func(_value):_request_packets() if Scope.cyclic_active() else _load_packets())
	load_packets.pressed.connect(_request_packets if Scope.cyclic_active() else _load_packets)
	packet.item_selected.connect(func(_i):_refresh())
	for picker in pickers.values():picker.item_selected.connect(func(_i):_refresh())
	if Scope.cyclic_active() and not store.has_meta("starfall_encounter_lab_options"):_restore_ordinary()
	else:_restore_isolated()
	_mode_changed()
	# Only a successfully admitted Lab sortie grants one return-focus hint.
	# Fresh Extras entry (including previously selected settings) stays Mode.
	if Scope.cyclic_active() and store.has_meta(RETURN_FOCUS_META):
		store.remove_meta(RETURN_FOCUS_META)
		get_node("/root/Access").require_fresh_confirm()
		(launch if not launch.disabled else mode).grab_focus()
	else:mode.grab_focus()

func _input(event:InputEvent)->void:
	if not Scope.cyclic_active() or not event.is_pressed() or event.is_echo():return
	var cancel:=event.is_action("ui_cancel")
	var pause:=event.is_action("drill_pause")
	if not cancel and not pause:return
	# Same menu-cancel ownership contract as the current Hangars. A flight
	# Pause remap must not steal real keyboard/pointer, editor or scroll input.
	if pause and not cancel:
		var menu_input:=preload("res://ui/menu_input.gd")
		if menu_input.owns_navigation_key(self,event) or menu_input.owns_left_pointer(self,event):return
		if event is InputEventKey:
			var focused:=get_viewport().gui_get_focus_owner()
			if event.is_action("ui_accept") and ((_launch_pending and focused==launch) or (_packet_load_pending and focused==load_packets)):
				get_viewport().set_input_as_handled()
				return
			if focused is LineEdit and focused.editable and is_ancestor_of(focused):return
			if event.is_action("ui_accept") and focused is BaseButton and not focused.disabled and focused.is_visible_in_tree() and is_ancestor_of(focused):return
		if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var scroll:=page.get_parent() as ScrollContainer
			if scroll!=null and scroll.is_visible_in_tree():
				var local:=scroll.make_input_local(event) as InputEventMouseButton
				var bar:=scroll.get_v_scroll_bar()
				if bar.max_value>bar.page+1.0 and Rect2(Vector2.ZERO,scroll.size).has_point(local.position):return
	# Preserve native popup cancellation before leaving the Lab.
	for picker in page.find_children("*","OptionButton",true,false):
		if picker.get_popup().visible:return
	get_viewport().set_input_as_handled()
	get_node("/root/PrivateCoreBoot").return_to_extras()


func _lab_copy_color(normal:Color)->Color:
	return Color.WHITE if Scope.cyclic_active() and get_node("/root/LocalProfile").profile.settings.get("High contrast",false) else normal

func _section(text:String,glyph:String,scale:int)->void:
	if not Scope.cyclic_active():_label(text);return
	var row:=HBoxContainer.new();row.add_theme_constant_override("separation",8);page.add_child(row)
	var icon:=TextureRect.new();icon.texture=ThemeRC.glyph(glyph);icon.custom_minimum_size=Vector2.ONE*roundi(20*scale/100.0);icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;icon.mouse_filter=Control.MOUSE_FILTER_IGNORE;row.add_child(icon)
	var label:=Label.new();label.name="LabSection"+glyph.to_pascal_case();label.text=text;label.add_theme_color_override("font_color",_lab_copy_color(ThemeRC.CYAN));label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;label.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(label)

func _label(text:String) -> void:
	var label:=Label.new();label.text=text;label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;page.add_child(label)

func _effect_label(node_name:String)->Label:
	var label:=Label.new()
	label.name=node_name
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	label.add_theme_color_override("font_color",Color.WHITE if get_node("/root/LocalProfile").profile.settings.get("High contrast",false) else ThemeRC.MUTED)
	page.add_child(label)
	return label

func _choice(title:String, ids:Array) -> OptionButton:
	_label(title)
	var picker:=OptionButton.new();picker.fit_to_longest_item=false
	var gear_choice:=Scope.cyclic_active() and title in ["Primary","Secondary","Utility"]
	if Scope.cyclic_active():
		picker.accessibility_name=title
		var scale:int=get_node("/root/LocalProfile").profile.settings.get("UI scale",100)
		picker.get_popup().add_theme_font_size_override("font_size",roundi(18*scale/100.0))
		if gear_choice:
			var width:=roundi(24*scale/100.0)
			picker.add_theme_constant_override("icon_max_width",width)
			picker.get_popup().add_theme_constant_override("icon_max_width",width)
	for id in ids:
		var label_text := String(id) if ids == Lab.MENU_MODES else String(id).capitalize()
		if Scope.cyclic_active():
			if ids == Normal.CHAIN:label_text=store.catalog.sectors[id].display_name
			elif gear_choice:label_text=FitView.module_label(id)
		if gear_choice:
			picker.add_icon_item(FitView._equipment_icon(id),label_text)
			picker.get_popup().set_item_tooltip(picker.item_count-1,Fit.Modules.EFFECTS.get(id,""))
		else:picker.add_item(label_text)
		picker.set_item_metadata(picker.item_count-1,id)
	page.add_child(picker)
	return picker

# The original path picker remains the single metadata/signal adapter.
# Present three short direct choices instead of another popup and keep a
# single selected-effect line, using the existing equipment catalog copy.
func _add_path_buttons(slot:String,picker:OptionButton,scale:int)->void:
	var row:=HFlowContainer.new()
	row.name="Lab"+slot.capitalize()+"PathChoices"
	row.add_theme_constant_override("h_separation",6)
	row.add_theme_constant_override("v_separation",6)
	page.add_child(row)
	picker.hide()
	picker.focus_mode=Control.FOCUS_NONE
	var buttons:Array[Button]=[]
	for i in Fit.PATHS.size():
		var path:String=Fit.PATHS[i]
		var button:=Button.new()
		button.name="Lab"+slot.capitalize()+"Path"+path
		button.text=path
		button.toggle_mode=true
		ThemeRC.action(button,scale,"secondary","",true)
		button.alignment=HORIZONTAL_ALIGNMENT_CENTER
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(button)
		ThemeRC.require_full_caption(button,path+" ✓")
		button.accessibility_name=("%s path %s"%["Secondary weapon" if slot=="secondary" else "Utility",path])
		button.pressed.connect(func():
			if button.disabled:return
			picker.select(i)
			picker.item_selected.emit(i))
		buttons.append(button)
	path_buttons[slot]=buttons

func _refresh_path_buttons(next:Dictionary)->void:
	var route:String=sector.get_selected_metadata()
	var key:=[route,next.gear.duplicate(),next.secondary_path,next.utility_path]
	var changed:=key!=_path_validity_key
	_path_validity_key=key
	for slot in ["secondary","utility"]:
		var picker:OptionButton=pickers[slot+"_path"]
		var buttons:Array=path_buttons[slot]
		for i in Fit.PATHS.size():
			var path:String=Fit.PATHS[i]
			var button:Button=buttons[i]
			var selected:=picker.selected==i
			button.set_pressed_no_signal(selected)
			button.text=path+(" ✓" if selected else "")
			if changed:
				var available:=true
				var help:=picker.get_popup().get_item_tooltip(i)
				if slot=="utility":
					var candidate:=next.duplicate(true)
					candidate.utility_path=path
					var proof:=Fit.inspect(store,route,candidate,true)
					available=proof.ok
					if not available:help=FitView.utility_incompatibility(candidate,proof.reason)
				button.disabled=not available
				button.tooltip_text=help
				button.accessibility_description=("Unavailable. " if not available else "")+help
				if slot=="utility" and selected:
					path_effects[slot].text=button.accessibility_description
					picker.accessibility_description=button.accessibility_description
					picker.tooltip_text=button.accessibility_description

func _refresh_boss_hint()->void:
	if not Scope.cyclic_active():return
	var selected:String=mode.get_selected_metadata()
	if calibration.button_pressed and selected==Lab.STRESS_MODE:
		boss.tooltip_text="Boss only needs calibration off and a mode other than Bullet Hell ×2."
	elif calibration.button_pressed:
		boss.tooltip_text="Turn off calibrated encounters to practice only the boss."
	elif selected==Lab.STRESS_MODE:
		boss.tooltip_text="Boss-only practice is unavailable in the experimental pressure test."
	elif selected=="Bullet Hell":
		boss.tooltip_text="Uses the Normal boss fixture, without full-sector Bullet Hell pressure."
	elif selected=="Expert Bullet Hell":
		boss.tooltip_text="Uses the Expert boss fixture, without full-sector Bullet Hell pressure."
	else:boss.tooltip_text="Practice the sector boss without earlier waves."
	boss_hint.text=boss.tooltip_text
	boss_hint.visible=boss.disabled or (boss.button_pressed and selected in ["Bullet Hell","Expert Bullet Hell"])
	boss.accessibility_description=boss.tooltip_text

func _mode_changed() -> void:
	var selected:String=mode.get_selected_metadata()
	boss.disabled=selected==Lab.STRESS_MODE or calibration.button_pressed
	if boss.disabled:boss.set_pressed_no_signal(false)
	_refresh_boss_hint()
	rank.max_value=Lab.current_rank_cap(selected)
	if Scope.cyclic_active():
		# This is the real practice entry tier, not the Hangar artwork preview.
		var help:="Choose tier 1–%d at test entry. Practice only; this does not change campaign gear."%int(rank.max_value)
		rank.accessibility_description=help
		rank.tooltip_text=help
		var editor:=rank.get_line_edit()
		editor.accessibility_name=rank.accessibility_name
		editor.accessibility_description=help
		editor.tooltip_text=help
	sector.disabled=false
	_selection_changed()

func _selection_changed()->void:
	if Scope.cyclic_active():
		# Selecting a route/mode must be cheap. The explicit Load action
		# already communicates the exact source-preparation boundary.
		if not isolate.button_pressed or _packet_preview_key!=_preview_key():_invalidate_packet_preview()
		_refresh()
	elif isolate.button_pressed:_load_packets()
	else:_refresh()

func _invalidate_packet_preview()->void:
	_packet_load_generation+=1
	_packet_load_pending=false
	if Scope.cyclic_active() and is_instance_valid(load_packets):
		load_packets.disabled=false;load_packets.text="Load encounters"
	packet_preview={};_packet_preview_key=[];packet.clear()

# Let container layout settle before revealing an explicit action's next
# step. A seed/mode change, collapsed section or newly focused control
# invalidates the request. This never changes the preview or its selection.
func _reveal_packet_control(target:Control,generation:int,origin:Control)->void:
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree() or generation!=_packet_load_generation or not isolate.button_pressed:return
	if not is_instance_valid(origin) or not origin.has_focus() or not is_instance_valid(target) or not target.is_visible_in_tree():return
	var scroll:=page.get_parent() as ScrollContainer
	if scroll!=null and scroll.is_ancestor_of(target):scroll.ensure_control_visible(target)

func _request_packets()->void:
	if not isolate.button_pressed or _packet_load_pending or (Scope.cyclic_active() and not _seed_valid()):return
	var requested:=_preview_key()
	var origin:=get_viewport().gui_get_focus_owner()
	if requested==_packet_preview_key and not packet_preview.is_empty() and packet.item_count>0:
		_refresh()
		if Scope.cyclic_active() and origin in [load_packets,seed_text]:_reveal_packet_control(packet_hint,_packet_load_generation,origin)
		return
	_packet_load_generation+=1
	var generation:=_packet_load_generation
	_packet_load_pending=true
	load_packets.text="Preparing encounters…";load_packets.disabled=true
	_refresh()
	# Show the acknowledgement before the existing synchronous source proof.
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree() or generation!=_packet_load_generation or not isolate.button_pressed or requested!=_preview_key():return
	_packet_load_pending=false
	load_packets.text="Load encounters" if Scope.cyclic_active() else "Load packets";load_packets.disabled=false
	_load_packets()
	# Show the authentic loaded selector and its repeatability hint after
	# explicit preparation. Preserve the seed/button focus and fixed actions.
	if Scope.cyclic_active() and not packet.disabled and origin in [load_packets,seed_text]:
		_reveal_packet_control(packet_hint,generation,origin)

func _calibration_name()->String:
	match Lab.selected_calibration():
		20:return "L42 (finite comparison)"
		19:return "L41"
		_:return "L37"

func _pressure_revision()->int:
	return Lab.selected_calibration() if calibration.button_pressed else 0

func _seed_number()->int:
	return int(seed_text.text) if seed_text.text.is_valid_int() else 0

func _seed_valid()->bool:
	return (not Scope.cyclic_active() or seed_text.text.length()<=str(EncounterLab.MAX_SEED).length()) and seed_text.text.is_valid_int() and _seed_number()>=1 and _seed_number()<=EncounterLab.MAX_SEED

func _preview_key()->Array:
	return [mode.get_selected_metadata(),sector.get_selected_metadata(),_seed_number(),_pressure_revision()]


# Only the player-facing label changes; selection and exact repeat use
# the unmodified wave/variant metadata from EncounterLab.
static func _packet_display_label(row:Dictionary)->String:
	var wave:=String(row.wave).replace("_"," ").strip_edges()
	var variant:=String(row.variant).replace("_"," ").strip_edges()
	if variant.is_empty() or variant.to_lower()==wave.to_lower():return wave.capitalize()
	return "%s · %s"%[wave.capitalize(),variant.capitalize()]


func _load_packets()->void:
	var key:=_preview_key()
	if isolate.button_pressed and key==_packet_preview_key and not packet_preview.is_empty() and packet.item_count>0:
		_refresh()
		return
	var prior:StringName=packet.get_selected_metadata().wave if packet.selected>=0 else &""
	packet.clear();packet_preview={};_packet_preview_key=[]
	if isolate.button_pressed:
		# Store only disposable preview facts, never live nodes/resources or
		# authorization. A bounded cache survives return to the Test Lab.
		var cached:Array=store.get_meta(PACKET_CACHE_META,[])
		for entry in cached:
			if entry.key==key:
				packet_preview=entry.preview.duplicate(true)
				break
		if packet_preview.is_empty():
			packet_preview=EncounterLab.preview(key[0],key[1],key[2],key[3])
			if not packet_preview.is_empty():
				if cached.size()>=PACKET_CACHE_LIMIT:cached.pop_front()
				cached.append({"key":key.duplicate(),"preview":packet_preview.duplicate(true)})
				store.set_meta(PACKET_CACHE_META,cached)
		if not packet_preview.is_empty():_packet_preview_key=key
		for row in packet_preview.get("rows",[]):
			packet.add_item(_packet_display_label(row) if Scope.cyclic_active() else "%s · %s"%[String(row.wave).replace("_"," "),row.variant])
			packet.set_item_metadata(packet.item_count-1,row.duplicate(true))
			if row.wave==prior:packet.select(packet.item_count-1)
	if packet.selected<0 and packet.item_count>0:packet.select(0)
	_refresh()


func _select_metadata(picker:OptionButton,value)->void:
	for i in picker.item_count:
		if picker.get_item_metadata(i)==value:picker.select(i);return

func _restore_ordinary()->void:
	# Presentation-only selections on the disposable Lab store. Launch still
	# uses the ordinary fitting, source and admission checks.
	var old:Dictionary=store.get_meta(ORDINARY_DRAFT_META,{})
	if old.is_empty():return
	_select_metadata(mode,old.mode);_select_metadata(sector,old.route)
	rank.max_value=Lab.current_rank_cap(old.mode)
	rank.value=old.rank
	calibration.set_pressed_no_signal(old.get("pressure_revision",0)==Lab.selected_calibration())
	boss.set_pressed_no_signal(old.boss)
	seed_text.text=old.seed
	for slot in ["primary","secondary","utility"]:_select_metadata(pickers[slot],old.draft.gear[slot])
	_select_metadata(pickers.secondary_path,old.draft.secondary_path)
	_select_metadata(pickers.utility_path,old.draft.utility_path)

func _restore_isolated()->void:
	var old:Dictionary=store.get_meta("starfall_encounter_lab_options",{})
	if old.is_empty():return
	_select_metadata(mode,old.mode);_select_metadata(sector,old.route)
	rank.max_value=Lab.current_rank_cap(old.mode)
	rank.value=old.rank
	calibration.set_pressed_no_signal(old.get("pressure_revision",0)==Lab.selected_calibration())
	seed_text.text=str(old.number)
	for slot in ["primary","secondary","utility"]:_select_metadata(pickers[slot],old.draft.gear[slot])
	_select_metadata(pickers.secondary_path,old.draft.secondary_path)
	_select_metadata(pickers.utility_path,old.draft.utility_path)
	isolate.set_pressed_no_signal(true);boss.set_pressed_no_signal(false);packet_controls.show()
	_load_packets()
	for i in packet.item_count:
		if packet.get_item_metadata(i).wave==old.wave:packet.select(i);break


func draft() -> Dictionary:
	var next:=Fit.current_draft(store)
	for slot in ["primary","secondary","utility"]: next.gear[slot]=pickers[slot].get_selected_metadata()
	next.secondary_path=pickers.secondary_path.get_selected_metadata()
	next.utility_path=pickers.utility_path.get_selected_metadata()
	return next

func _refresh_path_labels(next:Dictionary)->void:
	# Seed editing and source status changes do not change this copy.
	var key:=[next.gear.primary,next.gear.secondary,next.gear.utility,next.secondary_path,next.utility_path]
	if key==_loaner_copy_key:return
	_loaner_copy_key=key
	var secondary_labels:Array=Fit.SECONDARY_LABELS.get(next.gear.secondary,["Unavailable","Unavailable"])
	var utility_labels:Array=Fit.UTILITY_LABELS.get(next.gear.utility,["Unavailable","Unavailable"])
	for i in Fit.PATHS.size():
		var path:String=Fit.PATHS[i]
		var secondary_caption:String="Standard pattern" if i==0 else secondary_labels[i-1]
		var utility_caption:String=FitView.utility_stock_caption(next.gear.utility) if i==0 else utility_labels[i-1]
		pickers.secondary_path.set_item_text(i,path+" · "+secondary_caption)
		pickers.secondary_path.get_popup().set_item_tooltip(i,FitView._secondary_stats(next.gear.secondary,path))
		pickers.utility_path.set_item_text(i,path+" · "+utility_caption)
		var utility_help:=FitView.utility_path_help(next.gear.utility,path)
		if path in ["A","B"]:
			var candidate:=next.duplicate(true);candidate.utility_path=path
			var id:String=next.gear.utility
			if id==Fit.Utility.RIG or Fit.inspect(store,sector.get_selected_metadata(),candidate,true).ok:
				var preview:=FitView._utility_stats(id,candidate,store.profile.owned_modules).trim_prefix(FitView.module_label(id)+" "+path).strip_edges()
				utility_help+="\nRank 5 preview: "+preview
		pickers.utility_path.get_popup().set_item_tooltip(i,utility_help)
	# Keep selected role/effect close to each actual loaner selector. The
	# existing shared catalog owns this copy; nothing here selects a fit.
	for slot in ["primary","secondary","utility"]:
		var id:String=next.gear[slot]
		var effect:String=Fit.Modules.EFFECTS.get(id,"")
		if slot=="secondary":
			var count:=FitView._secondary_stock(id)
			effect=FitView.short_secondary_help(id)+" · %d charge%s"%[count,"" if count==1 else "s"]
		gear_effects[slot].text=effect
		pickers[slot].accessibility_description=effect
		pickers[slot].tooltip_text=effect
	for slot in ["secondary","utility"]:
		var picker:OptionButton=pickers[slot+"_path"]
		var effect:=picker.get_popup().get_item_tooltip(picker.selected) if picker.selected>=0 else ""
		path_effects[slot].text=effect
		picker.accessibility_description=effect
		picker.tooltip_text=effect

func _refresh() -> void:
	var next:=draft()
	var info:=Fit.inspect(store,sector.get_selected_metadata(),next,true)
	if Scope.cyclic_active():
		_refresh_path_labels(next)
		_refresh_path_buttons(next)
	status.text="" if info.ok else (FitView.utility_incompatibility(next,info.reason) if Scope.cyclic_active() else info.reason)
	var selected:=isolate.button_pressed and packet.selected>=0 and not packet_preview.is_empty() and _packet_preview_key==_preview_key()
	if Scope.cyclic_active():
		load_packets.disabled=_packet_load_pending or not _seed_valid()
		packet.disabled=_packet_load_pending or not selected
		# A disabled, empty selector formerly looked broken. Show a literal
		# placeholder only when there are no real rows; never inject metadata.
		if packet.item_count==0:
			packet.text="Preparing encounters…" if _packet_load_pending else ("Enter a valid seed first" if not _seed_valid() else "Load encounters first")
		packet.accessibility_description="Choose an encounter to practice." if not packet.disabled else packet.text+". No encounters available to select."
		packet.tooltip_text=packet.accessibility_description
		load_packets.accessibility_description="Preparing encounter list." if _packet_load_pending else (("Enter a whole number from 1 to %d."%EncounterLab.MAX_SEED) if not _seed_valid() else ("The current seed and route are loaded." if selected else "Prepare encounters for the selected route and repeatable seed."))
		load_packets.tooltip_text=load_packets.accessibility_description
	if Scope.cyclic_active():
		packet_hint.tooltip_text=""
		packet_hint.accessibility_description=""
	if isolate.button_pressed:
		if Scope.cyclic_active() and not _seed_valid():
			packet_hint.text=("Enter a whole number from 1 to %d."%EncounterLab.MAX_SEED)
			if info.ok:status.text="Enter a valid encounter seed."
		elif selected:
			var row:Dictionary=packet.get_selected_metadata()
			packet_hint.text="Same seed, same encounter · practice only" if Scope.cyclic_active() else "%d quarter-points · exact repeat · practice only"%row.debit_q
			if Scope.cyclic_active():
				packet_hint.tooltip_text="%d quarter-points · exact repeat · practice only"%row.debit_q
				packet_hint.accessibility_description=packet_hint.tooltip_text
		else:
			packet_hint.text=("Preparing the encounter list…" if _packet_load_pending else "Choose a seed, then load encounters.") if Scope.cyclic_active() else "Load a valid seed to select a self-contained packet."
			if info.ok:status.text="Choose an encounter first."
	else:packet_hint.text=""
	if Scope.cyclic_active():
		status.tooltip_text=""
		status.accessibility_description=""
	if Scope.cyclic_active() and mode.get_selected_metadata()==Lab.STRESS_MODE and info.ok and (not isolate.button_pressed or selected):
		var stress_help:="Eligible ordinary muzzle shots have a slower companion; other attacks are unchanged. Practice only."
		status.text=("Calibrated L42" if _pressure_revision()==20 else _calibration_name())+" · full warnings · double eligible shots" if calibration.button_pressed else "Bullet Hell ×2 · double eligible shots"
		var detail:=_calibration_name()+" calibrated source. "+stress_help if calibration.button_pressed else stress_help
		status.tooltip_text=detail
		status.accessibility_description=detail
	elif calibration.button_pressed and info.ok and (not isolate.button_pressed or selected):
		status.text="Calibrated L42 · full warnings" if Scope.cyclic_active() and _pressure_revision()==20 else _calibration_name()+" calibrated source · full warnings and no records."
		if Scope.cyclic_active():
			status.tooltip_text=_calibration_name()+" calibrated source · full warnings · practice only."
			status.accessibility_description=status.tooltip_text
	elif mode.get_selected_metadata()==Lab.STRESS_MODE and info.ok and (not isolate.button_pressed or selected):
		status.text="Experimental pressure test · ordinary muzzle shots have a slower companion. No records."
	if _packet_load_pending:status.text="Preparing encounter list…"
	elif _launch_pending:status.text="Preparing test…"
	if Scope.cyclic_active() and (_packet_load_pending or _launch_pending):
		status.tooltip_text=status.text
		status.accessibility_description=status.text
	status.visible=not status.text.is_empty()
	launch.disabled=_launch_pending or _packet_load_pending or not info.ok or (isolate.button_pressed and not selected)
	if Scope.cyclic_active():
		launch.accessibility_description=status.text if launch.disabled else "Launch the selected practice without saving campaign records."
		launch.tooltip_text=launch.accessibility_description

func _launch_selection()->Array:
	return [_preview_key(),int(rank.value),draft(),boss.button_pressed,isolate.button_pressed,packet.get_selected_metadata() if packet.selected>=0 else null]

func _request_launch()->void:
	if launch.disabled or _launch_pending:return
	var requested:=_launch_selection()
	_launch_pending=true
	launch.text="Preparing test…"
	_refresh()
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree():return
	_launch_pending=false
	launch.text="Launch test"
	_refresh()
	if requested!=_launch_selection() or launch.disabled:return
	_launch()

func _launch() -> void:
	var chosen:String=mode.get_selected_metadata()
	var route:String=sector.get_selected_metadata()
	var fitting:=draft()
	var scene:Node
	if isolate.button_pressed:
		if packet.selected<0 or packet_preview.is_empty() or _packet_preview_key!=_preview_key():return
		var row:Dictionary=packet.get_selected_metadata()
		var spec:=EncounterLab.choose_preview(packet_preview,chosen,route,_seed_number(),row.wave,_pressure_revision())
		if spec.is_empty():return
		scene=Lab.mount_encounter_spec(store,int(rank.value),fitting,spec)
		if scene!=null:
			if Scope.cyclic_active() and store.has_meta(ORDINARY_DRAFT_META):store.remove_meta(ORDINARY_DRAFT_META)
			store.set_meta("starfall_encounter_lab_options",{"mode":chosen,"route":route,"rank":int(rank.value),"draft":fitting.duplicate(true),"number":_seed_number(),"wave":row.wave,"pressure_revision":_pressure_revision()})
	else:
		scene=Lab.mount_current(store,chosen,route,int(rank.value),fitting,boss.button_pressed,_pressure_revision())
		if scene!=null:
			store.remove_meta("starfall_encounter_lab_options")
			if Scope.cyclic_active():store.set_meta(ORDINARY_DRAFT_META,{"mode":chosen,"route":route,"rank":int(rank.value),"draft":fitting.duplicate(true),"seed":seed_text.text,"boss":boss.button_pressed,"pressure_revision":_pressure_revision()})
	if scene==null:
		status.text="Unavailable test fitting or source"
		status.show()
		return
	if get_tree().change_scene_to_node(scene)==OK and Scope.cyclic_active():
		store.set_meta(RETURN_FOCUS_META,true)
