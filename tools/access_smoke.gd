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


# Shared input and assertion helpers for active Core tests.
func verify() -> void:
	check(false,"Use a current Core access test (C12/C13/C14 or R40c)")
	quit(1)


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
