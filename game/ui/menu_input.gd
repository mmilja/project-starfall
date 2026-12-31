extends RefCounted
## A flight shortcut may share a physical input with ordinary menu navigation.
## Only an actual visible control in the active menu can claim that input.
## Explicit Escape/controller B remain the caller's cancel actions.
static func owns_navigation_key(scope:Node,event:InputEvent)->bool:
	if not event is InputEventKey or event.is_action("ui_cancel"):return false
	var focused:=scope.get_viewport().gui_get_focus_owner()
	if focused==null or not focused.is_visible_in_tree() or not scope.is_ancestor_of(focused):return false
	for action in [&"ui_focus_next",&"ui_focus_prev",&"ui_up",&"ui_down",&"ui_left",&"ui_right"]:
		if event.is_action(action):return true
	return false

static func owns_left_pointer(scope:Node,event:InputEvent)->bool:
	if not event is InputEventMouseButton or event.button_index!=MOUSE_BUTTON_LEFT:return false
	# A matching release must reach the GUI even if a drag leaves the
	# control. In particular, display confirmation can otherwise swallow it.
	if not event.pressed:return true
	var control:=scope.get_viewport().gui_get_hovered_control()
	while control!=null and scope.is_ancestor_of(control):
		if not control.is_visible_in_tree():return false
		if control is BaseButton or control is Slider or control is ScrollBar or control is SpinBox or control is LineEdit:
			# A disabled button is still a menu target, not a request to
			# abandon the page. Confirm the event is within the actual hitbox.
			var local:=control.make_input_local(event) as InputEventMouseButton
			return Rect2(Vector2.ZERO,control.size).has_point(local.position)
		control=control.get_parent_control()
	return false

# A focused native SpinBox consumes wheel input before the ScrollContainer
# and silently changes rank. Route only actual wheel hits on this numeric
# menu control to the owning vertical scroll bar; ordinary unfocused GUI
# routing, deliberate pointer arrows and keyboard editing remain native.
static func route_rank_wheel(scope:Node,scroll:ScrollContainer,rank:SpinBox,event:InputEvent)->bool:
	if not event is InputEventMouseButton or not event.pressed or event.button_index not in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:return false
	if not is_instance_valid(scroll) or not is_instance_valid(rank) or not scroll.is_visible_in_tree() or not rank.is_visible_in_tree():return false
	if not scope.is_ancestor_of(rank) or not scroll.is_ancestor_of(rank) or not rank.get_line_edit().has_focus():return false
	var hover:=scope.get_viewport().gui_get_hovered_control()
	if hover==null or (hover!=rank and not rank.is_ancestor_of(hover)):return false
	var rank_event:=rank.make_input_local(event) as InputEventMouseButton
	var scroll_event:=scroll.make_input_local(event) as InputEventMouseButton
	if not Rect2(Vector2.ZERO,rank.size).has_point(rank_event.position) or not Rect2(Vector2.ZERO,scroll.size).has_point(scroll_event.position):return false
	var bar:=scroll.get_v_scroll_bar()
	# Match the ordinary native vertical scrolling step (page / eight)
	# and wheel factor; the real scrollbar still clamps the destination.
	var direction:=1.0 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1.0
	if is_finite(event.factor) and event.factor>0.0:bar.value+=direction*bar.page*event.factor/8.0
	scope.get_viewport().set_input_as_handled()
	return true
