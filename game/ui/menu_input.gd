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
