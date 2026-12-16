extends ScrollContainer

const UIScale := preload("res://ui/ui_scale.gd")

const Modules := preload("res://profile/module_catalog.gd")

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
var compare_selectors := {}


const CoreCampaign := preload("res://profile/campaign_route_contract.gd")
const NormalCampaign := preload("res://profile/normal_campaign_session.gd")
var _normal_campaign: NormalCampaign
var _normal_compare_return := false
var _core_compare_store: Node
var _core_compare_route := ""
var _core_compare_id := ""


func configure_core_recovery_comparison(store: Node, route: String, id: String, session: NormalCampaign = null) -> void:
	if not is_inside_tree() and store != null and not store.is_inside_tree() and (store.save_path.begins_with("user://c16-probe/") or preload("res://rc/private_scope.gd").default_store(store)) and id in store.profile.owned_modules and id in Modules.RECOVERIES and route in CoreCampaign.CHAIN and (session == null or session.has_banked_attempt(store, route)):
		_core_compare_store = store
		_core_compare_route = route
		_core_compare_id = id
		_normal_campaign = session


func _show_core_recovery_comparison() -> void:
	pattern.free() # The normal interactive preview is not mounted here.
	var percent: int = _core_compare_store.profile.settings.get("UI scale", 100)
	UIScale.apply(self, percent)
	var id := _core_compare_id
	for slot in Modules.SLOT_MODULES:
		if id in Modules.SLOT_MODULES[slot]:
			var equipped: String = _core_compare_store.resolved_equipment(_core_compare_store.profile)[slot]
			$Content/Comparison.text = "%s equipped · %s\nRecovered %s (owned)%s\n%s" % [
				String(slot).capitalize(), equipped.capitalize(), id.capitalize(), CoreCampaign.role_note(id), Modules.ACQUISITION[id]]
	$Content/Title.text = "Hangar · recovery comparison"
	for child in [$Content/View, $Content/Appearance, $Content/EquipmentScroll, $Content/Preview, $Content/Launch, $Content/TitleButton]:
		child.hide()
	$Content/Back.show()
	$Content/Back.text = "Back to sector briefing"
	$Content/Back.pressed.connect(_return_core_compare)
	if _normal_campaign != null:
		var next := _normal_campaign.next_route(_core_compare_store)
		if not next.is_empty():
			var onward := Button.new()
			onward.name = "ContinueNormalCampaign"
			onward.text = "Continue to " + _core_compare_store.catalog.sectors[next].display_name + " briefing"
			$Content.add_child(onward)
			onward.pressed.connect(func():
				if _normal_campaign.continue_to(_core_compare_store, next):
					_normal_compare_return = true
					CoreCampaign.open_briefing(get_tree(), _core_compare_store, next, _normal_campaign))
	$Content/Back.grab_focus()


func _return_core_compare() -> void:
	if _normal_campaign != null and not _normal_campaign.revisit_after_bank(_core_compare_store, _core_compare_route):
		return
	_normal_compare_return = true
	CoreCampaign.open_briefing(get_tree(), _core_compare_store, _core_compare_route, _normal_campaign)


func _exit_tree() -> void:
	if _normal_campaign != null and not _normal_compare_return:
		_normal_campaign.abandon()


func _ready() -> void:
	if _core_compare_store != null:
		_show_core_recovery_comparison()
		return
	var percent: int = LocalProfile.profile.settings.get("UI scale", 100)
	UIScale.apply(self, percent)
	$Content.custom_minimum_size.x = 628
	if percent > 100:
		$Content/EquipmentScroll.custom_minimum_size.y = 420
		$Content/Appearance/Presets/Name.custom_minimum_size.x = 200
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
		heading.add_theme_font_size_override("font_size", roundi(22 * percent / 100.0))
		var group := ButtonGroup.new()
		for id in LocalProfile.SLOT_MODULES[slot]:
			if id not in LocalProfile.profile.owned_modules:
				continue
			var choice := CheckBox.new()
			choice.name = id
			choice.button_group = group
			choice.text = "%s%s\n%s" % [str(id).capitalize(),
					" (starter)" if id == LocalProfile.STARTERS[slot] else "", Modules.EFFECTS[id]]
			choice.button_pressed = gear[slot] == id
			section.add_child(choice)
			if percent > 100:
				UIScale.wrap_text(choice, 570)
			choice.pressed.connect(_equip.bind(slot, id, group))
			if slot == "primary" and gear[slot] == id:
				choice.grab_focus()
		_add_compare_selector(section, slot, gear[slot])
	_inspect_module("primary", gear.primary)
	var context := get_node("/root/LaunchContext")
	var comparison: Dictionary = context.take_trial_comparison()
	if not comparison.is_empty():
		_inspect_module(comparison.slot, comparison.id)
	if context.hangar_back == context.TRIAL_SELECTOR:
		$Content/Launch.text = "Launch trial with owned build"
		$Content/Launch.pressed.connect(func():
			context.launch_trial(context.trial_id, context.Trials.OWNED, context.trial_field(context.trial_id)))
	else:
		$Content/Launch.pressed.connect(context.launch.bind(context.sector_id))
	$Content/Back.text = "Back to Loadout Trials" if context.hangar_back == context.TRIAL_SELECTOR else ("Back to sector select" if context.hangar_back == context.SELECTOR else "Return to drill")
	$Content/Back.visible = context.hangar_back != context.TITLE
	$Content/Back.pressed.connect(func(): get_tree().change_scene_to_file(context.hangar_back))
	$Content/TitleButton.pressed.connect(func(): get_tree().change_scene_to_file("res://ui/title.tscn"))


