extends SceneTree

var failures := 0


func _initialize() -> void:
	verify.call_deferred()


func check(ok: bool, description: String) -> void:
	if not ok:
		printerr(description)
		failures += 1


func key(code: Key) -> void:
	for down in [true, false]:
		key_event(code, down)


func key_event(code: Key, down: bool, echo := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	event.echo = echo
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func mouse(position: Vector2, index := MOUSE_BUTTON_LEFT) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = position
		event.pressed = down
		event.button_index = index
		root.push_input(event, true)


func click(label: String) -> void:
	for button in current_scene.find_children("*", "BaseButton", true, false):
		if button.text.begins_with(label) and button.is_visible_in_tree():
			mouse(button.get_global_rect().get_center())
			return
	check(false, "Missing visible control " + label)


func capture(label: String) -> void:
	if "--onboarding" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		check(image.get_size() == root.size, "Capture at gameplay scale")
		check(image.save_png("user://h01-%s.png" % label) == OK, "Save " + label)


func verify() -> void:
	root.size = Vector2i(720, 960)
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	await process_frame
	var profile := root.get_node("LocalProfile")
	# Older pinned candidates retain their original single Settings screen.
	var shared_options := root.get_node("Access").has_method("binding_label")
	var notice := current_scene.find_child("RecoveryNotice", true, false) as Label
	if "--unreadable" in OS.get_cmdline_user_args():
		check(notice != null and notice.is_visible_in_tree() and "Starter gear" in notice.text, "Visible starter recovery notice")
		check(profile.resolved_equipment(profile.profile) == profile.STARTERS, "Starter gear active")
		var rewards: Dictionary[StringName, String] = {}
		check(profile.bank_victory(profile.catalog.DEFAULT_ID, rewards, 123) != OK, "Bank blocked")
		activate("Movement drill", true)
		await scene_changed
		check(current_scene.scene_file_path == "res://prototype/arena.tscn", "Title keyboard drill access")
		quit(int(failures > 0))
		return
	check(notice == null, "Healthy or recovered profile has no fallback warning")
	if "--relaunch" in OS.get_cmdline_user_args():
		check(profile.profile.settings.get("secondary_fire", {}).get("key") == KEY_J, "Key persisted")
		check(profile.profile.settings.get("active_shield", {}).get("mouse") == MOUSE_BUTTON_XBUTTON1, "Mouse mapping persisted")
		check(profile.profile.settings.get("Reduced flash", false) and profile.profile.settings.get("Reduced shake", false), "Visual preferences persisted")
		check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")), "Music bus muted after launch")
		var fx := AudioServer.get_bus_index("Effects")
		check(not AudioServer.is_bus_mute(fx) and is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(fx)), 0.10), "Effects gain independently persisted")
	else:
		click("Settings")
		await process_frame
		if shared_options:
			activate("Accessibility", true)
			await process_frame
			activate("Reduced flash", true)
			click("Reduced shake")
			click("Audio")
			await process_frame
		else:
			key(KEY_SPACE)
			click("Reduced shake")
		var sliders := current_scene.find_children("*", "HSlider", true, false)
		sliders[0].grab_focus()
		for i in 100:
			key(KEY_LEFT)
		sliders[1].grab_focus()
		for i in 90:
			key(KEY_LEFT)
		if shared_options:
			activate("Controls", true)
			await process_frame
		click("Secondary Fire")
		key(KEY_J)
		await process_frame
		click("Active Shield")
		mouse(Vector2(10, 10), MOUSE_BUTTON_XBUTTON1)
		await process_frame
		click("Back")
	await process_frame
	var keyboard := "--relaunch" not in OS.get_cmdline_user_args()
	if keyboard:
		check(root.gui_get_focus_owner().text == "Settings", "Title mouse Back restores Settings focus")
		key(KEY_ENTER)
		key(KEY_ESCAPE)
		check(root.gui_get_focus_owner().text == "Settings", "Title Escape restores Settings focus")
	activate("Combat run", keyboard)
	await scene_changed
	await process_frame
	check(current_scene.name == "SectorSelect", "Combat run opens sector select")
	if shared_options:
		var briefing: String = current_scene.options.get_node("Briefing").text
		var access := root.get_node("Access")
		var secondary_label: String = access.binding_label(&"secondary_fire")
		check("J" in secondary_label and ("Secondary: " + secondary_label) in briefing and "Mouse side button 1" in briefing, "Briefing uses remapped secondary and shield")
	await capture("briefing")
	if keyboard:
		key(KEY_TAB)
		key(KEY_ENTER)
	else:
		click("Hangar")
	await scene_changed
	await process_frame
	await capture("hangar")
	if keyboard:
		key(KEY_ESCAPE)
	else:
		click("Back to sector select")
	await scene_changed
	await process_frame
	check(current_scene.name == "SectorSelect" and root.gui_get_focus_owner().text == "Launch sortie",
			"Hangar returns to the briefing with launch focused")
	if keyboard:
		key(KEY_ENTER)
	else:
		click("Launch sortie")
	await scene_changed
	await physics_frame
	var sortie := current_scene
	check(sortie.get_node("%RouteName").text == profile.catalog.sectors[sortie.sector_id].display_name, "Original route HUD")
	await capture("sortie")
	check(not sortie._contact_indicator.visible, "Contact ring starts hidden")
	key(KEY_H)
	check(sortie._contact_indicator.is_visible_in_tree(), "Hit-region action reveals contact ring")
	key(KEY_H)
	check(not sortie._contact_indicator.visible, "Hit-region action hides contact ring")
	root.focus_exited.emit()
	await process_frame
	check(paused and root.gui_get_focus_owner().text == "Resume", "Focus loss pauses with Resume focused")
	root.focus_entered.emit()
	check(paused, "Focus recovery waits for explicit resume")
	key(KEY_ENTER)
	await process_frame
	check(not paused, "Resume restores sortie")
	key(KEY_X)
	check(sortie.run.missile_charges == 2, "Previous key no longer fires")
	key(KEY_J)
	check(sortie.run.missile_charges == 1, "New key fires missile in sortie")
	var shield_press := InputEventMouseButton.new()
	shield_press.position = Vector2(360, 800)
	shield_press.button_index = MOUSE_BUTTON_XBUTTON1
	shield_press.pressed = true
	Input.parse_input_event(shield_press)
	Input.flush_buffered_events()
	await physics_frame
	await process_frame
	check(sortie._shield.mode() != 0 or sortie.run.shield_energy < 100, "New mouse button activates shield")
	shield_press.pressed = false
	Input.parse_input_event(shield_press)
	Input.flush_buffered_events()
	sortie.run.try_take_hit()
	await physics_frame
	await process_frame
	check(sortie._invulnerability_label.visible and sortie._ship.modulate == Color.WHITE and sortie.get_node("Backdrop").position == Vector2.ZERO, "Reduced impact keeps invulnerability cue")
	key(KEY_ESCAPE)
	await process_frame
	check(paused, "Keyboard pause")
	var elapsed: float = sortie.run.elapsed_time
	await physics_frame
	check(sortie.run.elapsed_time == elapsed, "Paused combat clock")
	if "--relaunch" in OS.get_cmdline_user_args():
		click("Settings")
		await process_frame
		if shared_options:
			activate("Controls", true)
			await process_frame
		var before_reset: Dictionary = profile.profile.settings.duplicate(true)
		click("Restore default bindings")
		await process_frame
		check(profile.profile.settings.get("Reduced flash") == before_reset.get("Reduced flash")
				and profile.profile.settings.get("Reduced shake") == before_reset.get("Reduced shake")
				and profile.profile.settings.get("Music") == before_reset.get("Music")
				and profile.profile.settings.get("Effects") == before_reset.get("Effects"), "Controls reset preserves other pages")
		click("Back")
	await process_frame
	if "--relaunch" in OS.get_cmdline_user_args():
		check(paused and root.gui_get_focus_owner().text == "Settings", "Pause Back restores Settings focus")
	activate("Settings", keyboard)
	await process_frame
	key(KEY_ESCAPE)
	check(paused and root.gui_get_focus_owner().text == "Settings" and sortie.run.elapsed_time == elapsed, "Pause Escape restores Settings focus and freezes combat")
	await process_frame
	await process_frame
	click("Resume")
	await process_frame
	check(not paused, "Mouse resume")
	if "--relaunch" in OS.get_cmdline_user_args():
		key(KEY_J)
		check(sortie.run.missile_charges == 1, "Old mapping cleared")
		key(KEY_X)
		check(sortie.run.missile_charges == 0, "Default restored in gameplay")
	var banked: Dictionary = profile.profile.duplicate(true)
	sortie.run.score = 99999
	sortie.run.record_recovery(&"plasma_spreader", "Plasma Spreader")
	key(KEY_ESCAPE)
	await process_frame
	click("Leave sortie for sector select")
	await scene_changed
	await process_frame
	check(not paused and current_scene.name == "SectorSelect", "Pause exit returns to sector select")
	check(profile.load_profile() == OK and profile.profile == banked, "Abandon discards score and recovery")
	key(KEY_ESCAPE)
	await scene_changed
	check(current_scene.name == "Title", "Sector back returns to title")
	await defeat_journey(keyboard, profile)
	await ending_journey(keyboard, profile)
	var drain_until := Time.get_ticks_msec() + 300
	while Time.get_ticks_msec() < drain_until:
		await process_frame
	quit(1 if failures else 0)

