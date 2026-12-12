extends CenterContainer

const ACQUISITION := {
	"signal_dart": "Defeat the marked carrier and win Final Armada Remix.",
	"crossline_cannon": "Defeat the marked carrier and win Orbital Defense Remix.",
	"vector_lens": "Defeat the marked Drift Pylon and win Event Horizon Remix.",
	"sweep_disc": "Defeat the marked Rail Tender and win Dead Colony Remix.",
	"threadbeam": "Recover the marked Crimson Remix Broadside.",
	"interceptor_pod": "Recover the marked Hive Remix Mine Layer.",
	"quick_charge_cell": "Bank both remix victories.",
	"flux_regulator": "Salvage the Gravity Custodian’s intact field regulator.",
	"relay_pod": "Leave the Brood Regent signal organ intact.",
	"flare_cannon": "Leave the Veil Frigate emitter intact.",
	"rail_capacitor": "Recover the wave-two carrier in Dead Colony.",
	"induction_coil": "Salvage the intact Foundry Sentinel coil.",
}

const EFFECTS := {
	"crossline_cannon": "Alternates left and right. Higher tiers widen the firing angle.",
	"signal_dart": "Spend one charge to mark a target for two seconds. Hit it with primary fire for +3 damage.",
	"sweep_disc": "One charge. Sweeps right and returns on a wider arc.",
	"vector_lens": "Shorter reflect window. Returns shots along your aim.",
	"threadbeam": "Hold contact with one target to build beam power.",
	"interceptor_pod": "Clears up to four nearby bolts in a forward cone. Stores one charge.",
	"quick_charge_cell": "Stores 80 energy. Recharge begins 0.65 seconds after release.",
	"flux_regulator": "Reflect and release for 8 energy. Recharge begins after 1.5 seconds.",
	"relay_pod": "One charge per pod. Anchors ahead, then fires three narrow pulses.",
	"flare_cannon": "Splits at 224 px. Higher tiers fire faster. Aim off-center at range.",
	"rail_capacitor": "One charge. Pierces one enemy, stops on a boss.",
	"induction_coil": "Standard reflect timing. Stronger returns, costlier absorbs.",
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


const HINTS := {
	"saffron_guard": "Bank original Orbital Defense without losing a life.",
	"crimson_comet": "Bank original Orbital Defense with Warden Plasma Cannon and Warden Missile Rack fitted at launch.",
	"eclipse_wing": "Own all three Iron Warden rewards.",
	"prism_veil": "Bank Orbital Defense with Reflection Lens and a successful reflect.",
	"glacier_stencil": "Bank a Final Armada victory.",
	"heatbloom_titanium": "Bank a Hive victory.",
	"carbon_circuit": "Bank a Crimson Nebula victory.",
	"ceramic_patrol": "Bank an Orbital Defense victory.",
	"foundry_fleet": "Win Orbital Defense with an owned recovered module fitted at launch.",
}
const Cannon := preload("res://shared/pulse_cannon.gd")
var pattern := Control.new()
const Fittings := preload("res://art/vanguard/fittings.gd")
var preview_style := ""
var preview_choices := {}
var preview_gear := {}
var selectors := {}
var unavailable_choices := {}
var preset_index := 0



func _ready() -> void:
	_reset_preview()
	_build_appearance()
	pattern.custom_minimum_size = Vector2(200, 68)
	$Content/Preview.add_child(pattern)
	pattern.draw.connect(_draw_flare_preview)
	for style: String in LocalProfile.STYLES:
		var locked := " (locked)" if style not in LocalProfile.profile.owned_styles else ""
		$Content/Appearance/Styles.add_item(style.capitalize() + locked)
	$Content/View.toggled.connect(_switch_view)
	$Content/Appearance/Styles.item_selected.connect(_inspect)
	$Content/Appearance/Equip.pressed.connect(_equip_style)
	var gear := LocalProfile.resolved_equipment(LocalProfile.profile)
	var tier: OptionButton = $Content/Preview/Tier
	for level in range(1, 4):
		tier.add_item("Preview tier %d" % level)
	tier.item_selected.connect(_preview)
	_preview(0)
	for slot in LocalProfile.STARTERS:
		var section := VBoxContainer.new()
		$Content/EquipmentScroll/Slots.add_child(section)
		var heading := Label.new()
		heading.text = str(slot).capitalize()
		heading.add_theme_font_size_override("font_size", 22)
		section.add_child(heading)
		var group := ButtonGroup.new()
		for id in LocalProfile.SLOT_MODULES[slot]:
			if id not in LocalProfile.profile.owned_modules:
				if ACQUISITION.has(id):
					var hint := Label.new()
					hint.text = "%s (locked)\n%s" % [str(id).capitalize(), ACQUISITION[id]]
					section.add_child(hint)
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


func _draw_flare_preview() -> void:
	var tier: int = $Content/Preview/Tier.selected
	var origin := Vector2(8, 34)
	var scale_factor := 0.28
	var fork := origin + Vector2.RIGHT * Cannon.FLARE_DISTANCE * scale_factor
	var gap: float = Cannon.SPEED * Cannon.FLARE_INTERVALS[tier] * scale_factor
	for index in range(ceili(180 / gap)):
		var distance := (index + 0.5) * gap
		if distance <= fork.x - origin.x:
			pattern.draw_line(origin + Vector2.RIGHT * (distance - 4), origin + Vector2.RIGHT * distance, Cannon.COLOR, 3)
		else:
			for angle: float in [-Cannon.FLARE_ANGLE, Cannon.FLARE_ANGLE]:
				var direction := Vector2.RIGHT.rotated(angle)
				var tip := fork + direction * (distance - (fork.x - origin.x))
				pattern.draw_line(tip - direction * 4, tip, Cannon.COLOR, 3)


func _preview(index: int) -> void:
	pattern.visible = preview_gear.primary == "flare_cannon"
	pattern.queue_redraw()
	$Content/Preview/Frame/Fittings.set_reduced_effects(LocalProfile.profile.settings.get("Reduced flash", false))
	$Content/Preview/Frame/Fittings.fit(preview_style, preview_gear, index + 1, preview_choices)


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
		_reset_preview()
		_preview($Content/Preview/Tier.selected)
		$Content/Status.text = "%s equipped for future sorties." % id.capitalize()
	else:
		for button in group.get_buttons():
			button.button_pressed = button.name == previous
		$Content/Status.text = "Could not save. %s is still equipped." % previous.capitalize()


func _switch_view(appearance: bool) -> void:
	$Content/View.text = "Equipment" if appearance else "Appearance"
	$Content/EquipmentScroll.visible = not appearance
	$Content/Appearance.visible = appearance
	$Content/Status.text = "Preview a style, then equip it." if appearance else "Select owned gear to equip it for future sorties."
	_reset_preview()
	var index := LocalProfile.STYLES.find(LocalProfile.profile.equipped_style)
	$Content/Appearance/Styles.select(index)
	_inspect(index)
	if appearance:
		$Content/Appearance/Styles.grab_focus()


func _inspect(index: int) -> void:
	unavailable_choices.clear()
	preview_style = LocalProfile.STYLES[index]
	_refresh()


func _reset_preview() -> void:
	unavailable_choices.clear()
	preview_style = LocalProfile.profile.equipped_style
	preview_choices = LocalProfile.profile.appearance_choices.duplicate()
	preview_gear = LocalProfile.resolved_equipment(LocalProfile.profile)


func _refresh() -> void:
	var resolved := Fittings.resolve_choices(preview_style, preview_choices)
	var messages := PackedStringArray()
	for slot: String in selectors:
		var button: Button = selectors[slot]
		var id: String = resolved.get(slot, "")
		button.text = "%s: %s" % [slot.capitalize(), "Stock" if id.is_empty() else id.capitalize()]
		if preview_choices.get(slot, "") != id:
			unavailable_choices[slot] = preview_choices[slot]
			messages.append("%s unavailable. Using Stock %s." % [str(preview_choices[slot]).capitalize(), slot])
	preview_choices = resolved
	var profile := LocalProfile.profile
	var owned: bool = preview_style in profile.owned_styles
	$Content/Appearance/Hint.text = ("Owned" if owned else HINTS[preview_style])
	$Content/Appearance/Equip.disabled = not owned or (preview_style == profile.equipped_style and preview_choices == profile.appearance_choices and preview_gear == profile.equipment)
	if not messages.is_empty():
		$Content/Status.text = " ".join(messages)
	_preview($Content/Preview/Tier.selected)


func _equip_style() -> void:
	if preview_style not in LocalProfile.profile.owned_styles:
		return
	var candidate := LocalProfile.profile.duplicate(true)
	candidate.equipped_style = preview_style
	candidate.appearance_choices = preview_choices.duplicate()
	candidate.equipment = preview_gear.duplicate()
	var result := LocalProfile.save_profile(candidate)
	_cancel()
	$Content/Status.text = "Selection saved." if result == OK else "Could not save. Saved selection restored."
	for slot in LocalProfile.STARTERS:
		var button := find_child(LocalProfile.profile.equipment[slot], true, false) as CheckBox
		if button:
			button.button_pressed = true
	$Content/Appearance/Styles.grab_focus()


func _cancel() -> void:
	_reset_preview()
	$Content/Appearance/Styles.select(LocalProfile.STYLES.find(preview_style))
	$Content/Status.text = "Saved selection restored."
	_refresh()


func _build_appearance() -> void:
	for slot: String in Fittings.OPTIONS:
		var button := Button.new()
		button.name = slot.capitalize()
		$Content/Appearance/Choices.add_child(button)
		selectors[slot] = button
		button.pressed.connect(_choose.bind(slot))
	$Content/Appearance/Cancel.pressed.connect(_cancel)
	for index in range(3):
		$Content/Appearance/Presets/Slot.add_item("Slot %d" % (index + 1))
	$Content/Appearance/Presets/Slot.item_selected.connect(_select_preset)
	$Content/Appearance/Presets/Save.pressed.connect(_save_preset)
	$Content/Appearance/Presets/Preview.pressed.connect(_preview_preset)
	_select_preset(0)


func _choose(slot: String) -> void:
	var options: Array = Fittings.OPTIONS[slot]
	var next := options.find(unavailable_choices.get(slot, preview_choices.get(slot, ""))) + 1
	unavailable_choices.erase(slot)
	if next == options.size():
		preview_choices.erase(slot)
	else:
		preview_choices[slot] = options[next]
	$Content/Status.text = "Preview changes, then Apply or Cancel."
	_refresh()


func _select_preset(index: int) -> void:
	preset_index = index
	var preset: Variant = LocalProfile.profile.preset_slots[index]
	$Content/Appearance/Presets/Name.text = "" if preset == null else preset.name
	$Content/Appearance/Presets/Preview.disabled = preset == null
	$Content/Appearance/Presets/Save.text = "Save Current" if preset == null else "Overwrite"


func _save_preset() -> void:
	var candidate := LocalProfile.profile.duplicate(true)
	var label: String = $Content/Appearance/Presets/Name.text.strip_edges()
	candidate.preset_slots[preset_index] = {
		"name": label if not label.is_empty() else "Preset %d" % (preset_index + 1),
		"style": candidate.equipped_style, "gear": LocalProfile.resolved_equipment(candidate),
		"choices": Fittings.resolve_choices(candidate.equipped_style, candidate.appearance_choices),
	}
	var saved := LocalProfile.save_profile(candidate)
	_select_preset(preset_index)
	$Content/Status.text = "Current loadout saved." if saved == OK else "Could not save preset."


func _preview_preset() -> void:
	unavailable_choices.clear()
	var preset: Dictionary = LocalProfile.profile.preset_slots[preset_index]
	var profile := LocalProfile.profile.duplicate(true)
	profile.equipment = preset.gear
	preview_gear = LocalProfile.resolved_equipment(profile)
	preview_style = preset.style if preset.style in profile.owned_styles else LocalProfile.STANDARD_STYLE
	preview_choices = preset.choices.duplicate()
	var changes := PackedStringArray()
	if preset.style != preview_style:
		changes.append("%s → %s" % [preset.style.capitalize(), preview_style.capitalize()])
	for slot in preview_gear:
		if preset.gear[slot] != preview_gear[slot]:
			changes.append("%s → %s" % [str(preset.gear[slot]).capitalize(), str(preview_gear[slot]).capitalize()])
	$Content/Appearance/Styles.select(LocalProfile.STYLES.find(preview_style))
	$Content/Status.text = ""
	_refresh()
	if not changes.is_empty():
		$Content/Status.text += " " + ", ".join(changes)
	var loadout := PackedStringArray()
	for slot in LocalProfile.STARTERS:
		loadout.append(str(preview_gear[slot]).capitalize())
	$Content/Status.text = "%s • %s. %s" % [preset.name, ", ".join(loadout), $Content/Status.text.strip_edges()]
