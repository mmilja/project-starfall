extends RefCounted

## C28r: reflect only Shedding Chamber's actual stationary ordered escorts
## and independent diver. All groups, ordered members and other packets
## remain exact canonical source resources.
const Source := preload("res://combat/encounters/hive.tres")
const Reference := preload("res://combat/pressure/authored_reference.gd")
const Binding := preload("res://combat/pressure/manifest_encounter.gd")
const Facts := preload("res://combat/pressure/dead_colony_trial_library.gd")
const Catalog := preload("res://combat/encounters/encounter_catalog.gd")
const Field := preload("res://combat/combat_field.gd")
const ID := &"c28_internal_hive_manifest"
const TOTAL := 235
const X := 89
const Y := 170
const VERSION := 1
const SHEDDING := 3

static func select(seed: String) -> String:
	if seed.length() != 16: return ""
	for digit in seed:
		if digit not in "0123456789abcdef": return ""
	return "mirror" if ("starfall:hive-shedding:v1:" + seed).sha256_text().left(1).hex_to_int() % 2 == 1 else "original"

static func compile(seed: String) -> Dictionary:
	var choice := select(seed)
	if choice.is_empty(): return _failure("Invalid exact attempt enemy seed")
	var reference := Reference.expected_reference(&"the_hive")
	if not Source.requires_terminal or not reference.ok or reference.total != TOTAL or reference.x != X or reference.y != Y or reference.x_id != &"feeding_lane" or reference.y_id != &"queens_corridor" or reference.terminal != &"brood_regent": return _failure("Actual Hive authored gate/terminal contract changed")
	var encounter := Source.duplicate(false) as CombatEncounter
	encounter.id = ID
	encounter.routes = Source.routes.duplicate()
	var shedding := Source.waves[SHEDDING]
	if shedding.id != &"shedding_chamber" or shedding.spawns.size() != 4 or shedding.groups.size()!=1 or shedding.drops.size()!=1: return _failure("Actual Shedding source changed")
	var order := shedding.groups[0]
	if order.coordinator != &"shedding_signal" or order.escorts != [&"shedding_first", &"shedding_second"] or order.first_cue != 1.0 or order.lead != 0.8 or order.rest != 5.0 or not order.withdraw_on_coordinator_loss.is_empty(): return _failure("Actual ordered formation timing or ownership changed")
	var drop := shedding.drops[0]
	if drop.at_seconds != 5.0 or drop.reward_id != &"shield" or drop.position != Vector2(360,650): return _failure("Actual finite shield timing changed")
	var path_ids := [&"shedding_signal_route", &"shedding_first_route", &"shedding_second_route", &"diver_route"]
	var actor_ids := [&"shedding_signal", &"shedding_first", &"shedding_second", &"diver"]
	for i in 4:
		if shedding.spawns[i].id != actor_ids[i] or shedding.spawns[i].route_id != path_ids[i] or shedding.spawns[i].at_seconds != 0.0: return _failure("Actual source member changed")
		var index := -1
		for j in Source.routes.size():
			if Source.routes[j].id == path_ids[i]: index = j
		if index < 0: return _failure("Missing actual Shedding route")
		var route := Source.routes[index]
		if route.travel_seconds != (5.4 if i == 3 else 0.0) or route.exits_on_completion: return _failure("Actual Shedding source travel changed")
		if i == 0:
			if route.points != PackedVector2Array([Vector2(360,490)]): return _failure("Actual central coordinator changed")
			continue
		if choice == "mirror":
			var mirrored := route.duplicate(false) as FlightRoute
			mirrored.points = route.points.duplicate()
			for j in mirrored.points.size(): mirrored.points[j].x = Field.CLASSIC.end.x - route.points[j].x
			encounter.routes[index]=mirrored
	if shedding.spawns[3].attack_at_seconds != 2.8 or shedding.spawns[3].dive_seconds != 1.9: return _failure("Actual diver geometry changed")
	var checked := Binding.authored_control(encounter, reference)
	if not checked.ok or checked.total_q != TOTAL or checked.receipts.size()!=Source.waves.size() or not Catalog.new(encounter, Field.CLASSIC).errors.is_empty(): return _failure("Actual C21 source repricing rejected: " + checked.get("reason", "invalid catalog"))
	var receipts: Array[Dictionary] = []
	for i in checked.receipts.size():
		var row: Dictionary = checked.receipts[i].duplicate()
		if row.variant != String(Source.waves[i].id) or encounter.waves[i].id != Source.waves[i].id: return _failure("Canonical packet identity changed")
		row.wave=encounter.waves[i].id
		row.make_read_only()
		receipts.append(row)
	receipts.make_read_only()
	var compiled := {"ok":true,"version":VERSION,"seed":seed,"choice":choice,"encounter":encounter,"receipts":receipts,"total_q":TOTAL,"resource_signature":JSON.stringify(Facts._resource_facts(encounter),"",true).sha256_text()}
	compiled.make_read_only()
	return compiled

static func verify(candidate: Dictionary) -> bool:
	if candidate.get("choice") is not String or candidate.get("resource_signature") is not String:return false
	if not candidate.is_read_only() or not candidate.get("ok",false) or candidate.get("version")!=VERSION or candidate.get("seed") is not String or candidate.get("encounter") is not CombatEncounter or candidate.get("receipts") is not Array or not candidate.receipts.is_read_only() or candidate.get("total_q")!=TOTAL: return false
	for row in candidate.receipts:
		if row is not Dictionary or not row.is_read_only(): return false
	var expected := compile(candidate.seed)
	return expected.ok and expected.choice==candidate.choice and expected.receipts==candidate.receipts and expected.resource_signature==candidate.resource_signature and JSON.stringify(Facts._resource_facts(candidate.encounter),"",true).sha256_text()==candidate.resource_signature

static func _failure(reason:String)->Dictionary:
	return {"ok":false,"reason":reason}
