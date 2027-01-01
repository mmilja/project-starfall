extends "measured_cycle02_route_resource_probe.gd"
## Separate same-source Colony sensitivity and read-only physical supply census.
## A forecast lead changes the test pilot's aim prediction, never any game stat,
## physical movement, pickup or the approved 18-tick command delay.
func primary_travel(scene:Sortie,dy:float)->float:
	return super.primary_travel(scene,dy)+float(option("--forecast-lead","0"))

func play_row(scene:Sortie,mouse:bool,rank:int,style:String,ceiling_ticks:=MAX_TICKS,stop_on_physical:=false,stop_on_fleet:=false,stop_on_terminal:=false,require_no_bank:=true,stop_at_wave: StringName=&"",observer:Callable=Callable(),salvage_target:StringName=&"",priority_wave:StringName=&"",priority_actor:StringName=&"",reaction_ticks:=0)->Dictionary:
	var offers:Array[Dictionary]=[];var observed:={};var d:=scene._waves
	var on_offer:=func(kind:int,at:Vector2):
		if kind not in [1,2]:return
		var ctx:Dictionary=d.pickup_origin_context
		offers.append({"kind":kind,"step":scene.run._core_step,"position":[at.x,at.y],"proof":String(ctx.get("proof","")),"source":String(ctx.get("source",""))})
	d.pickup_spawned.connect(on_offer)
	var sample:=func(s:Sortie,tick:int):
		for pickup in s._range._pickups:
			if pickup.kind not in [1,2]:continue
			var key:int=pickup.get_instance_id()
			var distance:float=pickup.position.distance_to(s._ship.position)
			if not observed.has(key):
				observed[key]={"index":observed.size(),"kind":pickup.kind,"birth_time":pickup.birth_time,"birth":[pickup.birth_position.x,pickup.birth_position.y],"source":String(pickup.origin_id),"proof":String(pickup.provenance),"first_step":s.run._core_step,"last_step":s.run._core_step,"min_sampled_distance":distance}
			else:
				observed[key].last_step=s.run._core_step
				observed[key].min_sampled_distance=minf(observed[key].min_sampled_distance,distance)
		if observer.is_valid():observer.call(s,tick)
	var row:=super.play_row(scene,mouse,rank,style,ceiling_ticks,stop_on_physical,stop_on_fleet,stop_on_terminal,require_no_bank,stop_at_wave,sample,salvage_target,priority_wave,priority_actor,reaction_ticks)
	d.pickup_spawned.disconnect(on_offer)
	var supply:Array=observed.values();supply.sort_custom(func(a,b):return a.index<b.index)
	row.merge({"forecast_lead":float(option("--forecast-lead","0")),"authored_supply_offers":offers,"observed_supply":supply},true)
	return row
