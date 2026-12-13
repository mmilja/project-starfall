extends "access_smoke.gd"

const Rules := preload("res://ui/preference_rules.gd")
const SAVE := "user://m01-preferences.save"


func verify() -> void:
	root.size = Vector2i(540, 720)
	var store := root.get_node("LocalProfile")
	var access := root.get_node("Access")
	store.save_path = SAVE
	if "--reopen" in OS.get_cmdline_user_args():
		check(store.load_profile() == OK, "Cold reopen M01 preferences")
		access.apply()
		check(store.profile.sector_records.orbital_defense.best_score == 4321 and "plasma_spreader" in store.profile.owned_modules, "Unrelated migrated progress survives")
		check(store.profile.settings.get("Future setting") == {"value": 7}, "Unknown future setting retained")
		check(store.profile.settings.get("Reduced flash") == true and store.profile.settings.get("Music") == 72, "Page choices cold reopened")
		check("J" in access.binding_label(&"secondary_fire") and "Mouse side button 1" in access.binding_label(&"active_shield"), "Cold binding labels")
		check(Rules.effective(store.profile.settings, "Playfield") == "Classic", "Classic cold default")
		check(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))), 0.72), "Cold actual volume")
		quit(int(failures > 0))
		return
	var legacy: Dictionary = store.fresh_profile()
	legacy.version = 2
	for key in ["completed_objectives", "appearance_choices", "preset_slots", "remix_records"]:
		legacy.erase(key)
	legacy.owned_modules.append("plasma_spreader")
	legacy.sector_records["orbital_defense"] = {"best_score": 4321}
	legacy.settings = {"Music": "broken", "Effects": 80, "Reduced flash": "bad", "Reduced shake": true,
		"primary_fire": {"key": -5, "mouse": MOUSE_BUTTON_LEFT}, "secondary_fire": {"key": KEY_J},
		"active_shield": {"mouse": MOUSE_BUTTON_XBUTTON1}, "drill_pause": {"key": KEY_P},
		"Playfield": "broken", "Future setting": {"value": 7}}
	var file := FileAccess.open(SAVE, FileAccess.WRITE)
	file.store_var(legacy)
	file.close()
	var raw := FileAccess.get_file_as_bytes(SAVE)
	check(store.load_profile() == OK and not store.recovery_required, "Malformed individual settings do not discard valid progress")
	check(FileAccess.get_file_as_bytes(SAVE) == raw, "Opening Options must not rewrite older profile")
	access.apply()
	var settings: Dictionary = store.profile.settings
	check(settings.get("Effects") == 80 and settings.get("Reduced shake") == true, "Valid legacy preferences retained")
	check(not settings.has("Music") and not settings.has("Reduced flash") and not settings.has("Playfield"), "Malformed values fall back")
	check(Rules.effective(settings, "Playfield") == "Classic" and Rules.effective(settings, "Music") == 100, "Validated defaults")
	check(settings.primary_fire == {"mouse": MOUSE_BUTTON_LEFT}, "Corrupt key removed without losing valid mouse")
	check(settings.get("Future setting") == {"value": 7}, "Preserve unknown setting")
	check(store.profile.sector_records.orbital_defense.best_score == 4321 and "plasma_spreader" in store.profile.owned_modules, "Migrate progress")
	check(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Effects"))), 0.8), "Effective legacy audio")
	check(Rules.sanitized({"Music": NAN, "Effects": -15, "Reduced shake": 1, "active_shield": {"mouse": 900}, "secondary_fire": {"key": 123456789}}) == {"Effects": 0.0}, "Nonfinite and out-of-range values are safe")
	for missing in [false, true]:
		var broken: Dictionary = legacy.duplicate(true)
		if missing:
			broken.erase("settings")
		else:
			broken.settings = "bad settings"
		store.save_path = "user://m01-broken-settings-%s.save" % missing
		var broken_file := FileAccess.open(store.save_path, FileAccess.WRITE)
		broken_file.store_var(broken)
		broken_file.close()
		var broken_bytes := FileAccess.get_file_as_bytes(store.save_path)
		check(store.load_profile() == OK and store.profile.settings.is_empty() and store.profile.sector_records.orbital_defense.best_score == 4321, "Missing or malformed settings container recovers defaults without losing valid progress")
		check(FileAccess.get_file_as_bytes(store.save_path) == broken_bytes, "Recovery does not rewrite the saved bytes")
	store.save_path = SAVE
	check(store.load_profile() == OK, "Return to migrated preference fixture")
	access.apply()
	InputMap.action_erase_events(&"drill_hitboxes")
	check(access.binding_label(&"drill_hitboxes") == "Unbound", "Empty effective action is labeled Unbound")
	access.apply()
	check(access.binding_label(&"drill_hitboxes") != "Unbound", "Default action restored")
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	await process_frame
	activate("Settings", true)
	await process_frame
	check(current_scene.options.has_node("OptionsPages"), "Title enters shared Options")
	for page in Rules.PAGES:
		activate(page, true)
		await process_frame
		check(current_scene.settings_page == page, "Keyboard reaches page " + page)
		var focus := root.gui_get_focus_owner() as Control
		check(focus != null and Rect2(Vector2.ZERO, root.get_visible_rect().size).encloses(focus.get_global_rect()), "Page focus entirely visible")
		if "--capture" in OS.get_cmdline_user_args():
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_png("user://m01-%s.png" % page.to_lower()) == OK, "Save page capture " + page)
	check(FileAccess.get_file_as_bytes(SAVE) == raw, "Only navigation wrote no settings")
	click("Accessibility")
	await process_frame
	var toggle: CheckButton
	for b in current_scene.find_children("*", "CheckButton", true, false):
		if b.text == "Reduced flash":
			toggle = b
	check(toggle != null and not toggle.button_pressed, "Invalid flash preference displays default")
	var path: String = store.save_path
	store.save_path += "/missing"
	click("Reduced flash")
	check(not toggle.button_pressed and not store.profile.settings.has("Reduced flash"), "Failed toggle rolls back")
	check("Save failed" in current_scene.message.text and FileAccess.get_file_as_bytes(SAVE) == raw, "Failed write preserves original and explains failure")
	store.save_path = path
	click("Reduced flash")
	check(store.profile.settings.get("Reduced flash") == true, "Successful immediate preference")
	click("Restore Accessibility defaults")
	await process_frame
	check(not store.profile.settings.has("Reduced flash") and not store.profile.settings.has("Reduced shake") and store.profile.settings.get("Effects") == 80 and store.profile.settings.secondary_fire.key == KEY_J, "Accessibility reset only its own values")
	click("Reduced flash")
	click("Audio")
	await process_frame
	var sliders := current_scene.find_children("*", "HSlider", true, false)
	sliders[0].grab_focus()
	store.save_path += "/missing"
	key(KEY_LEFT)
	check(sliders[0].value == 100 and not store.profile.settings.has("Music") and is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))), 1.0), "Failed audio save rolls back both slider and bus")
	store.save_path = path
	for index in 28:
		key(KEY_LEFT)
	check(store.profile.settings.get("Music") == 72, "Actual audio change")
	click("Restore Audio defaults")
	await process_frame
	check(not store.profile.settings.has("Music") and not store.profile.settings.has("Effects") and store.profile.settings.get("Reduced flash") == true and store.profile.settings.secondary_fire.key == KEY_J, "Audio reset preserves accessibility and controls")
	sliders = current_scene.find_children("*", "HSlider", true, false)
	sliders[0].grab_focus()
	for index in 28:
		key(KEY_LEFT)
	check(store.profile.settings.get("Music") == 72, "Set cold audio choice")
	click("Controls")
	await process_frame
	click("Secondary Fire")
	key(KEY_P)
	check("Already used" in current_scene.message.text and store.profile.settings.secondary_fire.key == KEY_J, "Conflicting remap does not replace existing key")
	key(KEY_ESCAPE)
	check(current_scene.settings_open and current_scene.capture.is_empty(), "Escape cancels remap without leaving Options")
	click("Secondary Fire")
	key(KEY_J)
	await process_frame
	click("Active Shield")
	mouse(Vector2(15, 15), MOUSE_BUTTON_XBUTTON1)
	await process_frame
	check("J" in access.binding_label(&"secondary_fire") and "Mouse side button 1" in access.binding_label(&"active_shield"), "Shared remapped labels")
	key(KEY_ESCAPE)
	await process_frame
	check(root.gui_get_focus_owner().text == "Settings" and not current_scene.settings_open, "Physical Escape returns to opener with remapped pause")
	activate("Combat run", true)
	await scene_changed
	await process_frame
	var briefing: String = current_scene.options.get_node("Briefing").text
	check("Secondary:" in briefing and "Mouse side button 1" in briefing, "Current bindings in briefing")
	activate("Launch sortie", true)
	await scene_changed
	await process_frame
	key(KEY_P)
	await process_frame
	check(paused, "Remapped pause still works")
	activate("Settings", true)
	await process_frame
	key(KEY_ESCAPE)
	await process_frame
	check(paused and root.gui_get_focus_owner().text == "Settings", "Options exit preserves pause with remapped input")
	activate("Resume", true)
	await process_frame
	check(not paused, "Explicit Resume returns gameplay")
	key(KEY_P)
	await process_frame
	activate("Leave sortie for title", true)
	await scene_changed
	await process_frame
	activate("Movement drill", true)
	await scene_changed
	await process_frame
	var hints: Label = current_scene.get_node("PracticeRange/BindingHints")
	check(("Pause: " + access.binding_label(&"drill_pause")) in hints.text and ("Fire: " + access.binding_label(&"primary_fire")) in hints.text, "Drill uses effective remapped controls")
	check(hints.position.y + hints.size.y <= 200.0, "Tutorial binding hints stay outside the lane area")
	current_scene.queue_free()
	await process_frame
	var drain := Time.get_ticks_msec() + 400
	while Time.get_ticks_msec() < drain:
		await process_frame
	print("M01 preference migration, reset, failed-write, keyboard/mouse and pause checks: ", failures, " failures")
	quit(int(failures > 0))
