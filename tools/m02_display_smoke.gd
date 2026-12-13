extends "access_smoke.gd"

const Policy := preload("res://ui/display_policy.gd")
const RunState := preload("res://combat/run_state.gd")
const SAVE := "user://m02-display-test.save"
var display: Node
var store: Node


func verify() -> void:
	policy_checks()
	display = root.get_node("DisplayRuntime")
	store = root.get_node("LocalProfile")
	store.save_path = SAVE
	if not display.available():
		if "--reopen" not in OS.get_cmdline_user_args():
			await headless_mapping()
		print("M02 pure display policy and viewport mapping passed; graphical checks require a connected display")
		quit(int(failures > 0))
		return
	if "--reopen" in OS.get_cmdline_user_args():
		check(store.load_profile() == OK, "Cold display profile reopen")
		var before: Dictionary = store.profile.duplicate(true)
		await display._startup()
		check(display.effective().mode == "Windowed" and display.effective().window_size == before.settings.display.window_size, "Cold reopen restores confirmed window")
		check(store.profile == before and store.profile.settings.get("Reduced flash") == true, "Cold display read preserves non-display preferences")
		# A formerly selected display and oversized window are unavailable now.
		var invalid: Dictionary = store.profile.duplicate(true)
		invalid.settings.display.screen_rect = Rect2i(Vector2i(-200000, -200000), Vector2i(640, 480))
		invalid.settings.display.window_size = Vector2i(99999, 99999)
		check(store.save_profile(invalid) == OK and store.load_profile() == OK, "Write unavailable saved display fixture")
		await display._startup()
		check(display.effective().mode == "Windowed" and "safe window" in display.message and store.profile.settings.get("Reduced flash") == true, "Unavailable saved display safely falls back")
		quit(int(failures > 0))
		return

	var value: Dictionary = store.fresh_profile()
	value.settings = {"Reduced flash": true, "Effects": 35, "Future setting": {"keep": true}}
	check(store.save_profile(value) == OK, "Isolated display preference profile")
	root.get_node("Access").apply()
	change_scene_to_file(ProjectSettings.get_setting("application/run/main_scene"))
	await scene_changed
	await process_frame
	activate("Settings", true)
	await process_frame
	check(current_scene.options.has_node("OptionsPages"), "Title opens Options")
	var primary: int = DisplayServer.get_primary_screen()
	var initial: Dictionary = display.default_config()
	check(initial.window_size.x > 0 and initial.window_size.y > 0, "Primary safe window")
	var before: Dictionary = store.profile.duplicate(true)
	await choose_mode("Windowed")
	await choose_screen(primary)
	var sizes: Array = display.presets(primary)
	print("M02 native display inventory: ", display.displays(), " window sizes=", sizes)
	if Vector2i(540, 720) in sizes:
		await choose_size(Vector2i(540, 720))
	else:
		print("Portrait 540x720 decorated size unavailable in this work area")
		await choose_size(initial.window_size)
	select_value("DisplayFrameCap", 60)
	await process_frame
	var sync: CheckButton = current_scene.find_child("DisplayVSync", true, false)
	if sync.button_pressed:
		current_scene.options.get_node("OptionsScroll").ensure_control_visible(sync)
		await process_frame
		mouse(sync.get_global_rect().get_center())
	await apply_preview()
	if not display.previewing:
		await finish()
		return
	check(display.effective().mode == "Windowed" and Engine.max_fps == 60 and DisplayServer.window_get_vsync_mode() == DisplayServer.VSYNC_DISABLED, "Effective native window and pacing")
	check(store.profile == before, "Preview has not banked preferences")
	await keep_preview()
	check(store.profile.settings.has("display") and store.profile.settings.display.frame_cap == 60 and not store.profile.settings.display.vsync, "Keep persists only after confirmation")
	check(store.profile.settings.get("Reduced flash") == true and store.profile.settings.get("Effects") == 35 and store.profile.settings.get("Future setting") == {"keep": true}, "Display write preserves accessibility, audio and unknown fields")
	var kept: Dictionary = store.profile.duplicate(true)
	var windowed: Dictionary = display.effective()

	for size in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440)]:
		if size not in sizes:
			print("Not offered on this work area: ", size)
			continue
		await choose_size(size)
		await apply_preview()
		if not display.previewing:
			await finish()
			return
		check(root.size == size, "Supported real window size " + str(size))
		await revert_preview(false)
		check(display.effective().window_size == windowed.window_size and store.profile == kept, "Revert restores previous size without save")

	# Invalid size rejected before a risky mutation. Use the same controller path.
	var invalid := windowed.duplicate(true)
	invalid.window_size = Vector2i(99999, 99999)
	check(not await display.begin(invalid), "Unsupported window size refused")
	check(display.effective().window_size == windowed.window_size and store.profile == kept, "Unsupported input leaves configuration intact")
	current_scene._settings("Display")
	await process_frame

	await choose_mode("Borderless Fullscreen")
	check(current_scene.find_child("DisplaySize", true, false).disabled, "Borderless offers no separate resolution selection")
	await apply_preview()
	if not display.previewing:
		await finish()
		return
	check(display.effective().mode == "Borderless Fullscreen" and root.size == DisplayServer.screen_get_size(root.current_screen), "Borderless matches current desktop resolution")
	await keep_preview()
	check(store.profile.settings.display.mode == "Borderless Fullscreen", "Borderless confirmed")
	await choose_mode("Fullscreen")
	check(current_scene.find_child("DisplaySize", true, false).disabled, "Only current desktop resolution offered by native fullscreen backend")
	await apply_preview()
	if not display.previewing:
		await finish()
		return
	check(display.effective().mode == "Fullscreen" and root.size == DisplayServer.screen_get_size(root.current_screen), "Actual exclusive fullscreen desktop mode")
	await revert_preview(true)
	check(display.effective().mode == "Borderless Fullscreen", "Escape restores previous fullscreen mode")
	await choose_mode("Fullscreen")
	await apply_preview()
	if not display.previewing:
		await finish()
		return
	await keep_preview()
	check(store.profile.settings.display.mode == "Fullscreen", "Fullscreen confirmed")
	await choose_mode("Windowed")
	await choose_size(windowed.window_size)
	await apply_preview()
	if not display.previewing:
		await finish()
		return
	await keep_preview()
	check(display.effective().mode == "Windowed", "Return to resizable window")
	var confirmed: Dictionary = store.profile.duplicate(true)
	var path: String = store.save_path
	store.save_path += "/missing"
	await choose_mode("Borderless Fullscreen")
	await apply_preview()
	if not display.previewing:
		await finish()
		return
	await keep_preview()
	store.save_path = path
	check(display.effective().mode == "Windowed" and store.profile == confirmed and "Could not save" in display.message, "Failed display save rolls back native mode and profile")

	if display.displays().size() > 1:
		for entry in display.displays():
			if entry.index == primary:
				continue
			await choose_screen(entry.index)
			await choose_mode("Borderless Fullscreen")
			await apply_preview()
			if not display.previewing:
				await finish()
				return
			check(root.current_screen == entry.index, "Native second monitor")
			await revert_preview(false)
			break
	else:
		print("Second display and physical unplug unavailable; topology policy checked separately")

	activate("Back", true)
	await process_frame
	check(root.gui_get_focus_owner().text == "Settings", "Display Back restores opener")
	activate("Combat run", true)
	await scene_changed
	await process_frame
	activate("Launch sortie", true)
	await scene_changed
	await process_frame
	key(KEY_ESCAPE)
	await process_frame
	check(paused, "Public sortie is paused")
	var sortie := current_scene
	var elapsed: float = sortie.run.elapsed_time
	activate("Settings", true)
	await process_frame
	await choose_mode("Borderless Fullscreen")
	await apply_preview()
	if not display.previewing:
		await finish()
		return
	check(paused and current_scene == sortie and sortie.run.elapsed_time == elapsed, "Display preview preserves paused sortie")
	# Simulate delivered focus callbacks; this does not assert a physical monitor unplug.
	root.focus_exited.emit()
	root.focus_entered.emit()
	var started := Time.get_ticks_msec()
	while display.previewing or display.busy:
		if Time.get_ticks_msec() - started > 20000:
			check(false, "Display confirmation did not time out")
			break
		await process_frame
	await process_frame
	check(Time.get_ticks_msec() - started >= 13000 and display.effective().mode == "Windowed", "Real monotonic confirmation timeout restores prior mode")
	check(paused and current_scene == sortie and sortie.run.elapsed_time == elapsed and store.profile == confirmed, "Timeout and focus events leave combat paused, no new save")
	activate("Back", true)
	await process_frame
	activate("Resume", true)
	await process_frame
	check(not paused and current_scene == sortie, "Explicit Resume returns same sortie")
	await mouse_reaches(sortie, 155.0)
	key(KEY_ESCAPE)
	await process_frame
	activate("Settings", true)
	await process_frame
	await choose_mode("Borderless Fullscreen")
	await apply_preview()
	if not display.previewing:
		await finish()
		return
	await keep_preview()
	activate("Back", true)
	await process_frame
	activate("Resume", true)
	await process_frame
	await mouse_reaches(sortie, 565.0)
	key(KEY_ESCAPE)
	await process_frame
	activate("Settings", true)
	await process_frame
	await choose_mode("Windowed")
	await choose_size(windowed.window_size)
	await apply_preview()
	if not display.previewing:
		await finish()
		return
	await keep_preview()
	check(store.profile.settings.display.mode == "Windowed", "Return to the cold-reopen window")
	await finish()


