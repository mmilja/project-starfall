extends RefCounted

## C29r: reflect only Flyby's independent curve cues and its exiting Rook.
## The source rook_pass route is shared with the fixed X gate, so clone a
## distinct path for Flyby rather than mutating the shared source.
const Source := preload("res://combat/encounters/event_horizon.tres")
const Reference := preload("res://combat/pressure/authored_reference.gd")
const Binding := preload("res://combat/pressure/manifest_encounter.gd")
const Facts := preload("res://combat/pressure/dead_colony_trial_library.gd")
const Catalog := preload("res://combat/encounters/encounter_catalog.gd")
const Field := preload("res://combat/combat_field.gd")
const CurveEvent := preload("res://combat/encounters/curve_event.gd")
const ID := &"c29_internal_horizon_manifest"
const TOTAL := 106
const X := 39
const Y := 89
const VERSION := 1
const FLYBY := 1

static func select(seed:String)->String:
	if seed.length()!=16:return ""
	for digit in seed:
		if digit not in "0123456789abcdef":return ""
	return "mirror" if ("starfall:horizon-flyby:v1:"+seed).sha256_text().left(1).hex_to_int()%2==1 else "original"

static func compile(seed:String)->Dictionary:
	var choice:=select(seed)
	if choice.is_empty():return _failure("Invalid exact attempt enemy seed")
	var reference:=Reference.expected_reference(&"event_horizon")
	if not Source.requires_terminal or not reference.ok or reference.total!=TOTAL or reference.x!=X or reference.y!=Y or reference.x_id!=&"lagrange_pocket" or reference.y_id!=&"anchor_bridge" or reference.terminal!=&"gravity_custodian":return _failure("Actual Horizon source contract changed")
	var encounter:=Source.duplicate(false) as CombatEncounter
	encounter.id=ID
	encounter.waves=Source.waves.duplicate()
	encounter.routes=Source.routes.duplicate()
	var flyby:=Source.waves[FLYBY]
	if flyby.id!=&"flyby" or flyby.spawns.size()!=1 or flyby.curves.size()!=2 or flyby.drops.size()!=1:return _failure("Actual Flyby source changed")
	var rook:=flyby.spawns[0]
	if rook.id!=&"flyby_rook" or rook.route_id!=&"rook_pass" or rook.at_seconds!=0.0 or rook.attack_at_seconds!=1.6:return _failure("Actual Flyby Rook source changed")
	var drop:=flyby.drops[0]
	if drop.at_seconds!=1.0 or drop.reward_id!=&"weapon" or drop.position!=Vector2(360,700):return _failure("Actual Flyby timed opportunity changed")
	var shared:FlightRoute
	for route in Source.routes:
		if route.id==&"rook_pass":shared=route
	if shared==null or shared.points!=PackedVector2Array([Vector2(275,340)]) or shared.travel_seconds!=6.0 or not shared.exits_on_completion:return _failure("Actual shared source path changed")
	for i in 2:
		var curve:=flyby.curves[i]
		if curve.warning_at!=[0.0,3.0][i] or curve.lead!=1.25 or curve.mirrored!=(i==0) or not curve.emitter.is_empty() or not curve.attack_id.is_empty() or not curve.additional_mirrors.is_empty():return _failure("Actual independent Flyby curve definition changed")
	if choice=="mirror":
		var path:=shared.duplicate(false) as FlightRoute
		path.id=&"c29_reflected_flyby_rook_pass"
		path.points=PackedVector2Array([Vector2(Field.CLASSIC.end.x-shared.points[0].x,shared.points[0].y)])
		encounter.routes.append(path)
		var variant:=flyby.duplicate(false) as WaveDefinition
		variant.spawns=flyby.spawns.duplicate()
		var reflected:=rook.duplicate(false) as SpawnEvent
		reflected.route_id=path.id
		variant.spawns[0]=reflected
		variant.curves=flyby.curves.duplicate()
		for i in 2:
			var curve:=flyby.curves[i].duplicate(false) as CurveEvent
			curve.mirrored=not curve.mirrored
			variant.curves[i]=curve
		encounter.waves[FLYBY]=variant
	var checked:=Binding.authored_control(encounter,reference)
	if not checked.ok or checked.total_q!=TOTAL or checked.receipts.size()!=Source.waves.size() or not Catalog.new(encounter,Field.CLASSIC).errors.is_empty():return _failure("Actual C21 source repricing rejected: "+checked.get("reason","invalid catalog"))
	var receipts:Array[Dictionary]=[]
	for i in checked.receipts.size():
		var row:Dictionary=checked.receipts[i].duplicate()
		if row.variant!=String(Source.waves[i].id) or encounter.waves[i].id!=Source.waves[i].id:return _failure("Canonical packet identity changed")
		row.wave=encounter.waves[i].id
		row.make_read_only()
		receipts.append(row)
	receipts.make_read_only()
	var compiled:={"ok":true,"version":VERSION,"seed":seed,"choice":choice,"encounter":encounter,"receipts":receipts,"total_q":TOTAL,"resource_signature":JSON.stringify(Facts._resource_facts(encounter),"",true).sha256_text()}
	compiled.make_read_only()
	return compiled

static func verify(candidate:Dictionary)->bool:
	if candidate.get("choice") is not String or candidate.get("resource_signature") is not String:return false
	if not candidate.is_read_only() or not candidate.get("ok",false) or candidate.get("version")!=VERSION or candidate.get("seed") is not String or candidate.get("encounter") is not CombatEncounter or candidate.get("receipts") is not Array or not candidate.receipts.is_read_only() or candidate.get("total_q")!=TOTAL:return false
	for row in candidate.receipts:
		if row is not Dictionary or not row.is_read_only():return false
	var expected:=compile(candidate.seed)
	return expected.ok and expected.choice==candidate.choice and expected.receipts==candidate.receipts and expected.resource_signature==candidate.resource_signature and JSON.stringify(Facts._resource_facts(candidate.encounter),"",true).sha256_text()==candidate.resource_signature

static func _failure(reason:String)->Dictionary:
	return {"ok":false,"reason":reason}
