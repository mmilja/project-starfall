extends RefCounted

const Encounter := preload("res://combat/encounters/combat_encounter.gd")
const DEFAULT_ID := "orbital_defense"
const ORBITAL := {
	"id": DEFAULT_ID,
	"display_name": "Orbital Defense",
	"briefing": "Defend the orbital perimeter and defeat the Iron Warden.",
	"encounter": preload("res://combat/encounters/opening_waves.tres"),
	"prerequisites": [],
}

const DEAD_COLONY := {
	"id": "dead_colony",
	"display_name": "Dead Colony",
	"briefing": "Break the carrier formation and defeat the Foundry Sentinel.",
	"encounter": preload("res://combat/encounters/dead_colony.tres"),
	"prerequisites": [DEFAULT_ID],
}

const CRIMSON := {
	"id": "crimson_nebula",
	"display_name": "Crimson Nebula",
	"briefing": "Track the marked exits and intercept the Veil Frigate.",
	"encounter": preload("res://combat/encounters/crimson_nebula.tres"),
	"prerequisites": ["dead_colony"],
}

const HIVE := {
	"id": "the_hive",
	"display_name": "The Hive",
	"briefing": "Follow the linked volleys and defeat the Brood Regent.",
	"encounter": preload("res://combat/encounters/hive.tres"),
	"prerequisites": ["crimson_nebula"],
}

const HORIZON := {
	"id": "event_horizon",
	"display_name": "Event Horizon",
	"briefing": "Follow the curved warnings and defeat the Gravity Custodian.",
	"encounter": preload("res://combat/encounters/event_horizon.tres"),
	"prerequisites": ["the_hive"],
}

const ARMADA := {
	"id": "final_armada",
	"display_name": "Final Armada",
	"briefing": "Break through the fleet and destroy the Command Bastion’s central core.",
	"encounter": preload("res://combat/encounters/final_armada.tres"),
	"prerequisites": ["event_horizon"],
}

var sectors := {}
var errors := PackedStringArray()


func _init(entries: Array = [ORBITAL, DEAD_COLONY, CRIMSON, HIVE, HORIZON, ARMADA]) -> void:
	for entry: Dictionary in entries:
		var id: String = entry.id
		if id.is_empty() or not id.is_valid_ascii_identifier() or sectors.has(id):
			errors.append("Invalid or duplicate sector ID '%s'." % id)
		if entry.get("encounter") is not Encounter:
			errors.append("Missing encounter for '%s'." % id)
		sectors[id] = entry
	var visited := {}
	for id in sectors:
		_visit(id, {}, visited)
	if not errors.is_empty():
		sectors.clear()


func _visit(id: String, visiting: Dictionary, visited: Dictionary) -> void:
	if visited.has(id):
		return
	if visiting.has(id):
		errors.append("Prerequisite cycle at '%s'." % id)
		return
	visiting[id] = true
	for prerequisite in sectors[id].prerequisites:
		if not sectors.has(prerequisite):
			errors.append("Unknown prerequisite '%s' for '%s'." % [prerequisite, id])
		else:
			_visit(prerequisite, visiting, visited)
	visiting.erase(id)
	visited[id] = true
