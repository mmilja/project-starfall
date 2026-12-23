extends SceneTree
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const ROUTES:=["orbital_defense","dead_colony","crimson_nebula","the_hive","event_horizon","final_armada"]
const HISTORICAL_Q:=[710,783,818,1134,1392,1517]
var failures:=0
func require(ok:bool,label:String)->void:
	if not ok:failures+=1;printerr(label)
func _initialize()->void:
	for i in 6:
		var route:String=ROUTES[i]
		for root_id in [1,2]:
			var actual:=Dynamic.compile(route,"%016x"%root_id,"r30_expert")
			require(actual.get("ok",false) and Dynamic.verify(actual) and actual.total_q==HISTORICAL_Q[i],"Historical unpaced Expert exact persisted budget "+route+str(actual.get("total_q",-1)))
	print("V11 historical Expert sources=12 failures=%d"%failures);quit(int(failures>0))
