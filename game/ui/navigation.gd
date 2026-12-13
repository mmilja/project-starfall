extends CanvasLayer

@export var selector := false
@onready var context := get_node("/root/LaunchContext")
@export var combat := false
var panel := ColorRect.new()
var options := VBoxContainer.new()
var message := Label.new()
var capture := ""
var settings_open := false
var opener: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.color = Color("131d29")
	var center := CenterContainer.new()
	panel.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.add_child(options)
	options.custom_minimum_size.x = 420
	options.add_theme_constant_override("separation", 8)
	if combat:
		get_window().focus_exited.connect(_focus_lost)
		opener = Button.new()
		add_child(opener)
		opener.position = Vector2(572, 70)
		opener.text = "Pause"
		opener.focus_mode = Control.FOCUS_NONE
		opener.pressed.connect(_pause)
		panel.hide()
	elif selector:
		_sector_menu()
	else:
		_menu()


func _physics_process(_delta: float) -> void:
	if combat:
		opener.visible = not panel.visible and _can_pause()


func _can_pause() -> bool:
	var sortie := get_parent()
	return not sortie._defeat_menu.visible and (sortie._terminal == null or sortie._terminal.outcome == 0)


func _focus_lost() -> void:
	if not panel.visible and _can_pause():
		get_parent()._ship.clear_mouse_target()
		_pause()


func _pause() -> void:
	if not _can_pause():
		return
	get_tree().paused = true
	panel.show()
	opener.hide()
	_menu()


func _resume() -> void:
	panel.hide()
	get_tree().paused = false
	get_parent()._cannon.require_fresh_fire()


func _go(path: String) -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(path)


func _clear() -> void:
	capture = ""
	for child in options.get_children():
		options.remove_child(child)
		if child != message:
			child.queue_free()
	message.text = ""


func _button(label: String, callback: Callable) -> Button:
	var item := Button.new()
	item.name = label.to_pascal_case().validate_node_name()
	item.text = label
	options.add_child(item)
	item.pressed.connect(callback)
	return item


func _heading(label: String) -> void:
	var heading := Label.new()
	heading.text = label
	heading.add_theme_font_size_override("font_size", 32)
	options.add_child(heading)


func _sector_menu() -> void:
	_clear()
	_heading("Sector select")
	var store := get_node("/root/LocalProfile")
	var entry: Dictionary = store.catalog.sectors[context.sector_id]
	var remix: bool = store.catalog.is_remix(entry.id)
	var source: String = entry.prerequisites[0] if remix else entry.id
	var records: Dictionary = store.profile.remix_records if remix else store.profile.sector_records
	var available: bool = context.available(entry.id)
	_heading(entry.display_name)
	var briefing := Label.new()
	briefing.name = "Briefing"
	briefing.text = "%s\n%s  ·  %s\nPersonal best   %s" % [entry.briefing,
			"Available" if available else "Locked",
			"Completed" if records.has(entry.id) else "Incomplete",
			str(records[entry.id].best_score) if records.has(entry.id) else "—"]
	if entry.id == store.catalog.DEAD_COLONY.id and "engine_accelerator" in store.profile.owned_modules:
		var gear: Dictionary = store.resolved_equipment(store.profile)
		var state := "fitted" if gear.utility == "engine_accelerator" else "available in Hangar"
		briefing.text += "\nEngine Accelerator (%s, optional utility):\n%s\nSteer into the gap to avoid the rail." % [state, store.Modules.ACCELERATOR_EFFECT]
	options.add_child(briefing)
	for route: Dictionary in [store.catalog.CRIMSON_REMIX, store.catalog.HIVE_REMIX, store.catalog.DEAD_COLONY_REMIX, store.catalog.HORIZON_REMIX, store.catalog.ORBITAL_REMIX, store.catalog.ARMADA_REMIX]:
		if source == route.prerequisites[0]:
			var quick_charge_pair: bool = route.id in [store.catalog.CRIMSON_REMIX.id, store.catalog.HIVE_REMIX.id]
			if not quick_charge_pair and not context.available(route.id):
				briefing.text += "\nRemix opens with a banked original clear."
				continue
			var other: String = source if remix else route.id
			_button("Choose Original" if remix else "Choose Remix", _select_sector.bind(other))
			if remix:
				var reward: String = route.carrier
				briefing.text += "\n%s • %s" % [
						reward.capitalize(), "Owned" if reward in store.profile.owned_modules else "Carrier recovery"]
				if quick_charge_pair:
					briefing.text += "   |   Quick-Charge Cell • %s" % ("Owned" if "quick_charge_cell" in store.profile.owned_modules else "Clear both remixes")
			else:
				briefing.text += "\nRemix opens with a banked original clear."
	for id: String in store.catalog.sectors:
		if id != source and not store.catalog.is_remix(id):
			_button(store.catalog.sectors[id].display_name, _select_sector.bind(id))
	if not available:
		briefing.text += "\nClear %s to unlock." % store.catalog.sectors[entry.prerequisites[0]].display_name
	var launch := _button("Launch sortie", context.launch.bind(entry.id))
	launch.disabled = not available
	if available and remix:
		var rule: Dictionary = preload("res://combat/objective_rules.gd").BY_ROUTE[entry.id]
		briefing.text += "\n%s • %s\n%s" % [rule.label,
				"Completed" if rule.id in store.profile.completed_objectives else "Incomplete", rule.goal]
		_button("Launch with " + str(rule.label), func():
			if context.select_objective(entry.id, rule.id):
				context.launch(entry.id))
	var hangar := _button("Hangar", context.open_hangar.bind(context.SELECTOR))
	_button("Back to title", _go.bind(context.TITLE))
	get_node("/root/Access").require_fresh_confirm()
	(launch if available else hangar).grab_focus()