# Use actual menu input. Seed prerequisites and fast-forward only the combat state.
func activate(label: String, keyboard: bool) -> void:
	if not keyboard:
		click(label)
		return
	for step in 40:
		var focus := root.gui_get_focus_owner()
		if focus is BaseButton and focus.text.begins_with(label):
			key(KEY_ENTER)
			return
		key(KEY_TAB)
	check(false, "Keyboard focus cannot reach " + label)


func defeat_journey(keyboard: bool, profile: Node) -> void:
	var banked: Dictionary = profile.profile.duplicate(true)
	await process_frame
	activate("Combat run", keyboard)
	await scene_changed
	await process_frame
	activate("Launch sortie", keyboard)
	await scene_changed
	var sortie := current_scene
	var confirm := KEY_SPACE if keyboard else KEY_ENTER
	var route: String = sortie.sector_id
	var gear: Dictionary = sortie._visual_gear.duplicate()
	key_event(confirm, true)
	# Drive hit acceptance deterministically, preserving the public defeat and retry paths.
	for remaining in [2, 1, 0]:
		while sortie.run.invulnerability_remaining > 0.0:
			await physics_frame
		check(sortie.run.try_take_hit() and sortie.run.lives == remaining, "Accepted damage during public sortie")
	await process_frame
	check(sortie._defeat_menu.is_visible_in_tree(), "Zero lives shows Results")
	check(profile.load_profile() == OK and profile.profile == banked, "Defeat preserves banked progress")
	key_event(confirm, true, true)
	key_event(confirm, false)
	await process_frame
	check(sortie._defeat_menu.visible, "Held confirm repeat and release keep Results open")
	key(confirm)
	await process_frame
	check(sortie.run.lives == 3 and not sortie._defeat_menu.visible, "Retry starts a fresh sortie")
	check(sortie.sector_id == route and sortie._visual_gear == gear and sortie._cannon.pulses.is_empty(), "Retry preserves route and gear without a leaked shot")
	key(KEY_ESCAPE)
	await process_frame
	activate("Leave sortie for sector select", keyboard)
	await scene_changed
	await process_frame
	activate("Back to title", keyboard)
	await scene_changed
	await process_frame


