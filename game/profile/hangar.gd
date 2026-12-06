extends CenterContainer

const EFFECTS := {
	"pulse_cannon": "Fast, straight pulses. Power-ups add firing lanes.",
	"plasma_spreader": "Wider fan with two extra bolts. Slower bolts and fire rate.",
	"warden_plasma_cannon": "Harder hits in narrow lanes. Slower fire rate.",
	"missile_burst": "Three missiles in a fan. Stores two charges.",
	"warden_missile_rack": "One tracking missile per shot. Stores one charge.",
	"standard_shield": "Reflect on activation, then hold to absorb.",
	"engine_accelerator": "25% faster steering with standard shield behavior.",
	"reflection_lens": "Longer reflection window. Holding drains energy faster.",
	"warden_shield_core": "Longer absorption. Recharge starts later.",
}


func _ready() -> void:
	var gear := LocalProfile.resolved_equipment(LocalProfile.profile)
	var tier: OptionButton = $Content/Preview/Tier
	for level in range(1, 4):
		tier.add_item("Preview tier %d" % level)
	tier.item_selected.connect(_preview)
	_preview(0)
	for slot in LocalProfile.STARTERS:
		var section := VBoxContainer.new()
		$Content/Slots.add_child(section)
		var heading := Label.new()
		heading.text = str(slot).capitalize()
		heading.add_theme_font_size_override("font_size", 22)
		section.add_child(heading)
		var group := ButtonGroup.new()
		for id in LocalProfile.SLOT_MODULES[slot]:
			if id not in LocalProfile.profile.owned_modules:
				continue
			var choice := CheckBox.new()
			choice.name = id
			choice.button_group = group
			choice.text = "%s%s\n%s" % [str(id).capitalize(),
					" (starter)" if id == LocalProfile.STARTERS[slot] else "", EFFECTS[id]]
			choice.button_pressed = gear[slot] == id
			section.add_child(choice)
			choice.pressed.connect(_equip.bind(slot, id, group))
			if slot == "primary" and gear[slot] == id:
				choice.grab_focus()
	var context := get_node("/root/LaunchContext")
	$Content/Launch.pressed.connect(context.launch.bind(context.sector_id))
	$Content/Back.text = "Back to sector select" if context.hangar_back == context.SELECTOR else "Return to drill"
	$Content/Back.visible = context.hangar_back != context.TITLE
	$Content/Back.pressed.connect(func(): get_tree().change_scene_to_file(context.hangar_back))
	$Content/TitleButton.pressed.connect(func(): get_tree().change_scene_to_file("res://ui/title.tscn"))


func _preview(index: int) -> void:
	$Content/Preview/Frame/Fittings.fit("orbital_standard", LocalProfile.resolved_equipment(LocalProfile.profile), index + 1)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("drill_pause"):
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file(get_node("/root/LaunchContext").hangar_back)


func _equip(slot: String, id: String, group: ButtonGroup) -> void:
	var previous: String = LocalProfile.profile.equipment[slot]
	if previous == id:
		return
	var candidate := LocalProfile.profile.duplicate(true)
	candidate.equipment[slot] = id
	if LocalProfile.save_profile(candidate) == OK:
		_preview($Content/Preview/Tier.selected)
		$Content/Status.text = "%s equipped and saved." % id.capitalize()
	else:
		for button in group.get_buttons():
			button.button_pressed = button.name == previous
		$Content/Status.text = "Could not save. %s is still equipped." % previous.capitalize()