func _select_sector(id: String) -> void:
	context.sector_id = id
	_sector_menu()


func _menu(focus_settings := false) -> void:
	_clear()
	settings_open = false
	_heading("Sortie paused" if combat else "Project Starfall")
	if combat:
		_button("Resume", _resume).grab_focus()
	else:
		if get_node("/root/LocalProfile").recovery_required:
			var notice := Label.new()
			notice.name = "RecoveryNotice"
			notice.text = "Save could not be loaded. Starter gear is active.\nProgress cannot be saved this session.\nRestore a readable profile from backup, then restart."
			options.add_child(notice)
		_button("Combat run", _go.bind(context.SELECTOR)).grab_focus()
		_button("Hangar", context.open_hangar.bind(context.TITLE))
		_button("Movement drill", _go.bind("res://prototype/arena.tscn"))
	var settings := _button("Settings", _settings)
	if focus_settings:
		settings.grab_focus()
	if combat:
		_button("Leave sortie for sector select", _go.bind(context.SELECTOR))
		_button("Leave sortie for title", _go.bind("res://ui/title.tscn"))


func _settings() -> void:
	_clear()
	settings_open = true
	_heading("Settings")
	for key in ["Reduced flash", "Reduced shake"]:
		var toggle := CheckButton.new()
		toggle.text = key
		options.add_child(toggle)
		toggle.button_pressed = get_node("/root/LocalProfile").profile.settings.get(key, false)
		toggle.toggled.connect(func(on: bool):
			if not _set_value(key, on):
				toggle.set_pressed_no_signal(not on))
	for bus in get_node("/root/Access").BUSES:
		var label := Label.new()
		options.add_child(label)
		var slider := HSlider.new()
		options.add_child(slider)
		slider.value = get_node("/root/LocalProfile").profile.settings.get(bus, 100)
		label.text = "%s volume   %d%%" % [bus, slider.value]
		slider.value_changed.connect(func(level: float):
			if not _set_value(bus, level):
				slider.set_value_no_signal(get_node("/root/LocalProfile").profile.settings.get(bus, 100))
			label.text = "%s volume   %d%%" % [bus, slider.value])
	for action in get_node("/root/Access").ACTIONS:
		var names := PackedStringArray()
		for event in InputMap.action_get_events(action):
			names.append(event.as_text().replace(" (Physical)", ""))
		_button("%s    %s" % [action.capitalize(), " / ".join(names)], _capture.bind(action))
	_button("Restore default bindings", _restore)
	_button("Back", _menu.bind(true))
	options.add_child(message)
	(options.get_child(1) as Control).grab_focus()


func _capture(action: String) -> void:
	capture = action
	message.text = "Press a key or mouse button. Escape cancels."


func _restore() -> void:
	var values: Dictionary = get_node("/root/LocalProfile").profile.settings.duplicate()
	for action in get_node("/root/Access").ACTIONS:
		values.erase(action)
	if get_node("/root/Access").save(values):
		_settings()
	else:
		message.text = "Save failed. Try again."


func _set_value(key: String, value: Variant) -> bool:
	var values: Dictionary = get_node("/root/LocalProfile").profile.settings.duplicate()
	values[key] = value
	if get_node("/root/Access").save(values):
		return true
	message.text = "Save failed. Try again."
	return false


func _input(event: InputEvent) -> void:
	if capture != "":
		if not (event is InputEventKey or event is InputEventMouseButton):
			return
		get_viewport().set_input_as_handled()
		if not event.is_pressed() or event.is_echo():
			return
		if event is InputEventKey and event.keycode == KEY_ESCAPE:
			capture = ""
			message.text = ""
			return
		for action in get_node("/root/Access").ACTIONS:
			if action != capture and event.is_action(action):
				message.text = "Already used by %s. Choose another input." % action.capitalize()
				return
		var bindings: Dictionary = get_node("/root/LocalProfile").profile.settings.get(capture, {}).duplicate()
		if event is InputEventKey:
			bindings["key"] = event.physical_keycode if event.physical_keycode else event.keycode
		else:
			bindings["mouse"] = event.button_index
		if _set_value(capture, bindings):
			_settings()
	elif event.is_action_pressed("drill_pause"):
		if selector:
			get_viewport().set_input_as_handled()
			_go(context.TITLE)
			return
		elif panel.visible and settings_open:
			_menu(true)
		elif combat and panel.visible:
			_resume()
		elif combat and _can_pause():
			_pause()
		else:
			return
		get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	if combat and panel.visible:
		get_tree().paused = false
	if not message.is_inside_tree():
		message.free()
