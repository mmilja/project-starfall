extends Node

signal preview_finished

const Policy := preload("res://ui/display_policy.gd")
const CONFIRM_MSEC := 15000
var busy := false
var previewing := false
var deadline_msec := 0
var message := ""
var _before: Dictionary = {}
var _requested: Dictionary = {}
var _chrome := Vector2i(16, 40)
var _inset := Vector2i(8, 32)
var _topology: Array[Rect2i] = []
var _last_screen := Rect2i()
var _next_poll := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_startup.call_deferred()


func available() -> bool:
	return DisplayServer.get_name() != "headless" and DisplayServer.get_screen_count() > 0


func displays() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not available():
		return result
	for index in DisplayServer.get_screen_count():
		result.append({"index": index,
			"rect": Rect2i(DisplayServer.screen_get_position(index), DisplayServer.screen_get_size(index)),
			"work": DisplayServer.screen_get_usable_rect(index)})
	return result


func _entry(index: int) -> Dictionary:
	for entry in displays():
		if entry.index == index:
			return entry
	return {}


func _measure_chrome() -> void:
	if not available() or get_window().mode != Window.MODE_WINDOWED:
		return
	var actual := DisplayServer.window_get_size_with_decorations() - get_window().size
	if actual.x >= 0 and actual.y >= 0 and actual.x < 160 and actual.y < 160:
		_chrome = actual
		_inset = get_window().position - DisplayServer.window_get_position_with_decorations()


func presets(index: int) -> Array[Vector2i]:
	var entry := _entry(index)
	if entry.is_empty():
		return []
	_measure_chrome()
	return Policy.window_presets(entry.work, _chrome)


func _mode_name() -> String:
	match get_window().mode:
		Window.MODE_FULLSCREEN:
			return Policy.MODES[1]
		Window.MODE_EXCLUSIVE_FULLSCREEN:
			return Policy.MODES[2]
	return Policy.MODES[0]


func effective() -> Dictionary:
	var saved := Policy.sanitized(get_node("/root/LocalProfile").profile.settings.get("display"))
	if not available():
		return saved
	_measure_chrome()
	var window := get_window()
	var screen := _entry(window.current_screen)
	if screen.is_empty():
		return saved
	saved.mode = _mode_name()
	saved.screen = window.current_screen
	saved.screen_rect = screen.rect
	if saved.mode == "Windowed":
		saved.window_size = window.size
		saved.position = window.position
		saved.has_position = true
	saved.vsync = DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED
	saved.frame_cap = Engine.max_fps
	return saved


func effective_label() -> String:
	if not available():
		return "Display settings unavailable without a graphical display."
	return "%s · Display %d · %d × %d\nVSync %s · Frame limit %s" % [
		_mode_name(), get_window().current_screen + 1, get_window().size.x, get_window().size.y,
		"On" if DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED else "Off",
		"Unlimited" if Engine.max_fps == 0 else str(Engine.max_fps)]


func default_config() -> Dictionary:
	var result := Policy.defaults()
	if not available():
		return result
	var index := DisplayServer.get_primary_screen()
	var entry := _entry(index)
	if entry.is_empty():
		return result
	result.screen = index
	result.screen_rect = entry.rect
	_measure_chrome()
	var safe := Policy.safe_client_size(entry.work, _chrome)
	if safe != Vector2i.ZERO:
		result.window_size = safe
	return result


func _snapshot() -> Dictionary:
	var result := effective()
	result.raw_mode = get_window().mode
	result.raw_vsync = DisplayServer.window_get_vsync_mode()
	return result


func _startup() -> void:
	if not available():
		return
	_measure_chrome()
	_update_topology()
	var settings: Dictionary = get_node("/root/LocalProfile").profile.settings
	if not settings.has("display"):
		return # Preserve normal project/command-line window dimensions.
	busy = true
	var requested := Policy.sanitized(settings.display)
	if not await _apply(requested):
		var restored := await _safe()
		message = "Saved display settings were unavailable; using a safe window." if restored else "Display unavailable; reconnect a display to restore a window."
	busy = false
	_update_topology()
	preview_finished.emit()


func _native_mode(name_text: String) -> Window.Mode:
	if name_text == Policy.MODES[1]:
		return Window.MODE_FULLSCREEN
	if name_text == Policy.MODES[2]:
		return Window.MODE_EXCLUSIVE_FULLSCREEN
	return Window.MODE_WINDOWED


func _matches(config: Dictionary, index: int) -> bool:
	if not available() or _entry(index).is_empty():
		return false
	var window := get_window()
	if window.mode != _native_mode(config.mode) or window.current_screen != index:
		return false
	if Engine.max_fps != config.frame_cap or (DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED) != config.vsync:
		return false
	if config.mode == "Windowed":
		_measure_chrome()
		var entry := _entry(index)
		var decorated := Rect2i(DisplayServer.window_get_position_with_decorations(), DisplayServer.window_get_size_with_decorations())
		return window.size == config.window_size and entry.work.encloses(decorated)
	return window.size == _entry(index).rect.size