func ending_journey(keyboard: bool, profile: Node) -> void:
	var rewards: Dictionary[StringName, String] = {}
	for id in ["orbital_defense", "dead_colony", "crimson_nebula", "the_hive", "event_horizon"]:
		check(profile.bank_victory(id, rewards, 100) == OK, "Seed prerequisite " + id)
	root.size = Vector2i(540, 720)
	await process_frame
	activate("Settings", keyboard)
	await process_frame
	activate("Back", keyboard)
	await process_frame
	activate("Combat run", keyboard)
	await scene_changed
	await process_frame
	activate("Final Armada", keyboard)
	await process_frame
	activate("Hangar", keyboard)
	await scene_changed
	await process_frame
	activate("Back to sector select", keyboard)
	await scene_changed
	await process_frame
	activate("Launch sortie", keyboard)
	await scene_changed
	var sortie := current_scene
	sortie.set_physics_process(false)
	sortie._waves.wave_index = sortie.encounter.waves.size() - 1
	sortie.run.elapsed_time = sortie._waves._wave_started_at + 3
	sortie._physics_process(1.0 / 60.0)
	sortie._terminal.hp.fill(0)
	sortie._physics_process(1.0 / 60.0)
	check("Campaign complete" in sortie.get_node("%ResultTitle").text, "Banked campaign ending")
	activate("Sector select", keyboard)
	await scene_changed
	await process_frame
	activate("Back to title", keyboard)
	await scene_changed
	check(current_scene.name == "Title", "Ending returns through selector to Title")