func _add_compare_selector(section: VBoxContainer, slot: String, equipped: String) -> void:
	var selector := OptionButton.new()
	selector.name = "Inspect" + slot.capitalize()
	selector.allow_reselect = true
	for id: String in Modules.SLOT_MODULES[slot]:
		var suffix := " (locked)" if id not in LocalProfile.profile.owned_modules else ""
		selector.add_item("Inspect " + id.capitalize() + suffix)
		selector.set_item_metadata(selector.item_count - 1, id)
		if id == equipped:
			selector.select(selector.item_count - 1)
	section.add_child(selector)
	compare_selectors[slot] = selector
	selector.item_selected.connect(func(index: int): _inspect_module(slot, selector.get_item_metadata(index)))


func _inspect_module(slot: String, id: String) -> void:
	var equipped := LocalProfile.resolved_equipment(LocalProfile.profile)
	var current: String = equipped[slot]
	var ownership := "owned" if id in LocalProfile.profile.owned_modules else "locked"
	var selector: OptionButton = compare_selectors[slot]
	selector.select(Modules.SLOT_MODULES[slot].find(id))
	$Content/Comparison.text = "%s equipped · %s\n%s %s\nInspecting %s (%s)\n%s %s\nSource: %s" % [
		slot.capitalize(), current.capitalize(), Modules.EFFECTS[current], Modules.TRADE_OFFS[current],
		id.capitalize(), ownership, Modules.EFFECTS[id], Modules.TRADE_OFFS[id], Modules.ACQUISITION[id],
	]
	preview_gear = equipped.duplicate()
	preview_gear[slot] = id
	_preview($Content/Preview/Tier.selected)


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
		if _core_compare_store != null:
			_return_core_compare()
			return
		get_tree().change_scene_to_file(get_node("/root/LaunchContext").hangar_back)


func _equip(slot: String, id: String, group: ButtonGroup) -> void:
	var previous: String = LocalProfile.profile.equipment[slot]
	if previous == id:
		_inspect_module(slot, id)
		return
	var candidate := LocalProfile.profile.duplicate(true)
	candidate.equipment[slot] = id
	if LocalProfile.save_profile(candidate) == OK:
		_reset_preview()
		_inspect_module(slot, id)
		$Content/Status.text = "%s equipped for future sorties." % id.capitalize()
	else:
		for button in group.get_buttons():
			button.button_pressed = button.name == previous
		_inspect_module(slot, previous)
		$Content/Status.text = "Could not save. %s is still equipped." % previous.capitalize()


func _switch_view(appearance: bool) -> void:
	$Content/View.text = "Equipment" if appearance else "Appearance"
	$Content/EquipmentScroll.visible = not appearance
	$Content/Comparison.visible = not appearance
	$Content/Appearance.visible = appearance
	$Content/Status.text = "Preview a style, then equip it." if appearance else "Select owned gear to equip it for future sorties."
	_reset_preview()
	var index := LocalProfile.STYLES.find(LocalProfile.profile.equipped_style)
	$Content/Appearance/Styles.select(index)
	_inspect(index)
	if appearance:
		$Content/Appearance/Styles.grab_focus()
	else:
		_inspect_module("primary", preview_gear.primary)


func _inspect(index: int) -> void:
	unavailable_choices.clear()
	preview_style = LocalProfile.STYLES[index]
	_refresh()


