extends RefCounted

const Encounter := preload("res://combat/encounters/combat_encounter.gd")
const DEFAULT_ID := "orbital_defense"
const ORBITAL := {
	"id": DEFAULT_ID,
	"display_name": "Orbital Defense",
	"briefing": "Dodge purple dive paths. Shoot marked carriers for gear.\nBeat the boss to open Dead Colony. Spare a subsystem for salvage.",
	"encounter": preload("res://combat/encounters/opening_waves.tres"),
	"prerequisites": [],
}

const DEAD_COLONY := {
	"id": "dead_colony",
	"display_name": "Dead Colony",
	"briefing": "Steer into the marked gap before the rail fires.\nUse the opening to take a shot at the Rook.\nLeave the Sentinel coil intact for salvage.",
	"encounter": preload("res://combat/encounters/dead_colony.tres"),
	"prerequisites": [DEFAULT_ID],
}

const CRIMSON := {
	"id": "crimson_nebula",
	"display_name": "Crimson Nebula",
	"briefing": "Move off the marked flank before the ambush.\nBreak the Veil Frigate emitter for a longer core opening,\nor keep it intact to recover Flare Cannon.",
	"encounter": preload("res://combat/encounters/crimson_nebula.tres"),
	"prerequisites": ["dead_colony"],
}

const HIVE := {
	"id": "the_hive",
	"display_name": "The Hive",
	"briefing": "Watch the linked barrels. Cross after the first volley.\nSpare the Regent signal organ for salvage.",
	"encounter": preload("res://combat/encounters/hive.tres"),
	"prerequisites": ["crimson_nebula"],
}

const HORIZON := {
	"id": "event_horizon",
	"display_name": "Event Horizon",
	"briefing": "Find the rail gap, then follow the curved shot preview.\nSpare the Custodian regulator for salvage.",
	"encounter": preload("res://combat/encounters/event_horizon.tres"),
	"prerequisites": ["the_hive"],
}

const ARMADA := {
	"id": "final_armada",
	"display_name": "Final Armada",
	"briefing": "Read the escort firing order. At Fleet Gate, cross the rail gap\nthen dodge the curved shot. Fire when the flagship core opens.",
	"encounter": preload("res://combat/encounters/final_armada.tres"),
	"prerequisites": ["event_horizon"],
}

# Historical IDs remain accepted on read; no old route can be launched.
const CRIMSON_REMIX := {"id": "crimson_nebula_remix"}
const HIVE_REMIX := {"id": "the_hive_remix"}
const DEAD_COLONY_REMIX := {"id": "dead_colony_remix"}
const HORIZON_REMIX := {"id": "event_horizon_remix"}
const ORBITAL_REMIX := {"id": "orbital_defense_remix"}
const ARMADA_REMIX := {"id": "final_armada_remix"}
const BELT := {"id": "derelict_belt"}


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


func is_remix(id: String) -> bool:
	return id in [CRIMSON_REMIX.id, HIVE_REMIX.id, DEAD_COLONY_REMIX.id, ORBITAL_REMIX.id, ARMADA_REMIX.id, HORIZON_REMIX.id]


func is_campaign(id: String) -> bool:
	return id in [ORBITAL.id, DEAD_COLONY.id, CRIMSON.id, HIVE.id, HORIZON.id, ARMADA.id]


func is_historical_route(id: String) -> bool:
	return sectors.has(id) or is_remix(id) or id == BELT.id
