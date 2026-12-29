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
	quit(int(failures>0))
