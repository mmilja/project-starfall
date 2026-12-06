extends SceneTree

const Sortie = preload("res://combat/sortie.gd")
var failed := false


func _initialize() -> void:
	verify.call_deferred()


func check(ok: bool, message: String) -> void:
	if not ok:
		printerr(message)
		failed = true


func key(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = down
		root.push_input(event)


func click(button: Control) -> void:
	click_at(button.get_global_rect().get_center())


func click_at(position: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = position
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)


func open_hangar() -> void:
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	await process_frame
	click(current_scene.find_child("CombatRun", true, false))
	await scene_changed
	await process_frame
	click(current_scene.find_child("Hangar", true, false))
	await scene_changed
	await process_frame


func activate(name: String) -> void:
	var target := current_scene.find_child(name, true, false)
	for i in range(40):
		if root.gui_get_focus_owner() == target:
			key(KEY_SPACE)
			return
		key(KEY_TAB)
	check(false, "Keyboard could not reach " + name)


func appearance_inputs(store: Node, mouse: bool) -> void:
	check(store.save_profile(store.fresh_profile()) == OK, "Reset isolated appearance profile")
	for owned in [false, true]:
		if owned:
			var saved: Dictionary = store.profile.duplicate(true)
			saved.owned_styles.assign(store.STYLES)
			check(store.save_profile(saved) == OK, "Prepare owned styles")
		if mouse:
			await open_hangar()
			click(current_scene.get_node("Content/View"))
		else:
			change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
			await scene_changed
			activate("CombatRun")
			await scene_changed
			activate("Hangar")
			await scene_changed
			activate("View")
		await process_frame
		var styles: ItemList = current_scene.get_node("Content/Appearance/Styles")
		var equip: Button = current_scene.get_node("Content/Appearance/Equip")
		var preview: Node = current_scene.get_node("Content/Preview/Frame/Fittings")
		for index: int in [1, 2, 1, 0]:
			var previous: String = store.profile.equipped_style
			if mouse:
				click_at(styles.get_global_transform() * styles.get_item_rect(index).get_center())
			else:
				key(KEY_DOWN if index > styles.get_selected_items()[0] else KEY_UP)
			var style: String = store.STYLES[index]
			check(preview._style == style and store.profile.equipped_style == previous, "Preview without equipping " + style)
			if not owned and index > 0:
				check(equip.disabled and not current_scene.get_node("Content/Appearance/Hint").text.is_empty(), "Locked preview and hint")
			elif style != previous:
				if mouse:
					click(equip)
				else:
					activate("Equip")
				check(store.load_profile() == OK and store.profile.equipped_style == style, "Saved equip or reselect " + style)
				check(equip.disabled and preview._style == style, "Equipped selection remains visible")
	print("Locked previews, equip and reselect passed with ", "mouse" if mouse else "keyboard")


func verify() -> void:
	root.size = Vector2i(720, 960)
	var store := root.get_node("LocalProfile")
	store.save_path = "user://hangar-test-%s.save" % OS.get_process_id()
	for mouse in [false, true]:
		await appearance_inputs(store, mouse)
	check(store.save_profile(store.fresh_profile()) == OK, "Starter profile creation")
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	activate("CombatRun")
	await scene_changed
	activate("Hangar")
	await scene_changed
	activate("View")
	key(KEY_DOWN)
	check(current_scene.preview_style == store.CERAMIC and current_scene.get_node("Content/Appearance/Equip").disabled, "Locked style previews via keyboard")
	check(current_scene.get_node("Content/Appearance/Hint").text.contains("Bank"), "Locked condition")
	activate("View")
	check(current_scene.find_children("*", "CheckBox", true, false).size() == 3, "Only starters are offered")
	var saved: Dictionary = store.fresh_profile()
	saved.owned_modules.append_array(store.RECOVERIES)
	saved.sector_records["orbital_defense"] = {"best_score": 7100}
	check(store.save_profile(saved) == OK, "Existing profile setup")
	var path: String = store.save_path
	check(store.load_profile() == OK, "Load recorded clear")
	await open_hangar()
	activate("View")
	key(KEY_DOWN)
	store.save_path = path + "/unwritable"
	activate("Equip")
	check(current_scene.preview_style == store.STANDARD_STYLE and store.profile.equipped_style == store.STANDARD_STYLE, "Failed equip restores selection")
	store.save_path = path
	key(KEY_DOWN)
	activate("Equip")
	check(store.load_profile() == OK and store.profile.equipped_style == store.CERAMIC, "Keyboard equip persists")
	for starter in [false, true]:
		await open_hangar()
		var gear: Dictionary = store.STARTERS if starter else {
			"primary": "plasma_spreader", "secondary": "warden_missile_rack", "utility": "engine_accelerator"}
		for slot in gear:
			var button := current_scene.find_child(gear[slot], true, false) as CheckBox
			if slot == "primary" and not starter:
				key(KEY_TAB)
				check(root.gui_get_focus_owner() == button, "Tab reaches the next owned primary")
				key(KEY_SPACE)
			else:
				current_scene.get_node("Content/EquipmentScroll").ensure_control_visible(button)
				await process_frame
				click(button)
			check(button.button_pressed and store.profile.equipment[slot] == gear[slot], "Equip " + gear[slot])
		store.profile = {}
		check(store.load_profile() == OK and store.profile.equipment == gear, "Selections survive disk reload")
		check(store.profile.sector_records.orbital_defense.best_score == 7100, "Earlier progress survives equip")
		await open_hangar()
		for slot in gear:
			check(current_scene.find_child(gear[slot], true, false).button_pressed, "Saved choice visible")
		click(current_scene.get_node("Content/Launch"))
		await scene_changed
		var combat := current_scene as Sortie
		check(combat._cannon.module_id == gear.primary and combat._secondary == gear.secondary, "Visible weapons launched")
		check(is_equal_approx(combat._ship.movement_multiplier, 1.0 if starter else 1.25), "Visible utility launched")
		var run := combat.run
		check(run.missile_charges == (2 if starter else 1) and run.shield_energy == 100 and run.lives == 3
				and run.primary_tier == 1 and run.score == 0 and run.pending_unlocks.is_empty(), "Fresh sortie resources")
		run.try_spend_missile()
		run.try_take_hit()
	for suffix in ["", ".bak"]:
		DirAccess.remove_absolute(store.save_path + suffix)
	quit(1 if failed else 0)
