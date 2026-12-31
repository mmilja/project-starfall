extends SpinBox
## Current menu numeric rank controls preserve native keyboard and arrow
## interaction, but an incidental wheel over a focused editor scrolls the
## owning body rather than changing preview or actual practice entry tier.
const MenuInput:=preload("res://ui/menu_input.gd")
func _input(event:InputEvent)->void:
	if not event is InputEventMouseButton or event.button_index not in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] or not event.pressed or not get_line_edit().has_focus():return
	var owner:=get_parent_control()
	while owner!=null:
		if owner is ScrollContainer:
			MenuInput.route_rank_wheel(owner,owner,self,event)
			return
		owner=owner.get_parent_control()