func _apply(config: Dictionary) -> bool:
	if not available():
		return false
	var index := Policy.resolve_screen(displays(), config)
	if index < 0:
		return false
	var entry := _entry(index)
	if config.mode == "Windowed" and not Policy.fits(entry.work, config.window_size, _chrome):
		return false
	var window := get_window()
	# Leave either fullscreen mode before moving or sizing the window.
	window.mode = Window.MODE_WINDOWED
	window.borderless = false
	window.unresizable = false
	for i in 3:
		await get_tree().process_frame
	if not available() or _entry(index).is_empty():
		return false
	window.current_screen = index
	if config.mode == "Windowed":
		_measure_chrome()
		if not Policy.fits(entry.work, config.window_size, _chrome):
			return false
		window.size = config.window_size
		var outer := Policy.centered_outer_position(entry.work, config.window_size, _chrome)
		if config.has_position:
			var prior_outer: Vector2i = config.position - _inset
			if entry.work.encloses(Rect2i(prior_outer, config.window_size + _chrome)):
				outer = prior_outer
		window.position = outer + _inset
	else:
		window.mode = _native_mode(config.mode)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if config.vsync else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = config.frame_cap
	var until := Time.get_ticks_msec() + 1800
	# Window manager notifications may follow the property assignment.
	for i in 3:
		await get_tree().process_frame
	while Time.get_ticks_msec() < until:
		if _matches(config, index):
			return true
		await get_tree().process_frame
	return false


func begin(request: Dictionary) -> bool:
	if busy or previewing or not available():
		return false
	busy = true
	_before = _snapshot()
	_requested = Policy.sanitized(request)
	if not await _apply(_requested):
		var restored := await _restore()
		busy = false
		message = "Display change unavailable; previous or safe window restored." if restored else "Display unavailable; reconnect a display to restore a window."
		_update_topology()
		return false
	previewing = true
	deadline_msec = Time.get_ticks_msec() + CONFIRM_MSEC
	busy = false
	message = ""
	_update_topology()
	return true


func remaining_seconds() -> int:
	return maxi(0, ceili(float(deadline_msec - Time.get_ticks_msec()) / 1000.0))


func keep() -> void:
	if busy or not previewing:
		return
	if Time.get_ticks_msec() >= deadline_msec or not _matches(_requested, Policy.resolve_screen(displays(), _requested)):
		await revert("Display changed or confirmation expired.")
		return
	var accepted := effective()
	accepted.window_size = _requested.window_size
	var settings: Dictionary = get_node("/root/LocalProfile").profile.settings.duplicate(true)
	settings.display = accepted
	if not get_node("/root/Access").save(settings):
		await revert("Could not save display settings.")
		return
	message = "Display settings kept."
	_finish()


func revert(reason := "Display settings reverted.") -> void:
	if busy or not previewing:
		return
	busy = true
	previewing = false
	var restored := await _restore()
	message = reason + (" Previous or safe window restored." if restored else " Display unavailable; reconnect a display to restore a window.")
	busy = false
	_finish()


func _finish() -> void:
	previewing = false
	_before.clear()
	_requested.clear()
	deadline_msec = 0
	_update_topology()
	preview_finished.emit()


func _restore() -> bool:
	if not _before.is_empty() and await _apply(_before):
		DisplayServer.window_set_vsync_mode(_before.raw_vsync)
		return true
	return await _safe()


func _safe() -> bool:
	if not available():
		return false
	var fallback := default_config()
	if not _before.is_empty():
		fallback.vsync = _before.vsync
		fallback.frame_cap = _before.frame_cap
	else:
		fallback.vsync = DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED
		fallback.frame_cap = Engine.max_fps
	return await _apply(fallback)


func _update_topology() -> void:
	_topology.clear()
	for entry in displays():
		_topology.append(entry.rect)
	var current := _entry(get_window().current_screen)
	_last_screen = current.get("rect", Rect2i())


func _process(_delta: float) -> void:
	if busy or not available():
		return
	if previewing and Time.get_ticks_msec() >= deadline_msec:
		revert("Display confirmation timed out.")
		return
	if Time.get_ticks_msec() < _next_poll:
		return
	_next_poll = Time.get_ticks_msec() + 250
	var now: Array[Rect2i] = []
	for entry in displays():
		now.append(entry.rect)
	if now != _topology:
		if previewing and Policy.resolve_screen(displays(), _requested) < 0:
			revert("The selected display disconnected.")
		elif not previewing and _last_screen.has_area() and _last_screen not in now:
			_recover_monitor()
		else:
			_update_topology()
	elif not previewing:
		_last_screen = _entry(get_window().current_screen).get("rect", Rect2i())


func _recover_monitor() -> void:
	busy = true
	var restored := await _safe()
	message = "The active display disconnected; using a safe window." if restored else "Display disconnected; reconnect a display to restore a window."
	busy = false
	_update_topology()
	preview_finished.emit()
