extends "s19_strategy_rank_matrix_smoke.gd"
const Cadence:=preload("res://combat/strategy/rook_cadence.gd")

func q01_play(scene:Sortie, mouse:bool, rank:int)->Dictionary:
	var fired:Dictionary={}
	var emission:=func(b):
		var id:StringName=b.threat_source.authored_id
		if not fired.has(id):fired[id]=[]
		fired[id].append(snappedf(b.threat_source.committed_at,.001))
	var sample:=[0,0,0]
	var observe:=func(_scene:Sortie,_tick:int):
		if scene._terminal!=null:return
		var active:int=scene._bolts.size()
		sample[0]+=int(active>0)
		sample[1]=maxi(sample[1],active)
		sample[2]+=1
	scene.hostile_bolt_committed.connect(emission)
	var row:=play_row(scene,mouse,rank,"careful",33000,false,false,false,true,&"",observe)
	scene.hostile_bolt_committed.disconnect(emission)
	var manifest:=scene.private_strategy_manifest()
	var expected:Dictionary={}
	for wave in manifest.encounter.waves:
		if not manifest.rules.has(wave.id) or not String(manifest.rules[wave.id].kind).begins_with("bullet_cadence"):continue
		var id:=StringName(String(wave.id)+"_relief")
		var slot:SpawnEvent=wave.spawns.filter(func(a):return a.id==id)[0]
		var route:FlightRoute=manifest.encounter.routes.filter(func(x):return x.id==slot.route_id)[0]
		expected[id]={"rate":slot.rook_cadence_multiplier,"scheduled":Cadence.clocks(slot.attack_at_seconds,route.travel_seconds,slot.rook_cadence_multiplier).size(),"emitted":fired.get(id,[]),"first_at":slot.attack_at_seconds,"path_time":route.travel_seconds}
	row["q05_emissions"]={"scoped":expected,"pressure_ticks":sample[0],"observed_ticks":sample[2],"peak_bolts":sample[1]}
	return row
