extends "l06_encounter_matrix.gd"
## Read-only trace around the frozen L06 pilot; use the pinned L10 one-case plan.
func flight(scene:Sortie,policy:String,observation_hold_ticks:=0)->Dictionary:
	var proof=scene._manifest_recovery
	var rr:Array=[]
	for r in proof._slots:rr.append([str(r[0]),r[1],str(r[2]),r[3]])
	var manifest:Dictionary=scene.private_strategy_manifest()
	print("L10 REPRO BEFORE "+JSON.stringify({"loot":str(proof._drop._attempt_seed),"slots":rr,"seed":str(manifest.seed.loot),"packet_index":scene._waves.wave_index}))
	var row:=super.flight(scene,policy,observation_hold_ticks)
	print("L10 REPRO AFTER "+JSON.stringify(proof.trace))
	return row
