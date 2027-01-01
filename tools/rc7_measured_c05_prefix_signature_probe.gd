extends SceneTree
# Diagnostic only: replay the synchronous expert-prefix comparison in
# Dynamic.compile against independently compiled exact authored source pairs.
# No production source, proof, cache or player state changes.
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
const Sig:=preload("res://combat/pressure/hardening_pacing.gd")
const Scope:=preload("res://rc/private_scope.gd")
const ROUTES:=["orbital_defense","dead_colony","crimson_nebula","the_hive","event_horizon","final_armada"]
var failures:=0
func _initialize()->void: call_deferred("_measure")
func ensure(ok:bool, message:String)->void:
	if not ok:
		failures+=1
		printerr("C05 PREFIX FAIL ",message)
func _signature(value:Variant)->String:
	# S19c uses the generic editor path. No production dispatch alteration:
	# the exported matching pack supplies assets/scripts but this pure
	# diagnostic evaluates the same generic facts explicitly.
	return JSON.stringify(Sig._facts(value,false),"",true).sha256_text()
func _original(original:WaveDefinition,revised:WaveDefinition)->Array:
	if _signature(revised)!=_signature(original):
		return [true,_signature(original),_signature(revised)]
	return [false]
func _reuse(original:WaveDefinition,revised:WaveDefinition)->Array:
	var newer:=_signature(revised)
	var older:=_signature(original)
	if newer!=older: return [true,older,newer]
	return [false]
func _trial(pairs:Array, reuse:bool, repetitions:int)->Dictionary:
	var start:=Time.get_ticks_usec()
	var result:Array=[]
	for i in repetitions:
		for pair in pairs:
			result.append(_reuse(pair[0],pair[1]) if reuse else _original(pair[0],pair[1]))
	return {"elapsed_us":Time.get_ticks_usec()-start,"digest":JSON.stringify(result).sha256_text(),"rows":result.size()}
func _measure()->void:
	if OS.get_environment("STARFALL_MEASURED_PREFIX")!="exact-c05" or not Scope.cyclic_active():
		ensure(false,"Expected isolated exported RC7 fallback pack");quit(1);return
	var pairs:Array=[]
	var cases:Array=[]
	var changed:=0
	for base_index in [1600,1700]:
		var mode:=Seed.EXPERT if base_index==1600 else Seed.EXPERT_BULLET_CAMPAIGN
		for i in ROUTES.size():
			var route:String=ROUTES[i]
			var seed:=Seed.derive("%032x"%(base_index+i),mode)
			var enemy:="%016x"%seed.enemy
			var normal:=Dynamic.compile(route,enemy,Dynamic.NormalRecipes[route],false,false,0)
			var expert:=Dynamic.compile(route,enemy,"r38_expert",false,false,0)
			if not normal.get("ok",false) or not expert.get("ok",false):
				ensure(false,"Exact authored source compilation "+route);quit(1);return
			ensure(Dynamic.verify(normal) and Dynamic.verify(expert),"Exact independent authored source "+route)
			var local_pairs:=0
			var local_changed:=0
			for wave_idx in normal.base.encounter.waves.size()-1:
				var orig:WaveDefinition=expert.base.encounter.waves[wave_idx]
				var rev:WaveDefinition=normal.encounter.waves[normal.old_to_new[wave_idx]]
				ensure(orig.id==rev.id and orig.terminal_encounter==null and rev.terminal_encounter==null,"Prefix identity")
				var a:=_original(orig,rev)
				var b:=_reuse(orig,rev)
				ensure(a==b,"Exact duplicated vs reused signature bytes")
				if a[0]:
					ensure(expert.tuned.has(rev.id) and expert.tuned[rev.id].old_signature==a[1] and expert.tuned[rev.id].new_signature==a[2],"Existing tuned source receipt")
					changed+=1
					local_changed+=1
				pairs.append([orig,rev])
				local_pairs+=1
			cases.append({"route":route,"director":mode,"root":seed.root,"pairs":local_pairs,"changed":local_changed,"expert_source":expert.source_signature})
	var serial_a:=_trial(pairs,false,12)
	var reuse_b:=_trial(pairs,true,12)
	var reuse_a:=_trial(pairs,true,12)
	var serial_b:=_trial(pairs,false,12)
	ensure(serial_a.digest==serial_b.digest and serial_a.digest==reuse_a.digest and serial_a.digest==reuse_b.digest,"Matched exact output sequence")
	print("C05 PREFIX TIMING "+JSON.stringify({"cases":cases,"pairs":pairs.size(),"changed":changed,"repetitions":12,"serial_a":serial_a,"reuse_b":reuse_b,"reuse_a":reuse_a,"serial_b":serial_b,"failures":failures}))
	quit(int(failures>0))
