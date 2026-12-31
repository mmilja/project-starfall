extends CanvasLayer
## UI-only full-screen briefing. The owning journey retains all fitting,
## admission and transition authority. Nothing behind this screen can receive
## focus, pointer input, or scene-local keyboard shortcuts while it is open.
const Console:=preload("res://rc/console_theme.gd")
var _inputs:Array[Dictionary]=[]
var _focus:Array[Dictionary]=[]
var _surface:ColorRect
var _close:Callable
var _released:=false
var _occluded_menu_panel:ColorRect
var _pending_accept:BaseButton
var _is_accept_pending:Callable

func build(underlay:Node,scale:int)->Dictionary:
	process_mode=Node.PROCESS_MODE_ALWAYS
	_suppress(underlay)
	_surface=ColorRect.new();_surface.name="HangarSurface"
	_surface.color=Color("131d29")
	_surface.mouse_filter=Control.MOUSE_FILTER_STOP
	add_child(_surface)
	_surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Console.backdrop(_surface,true)
	_hide_occluded_menu(underlay)
	var frame:=MarginContainer.new();frame.name="HangarFrame"
	_surface.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.offset_left=28;frame.offset_right=-28;frame.offset_top=18;frame.offset_bottom=-18
	var header:=VBoxContainer.new();header.name="HangarHeader"
	header.add_theme_constant_override("separation",10)
	frame.add_child(header)
	Console.apply(header,scale,true)
	var scroll:=ScrollContainer.new();scroll.name="HangarBodyScroll"
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus=true
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	header.add_child(scroll)
	var box:=VBoxContainer.new();box.name="HangarBody"
	box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation",12)
	scroll.add_child(box)
	return {"header":header,"body":box,"scroll":scroll}

# Only the measured current menu-origin Hangar. Do not hide a live or
# completed Sortie, other modal overlays, or any legacy presentation.
func _hide_occluded_menu(underlay:Node)->void:
	if not preload("res://rc/private_scope.gd").cyclic_active() or name not in [&"ExpertJourneyBriefing",&"FullBulletBriefing"]:return
	if underlay!=get_tree().current_scene or not underlay is CanvasLayer:return
	var script:Script=underlay.get_script()
	if script==null or script.resource_path!="res://ui/navigation.gd":return
	if underlay.get("_private_page")!="campaign":return
	var panel:=underlay.get("panel") as ColorRect
	if panel==null or panel.get_parent()!=underlay or not panel.visible or not panel.is_visible_in_tree() or panel.is_ancestor_of(self):return
	_occluded_menu_panel=panel
	panel.hide()

func _suppress(node:Node)->void:
	if node==self:return
	var input:Dictionary={"node":node,"input":node.is_processing_input(),"shortcut":node.is_processing_shortcut_input(),"unhandled":node.is_processing_unhandled_input(),"key":node.is_processing_unhandled_key_input()}
	if input.input or input.shortcut or input.unhandled or input.key:
		_inputs.append(input)
		node.set_process_input(false);node.set_process_shortcut_input(false)
		node.set_process_unhandled_input(false);node.set_process_unhandled_key_input(false)
	if node is Control and node.focus_mode!=Control.FOCUS_NONE:
		_focus.append({"node":node,"mode":node.focus_mode})
		node.release_focus();node.focus_mode=Control.FOCUS_NONE
	for child in node.get_children():_suppress(child)

func set_close(callback:Callable)->void:
	_close=callback

func set_pending_accept(button:BaseButton,is_pending:Callable)->void:
	_pending_accept=button
	_is_accept_pending=is_pending

func _input(event:InputEvent)->void:
	if _released or not _close.is_valid():return
	if event.is_pressed() and not event.is_echo() and (event.is_action("ui_cancel") or event.is_action("drill_pause")):
		if preload("res://rc/private_scope.gd").cyclic_active() and event.is_action("drill_pause") and not event.is_action("ui_cancel"):
			var menu_input:=preload("res://ui/menu_input.gd")
			if menu_input.owns_navigation_key(self,event) or menu_input.owns_left_pointer(self,event):return
		# Match the Normal Hangar: the actual scrollable body receives wheel
		# scrolling, not a remapped gameplay pause, while under the pointer.
		if preload("res://rc/private_scope.gd").cyclic_active() and event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and event.is_action("drill_pause"):
			var scroll:=find_child("HangarBodyScroll",true,false) as ScrollContainer
			if scroll!=null and scroll.is_visible_in_tree():
				var wheel_local:=scroll.make_input_local(event) as InputEventMouseButton
				var bar:=scroll.get_v_scroll_bar()
				if bar.max_value>bar.page+1.0 and Rect2(Vector2.ZERO,scroll.size).has_point(wheel_local.position):return
		# Match the Normal Hangar: remapped pause keys are ordinary text
		# input while an editable field owns focus; Escape/B still cancel.
		if preload("res://rc/private_scope.gd").cyclic_active() and event is InputEventKey and not event.is_action("ui_cancel"):
			var focused:=get_viewport().gui_get_focus_owner()
			if event.is_action("ui_accept") and focused==_pending_accept and _is_accept_pending.is_valid() and _is_accept_pending.call():
				get_viewport().set_input_as_handled()
				return
			if focused is LineEdit and focused.editable and is_ancestor_of(focused):return
			# As in the Normal Hangar, an enabled focused button owns UI
			# Accept even when the same key is assigned to flight pause.
			if event.is_action("ui_accept") and focused is BaseButton and not focused.disabled and focused.is_visible_in_tree() and is_ancestor_of(focused):return
		# Let an open OptionButton popup consume Escape first.
		for picker in find_children("*","OptionButton",true,false):
			if picker.get_popup().visible:return
		get_viewport().set_input_as_handled()
		_close.call()

func release_underlay()->void:
	if _released:return
	_released=true
	# Restore before the owning journey re-enables/returns focus. On launch
	# exit this is also safe and idempotent while the old scene is freed.
	if is_instance_valid(_occluded_menu_panel):_occluded_menu_panel.show()
	_occluded_menu_panel=null
	for row in _inputs:
		if not is_instance_valid(row.node):continue
		row.node.set_process_input(row.input);row.node.set_process_shortcut_input(row.shortcut)
		row.node.set_process_unhandled_input(row.unhandled);row.node.set_process_unhandled_key_input(row.key)
	for row in _focus:
		if is_instance_valid(row.node):row.node.focus_mode=row.mode
	_inputs.clear();_focus.clear()

func _exit_tree()->void:
	release_underlay()
