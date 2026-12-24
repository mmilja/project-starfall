extends SceneTree
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Shared:=preload("res://combat/pressure/shared_base_pressure.gd")
func _initialize()->void:
	var checked:=0;var failed:=0
	for route:String in Dynamic.NormalRecipes:
		for expert:bool in [false,true]:
			for root:int in [240001,250001]:
				var seed:="%016x"%root;var recipe:String="r38_expert" if expert else Dynamic.NormalRecipes[route]
				var old:=Dynamic.compile(route,seed,recipe);var new:=Dynamic.compile(route,seed,recipe,false,false,Shared.VERSION)
				if not Dynamic.verify(old) or not Dynamic.verify(new) or old.gates.keys()!=new.gates.keys() or old.added!=new.added or old.encounter.waves.size()!=new.encounter.waves.size() or new.total_q<=old.total_q:
					failed+=1;printerr("L21 materialization invalid "+route+" "+recipe+" "+str(root)+" "+new.get("reason","verify"));continue
				print("L21 materialized "+JSON.stringify({"route":route,"expert":expert,"root":root,"old_q":old.total_q,"new_q":new.total_q,"old_signature":old.source_signature,"new_signature":new.source_signature,"waves":new.encounter.waves.size()}));checked+=1
	print("L21 materialization checked=%d failures=%d"%[checked,failed]);quit(int(failed>0))
