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
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.keycode = code
		event.pressed = down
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


func verify() -> void:
	root.size = Vector2i(720, 960)
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	await process_frame
	var profile := root.get_node("LocalProfile")
	if "--relaunch" in OS.get_cmdline_user_args():
		check(profile.profile.settings.get("secondary_fire", {}).get("key") == KEY_J, "Key persisted")
		check(profile.profile.settings.get("active_shield", {}).get("mouse") == MOUSE_BUTTON_XBUTTON1, "Mouse mapping persisted")
		check(profile.profile.settings.get("Reduced flash", false) and profile.profile.settings.get("Reduced shake", false), "Visual preferences persisted")
		check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")), "Music bus muted after launch")
		var fx := AudioServer.get_bus_index("Effects")
		check(not AudioServer.is_bus_mute(fx) and is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(fx)), 0.99), "Effects gain independently persisted")
	else:
		click("Settings")
		await process_frame
		key(KEY_SPACE)
		click("Reduced shake")
		var sliders := current_scene.find_children("*", "HSlider", true, false)
		sliders[0].grab_focus()
		for i in 100:
			key(KEY_LEFT)
		sliders[1].grab_focus()
		key(KEY_LEFT)
		click("Secondary Fire")
		key(KEY_J)
		await process_frame
		click("Active Shield")
		mouse(Vector2(10, 10), MOUSE_BUTTON_XBUTTON1)
		await process_frame
		click("Back")
	await process_frame
	key(KEY_ENTER)
	await scene_changed
	await physics_frame
	var sortie := current_scene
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
		click("Restore default bindings")
		await process_frame
		click("Back")
	await process_frame
	click("Resume")
	await process_frame
	check(not paused, "Mouse resume")
	if "--relaunch" in OS.get_cmdline_user_args():
		key(KEY_J)
		check(sortie.run.missile_charges == 1, "Old mapping cleared")
		key(KEY_X)
		check(sortie.run.missile_charges == 0, "Default restored in gameplay")
	quit(1 if failures else 0)
