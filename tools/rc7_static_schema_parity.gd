extends SceneTree
const Sig:=preload("res://combat/pressure/hardening_pacing.gd")
var checks:=0;var failures:=0
class DynamicResource extends Resource:
	var current:=1
	func _get_property_list()->Array[Dictionary]:
		return [{"name":&"custom_a" if current==1 else &"custom_b","type":TYPE_INT,"usage":PROPERTY_USAGE_SCRIPT_VARIABLE}]
	func _get(_name:StringName)->Variant:return current
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("SCHEMA PARITY FAIL ",label)
func compare(value:Variant,label:String)->void:
	var expected:Variant=Sig._facts(value,false)
	check(Sig._facts(value,true)==expected,label+" exact facts")
	check(Sig.signature(value)==JSON.stringify(expected,"",true).sha256_text(),label+" exact signature")
func _initialize()->void:
	var values:=[CombatEncounter.new(),EnemyDefinition.new(),FlightRoute.new(),WaveDefinition.new(),SpawnEvent.new(),WaveClear.new(),WaveDefinition.Rail.new(),WaveDefinition.CurveEvent.new(),TetherSweep.new(),ConductorGroup.new()]
	for value in values:
		compare(value,value.get_script().resource_path)
		compare(value,value.get_script().resource_path+" repeat")
	check(Sig._static_property_schemas.size()==values.size(),"all exact static schemas bounded")
	for value in values:
		check(Sig._property_names(value,true).is_read_only(),"cached name schema cannot mutate")
	var enemy:EnemyDefinition=values[1];var actor:SpawnEvent=values[4]
	var before:=Sig.signature([enemy,actor])
	enemy.model_id=&"picket";enemy.health=11;enemy.picket_aim_slope=0.20;actor.firing_rate_multiplier=2;actor.firing_interval_scale=.91
	compare([enemy,actor],"live identities and defaults mutated")
	check(Sig.signature([enemy,actor])!=before,"live values never cached")
	var dynamic:=DynamicResource.new();compare(dynamic,"dynamic fallback one")
	var old:=Sig.signature(dynamic);dynamic.current=2;compare(dynamic,"dynamic fallback two")
	check(Sig.signature(dynamic)!=old and not Sig._static_property_schemas.has(dynamic.get_script()),"dynamic property mutation not cached")
	var plain:=Resource.new();compare(plain,"native resource fallback")
	var nested:Dictionary={"array":values,"dynamic":dynamic,"plain":plain}
	compare(nested,"mixed recursive schema")
	var before_us:=Time.get_ticks_usec()
	for i in 1000:Sig._facts(nested,false)
	var baseline_ms:=float(Time.get_ticks_usec()-before_us)/1000.0
	before_us=Time.get_ticks_usec()
	for i in 1000:Sig._facts(nested,true)
	var candidate_ms:=float(Time.get_ticks_usec()-before_us)/1000.0
	print("RC7 STATIC SCHEMA checks=",checks," failures=",failures," baseline_ms=",baseline_ms," candidate_ms=",candidate_ms)
	var prior_failures:=failures
	checks=0;failures=0
	check_static_leaves()
	print("RC7 STATIC LEAF checks=",checks," failures=",failures)
	quit(int(prior_failures+failures>0))


# Every specialized field is observed independently after a live mutation.
# This includes mutable arrays, optional default fields, alias references and
# dynamic/unknown script fallback. The generic facts path is the oracle.
func leaf_bytes(v:Variant,allow_schema:bool)->String:
	return JSON.stringify(Sig._facts(v,allow_schema),"",true)

func check_static_leaves()->void:
	var leaves:Array[Resource]=[SpawnEvent.new(),FlightRoute.new(),EncounterReward.new(),WaveClear.new(),TimedDrop.new(),AmbushEvent.new(),ConductorGroup.new(),TetherSweep.new(),EscortRelease.new()]
	for obj in leaves:
		var script:Script=obj.get_script()
		var label:=script.resource_path
		check(not Sig._static_leaf_facts(obj,script).is_empty(),label+" exact fast path")
		check(leaf_bytes(obj,true)==leaf_bytes(obj,false),label+" default bytes")
		for prop in obj.get_property_list():
			if (int(prop.usage)&PROPERTY_USAGE_SCRIPT_VARIABLE)==0:continue
			var key:StringName=prop.name
			var before:=leaf_bytes(obj,false)
			var value:Variant=obj.get(key)
			match typeof(value):
				TYPE_BOOL:obj.set(key,not value)
				TYPE_INT:obj.set(key,value+1)
				TYPE_FLOAT:obj.set(key,value+0.125)
				TYPE_STRING:obj.set(key,value+"-mutation")
				TYPE_STRING_NAME:obj.set(key,StringName(String(value)+"-mutation"))
				TYPE_VECTOR2:obj.set(key,value+Vector2(2.5,-1.25))
				TYPE_PACKED_VECTOR2_ARRAY:
					value.append(Vector2(5.5,-2.25));obj.set(key,value)
				TYPE_ARRAY:
					check(value.get_typed_builtin()==TYPE_STRING_NAME,label+" typed plain array "+String(key))
					value.append(&"mutation")
				_:check(false,label+" unsupported field "+String(key));continue
			var expected:=leaf_bytes(obj,false)
			check(expected!=before,label+" mutation observed "+String(key))
			check(leaf_bytes(obj,true)==expected,label+" mutated bytes "+String(key))
		check(leaf_bytes([obj,obj],true)==leaf_bytes([obj,obj],false),label+" alias snapshot")
	var dyn:=DynamicResource.new()
	check(Sig._static_leaf_facts(dyn,dyn.get_script()).is_empty(),"unknown script cannot enter fixed leaf")
	check(leaf_bytes([dyn,leaves],true)==leaf_bytes([dyn,leaves],false),"mixed dynamic graph")
	dyn.current=2
	check(leaf_bytes([dyn,leaves],true)==leaf_bytes([dyn,leaves],false),"mixed dynamic change")
