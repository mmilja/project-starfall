extends RefCounted
## Per-sortie aliases: preserve saved Legacy maps and resolve ambiguous old inputs.
const PRIMARY := &"primary_fire"
const SECONDARY := &"secondary_fire"
var primary: StringName
var secondary: StringName
var conflict := false

func _init(owner_id: int) -> void:
	primary = StringName("core_primary_%d" % owner_id)
	secondary = StringName("core_secondary_%d" % owner_id)
	InputMap.add_action(primary)
	InputMap.add_action(secondary)

func release() -> void:
	for action in [primary, secondary]:
		Input.action_release(action)
		InputMap.erase_action(action)

func refresh(settings: Dictionary) -> void:
	var all: Array[Dictionary] = []
	for row in [[PRIMARY, primary], [SECONDARY, secondary]]:
		var bindings: Dictionary = settings.get(row[0], {})
		for original in InputMap.action_get_events(row[0]):
			var event := original.duplicate() as InputEvent
			var explicit := false
			if event is InputEventMouseButton:
				explicit = int(bindings.get("mouse", 0)) > 0
				if row[0] == SECONDARY and not explicit:
					event.button_index = MOUSE_BUTTON_RIGHT
			elif event is InputEventKey:
				explicit = int(bindings.get("key", 0)) > 0
			all.append({"action": row[1], "event": event, "explicit": explicit})
	# Prefer existing custom choices over defaults. Tie goes to primary.
	all.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.explicit != b.explicit:
			return a.explicit
		return a.action == primary and b.action == secondary)
	for action in [primary, secondary]:
		Input.action_release(action)
		InputMap.action_erase_events(action)
	conflict = false
	var used := {}
	for row in all:
		var id := _input_id(row.event)
		if used.has(id) and used[id] != row.action:
			conflict = true
			continue
		used[id] = row.action
		InputMap.action_add_event(row.action, row.event)

func action_for(action: StringName) -> StringName:
	match action:
		PRIMARY: return primary
		SECONDARY: return secondary
	return action

static func _input_id(event: InputEvent) -> String:
	if event is InputEventMouseButton:
		return "mouse:%d" % event.button_index
	if event is InputEventKey:
		return "key:%d" % (event.physical_keycode if event.physical_keycode != 0 else event.keycode)
	return event.as_text()