func _reset_preview() -> void:
	unavailable_choices.clear()
	preview_style = LocalProfile.profile.equipped_style
	preview_choices = LocalProfile.available_appearance(LocalProfile.profile, preview_style, LocalProfile.profile.appearance_choices)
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
	var hint: String = "Owned" if owned else HINTS[preview_style]
	var livery: String = preview_choices.get("livery", "")
	var livery_locked := not LocalProfile.has_livery(profile, livery)
	if livery_locked and livery in LocalProfile.TRIAL_LIVERIES:
		hint += "  ·  Livery locked: bank %d distinct loadout trials (%d banked)." % [LocalProfile.TRIAL_LIVERIES[livery], profile.get("trial_records", {}).size()]
	elif livery_locked and livery == LocalProfile.BELT_LIVERY:
		hint += "  ·  Livery locked: bank a Derelict Belt victory."
	elif livery_locked:
		hint += "  ·  Livery locked: bank %d unique objectives (%d banked)." % [
			LocalProfile.MASTERY_LIVERIES[livery], profile.completed_objectives.size(),
		]
	$Content/Appearance/Hint.text = hint
	$Content/Appearance/Equip.disabled = not owned or livery_locked or (preview_style == profile.equipped_style and preview_choices == profile.appearance_choices and preview_gear == profile.equipment)
	if not messages.is_empty():
		$Content/Status.text = " ".join(messages)
	_preview($Content/Preview/Tier.selected)


func _equip_style() -> void:
	if preview_style not in LocalProfile.profile.owned_styles or not LocalProfile.has_livery(LocalProfile.profile, preview_choices.get("livery", "")):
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
	$Content/Appearance/PresetSummary.text = _preset_summary(preset)


func _preset_summary(preset: Variant) -> String:
	if preset == null:
		return "Empty preset."
	var gear := PackedStringArray()
	for slot in LocalProfile.STARTERS:
		gear.append(str(preset.gear[slot]).capitalize())
	var look := PackedStringArray()
	for slot in Fittings.OPTIONS:
		var id: String = preset.choices.get(slot, "")
		look.append("%s %s" % [slot.capitalize(), "Stock" if id.is_empty() else id.capitalize()])
	return "%s · %s\n%s\n%s" % [preset.name, str(preset.style).capitalize(), " / ".join(gear), " · ".join(look)]


func _save_preset() -> void:
	var candidate := LocalProfile.profile.duplicate(true)
	var label: String = $Content/Appearance/Presets/Name.text.strip_edges()
	candidate.preset_slots[preset_index] = {
		"name": label if not label.is_empty() else "Preset %d" % (preset_index + 1),
		"style": candidate.equipped_style, "gear": LocalProfile.resolved_equipment(candidate),
		"choices": LocalProfile.available_appearance(candidate, candidate.equipped_style, candidate.appearance_choices),
	}
	var saved := LocalProfile.save_profile(candidate)
	_select_preset(preset_index)
	$Content/Status.text = "Current loadout saved." if saved == OK else "Could not save preset."


func _preview_preset() -> void:
	unavailable_choices.clear()
	var preset: Variant = LocalProfile.profile.preset_slots[preset_index]
	if preset == null:
		return
	var profile := LocalProfile.profile.duplicate(true)
	profile.equipment = preset.gear
	preview_gear = LocalProfile.resolved_equipment(profile)
	preview_style = preset.style if preset.style in profile.owned_styles else LocalProfile.STANDARD_STYLE
	preview_choices = preset.choices.duplicate()
	var changes := PackedStringArray()
	var livery: String = preview_choices.get("livery", "")
	if not LocalProfile.has_livery(profile, livery):
		preview_choices.erase("livery")
		changes.append("%s → Stock livery" % livery.capitalize())
	if preset.style != preview_style:
		changes.append("%s → %s" % [preset.style.capitalize(), preview_style.capitalize()])
	for slot in preview_gear:
		if preset.gear[slot] != preview_gear[slot]:
			changes.append("%s → %s" % [str(preset.gear[slot]).capitalize(), str(preview_gear[slot]).capitalize()])
	$Content/Appearance/Styles.select(LocalProfile.STYLES.find(preview_style))
	$Content/Status.text = ""
	_refresh()
	if not changes.is_empty():
		var fallbacks := "Substitutions: " + " · ".join(changes) + "."
		$Content/Status.text = ($Content/Status.text + " " + fallbacks).strip_edges()
	if $Content/Status.text.is_empty():
		$Content/Status.text = "Previewing %s. Apply to use this build." % preset.name