func mouse_reaches(sortie: Node, x: float) -> void:
	await mouse_reaches_ship(sortie._ship, x)


func mouse_reaches_ship(ship: Node, x: float) -> void:
	# Final transform includes both stretch and aspect-preserving letterbox offset.
	var event := InputEventMouseMotion.new()
	event.position = root.get_final_transform() * Vector2(x, 500.0)
	event.global_position = event.position
	event.relative = Vector2.RIGHT
	event.screen_relative = Vector2.RIGHT
	root.push_input(event)
	for step in range(90):
		await physics_frame
		if absf(ship.position.x - x) <= 0.5:
			break
	check(ship.used_mouse and absf(ship.position.x - x) <= 0.5, "Mouse target maps to the visible logical field " + str(x))


func headless_mapping() -> void:
	root.size = Vector2i(540, 720)
	change_scene_to_file("res://prototype/arena.tscn")
	await scene_changed
	await process_frame
	var ship := current_scene.get_node("Vanguard")
	await mouse_reaches_ship(ship, 155.0)
	root.size = Vector2i(1280, 720)
	await process_frame
	check(root.get_final_transform().origin.x > 0 and root.get_visible_rect().size == Vector2(720, 960), "Landscape full field letterboxed, not cropped")
	await mouse_reaches_ship(ship, 565.0)
	current_scene.queue_free()
	await process_frame
	var drain := Time.get_ticks_msec() + 400
	while Time.get_ticks_msec() < drain:
		await process_frame


