extends "hangar_smoke.gd"

const Objectives := preload("res://combat/objective_rules.gd")
const Modules := preload("res://profile/module_catalog.gd")
const TRIAD := "mastery_triad"
const SIXFOLD := "mastery_sixfold"


func verify() -> void:
	root.size = Vector2i(720, 960)
	root.gui_embed_subwindows = true
	var store := root.get_node("LocalProfile")
	store.save_path = "user://l03-hangar-%d.save" % OS.get_process_id()
	var saved: Dictionary = store.fresh_profile()
	saved.owned_modules.append("plasma_spreader")
	saved.preset_slots[0] = {
		"name": "Reserve", "style": "eclipse_wing",
		"gear": {"primary": "plasma_spreader", "secondary": "signal_dart", "utility": "vector_lens"},
		"choices": {"livery": SIXFOLD, "lights": "retired_light", "wingtips": "scythe"},
	}
	for slot in Modules.SLOT_MODULES:
		for id in Modules.SLOT_MODULES[slot]:
			check(not Modules.EFFECTS.get(id, "").is_empty() and not Modules.TRADE_OFFS.get(id, "").is_empty() and not Modules.ACQUISITION.get(id, "").is_empty(), "Complete comparison for " + id)
	check(store.save_profile(saved) == OK, "Save test preset and owned module")
	await open_hangar()
	var hangar := current_scene
	var active: Dictionary = store.profile.duplicate(true)
	var comparison: Label = hangar.get_node("Content/Comparison")
	var inspect: OptionButton = hangar.compare_selectors.primary
	activate("InspectPrimary")
	await process_frame
	var menu := inspect.get_popup()
	check(menu.visible, "Keyboard opens primary inspection")
	for step in menu.item_count:
		if menu.get_focused_item() == 2:
			break
		key(KEY_DOWN)
	key(KEY_ENTER)
	await process_frame
	check(inspect.selected == 2 and "Warden Plasma Cannon (locked)" in comparison.text and "intact plasma cannon" in comparison.text, "Locked comparison via keyboard")
	check("Pulse Cannon" in comparison.text and store.profile == active and hangar.preview_gear.primary == "warden_plasma_cannon", "Locked inspection leaves equipped primary intact")
	if "--capture" in OS.get_cmdline_user_args():
		await capture("comparison")
	hangar.get_node("Content/EquipmentScroll").ensure_control_visible(inspect)
	await process_frame
	click(inspect)
	await process_frame
	check(menu.visible, "Mouse opens inspection")
	choose_popup_item(menu, 1)
	await process_frame
	check("Plasma Spreader (owned)" in comparison.text and store.profile == active, "Owned comparison via mouse")
	hangar.compare_selectors.secondary.item_selected.emit(0)
	check("Secondary equipped" in comparison.text, "Comparison uses the inspected slot")
	click(inspect)
	await process_frame
	choose_popup_item(menu, 1)
	await process_frame
	check("Plasma Spreader (owned)" in comparison.text and hangar.preview_gear.primary == "plasma_spreader", "Reselect the same comparison after inspecting another slot")
	var tier: OptionButton = hangar.get_node("Content/Preview/Tier")
	tier.select(2)
	tier.item_selected.emit(2)
	var fittings := hangar.get_node("Content/Preview/Frame/Fittings")
	check(fittings.get_node("Primary").texture.resource_path.ends_with("/plasma_spreader_t3.svg"), "Inspected primary uses tier picker")
	var path: String = store.save_path
	store.save_path += "/missing"
	click(hangar.find_child("plasma_spreader", true, false))
	check(store.profile == active and hangar.find_child("pulse_cannon", true, false).button_pressed and "Could not save" in hangar.get_node("Content/Status").text, "Failed module equip keeps saved check box")
	store.save_path = path
	activate("View")
	await process_frame
	for index in range(4):
		activate_control(hangar.selectors.livery)
	check(hangar.preview_choices.get("livery") == TRIAD and fittings.get_node("Livery").texture != null, "Locked livery has a real preview")
	var apply: Button = hangar.get_node("Content/Appearance/Equip")
	check(apply.disabled and "3 unique objectives" in hangar.get_node("Content/Appearance/Hint").text, "Locked livery shows its threshold and disables Apply")
	apply.pressed.emit()
	check(store.profile == active, "Locked livery guard preserves profile")
	var summary: Label = hangar.get_node("Content/Appearance/PresetSummary")
	for word in ["Reserve", "Eclipse Wing", "Plasma Spreader", "Signal Dart", "Vector Lens", "Mastery Sixfold", "Scythe"]:
		check(word in summary.text, "Preset summary includes " + word)
	activate_control(hangar.get_node("Content/Appearance/Presets/Preview"))
	await process_frame
	var title: Button = hangar.get_node("Content/TitleButton")
	check(root.get_visible_rect().encloses(title.get_global_rect()), "Preset fallback keeps all navigation buttons in view")
	var status: String = hangar.get_node("Content/Status").text
	for word in ["Mastery Sixfold", "Retired Light", "Eclipse Wing", "Signal Dart", "Vector Lens"]:
		check(word in status, "Preset fallback reports " + word)
	check(store.profile == active and hangar.preview_gear.secondary == "missile_burst", "Preset preview resolves missing gear and stages the saved build")
	if "--capture" in OS.get_cmdline_user_args():
		await capture("preset")
	click(apply)
	check(store.profile.equipment.primary == "plasma_spreader" and store.profile.appearance_choices == {"wingtips": "scythe"}, "Mouse Apply saves only resolved equipment and appearance")
	activate("View")
	inspect.item_selected.emit(2)
	activate("Launch")
	await scene_changed
	check(current_scene._visual_gear.primary == "plasma_spreader" and current_scene._launch_choices == {"wingtips": "scythe"}, "Public launch uses saved preset, including after another inspection")
	check(store.load_profile() == OK and store.profile.preset_slots[0] == saved.preset_slots[0], "Preset snapshot retains original choices after fallback")
	if "--capture" in OS.get_cmdline_user_args():
		await render_mastery(store)
	current_scene.queue_free()
	await process_frame
	var drain_until := Time.get_ticks_msec() + 400
	while Time.get_ticks_msec() < drain_until:
		await process_frame
	print("L03 Hangar comparison, preset fallback, and public launch passed" if not failed else "L03 Hangar checks failed")
	quit(int(failed))


