extends RefCounted

## C25r: two source-fixed Classic Orbital layouts. No repeated packet ID,
## no arbitrary offsets, timing, danger or reward changes. Canonical source
## IDs remain exact for C04 recovery and E17r proofs.
const Source := preload("res://combat/encounters/opening_waves.tres")
const Reference := preload("res://combat/pressure/authored_reference.gd")
const Binding := preload("res://combat/pressure/manifest_encounter.gd")
const Catalog := preload("res://combat/encounters/encounter_catalog.gd")
const Field := preload("res://combat/combat_field.gd")
const ID := &"c25_internal_orbital_manifest"
const VERSION := 1
const WRAITH := 5
const TOTAL := 358
const X := 102
const Y := 170


static func select(seed: String) -> String:
	if seed.length() != 16:
		return ""
	for digit in seed:
		if digit not in "0123456789abcdef": return ""
	return "right_first" if ("starfall:orbital-wraith:v1:" + seed).sha256_text().left(1).hex_to_int() % 2 == 1 else "left_first"


static func compile(seed: String) -> Dictionary:
	var choice := select(seed)
	if choice.is_empty(): return _failure("Invalid unsigned 64-bit diagnostic seed")
	var reference := Reference.expected_reference(&"orbital_defense")
	if not reference.ok or reference.total != TOTAL or reference.x != X or reference.y != Y or reference.x_id != &"relay_formation" or reference.y_id != &"center_flanks" or reference.terminal != &"iron_warden":
		return _failure("Actual Orbital source baseline changed")
	var encounter := Source.duplicate(false) as CombatEncounter
	encounter.id = ID
	encounter.waves = Source.waves.duplicate()
	var wraith := Source.waves[WRAITH]
	if wraith.id != &"wraith_sweeps" or wraith.spawns.size() != 2 or wraith.spawns[0].id != &"left_sweep" or wraith.spawns[1].id != &"right_sweep" or wraith.spawns[0].route_id != &"left_sweep" or wraith.spawns[1].route_id != &"right_sweep" or wraith.spawns[0].at_seconds != 2.0 or wraith.spawns[1].at_seconds != 7.0:
		return _failure("Exact independently authored Wraith pass sources changed")
	var left: FlightRoute
	var right: FlightRoute
	for route in Source.routes:
		if route.id == &"left_sweep": left = route
		elif route.id == &"right_sweep": right = route
	if left == null or right == null or left.points.size() != right.points.size() or left.travel_seconds != 4.0 or right.travel_seconds != 4.0 or not left.exits_on_completion or not right.exits_on_completion:
		return _failure("Exact Wraith route lifetimes changed")
	for i in left.points.size():
		if right.points[i] != Vector2(Field.CLASSIC.end.x - left.points[i].x, left.points[i].y):
			return _failure("Wraith lanes are no longer exact source mirrors")
	if choice == "right_first":
		# The two stock paths are already exact mirrors, including travel
		# duration/exits. Swap the actual path resources for this single pair;
		# actor IDs, reward, source timings, roles and all other packets stay.
		var variant := wraith.duplicate(false) as WaveDefinition
		variant.spawns = wraith.spawns.duplicate()
		for i in 2:
			var actor := wraith.spawns[i].duplicate(false) as SpawnEvent
			actor.route_id = wraith.spawns[1 - i].route_id
			variant.spawns[i] = actor
		encounter.waves[WRAITH] = variant
	var checked := Binding.authored_control(encounter, reference)
	if not checked.ok or checked.total_q != TOTAL or checked.receipts.size() != Source.waves.size():
		return _failure("Actual C21 source repricing/assembly rejected: " + checked.get("reason", "unknown"))
	var receipts: Array[Dictionary] = []
	for i in checked.receipts.size():
		var row: Dictionary = checked.receipts[i].duplicate()
		# An exact one-to-one fixed-source schedule permits canonical IDs;
		# unlike a repeated template manifest, no packet can duplicate/reorder.
		if row.variant != String(Source.waves[i].id) or encounter.waves[i].id != Source.waves[i].id:
			return _failure("Canonical packet map disagrees with source")
		row.wave = encounter.waves[i].id
		row.make_read_only()
		receipts.append(row)
	receipts.make_read_only()
	var compiled := {"ok": true, "version": VERSION, "seed": seed, "choice": choice, "encounter": encounter, "receipts": receipts, "total_q": TOTAL}
	compiled.make_read_only()
	return compiled


static func _same_except(actual: Resource, source: Resource, exceptions: Array) -> bool:
	if actual == null or source == null or actual.get_script() != source.get_script(): return false
	for property in source.get_property_list():
		if (int(property.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0 and property.name not in exceptions:
			if actual.get(property.name) != source.get(property.name): return false
	return true


## Narrow, repeatable real-resource validation at the live budget boundary.
## Merely naming an encounter C25 is not evidence that it is this candidate.
static func compile_paced(seed:String)->Dictionary:
	return preload("res://combat/pressure/hardening_pacing.gd").apply(compile(seed),"orbital_defense")


static func verify(candidate: Dictionary) -> bool:
	if candidate.has("pacing_version"):
		if candidate.get("seed") is not String:return false
		return preload("res://combat/pressure/hardening_pacing.gd").verify(candidate,compile_paced(candidate.seed))
	if not candidate.is_read_only() or not candidate.get("ok", false) or candidate.get("version") != VERSION or candidate.get("seed") is not String or candidate.get("encounter") is not CombatEncounter or candidate.get("receipts") is not Array or not candidate.receipts.is_read_only() or candidate.get("total_q") != TOTAL:
		return false
	for row in candidate.receipts:
		if row is not Dictionary or not row.is_read_only(): return false
	var expected := compile(candidate.seed)
	if not expected.ok or candidate.get("choice") != expected.choice or candidate.get("receipts") != expected.receipts:
		return false
	var actual: CombatEncounter = candidate.encounter
	if actual.id != ID or not _same_except(actual, Source, [&"id", &"waves"]) or actual.waves.size() != Source.waves.size(): return false
	for i in Source.waves.size():
		if i != WRAITH or candidate.choice == "left_first":
			if actual.waves[i] != Source.waves[i]: return false
		else:
			var base := Source.waves[i]
			var wave := actual.waves[i]
			if not _same_except(wave, base, [&"spawns"]) or wave.spawns.size() != 2: return false
			for j in 2:
				if not _same_except(wave.spawns[j], base.spawns[j], [&"route_id"]) or wave.spawns[j].route_id != base.spawns[1 - j].route_id: return false
	return Catalog.new(actual, Field.CLASSIC).errors.is_empty()


static func _failure(reason: String) -> Dictionary:
	return {"ok": false, "reason": reason}
