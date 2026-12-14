extends RefCounted

## C30r: mirror only the original non-gate Picket pair and its real
## ambush side. Relay Wall, Fleet Gate and original Command Bastion stay.
const Source := preload("res://combat/encounters/final_armada.tres")
const Reference := preload("res://combat/pressure/authored_reference.gd")
const Binding := preload("res://combat/pressure/manifest_encounter.gd")
const Facts := preload("res://combat/pressure/dead_colony_trial_library.gd")
const Catalog := preload("res://combat/encounters/encounter_catalog.gd")
const Field := preload("res://combat/combat_field.gd")
const ID := &"c30_internal_armada_manifest"
const TOTAL := 93
const X := 19
const Y := 62
const VERSION := 1
const PICKET := 0

static func select(seed:String)->String:
	if seed.length()!=16:return ""
	for digit in seed:
		if digit not in "0123456789abcdef":return ""
	return "mirror" if ("starfall:armada-picket:v1:"+seed).sha256_text().left(1).hex_to_int()%2==1 else "original"

static func compile(seed:String)->Dictionary:
	var choice:=select(seed)
	if choice.is_empty():return _failure("Invalid exact attempt enemy seed")
	var reference:=Reference.expected_reference(&"final_armada")
	if not Source.requires_terminal or not reference.ok or reference.total!=TOTAL or reference.x!=X or reference.y!=Y or reference.x_id!=&"relay_wall" or reference.y_id!=&"fleet_gate" or reference.terminal!=&"command_bastion":return _failure("Actual Armada source contract changed")
	var encounter:=Source.duplicate(false) as CombatEncounter
	encounter.id=ID
	encounter.routes=Source.routes.duplicate()
	encounter.waves=Source.waves.duplicate()
	var picket:=Source.waves[PICKET]
	if picket.id!=&"picket_line" or picket.spawns.size()!=2 or picket.ambushes.size()!=1:return _failure("Actual Picket source identity changed")
	var cue:=picket.ambushes[0]
	if cue.spawn_id!=&"signal_rook" or cue.side!=1 or cue.reveal_start!=1.0 or cue.reveal_end!=2.0 or cue.first_attack!=3.5:return _failure("Actual Picket physical cue changed")
	var ids:=[&"signal_rook",&"signal_wing"]
	for i in 2:
		var actor:=picket.spawns[i]
		if actor.id!=ids[i] or actor.route_id!=ids[i] or actor.at_seconds!=[0.0,1.0][i]:return _failure("Actual Picket actor changed")
		var index:=-1
		for j in Source.routes.size():
			if Source.routes[j].id==ids[i]:index=j
		if index<0:return _failure("Actual independently authored Picket path missing")
		var route:=Source.routes[index]
		if route.travel_seconds!=[5.0,4.0][i] or not route.exits_on_completion:return _failure("Actual exiting Picket travel changed")
		if choice=="mirror":
			var reflected:=route.duplicate(false) as FlightRoute
			reflected.points=route.points.duplicate()
			for j in reflected.points.size():reflected.points[j].x=Field.CLASSIC.end.x-route.points[j].x
			encounter.routes[index]=reflected
	if choice=="mirror":
		var variant:=picket.duplicate(false) as WaveDefinition
		variant.ambushes=picket.ambushes.duplicate()
		var reflected:=cue.duplicate(false) as AmbushEvent
		reflected.set("side",0)
		variant.ambushes[0]=reflected
		encounter.waves[PICKET]=variant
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
