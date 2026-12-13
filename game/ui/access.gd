extends Node

const ACTIONS := ["steer_left", "steer_right", "primary_fire", "secondary_fire", "active_shield",
	"drill_pause", "drill_restart", "drill_hitboxes"]
const BUSES := ["Music", "Effects"]
var defaults := {}


func _ready() -> void:
	for action in ACTIONS:
		defaults[action] = InputMap.action_get_events(action)
	for bus in BUSES:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	apply()


func apply() -> void:
	var settings: Dictionary = get_node("/root/LocalProfile").profile.settings
	for bus in BUSES:
		var volume := clampf(float(settings.get(bus, 100)), 0, 100)
		var index := AudioServer.get_bus_index(bus)
		AudioServer.set_bus_mute(index, volume == 0)
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume, 0.01) / 100))
	for action in ACTIONS:
		Input.action_release(action)
		InputMap.action_erase_events(action)
		var bindings: Dictionary = settings.get(action, {}) if settings.get(action, {}) is Dictionary else {}
		var key: int = bindings.get("key", 0)
		var button: int = bindings.get("mouse", 0)
		for event: InputEvent in defaults[action]:
			if event is InputEventKey and key != 0:
				continue
			if event is InputEventMouseButton and button != 0:
				continue
			InputMap.action_add_event(action, event)
		if key > 0:
			var replacement := InputEventKey.new()
			replacement.physical_keycode = key
			InputMap.action_add_event(action, replacement)
		if button > 0:
			var replacement := InputEventMouseButton.new()
			replacement.button_index = button
			InputMap.action_add_event(action, replacement)


func save(settings: Dictionary) -> bool:
	var candidate: Dictionary = get_node("/root/LocalProfile").profile.duplicate(true)
	candidate.settings = settings
	if get_node("/root/LocalProfile").save_profile(candidate) != OK:
		return false
	apply()
	return true


var _confirm_held := false


func require_fresh_confirm() -> void:
	_confirm_held = Input.is_action_pressed("ui_accept")


func _input(event: InputEvent) -> void:
	if _confirm_held and event.is_action("ui_accept"):
		if not event.is_pressed():
			_confirm_held = false
		get_viewport().set_input_as_handled()
