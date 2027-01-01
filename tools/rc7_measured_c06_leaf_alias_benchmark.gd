extends "rc7_combat_feedback_capture.gd"
## Optional same-call leaf snapshot experiment on actual admitted current manifests.
## Never retain values or approvals across an invocation; oracle unchanged.
const Sig:=preload("res://combat/pressure/hardening_pacing.gd")
static func facts(value:Variant,memo:Dictionary,stats:Dictionary)->Variant:
	if value is Resource:
		if value.get_script()==null:return {"resource_path":value.resource_path,"class":value.get_class()}
		if value.get_class()=="Resource":
			var identity:int=value.get_instance_id()
			if memo.has(identity):
				stats.hits+=1
				return memo[identity]
			var leaf:=Sig._static_leaf_facts(value,value.get_script())
			if not leaf.is_empty():
				memo[identity]=leaf
				stats.misses+=1
				return leaf
		var result:Dictionary={"script":value.get_script().resource_path}
		for property_name in Sig._property_names(value,true):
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
			result[property_name]=facts(value.get(property_name),memo,stats)
		return result
	if value is Array:
		var rows:Array=[]
		for row in value:rows.append(facts(row,memo,stats))
		return rows
	if value is Dictionary:
		var rows:Dictionary={}
		for key in value:rows[key]=facts(value[key],memo,stats)
		return rows
	return value

func compare(value:Variant,label:String)->Dictionary:
	var oracle:=JSON.stringify(Sig._facts(value,false),"",true)
	var memo:Dictionary={};var stats:Dictionary={"hits":0,"misses":0}
	var candidate:=JSON.stringify(facts(value,memo,stats),"",true)
	check(oracle==candidate and oracle==JSON.stringify(Sig._facts(value,true),"",true),"Original live/generic and candidate canonical bytes "+label)
	var times:Array=[]
	for fast in [false,true,true,false,true,false,false,true]:
		var start:=Time.get_ticks_usec()
		var actual:=""
		for _rep in 3:
			actual=JSON.stringify(facts(value,{},{"hits":0,"misses":0}),"",true).sha256_text() if fast else JSON.stringify(Sig._facts(value,true),"",true).sha256_text()
		var usec:=Time.get_ticks_usec()-start
		check(actual==oracle.sha256_text(),"Timed actual digest "+label)
		times.append(usec)
	return {"scope":label,"hits":stats.hits,"misses":stats.misses,"bytes":oracle.to_utf8_buffer().size(),"sha":oracle.sha256_text(),"times_us":times}

func verify()->void:
	var fixture:=OS.get_environment("PERF_FIXTURE")
	if not check(Scope.cyclic_active() and FileAccess.get_sha256(fixture)==FIXTURE_SHA,"Exact export and fixture"):quit(2);return
	root.size=Vector2i(720,960)
	live=root.get_node("LocalProfile");live_before=live.profile.duplicate(true)
	store=Store.new();store.save_path=Scope.campaign_path()
	for key in ["starfall_private_rc","starfall_hardened_pacing","starfall_rc2_integrated","starfall_rc2_paced_expert","starfall_rc3_rank_carry","starfall_rc3_strategy"]:store.set_meta(key,true)
	store.profile=store._read_valid(fixture);profile_before=store.profile.duplicate(true)
	if not check(not profile_before.is_empty(),"Actual generated profile"):await finish();quit(2);return
	save_existed=FileAccess.file_exists(store.save_path);save_sha=FileAccess.get_sha256(store.save_path) if save_existed else ""
	# Shared vs separately allocated leaf, mutated value between traversals,
	# and array-copy/read-only behavior remain byte-identical.
	var first:=FlightRoute.new();first.id=&"a";first.points=PackedVector2Array([Vector2(1,2),Vector2(3,4)])
	var distinct:FlightRoute=first.duplicate(true)
	var check_graph:Dictionary={"first":first,"alias":first,"distinct":distinct}
	var before:Dictionary=compare(check_graph,"shared-distinct-control")
	check(before.hits==1 and before.misses==2,"Same object only; separately allocated equal leaf not conflated")
	first.id=&"changed";first.points=PackedVector2Array([Vector2(8,9)])
	var after:Dictionary=compare(check_graph,"mutation-control")
	check(after.sha!=before.sha and distinct.id==&"a" and after.hits==1 and after.misses==2,"Fresh facts observe mutations between calls; distinct unchanged")
	print("LEAF CONTROL "+JSON.stringify([before,after]))
	var rows:Array=[]
	for route:String in ["orbital_defense","dead_colony","crimson_nebula","the_hive","event_horizon","final_armada"]:
		var scene:Sortie=await open_route(route)
		if scene==null:break
		var manifest:Dictionary=scene.private_strategy_manifest()
		for scope:String in ["manifest","encounter","base","receipts"]:
			var value:Variant=manifest if scope=="manifest" else manifest.get(scope)
			var row:=compare(value,route+":"+scope)
			rows.append(row);print("LEAF MATCHED "+JSON.stringify(row))
		await leave(scene)
	var unchanged:bool=store.profile==profile_before and live.profile==live_before and FileAccess.file_exists(store.save_path)==save_existed and (not save_existed or FileAccess.get_sha256(store.save_path)==save_sha) and FileAccess.get_sha256(fixture)==FIXTURE_SHA
	check(unchanged and sources.size()==6 and rows.size()==24,"Actual six routes, exact scopes and unchanged profile")
	print("LEAF RESULT "+JSON.stringify({"sources":sources,"scopes":rows.size(),"profile_unchanged":unchanged,"failures":failures}));await finish();quit(int(not failures.is_empty()))
