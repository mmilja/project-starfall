extends Node

const Preferences := preload("res://ui/preference_rules.gd")
const ACTIONS := Preferences.ACTIONS
const BUSES := Preferences.BUSES
var defaults := {}


func _ready() -> void:
	if preload("res://rc/private_scope.gd").valid():
		for event in InputMap.action_get_events(&"secondary_fire"):
			if event is InputEventMouseButton:
				var right := event.duplicate() as InputEventMouseButton
				right.button_index = MOUSE_BUTTON_RIGHT
				InputMap.action_erase_event(&"secondary_fire", event)
				InputMap.action_add_event(&"secondary_fire", right)
	if preload("res://rc/private_scope.gd").cyclic_active():
		# Godot's default direction actions already support D-pad and stick.
		# This project's accept/cancel defaults contain only keyboard events.
		# Add UI actions only; do not bind or remap a combat action or save.
		for action in {"ui_accept":JOY_BUTTON_A,"ui_cancel":JOY_BUTTON_B}:
			var button:=InputEventJoypadButton.new()
			button.device=-1
			button.button_index={"ui_accept":JOY_BUTTON_A,"ui_cancel":JOY_BUTTON_B}[action]
			if not InputMap.action_has_event(action,button):InputMap.action_add_event(action,button)
	for action in ACTIONS:
		defaults[action] = InputMap.action_get_events(action)
	for bus in BUSES:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	apply()


# Preview only the audio buses. Dragging a slider must not write a profile
# or release and re-register every input action for each pointer movement.
func preview_audio(settings: Dictionary) -> void:
	for bus in BUSES:
		var volume := clampf(float(Preferences.effective(settings, bus)), 0, 100)
		var index := AudioServer.get_bus_index(bus)
		AudioServer.set_bus_mute(index, volume == 0)
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(volume, 0.01) / 100))


func apply() -> void:
	var settings: Dictionary = Preferences.sanitized(get_node("/root/LocalProfile").profile.settings)
	preview_audio(settings)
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
	candidate.settings = Preferences.sanitized(settings)
	if get_node("/root/LocalProfile").save_profile(candidate) != OK:
		return false
	apply()
	return true


func binding_label(action: StringName, holdable_only := false) -> String:
	var labels := PackedStringArray()
	for event: InputEvent in InputMap.action_get_events(action):
		var label := event.as_text()
		# Godot versions use either spelling for physical keyboard events.
		# Keep the entire actual key/chord name; this is presentation only.
		if event is InputEventKey:
			label = label.trim_suffix(" (Physical)").trim_suffix(" - Physical")
		if event is InputEventMouseButton:
			if holdable_only and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_LEFT,MOUSE_BUTTON_WHEEL_RIGHT]:continue
			match event.button_index:
				MOUSE_BUTTON_LEFT: label = "Left mouse"
				MOUSE_BUTTON_RIGHT: label = "Right mouse"
				MOUSE_BUTTON_MIDDLE: label = "Middle mouse"
				MOUSE_BUTTON_XBUTTON1: label = "Mouse side button 1"
				MOUSE_BUTTON_XBUTTON2: label = "Mouse side button 2"
				MOUSE_BUTTON_WHEEL_UP: label = "Mouse wheel up"
				MOUSE_BUTTON_WHEEL_DOWN: label = "Mouse wheel down"
				MOUSE_BUTTON_WHEEL_LEFT: label = "Mouse wheel left"
				MOUSE_BUTTON_WHEEL_RIGHT: label = "Mouse wheel right"
		if label not in labels:
			labels.append(label)
	return "Unbound" if labels.is_empty() else " / ".join(labels)


# Legacy profile inputs may overlap despite current capture preventing it.
# Describe actual mapping only; never rewrite or suppress a binding.
func steering_inputs_overlap()->bool:
	for a:InputEvent in InputMap.action_get_events(&"steer_left"):
		for b:InputEvent in InputMap.action_get_events(&"steer_right"):
			if a.is_match(b,true) or b.is_match(a,true):return true
	return false


func reset_page(page: String) -> bool:
	var settings: Dictionary = get_node("/root/LocalProfile").profile.settings
	return save(Preferences.page_reset(settings, page))


var _confirm_held := false


func require_fresh_confirm() -> void:
	_confirm_held = Input.is_action_pressed("ui_accept")


func _input(event: InputEvent) -> void:
	if _confirm_held and event.is_action("ui_accept"):
		if not event.is_pressed():
			_confirm_held = false
		get_viewport().set_input_as_handled()
