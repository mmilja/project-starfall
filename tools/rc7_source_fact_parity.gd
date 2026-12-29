extends SceneTree
## Exact signature facts contract against pre-cycle-two reference algorithm.
const Signature:=preload("res://combat/pressure/hardening_pacing.gd")
var checks:=0
var failures:=0
func verify(value:Variant,what:String)->void:
	checks+=1
	if Signature.signature(value)!=JSON.stringify(_reference_facts(value),"",true).sha256_text():
		failures+=1;printerr("SOURCE FACT PARITY FAIL ",what)
func _initialize()->void:
	var enemy:=EnemyDefinition.new();var actor:=SpawnEvent.new();var group:=ConductorGroup.new()
	var curve:=WaveDefinition.CurveEvent.new();var rail:=WaveDefinition.Rail.new();var tether:=TetherSweep.new()
	var resources:Array=[enemy,actor,group,curve,rail,tether]
	for resource in resources:verify(resource,"default "+resource.get_script().resource_path)
	verify({"rows":resources,"a":[1,&"x",Vector2(2,3),true]},"nested defaults")
	enemy.model_id=&"picket";enemy.picket_aim_slope=0.2
	actor.firing_rate_multiplier=2;actor.firing_interval_scale=0.9
	group.firing_rate_multiplier=2;group.firing_interval_scale=0.9
	curve.cadence_repeat=true;curve.cadence_parent_id=&"curve_parent"
	rail.cadence_parent_id=&"rail_parent";rail.cadence_charge_seconds=0.2
	tether.cadence_parent_id=&"tether_parent"
	for resource in resources:verify(resource,"nondefault "+resource.get_script().resource_path)
	verify({"rows":resources,"a":[1,&"x",Vector2(2,3),true]},"nested changed")
	var before:=Signature.signature(enemy)
	enemy.model_id=&"other";verify(enemy,"changed live identity")
	checks+=1
	if before==Signature.signature(enemy):failures+=1;printerr("Live mutation was ignored")
	print("RC7 SOURCE FACT PARITY checks=",checks," failures=",failures)
	quit(int(failures>0))

static func _reference_facts(value:Variant)->Variant:
	if value is Resource:
		if value.get_script()==null:return {"resource_path":value.resource_path,"class":value.get_class()}
		var result:Dictionary={"script":value.get_script().resource_path}
		for property in value.get_property_list():
			if (int(property.usage)&PROPERTY_USAGE_SCRIPT_VARIABLE)==0:continue
			# The exact old resource facts remain unchanged for unannotated
			# historical definitions. Explicit model identity is authenticated.
			if value is EnemyDefinition and property.name==&"model_id" and value.model_id.is_empty():continue
			if value is EnemyDefinition and property.name==&"picket_aim_slope" and value.picket_aim_slope==0.0:continue
			if value is WaveDefinition.CurveEvent and property.name==&"cadence_repeat" and not value.cadence_repeat:continue
			if value is WaveDefinition.CurveEvent and property.name==&"cadence_parent_id" and value.cadence_parent_id.is_empty():continue
			if (value is WaveDefinition.Rail or value is TetherSweep) and property.name==&"cadence_parent_id" and value.cadence_parent_id.is_empty():continue
			if value is WaveDefinition.Rail and property.name==&"cadence_charge_seconds" and value.cadence_charge_seconds==0:continue
			if (value is SpawnEvent or value is ConductorGroup) and property.name==&"firing_rate_multiplier" and value.firing_rate_multiplier==1:continue
			if (value is SpawnEvent or value is ConductorGroup) and property.name==&"firing_interval_scale" and value.firing_interval_scale==1.0:continue
			result[property.name]=_reference_facts(value.get(property.name))
		return result
	if value is Array:
		var rows:Array=[]
		for row in value:rows.append(_reference_facts(row))
		return rows
	if value is Dictionary:
		var rows:Dictionary={}
		for key in value:rows[key]=_reference_facts(value[key])
		return rows
	return value

