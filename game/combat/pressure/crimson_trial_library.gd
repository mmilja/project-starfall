extends RefCounted

## C27r source-fixed ambush geometry: mirror only the existing non-gate
## Crosswind Wraith and Rook, including reveal side and offscreen endpoints.
const Source := preload("res://combat/encounters/crimson_nebula.tres")
const Reference := preload("res://combat/pressure/authored_reference.gd")
const Binding := preload("res://combat/pressure/manifest_encounter.gd")
const Facts := preload("res://combat/pressure/dead_colony_trial_library.gd")
const Catalog := preload("res://combat/encounters/encounter_catalog.gd")
const Field := preload("res://combat/combat_field.gd")
const ID := &"c27_internal_crimson_manifest"
const TOTAL := 106
const X := 51
const Y := 90
const VERSION := 1
const CROSSWIND := 3

static func select(seed: String) -> String:
	if seed.length() != 16: return ""
	for digit in seed:
		if digit not in "0123456789abcdef": return ""
	return "mirror" if ("starfall:crimson-crosswind:v1:" + seed).sha256_text().left(1).hex_to_int() % 2 == 1 else "original"

static func compile(seed: String) -> Dictionary:
	var choice := select(seed)
	if choice.is_empty(): return _failure("Invalid exact attempt enemy seed")
	var reference := Reference.expected_reference(&"crimson_nebula")
	if not Source.requires_terminal or not reference.ok or reference.total != TOTAL or reference.x != X or reference.y != Y or reference.x_id != &"escort_blind" or reference.y_id != &"beacon_approach" or reference.terminal != &"veil_frigate": return _failure("Actual Crimson authored gate/terminal contract changed")
	var encounter := Source.duplicate(false) as CombatEncounter
	encounter.id = ID
	encounter.waves = Source.waves.duplicate()
	encounter.routes = Source.routes.duplicate()
	var crosswind := Source.waves[CROSSWIND]
	var ids := [&"crosswind_wraith", &"crosswind_rook"]
	if crosswind.id != &"crosswind" or crosswind.spawns.size() != 2 or crosswind.ambushes.size() != 2: return _failure("Crosswind identity changed")
	for i in 2:
		var actor := crosswind.spawns[i]
		var cue := crosswind.ambushes[i]
		if actor.id != ids[i] or actor.route_id != ids[i] or actor.at_seconds != [2.0, 9.0][i] or cue.spawn_id != ids[i] or cue.side != i or cue.reveal_start != 1.0 or cue.reveal_end != 2.0 or cue.first_attack != 3.5: return _failure("Exact ambush source identity changed")
		var route_index := -1
		for j in Source.routes.size():
			if Source.routes[j].id == ids[i]: route_index = j
		if route_index < 0: return _failure("Missing Crosswind source route")
		var route := Source.routes[route_index]
		if route.travel_seconds != [5.5, 2.0][i] or route.exits_on_completion != (i == 0): return _failure("Crosswind travel contract changed")
		if choice == "mirror":
			var mirrored := route.duplicate(false) as FlightRoute
			mirrored.points = route.points.duplicate()
			for j in mirrored.points.size():
				mirrored.points[j].x = Field.CLASSIC.end.x - route.points[j].x
			encounter.routes[route_index] = mirrored
	if choice == "mirror":
		var variant := crosswind.duplicate(false) as WaveDefinition
		variant.ambushes = crosswind.ambushes.duplicate()
		for i in 2:
			var cue := crosswind.ambushes[i].duplicate(false) as AmbushEvent
			cue.set("side", 1 - i)
			variant.ambushes[i] = cue
		encounter.waves[CROSSWIND] = variant
	var checked := Binding.authored_control(encounter, reference)
	if not checked.ok or checked.total_q != TOTAL or checked.receipts.size() != Source.waves.size() or not Catalog.new(encounter, Field.CLASSIC).errors.is_empty(): return _failure("Actual C21 source repricing rejected: " + checked.get("reason", "invalid catalog"))
	var receipts: Array[Dictionary] = []
	for i in checked.receipts.size():
		var row: Dictionary = checked.receipts[i].duplicate()
		if row.variant != String(Source.waves[i].id) or encounter.waves[i].id != Source.waves[i].id: return _failure("Canonical packet identity changed")
		row.wave = encounter.waves[i].id
		row.make_read_only()
		receipts.append(row)
	receipts.make_read_only()
	var compiled := {"ok": true, "version": VERSION, "seed": seed, "choice": choice, "encounter": encounter, "receipts": receipts, "total_q": TOTAL, "resource_signature": JSON.stringify(Facts._resource_facts(encounter), "", true).sha256_text()}
	compiled.make_read_only()
	return compiled

static func compile_paced(seed:String)->Dictionary:
	return preload("res://combat/pressure/hardening_pacing.gd").apply(compile(seed),"crimson_nebula")


static func verify(candidate: Dictionary) -> bool:
	if candidate.has("pacing_version"):
		if candidate.get("seed") is not String:return false
		return preload("res://combat/pressure/hardening_pacing.gd").verify(candidate,compile_paced(candidate.seed))
	if candidate.get("choice") is not String or candidate.get("resource_signature") is not String:return false
	if not candidate.is_read_only() or not candidate.get("ok", false) or candidate.get("version") != VERSION or candidate.get("seed") is not String or candidate.get("encounter") is not CombatEncounter or candidate.get("receipts") is not Array or not candidate.receipts.is_read_only() or candidate.get("total_q") != TOTAL: return false
	for row in candidate.receipts:
		if row is not Dictionary or not row.is_read_only(): return false
	var expected := compile(candidate.seed)
	return expected.ok and expected.choice == candidate.choice and expected.receipts == candidate.receipts and expected.resource_signature == candidate.resource_signature and JSON.stringify(Facts._resource_facts(candidate.encounter), "", true).sha256_text() == candidate.resource_signature

static func _failure(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}
