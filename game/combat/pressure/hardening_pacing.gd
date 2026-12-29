extends RefCounted

## Versioned measured private Core timing only. Canonical C25r/C26r/C27r
## and their Expert prefixes remain unchanged for historical evidence.
const VERSION:=1
const Reference:=preload("res://combat/pressure/authored_reference.gd")
const Pricing:=preload("res://combat/pressure/quarter_pricing.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Field:=preload("res://combat/combat_field.gd")
const TARGETS:={
	"orbital_defense":{"second_right":[11.0,5.0],"second_left":[11.35,5.35]},
	"dead_colony":{"p00_last_rook":[23.0,10.5],"p01_tail_escort":[20.0,6.0],"p04_gantry_tail":[22.0,10.0]},
	"crimson_nebula":{"signal_needle":[8.0,5.0],"signal_scout":[9.0,6.0]},
}
const TOTALS:={"orbital_defense":365,"dead_colony":291,"crimson_nebula":106}

static func _fail(reason:String)->Dictionary:return {"ok":false,"reason":reason}

## Called only with the route's verified base (Colony combined). The same
## finite source actors and gate identities are kept; repriced quarter debit
## is derived from actual timings, not a hardcoded adjustment.
static func apply(base:Dictionary,route:String)->Dictionary:
	if not TARGETS.has(route) or not base.get("ok",false) or base.get("encounter") is not CombatEncounter or base.get("receipts") is not Array:return _fail("Invalid measured source")
	var targets:Dictionary=TARGETS[route];var found:={}
	var enc:=base.encounter.duplicate(false) as CombatEncounter
	enc.waves=base.encounter.waves.duplicate()
	for i in enc.waves.size():
		var wave:=enc.waves[i].duplicate(false) as WaveDefinition;wave.spawns=enc.waves[i].spawns.duplicate()
		var changed:=false
		for j in wave.spawns.size():
			var actor:SpawnEvent=wave.spawns[j]
			if not targets.has(String(actor.id)):continue
			if found.has(actor.id) or not is_equal_approx(actor.at_seconds,targets[String(actor.id)][0]):return _fail("Exact measured actor/clock mismatch")
			var copy:=actor.duplicate(false) as SpawnEvent;copy.at_seconds=targets[String(actor.id)][1]
			wave.spawns[j]=copy;found[actor.id]=true;changed=true
		if changed:enc.waves[i]=wave
	if found.size()!=targets.size():return _fail("Missing measured source actor")
	var catalog:=Catalog.new(enc,Field.CLASSIC)
	if not catalog.errors.is_empty():return _fail("Invalid actual candidate catalog")
	var receipts:Array[Dictionary]=[];var spent:=0
	for i in enc.waves.size():
		var wave:WaveDefinition=enc.waves[i];var old:Dictionary=base.receipts[i];var q:=0
		if wave.terminal_encounter==null:
			var facts:=Reference.wave_facts(wave,catalog);var price:=Pricing.price(facts.rows,facts.links)
			if not price.ok:return _fail("Actual source price failed")
			q=price.total
		var row:=old.duplicate();row.start_q=spent;row.end_q=spent+q;row.debit_q=q;row.make_read_only();receipts.append(row);spent+=q
	if spent!=TOTALS[route]:return _fail("Repriced measured budget differs: %d"%spent)
	receipts.make_read_only()
	var manifest:=base.duplicate();manifest.encounter=enc;manifest.receipts=receipts;manifest.total_q=spent;manifest.pacing_version=VERSION;manifest.base_receipts=base.receipts;manifest.resource_signature=signature(enc)
	manifest.make_read_only();return manifest

## Map existing finite recovery progress/anchors to the new packet receipt
## using packet-local proportion; unchanged packets preserve exact offsets.
static func map_progress(q:int,old_rows:Array,new_rows:Array)->int:
	if old_rows.size()!=new_rows.size():return -1
	for i in old_rows.size():
		var old:Dictionary=old_rows[i];var next:Dictionary=new_rows[i]
		if q<old.start_q or q>=old.end_q:continue
		return next.start_q+mini(next.debit_q-1,roundi(float(q-old.start_q)*next.debit_q/old.debit_q))
	return new_rows.back().end_q if q==old_rows.back().end_q else -1

# The current exported game uses immutable script metadata. Reuse only the
# exact ordered script-variable property names of ordinary encounter
# Resources; no resource value, fact dictionary, serialized JSON or hash is
# cached. Other exports/editor or dynamic/native subclasses retain live names.
const MAX_STATIC_SCHEMAS:=64
static var _static_property_schemas:Dictionary={}
static func _live_property_names(value:Resource)->Array[StringName]:
	var names:Array[StringName]=[]
	for property in value.get_property_list():
		if (int(property.usage)&PROPERTY_USAGE_SCRIPT_VARIABLE)!=0:names.append(property.name)
	return names

static func _property_names(value:Resource,allow_schema:bool)->Array[StringName]:
	var script:Script=value.get_script()
	if not allow_schema or value.get_class()!="Resource" or script==null or not script.resource_path.begins_with("res://combat/encounters/"):return _live_property_names(value)
	if _static_property_schemas.has(script):return _static_property_schemas[script]
	var names:=_live_property_names(value)
	if value.has_method("_get_property_list") or value.has_method("_validate_property"):return names
	var declared:Array[StringName]=[]
	for property in script.get_script_property_list():
		if (int(property.usage)&PROPERTY_USAGE_SCRIPT_VARIABLE)!=0:declared.append(property.name)
	if names==declared and _static_property_schemas.size()<MAX_STATIC_SCHEMAS:
		names.make_read_only()
		_static_property_schemas[script]=names
	return names

static func signature(value:Variant)->String:
	var allow_schema:=OS.has_feature("starfall_rc7_l42_cyclic") and not OS.has_feature("editor")
	return JSON.stringify(_facts(value,allow_schema),"",true).sha256_text()
static func _facts(value:Variant,allow_schema:=false)->Variant:
	if value is Resource:
		if value.get_script()==null:return {"resource_path":value.resource_path,"class":value.get_class()}
		var result:Dictionary={"script":value.get_script().resource_path}
		for property_name in _property_names(value,allow_schema):
			# The exact old resource facts remain unchanged for unannotated
			# historical definitions. Explicit model identity is authenticated.
			# Most script variables are ordinary fields. Dispatch by exact field
			# name before checking the resource class; keep the same default
			# exclusions, recursive values and serialized property keys.
			match property_name:
				&"model_id":
					if value is EnemyDefinition and value.model_id.is_empty():continue
				&"picket_aim_slope":
					if value is EnemyDefinition and value.picket_aim_slope==0.0:continue
				&"cadence_repeat":
					if value is WaveDefinition.CurveEvent and not value.cadence_repeat:continue
				&"cadence_parent_id":
					if (value is WaveDefinition.CurveEvent or value is WaveDefinition.Rail or value is TetherSweep) and value.cadence_parent_id.is_empty():continue
				&"cadence_charge_seconds":
					if value is WaveDefinition.Rail and value.cadence_charge_seconds==0:continue
				&"firing_rate_multiplier":
					if (value is SpawnEvent or value is ConductorGroup) and value.firing_rate_multiplier==1:continue
				&"firing_interval_scale":
					if (value is SpawnEvent or value is ConductorGroup) and value.firing_interval_scale==1.0:continue
			result[property_name]=_facts(value.get(property_name),allow_schema)
		return result
	if value is Array:
		var rows:Array=[]
		for row in value:rows.append(_facts(row,allow_schema))
		return rows
	if value is Dictionary:
		var rows:Dictionary={}
		for key in value:rows[key]=_facts(value[key],allow_schema)
		return rows
	return value

static func verify(candidate:Dictionary,expected:Dictionary)->bool:
	if not candidate.is_read_only() or not expected.get("ok",false) or candidate.size()!=expected.size() or candidate.get("pacing_version")!=VERSION or candidate.get("encounter") is not CombatEncounter:return false
	if candidate.get("receipts") is not Array or not candidate.receipts.is_read_only() or candidate.get("base_receipts") is not Array or not candidate.base_receipts.is_read_only():return false
	for row in candidate.receipts+candidate.base_receipts:
		if row is not Dictionary or not row.is_read_only():return false
	for key in expected:
		if key!="encounter" and candidate.get(key)!=expected[key]:return false
	return signature(candidate.encounter)==expected.resource_signature