func activate_control(control: Control) -> void:
	for i in range(40):
		if control.has_focus():
			key(KEY_SPACE)
			return
		key(KEY_TAB)
	check(false, "Keyboard could not reach " + str(control.get_path()))


func render_mastery(store: Node) -> void:
	var value: Dictionary = store.fresh_profile()
	value.owned_styles.append("eclipse_wing")
	value.equipped_style = "eclipse_wing"
	value.owned_modules.append_array(["plasma_spreader", "relay_pod", "engine_accelerator"])
	value.equipment = {"primary": "plasma_spreader", "secondary": "relay_pod", "utility": "engine_accelerator"}
	for route in Objectives.BY_ROUTE:
		value.completed_objectives.append(Objectives.BY_ROUTE[route].id)
		value.remix_records[route] = {"best_score": 1}
	value.appearance_choices = {"livery": TRIAD, "wingtips": "fork", "exhaust": "bell", "lights": "escort", "trail": "pulse"}
	check(store.save_profile(value) == OK, "Save isolated fitting capture profile")
	await open_hangar()
	activate("View")
	await process_frame
	await capture("triad")
	click(current_scene.selectors.livery)
	await process_frame
	check(current_scene.preview_choices.get("livery") == SIXFOLD, "Sixfold renders in the fitting preview")
	await capture("sixfold")


func choose_popup_item(menu: PopupMenu, index: int) -> void:
	for y in range(4, menu.size.y, 2):
		var point := Vector2(menu.position) + Vector2(36, y)
		var motion := InputEventMouseMotion.new()
		motion.position = point
		motion.relative = Vector2(0, 2)
		motion.velocity = Vector2(0, 120)
		root.push_input(motion, true)
		if menu.get_focused_item() != index:
			continue
		for down in [true, false]:
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = down
			event.position = point
			root.push_input(event, true)
		return
	check(false, "Mouse could not focus popup item %d" % index)


func capture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	check(frame != null and frame.save_png("user://l03-%s.png" % name) == OK, "Capture Hangar " + name)