func policy_checks() -> void:
	var work := Rect2i(Vector2i(-1920, 0), Vector2i(1920, 1040))
	var chrome := Vector2i(16, 40)
	var choices := Policy.window_presets(work, chrome)
	check(Vector2i(540, 720) in choices and Vector2i(1280, 720) in choices and Vector2i(1920, 1080) not in choices, "Filter window presets using decorated work area")
	var small := Rect2i(0, 0, 480, 600)
	var safe := Policy.safe_client_size(small, chrome)
	check(safe.x < 540 and Policy.fits(small, safe, chrome), "Small display safe fit")
	check(work.encloses(Rect2i(Policy.centered_outer_position(work, Vector2i(540, 720), chrome), Vector2i(540, 720) + chrome)), "Negative-origin screen is centered")
	var config := Policy.defaults()
	config.screen_rect = work
	var screens: Array[Dictionary] = [{"index": 1, "rect": work, "work": work}]
	check(Policy.resolve_screen(screens, config) == 1, "Display index reorder follows saved rectangle")
	screens.clear()
	check(Policy.resolve_screen(screens, config) == -1, "Disconnected display no longer resolves")
	check(Policy.sanitized({"mode": "bad", "window_size": Vector2i(-50, 0), "frame_cap": 47}) == Policy.defaults(), "Malformed display preferences use validated defaults")
	var a := RunState.new()
	var b := RunState.new()
	var prior := Engine.max_fps
	Engine.max_fps = 60
	for i in 300:
		a.advance(1.0 / 60.0)
	Engine.max_fps = 120
	for i in 300:
		b.advance(1.0 / 60.0)
	Engine.max_fps = prior
	check(a.elapsed_time == b.elapsed_time and a.lives == b.lives and a.primary_tier == b.primary_tier, "Frame pacing does not change fixed simulation steps")


func select_value(node_name: String, value: Variant) -> void:
	var item: OptionButton = current_scene.find_child(node_name, true, false)
	for index in item.item_count:
		if item.get_item_metadata(index) == value:
			item.select(index)
			item.item_selected.emit(index)
			return
	check(false, "Missing option " + node_name + ": " + str(value))


func choose_mode(mode: String) -> void:
	select_value("DisplayMode", mode)
	await process_frame


func choose_screen(index: int) -> void:
	var item: OptionButton = current_scene.find_child("DisplayScreen", true, false)
	for i in item.item_count:
		if item.get_item_metadata(i).index == index:
			item.select(i)
			item.item_selected.emit(i)
			await process_frame
			return
	check(false, "Missing active display")


func choose_size(size: Vector2i) -> void:
	select_value("DisplaySize", size)
	await process_frame


func apply_preview() -> void:
	var button: Button = current_scene.find_child("ApplyDisplay", true, false)
	# In live sorties navigation is a child CanvasLayer, not the scene root.
	var scroll: ScrollContainer = current_scene.find_child("OptionsScroll", true, false)
	if button == null or scroll == null:
		check(false, "Display page could not reach Apply from current entry point")
		return
	scroll.ensure_control_visible(button)
	await process_frame
	mouse(button.get_global_rect().get_center())
	await settle()
	check(display.previewing and root.gui_get_focus_owner().text == "Revert", "15-second preview with Revert initially focused")
	check(display.remaining_seconds() >= 13, "Confirmation begins at 15 seconds")


func keep_preview() -> void:
	activate("Keep Display Settings", true)
	await settle()


func revert_preview(escape: bool) -> void:
	if escape:
		key(KEY_ESCAPE)
	else:
		click("Revert")
	await settle()


func settle() -> void:
	await process_frame
	var started := Time.get_ticks_msec()
	while display.busy:
		if Time.get_ticks_msec() - started > 7000:
			check(false, "Native display transition did not settle")
			break
		await process_frame
	await process_frame


func finish() -> void:
	if current_scene:
		current_scene.queue_free()
	await process_frame
	var until := Time.get_ticks_msec() + 400
	while Time.get_ticks_msec() < until:
		await process_frame
	print("M02 display policy/runtime checks: ", failures, " failures")
	quit(int(failures > 0))
