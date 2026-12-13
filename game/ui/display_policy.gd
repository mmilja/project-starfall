extends RefCounted

const MODES := ["Windowed", "Borderless Fullscreen", "Fullscreen"]
const CAPS := [0, 30, 60, 120, 144, 240]
const MINIMUM := Vector2i(540, 720)
const PRESETS: Array[Vector2i] = [
	Vector2i(540, 720), Vector2i(720, 960), Vector2i(900, 1200),
	Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080),
	Vector2i(2560, 1440), Vector2i(3840, 2160),
]


static func defaults() -> Dictionary:
	return {"mode": MODES[0], "screen": 0, "screen_rect": Rect2i(),
		"window_size": MINIMUM, "position": Vector2i.ZERO, "has_position": false,
		"vsync": true, "frame_cap": 0}


static func sanitized(value: Variant) -> Dictionary:
	var result := defaults()
	if value is not Dictionary:
		return result
	if value.get("mode") in MODES:
		result.mode = value.mode
	if value.get("screen") is int and value.screen >= 0:
		result.screen = value.screen
	if value.get("screen_rect") is Rect2i and value.screen_rect.size.x > 0 and value.screen_rect.size.y > 0:
		result.screen_rect = value.screen_rect
	if value.get("window_size") is Vector2i and value.window_size.x > 0 and value.window_size.y > 0:
		result.window_size = value.window_size
	if value.get("position") is Vector2i and value.get("has_position") == true:
		result.position = value.position
		result.has_position = true
	if value.get("vsync") is bool:
		result.vsync = value.vsync
	if value.get("frame_cap") is int and value.frame_cap in CAPS:
		result.frame_cap = value.frame_cap
	return result


static func window_presets(work_area: Rect2i, chrome: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for client in PRESETS:
		if fits(work_area, client, chrome):
			result.append(client)
	return result


static func fits(work_area: Rect2i, client: Vector2i, chrome: Vector2i) -> bool:
	return client.x > 0 and client.y > 0 and client.x <= work_area.size.x - chrome.x and client.y <= work_area.size.y - chrome.y


static func safe_client_size(work_area: Rect2i, chrome: Vector2i) -> Vector2i:
	var available := work_area.size - chrome
	if available.x <= 0 or available.y <= 0:
		return Vector2i.ZERO
	var ratio := minf(1.0, minf(float(available.x) / MINIMUM.x, float(available.y) / MINIMUM.y))
	return Vector2i(maxi(1, floori(MINIMUM.x * ratio)), maxi(1, floori(MINIMUM.y * ratio)))


static func centered_outer_position(work_area: Rect2i, client: Vector2i, chrome: Vector2i) -> Vector2i:
	return work_area.position + (work_area.size - client - chrome) / 2


# Screen indices may be reordered. A saved rectangle is a hint, not a hardware ID.
static func resolve_screen(display_list: Array[Dictionary], requested: Dictionary) -> int:
	var hint: Rect2i = requested.screen_rect
	for entry in display_list:
		if hint.has_area() and entry.rect == hint:
			return entry.index
	if hint.has_area():
		return -1
	for entry in display_list:
		if entry.index == requested.screen:
			return entry.index
	return -1
