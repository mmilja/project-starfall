extends "cyclic_source_occupancy_probe.gd"
## Exact source coverage census, not proof of an entire playable route.
## Only invoke the typed runtime source certificate builder on the genuine
## materialized manifest. Unsupported waves are recorded, not silently skipped.
const Plan:=preload("res://combat/strategy/cyclic_source_plan.gd")
const Rewards:=preload("res://combat/core_sector_rewards.gd")
func _initialize()->void:
	var route:=option("--route","")
	var mode:=option("--mode","Normal")
	var seed:=int(option("--seed","240001"))
	var source:=actual(route,mode,seed)
	if not source.ok:printerr("CYCLE CERTIFICATE CENSUS source rejected ",source);quit(1);return
	var catalog:=C.new(source.encounter)
	var recoveries:={}
	if source.mode==&"normal":
		var demos:Array=source.get("demo_specs",[])
		var rewards:=Rewards.bind(route,source.encounter,[],demos.any(func(d):return d.get("module")==&"sweep_disc"),demos.any(func(d):return d.get("module")==&"signal_dart"))
		if not rewards.ok:
			printerr("CYCLE CERTIFICATE CENSUS recovery binding failed ",rewards);quit(1);return
		recoveries=rewards.rows
	var total:=0
	var certified:=0
	var reasons:={}
	for wave in source.encounter.waves:
		if wave.terminal_encounter!=null:continue
		total+=1
		var reward_rows:Dictionary=recoveries.get(wave.id,{})
		var result:=Plan.build(source,wave.id,reward_rows)
		var status:="certified" if result.ok else str(result.get("reason","unknown"))
		reasons[status]=int(reasons.get(status,0))+1
		certified+=int(result.ok)
		var persistent:Array=[]
		var held:Array=[]
		var clear:WaveClear=catalog.clears[wave.clear_id]
		for actor in wave.spawns:
			var path:FlightRoute=catalog.routes[actor.route_id]
			var hull:EnemyDefinition=catalog.enemies[actor.enemy_id]
			var policy:=F.completion(wave,actor,actor.id in clear.required_carriers or reward_rows.has(actor.id))
			if policy==F.Completion.REPEAT:persistent.append(str(actor.id))
			if not path.exits_on_completion:held.append({"id":actor.id,"model":hull.model_key(),"cycle":F.circuit_seconds(wave,actor,hull,path),"path_seconds":path.travel_seconds})
		print("CYCLE CERTIFICATE "+JSON.stringify({"wave":wave.id,"ok":result.ok,"reason":status,"proof":result.get("proof",{}),"persistent":persistent,"held":held,"command":source.commanders.has(wave.id),"volatile":source.cells.has(wave.id),"return_rules":source.get("return_rules",[]).filter(func(r):return r.from_wave==wave.id or r.to_wave==wave.id)}))
	print("CYCLE CERTIFICATE SUMMARY "+JSON.stringify({"route":route,"mode":mode,"seed":seed,"source":source.source_signature,"total":total,"certified":certified,"reasons":reasons}))
	quit(0)
