extends "e17r_selected_fit_smoke.gd"
## Fixed-origin pickup comparison using real selected utility and collision.
## Deadline is a diagnostic observation window, not authored wave expiry.
const UTILS:=["standard_shield","warden_shield_core","flux_regulator","quick_charge_cell"]
var rows:=0

func pickup_case(scene:Sortie,kind:int,offset:float,late_arrival:=false)->Dictionary:
	scene._range._pickups.clear()
	scene.run.primary_tier=1
	scene.run.missile_charges=0
	scene.run.passive_shields=0
	var at:=scene._ship.position
	var pickup:=scene._range._pickup_at(kind,at+Vector2(offset,-500))
	scene._range._pickups.append(pickup)
	var before:Dictionary=scene.run.pickup_values()
	var collected_at:=-1.0
	var prior:=at+Vector2(100 if late_arrival else 0,0)
	for tick in 300:
		scene.run.advance(STEP)
		var current:=at+Vector2(100.0*clampf(1.0-(tick*STEP-2.8)/0.4,0.0,1.0),0) if late_arrival else at
		scene._range.advance_pickups(STEP,scene.field_rect,prior,current)
		prior=current
		if before!=scene.run.pickup_values():
			collected_at=(tick+1)*STEP
			break
		if scene._range._pickups.is_empty():break
	return {"offset_px":offset,"policy":"late_arrival" if late_arrival else "stationary","initial_descent_px":500,"fall_px_s":pickup.fall_speed,"reach_at_spawn":pickup.reach_at_spawn,"collected_seconds":collected_at,"by_2_5_seconds":collected_at>=0 and collected_at<=2.5,"by_4_5_seconds":collected_at>=0 and collected_at<=4.5}

func verify()->void:
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var store:=fresh("user://c16-probe/rc6-utility-pickups.save")
	var owned:Dictionary=store.profile.duplicate(true)
	owned.owned_modules.append_array(Fit.Modules.RECOVERIES)
	check(store.save_profile(owned)==OK and store.load_profile()==OK,"Isolated ownership")
	var stable:Dictionary=store.profile.duplicate(true)
	for u in UTILS:
		for path in Fit.UTILITY_PATHS[u]:
			var scene:=mount(store,draft(store,"pulse_cannon","missile_burst",u,"Stock",path))
			if scene==null:quit(1);return
			if path!="Stock":earn(scene)
			var rank:int=scene._utility.rank
			var kinds:=[Run.Pickup.WEAPON,Run.Pickup.MISSILE,Run.Pickup.SHIELD,Run.Pickup.SCORE]
			for kind in kinds:
				for offset in [0.0,33.0]:
					var result:=pickup_case(scene,kind,offset)
					print("N03 row ",JSON.stringify({"id":"pickup/%s/%s/%d/%d/%d"%[u,path,rank,kind,int(offset)],"kind":"actual_pickup_contact","module":u,"path":path,"rank":rank,"pickup_kind":kind,"metric":result}))
					rows+=1
				var late:=pickup_case(scene,kind,0.0,true)
				print("N03 row ",JSON.stringify({"id":"pickup_late/%s/%s/%d/%d"%[u,path,rank,kind],"kind":"actual_pickup_contact","module":u,"path":path,"rank":rank,"pickup_kind":kind,"metric":late}))
				rows+=1
			await dispose(scene)
	check(store.profile==stable and live.profile==untouched,"No persistence")
	store.free()
	print("N03 complete rows=%d failures=%d"%[rows,failures])
	quit(int(failures>0))
