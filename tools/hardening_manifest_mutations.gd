extends SceneTree
const Libraries:=[
	preload("res://combat/pressure/orbital_trial_library.gd"),
	preload("res://combat/pressure/dead_colony_trial_library.gd"),
	preload("res://combat/pressure/crimson_trial_library.gd"),
	preload("res://combat/pressure/hive_trial_library.gd"),
	preload("res://combat/pressure/horizon_trial_library.gd"),
	preload("res://combat/pressure/armada_trial_library.gd"),
	preload("res://combat/pressure/expert_orbital_library.gd"),
	preload("res://combat/pressure/expert_colony_library.gd"),
	preload("res://combat/pressure/expert_crimson_library.gd"),
	preload("res://combat/pressure/expert_hive_library.gd"),
	preload("res://combat/pressure/expert_horizon_library.gd"),
	preload("res://combat/pressure/expert_armada_library.gd"),
	preload("res://combat/pressure/bullet_hell_pressure_library.gd"),
]
var failures:=0
func _initialize()->void:verify.call_deferred()
func valid(i:int,row:Dictionary)->bool:return Libraries[i].verify_live(row) if i==1 else Libraries[i].verify(row)
func check(ok:bool,message:String)->void:
	if not ok:failures+=1;printerr(message)
func forbidden(i:int,row:Dictionary,description:String)->void:
	row.make_read_only();check(not valid(i,row),"Malformed manifest admitted: %d %s"%[i,description])

func verify()->void:
	var counts:Array[int]=[]
	for i in Libraries.size():
		var lib=Libraries[i];var source:Dictionary
		match i:
			1:source=lib.compile_live("0000000000000100","combined")
			12:source=lib.compile("0000000000000100",2)
			_:source=lib.compile("0000000000000100")
		check(valid(i,source),"Original canonical manifest valid")
		var count:=0
		for key in ["choice","normal_choice","trial_variants","resource_signature","total_q","legality","base","seed","qualification_seed","encounter","receipts","version","live_version","pace"]:
			if not source.has(key):continue
			var missing:=source.duplicate();missing.erase(key);forbidden(i,missing,"missing "+key);count+=1
			var wrong:=source.duplicate();wrong[key]=null;forbidden(i,wrong,"null "+key);count+=1
		if source.has("base"):
			var wrong:=source.duplicate();wrong.base=777;forbidden(i,wrong,"base integer");count+=1
		var b:=source.duplicate();var malformed:Array=[123];malformed.make_read_only();b.receipts=malformed;forbidden(i,b,"non-dictionary receipt");count+=1
		var empty_receipts:=source.duplicate();var empty:Array=[];empty.make_read_only();empty_receipts.receipts=empty;forbidden(i,empty_receipts,"empty receipts");count+=1
		var modified:=source.duplicate();var receipts:Array=source.receipts.duplicate()
		var row:Dictionary=receipts[0].duplicate();row.debit_q+=1;row.make_read_only();receipts[0]=row;receipts.make_read_only()
		modified.receipts=receipts;forbidden(i,modified,"wrong debit");count+=1
		var altered:=source.duplicate();var enc:=source.encounter.duplicate(false) as CombatEncounter
		enc.waves=source.encounter.waves.duplicate()
		for j in enc.waves.size():
			if enc.waves[j].spawns.is_empty():continue
			var wave:=enc.waves[j].duplicate(false) as WaveDefinition;wave.spawns=enc.waves[j].spawns.duplicate()
			var actor:=wave.spawns[0].duplicate(false) as SpawnEvent;actor.at_seconds+=0.125;wave.spawns[0]=actor;enc.waves[j]=wave;break
		altered.encounter=enc;forbidden(i,altered,"actual source timing");count+=1
		counts.append(count)
	var n:=0
	for c in counts:n+=c
	print("AH08 malformed manifest audit ",JSON.stringify({"libraries":Libraries.size(),"mutation_counts":counts,"mutations":n,"failures":failures}))
	print("AH08 manifest mutations=",n," failures=",failures)
	quit(int(failures>0))
