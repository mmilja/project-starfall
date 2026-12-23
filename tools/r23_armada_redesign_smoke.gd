extends "r16_core_balance_baseline.gd"
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")

func launch_case(lab:Node,rank:int,mouse:bool)->Sortie:
	var scene:=Lab.mount(lab,"Normal",Fit.ARMADA,rank,Fit.current_draft(lab),false,"r23_armada") as Sortie
	if scene==null:return null
	scene._normal_campaign._diagnostic_seed=Seed.derive("0000000000000000000000000000000"+("1" if mouse else "2"),Seed.NORMAL)
	root.add_child(scene);scene.set_physics_process(false);scene._ship.set_physics_process(false)
	return scene

func clean(scene:Sortie)->void:
	scene._core_sfx.reset()
	for audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stop();audio.stream=null
	scene.queue_free();await process_frame

# Genuine route to a conditional reserve, then exact actor-specific live
# acceptance comparisons. Neither branch fabricates reward or wave progress.
func fleet_witness(scene:Sortie,late:bool)->void:
	var waves:=scene._waves
	play_row(scene,true,8,"fast",4000,false,true)
	check(not waves.pending_pairs.is_empty(),"Actual reached conditional fleet assembly")
	if waves.pending_pairs.is_empty():return
	var id:StringName=waves.pending_pairs.keys()[0]
	var reserve:Array=waves.pending_pairs[id].duplicate()
	var guard:Sortie.WaveDirector.LiveEnemy
	var courier:Sortie.WaveDirector.LiveEnemy
	for i in 150:
		scene._physics_process(STEP)
		courier=waves._member(id,scene.run.elapsed_time)
		for actor in waves.live_enemies:
			if actor.definition.behavior==EnemyDefinition.Behavior.SCREEN_GUARD:guard=actor
		if guard!=null and courier!=null and guard.position.y>50 and courier.position.y>50 and not guard.plate_normal.is_zero_approx():break
	check(guard!=null and courier!=null and reserve.size()==2 and waves.pending_pairs.has(id),"Actual visible Guard and Courier, two reserved actors")
	if guard==null or courier==null:return
	var hp:=guard.health
	var at:=guard.position
	var normal:=guard.plate_normal
	scene._range.hit_target(at+normal*100,at,1,null,true)
	check(guard.health==hp,"Actual Guard plate rejects frontal projectile")
	for i in 120:
		scene._physics_process(STEP)
		if guard.plate_normal.is_zero_approx():break
	at=guard.position
	scene._range.hit_target(at,at+Vector2.UP,1,null,true)
	check(guard.health==hp-1,"Actual plate opening accepts a hit")
	if late:
		for i in 180:
			scene._physics_process(STEP)
			if not waves.pending_pairs.has(id):break
	check(waves.pending_pairs.has(id)!=late,"Actual before or after single call")
	var courier_hp:=courier.health
	var point:=courier.position
	for i in courier_hp:scene._range.hit_target(point,point+Vector2.UP,1,null,true)
	check(not waves.live_enemies.has(courier) and not waves.pending_pairs.has(id),"Actual Courier accepted kill")
	var seen:={}
	for i in 180:
		scene._physics_process(STEP)
		for actor in waves.live_enemies:
			if reserve.any(func(s):return s.id==actor.spawn.id):seen[actor.spawn.id]=true
	check(seen.size()==(2 if late else 0),"Only already called physical pair enters")
	check(scene.run.pending_unlocks.is_empty(),"No cloned Remix salvage")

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
	for i in range(1,5):
		var c:=Dynamic.compile(Fit.ARMADA,"%016x"%i,"r23_armada")
		check(c.ok and Dynamic.verify(c) and c.total_q==1265 and c.gates=={&"relay_wall":351,&"fleet_gate":814},"Exact source and fixed gate debit")
	var count:=0;var high:=0;var min_high:=INF;var max_quiet:=0.0
	for rank in [1,5,8,10]:
		for mouse in [false,true]:
			var scene:=launch_case(lab,rank,mouse)
			if scene==null:quit(1);return
			var manifest:=scene.private_rc2_manifest()
			check(Dynamic.verify(manifest),"Actual verified fleet source")
			var row:=play_row(scene,mouse,rank,"careful" if rank==1 else "fast",20000)
			print("R23 actual ",JSON.stringify(row))
			check(row.clear and row.settled_q==1265,"Actual paid complete Armada")
			if rank>=8:
				high+=1;min_high=minf(min_high,row.seconds);max_quiet=maxf(max_quiet,row.quiet)
				check(row.clear and row.seconds>=120,"Actual high fast duration minimum")
			count+=1;await clean(scene)
	for late in [false,true]:
		var scene:=launch_case(lab,8,true)
		if scene==null:quit(1);return
		fleet_witness(scene,late);await clean(scene)
	check(lab.profile==initial and live.profile==untouched and count==8 and high==4,"Actual completed no bank")
	print("R23 Armada actual rows=%d high=%d min_high=%.3f quiet=%.3f failures=%d"%[count,high,min_high,max_quiet,failures])
	AudioServer.set_bus_mute(effects,original_mute)
	lab.free();await process_frame;await process_frame;quit(int(failures>0))
