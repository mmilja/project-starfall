extends RefCounted

const ACTIONS := ["steer_left", "steer_right", "primary_fire", "secondary_fire", "active_shield",
	"drill_pause", "drill_restart", "drill_hitboxes"]
const BUSES := ["Music", "Effects", "Warning Signals"]
const DisplayPolicy := preload("res://ui/display_policy.gd")
const PAGES := ["Display", "Playfield", "Controls", "Accessibility", "Audio"]

# Only existing M01 preferences are implemented here. M02/M04/M05 add the
# preferences they own without changing unrelated values during migration.
const DEFAULTS := {"Playfield": "Classic", "Reduced flash": false, "Reduced shake": false,
	"Music": 100, "Effects": 100, "Warning Signals": 100,
	"UI scale": 100, "High contrast": false, "Warning outlines": false, "Background Brightness": 100, "Background Motion": true, "Gameplay Effects": "Standard", "Primary fire mode": "Hold"}


static func sanitized(raw: Dictionary) -> Dictionary:
	var values := raw.duplicate(true)
	if values.has("display"):
		values.display = DisplayPolicy.sanitized(values.display)
	for bus in BUSES:
		if values.has(bus):
			var volume: Variant = values[bus]
			if not ((volume is float or volume is int) and is_finite(float(volume))):
				values.erase(bus)
			elif float(volume) < 0 or float(volume) > 100:
				values[bus] = clampf(float(volume), 0.0, 100.0)
	for flag in ["Reduced flash", "Reduced shake", "High contrast", "Warning outlines", "Background Motion"]:
		if values.has(flag) and values[flag] is not bool:
			values.erase(flag)
	if values.has("UI scale") and (values["UI scale"] is not int or values["UI scale"] not in [100, 125, 150, 175]):
		values.erase("UI scale")
	if values.has("Background Brightness"):
		var level: Variant = values["Background Brightness"]
		if not ((level is float or level is int) and is_finite(float(level))):
			values.erase("Background Brightness")
		else:
			values["Background Brightness"] = clampf(float(level), 20.0, 100.0)
	if values.has("Primary fire mode") and values["Primary fire mode"] not in ["Hold", "Toggle"]:
		values.erase("Primary fire mode")
	if values.has("Gameplay Effects") and values["Gameplay Effects"] not in ["Low", "Standard"]:
		values.erase("Gameplay Effects")
	if values.has("Playfield") and values["Playfield"] not in ["Classic", "Wide"]:
		values.erase("Playfield")
	for action in ACTIONS:
		if not values.has(action):
			continue
		if values[action] is not Dictionary:
			values.erase(action)
			continue
		var bindings: Dictionary = values[action]
		if bindings.has("key"):
			var key: Variant = bindings["key"]
			if not _valid_key(key):
				bindings.erase("key")
		if bindings.has("mouse"):
			var button: Variant = bindings["mouse"]
			if not (button is int and button >= 0 and button <= MOUSE_BUTTON_XBUTTON2):
				bindings.erase("mouse")
		if bindings.is_empty():
			values.erase(action)
	return values


static func _valid_key(value: Variant) -> bool:
	if value is not int or value < 0 or value >= KEY_UNKNOWN:
		return false
	if value == 0:
		return true # Existing saves use zero to retain the default.
	# Avoid passing corrupted modifier masks or invalid Unicode into the key label API.
	if value > 0x10ffff and value < KEY_SPECIAL:
		return false
	if value >= 0xd800 and value <= 0xdfff:
		return false
	var label := OS.get_keycode_string(value)
	return not label.is_empty() and OS.find_keycode_from_string(label) == value


static func effective(raw: Dictionary, key: String) -> Variant:
	var values := sanitized(raw)
	if key == "Warning Signals":
		return values.get(key, values.get("Effects", DEFAULTS["Effects"]))
	return values.get(key, DEFAULTS.get(key))


static func page_reset(raw: Dictionary, page: String) -> Dictionary:
	var values := raw.duplicate(true)
	var keys := []
	match page:
		"Display":
			pass # M02 owns persisted display settings.
		"Playfield":
			keys = ["Playfield"]
		"Controls":
			keys = ACTIONS + ["Primary fire mode"]
		"Accessibility":
			keys = ["Reduced flash", "Reduced shake", "UI scale", "High contrast", "Warning outlines", "Background Brightness", "Background Motion", "Gameplay Effects"]
		"Audio":
			keys = BUSES
	for key in keys:
		values.erase(key)
	return sanitized(values)
