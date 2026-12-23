extends "r16_core_balance_baseline.gd"
const ExpectedPools:=preload("rc7_density_pool_manifest.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Released:=preload("res://profile/full_bullet_records.gd")
const ENTRIES:=[3,6,8,8,9,9]

func mount_mode(lab:Node,route:String,rank:int,mouse:bool,dense:bool)->Sortie:
	var scene:=Lab.mount(lab,"Normal",route,rank,Fit.current_draft(lab),false,Dynamic.NormalRecipes[route]) as Sortie
	if scene==null:return null
	scene._normal_campaign._diagnostic_seed=Seed.derive("0000000000000000000000000000000"+("1" if mouse else "2"),Seed.NORMAL)
	scene._rc2_integrated_recovery=true
	# R34 is the released cap-ten nonstrategic fixture, not current Core.
	# Current density slots are verified below, and V21/S19 execute current Core.
	scene._historical_normal_lab=true
	scene._full_bullet_lab=dense
	root.add_child(scene);scene.set_physics_process(false);scene._ship.set_physics_process(false)
	return scene

func clean(scene:Sortie)->void:
	scene._core_sfx.reset()
	for audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stop();audio.stream=null
	scene.queue_free();await process_frame


func pressure_witness(lab:Node,dense:bool)->Dictionary:
	var scene:=mount_mode(lab,Fit.ROUTE,10,true,dense)
	if scene==null:return {}
	var wave_id:=&"r18_entry_patrol"
	play_row(scene,true,10,"careful",10000,false,false,false,true,wave_id)
	var waves:=scene._waves
	check(scene.encounter.waves[waves.wave_index].id==wave_id,"Actual matched pressure packet entered")
	var source:=scene.private_rc2_manifest()
	var meta:Dictionary=source.added[wave_id]
	var group:=Density.group_key(meta.template,source.pools[wave_id].prices.keys())
	var x:float=Density.NORMAL_PROFILES[group].wings[0][0]
	if meta.right:x=720.0-x
	var physical:=[0]
	var fired:=func(at:Vector2):
		for enemy in waves.live_enemies:
			if enemy.spawn.id==StringName(String(wave_id)+"_bh_0") and at.distance_to(enemy.position+Vector2.DOWN*enemy.radius)<.001:physical[0]+=1
	scene._threats.lane_fired.connect(fired)
	var hits:=[0]
	var accepted:=func(row:Dictionary):
		if row.source==Run.ContactSource.BOLT:hits[0]+=1
	scene.run.core_damage_accepted.connect(accepted)
	var peak:=0
	for i in 330:
		steer(scene,x,true);scene._physics_process(STEP)
		peak=maxi(peak,scene._bolts.size())
	scene._threats.lane_fired.disconnect(fired);scene.run.core_damage_accepted.disconnect(accepted)
	var row:={"dense":dense,"hits":hits[0],"physical_launches":physical[0],"peak_bolts":peak}
	await clean(scene)
	return row

func verify_current_rejects_released_flag()->void:
	var current:=Lab.fresh()
	check(current!=null,"Isolated current Lab")
	if current==null:return
	current.set_meta("starfall_rc3_lab_strategy",true)
	for mode in ["Normal","Bullet Hell"]:
		var scene:=Lab.mount_current(current,mode,Fit.HORIZON,9,Fit.current_draft(current)) as Sortie
		check(scene!=null,"Current Lab mode admitted "+mode)
		if scene==null:continue
		scene._historical_normal_lab=true
		root.add_child(scene);scene.set_physics_process(false);scene._ship.set_physics_process(false)
		var source:=scene.private_rc2_manifest()
		check(source.get("ok",false) and not source.has("historical_normal") and scene.private_strategy_manifest().get("ok",false),"Current strategic Lab rejects released fixture flag "+mode)
		if mode=="Bullet Hell":check(scene.full_bullet_manifest().get("ok",false) and not scene.full_bullet_manifest().has("historical_normal"),"Current Bullet cadence remains current")
		await clean(scene)
	current.free()

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var effects:=AudioServer.get_bus_index(&"Effects")
	var original_mute:=AudioServer.is_bus_mute(effects)
	AudioServer.set_bus_mute(effects,true)
	check(Scope.editor_requested(),"Private source scope")
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	var lab:=Lab.fresh()
	if lab==null:quit(1);return
	var initial:Dictionary=lab.profile.duplicate(true)
	await verify_current_rejects_released_flag()
	# Independently re-verify every actual variant pool and both mirrors,
	# not only the two runtime seeds sampled below.
	var groups:={}
	for route in Session.CHAIN:
		for spec in Dynamic.recipe_for(route,Dynamic.NormalRecipes[route]):
			var variants:Array=spec.get("variants",[spec.get("variant","")])
			var key:=Density.group_key(spec.template,variants)
			if not groups.has(key):
				var table:Dictionary=Density.NORMAL_PROFILES[key]
				var verified:=Density.verify_profile(spec.template,variants,table.wings)
				check(verified.ok and verified.total==table.q and verified.overlap_delta==table.delta,"All actual variant pressure profiles "+key)
				groups[key]=true
	check(ExpectedPools.matches(groups),"All exact production density pools")
	var pairs:=0;var min_dense:=INF;var max_duration_delta:=0.0;var entry_count:=0
	for route in Session.CHAIN:
		for mouse in [false,true]:
			var values:=[]
			for dense in [false,true]:
				var scene:=mount_mode(lab,route,10,mouse,dense)
				if scene==null:quit(1);return
				if dense:
					var candidate:=scene.full_bullet_manifest()
					check(Density.verify(candidate) and candidate.get("historical_normal",false) and candidate.total_q==Released.QUARTERS[0][Session.CHAIN.find(route)],"Actual verified released matched full Bullet source "+route)
					if candidate.is_empty():quit(1);return
				check(scene.private_rc2_manifest().get("historical_normal",false),"Actual released Normal source only "+route)
				var row:=play_row(scene,mouse,10,"careful",24000)
				print("R34 actual ",dense," ",JSON.stringify(row));values.append(row)
				check(row.clear and row.seconds>=120 and row.source_q==row.settled_q,"Actual matched full sector clear "+route)
				await clean(scene)
			var normal:Dictionary=values[0];var bullet:Dictionary=values[1]
			var delta:=absf(bullet.seconds/normal.seconds-1.0)
			max_duration_delta=maxf(max_duration_delta,delta);min_dense=minf(min_dense,bullet.seconds)
			check(delta<=.10 and float(bullet.source_q)/bullet.seconds>float(normal.source_q)/normal.seconds,"Actual increased source pressure per second with matched duration "+route)
			pairs+=1
		var rank:int=ENTRIES[Session.CHAIN.find(route)]
		var entry:=mount_mode(lab,route,rank,true,true)
		if entry==null:quit(1);return
		var row:=play_row(entry,true,rank,"careful",24000)
		print("R34 entry ",JSON.stringify(row))
		check(row.clear and row.seconds>=120 and row.settled_q==entry.full_bullet_manifest().total_q,"Actual Bullet sector entry viable")
		entry_count+=1;await clean(entry)
	var base:=await pressure_witness(lab,false);var pressure:=await pressure_witness(lab,true)
	print("R34 matched pressure ",JSON.stringify(base)," ",JSON.stringify(pressure))
	check(base.get("hits")==0 and pressure.get("hits",0)>0 and pressure.get("physical_launches",0)>0 and base.get("physical_launches",0)==0,"Actual extra physical volley punishes stationary lane")
	check(lab.profile==initial and live.profile==untouched and pairs==12 and entry_count==6,"Actual nonbanking full six-sector Bullet source")
	print("R34 full Bullet actual pairs=%d min=%.3f max_delta=%.3f entry=%d pressure_hits=%d failures=%d"%[pairs,min_dense,max_duration_delta,entry_count,pressure.get("hits",0),failures])
	AudioServer.set_bus_mute(effects,original_mute)
	lab.free();await process_frame;await process_frame;quit(int(failures>0))
