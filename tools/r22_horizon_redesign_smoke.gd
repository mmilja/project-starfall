extends "r16_core_balance_baseline.gd"
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")

func launch_case(lab:Node,rank:int,mouse:bool)->Sortie:
	var scene:=Lab.mount(lab,"Normal",Fit.HORIZON,rank,Fit.current_draft(lab),false,"r22_horizon") as Sortie
	if scene==null:return null
	scene._normal_campaign._diagnostic_seed=Seed.derive("0000000000000000000000000000000"+("1" if mouse else "2"),Seed.NORMAL)
	root.add_child(scene);scene.set_physics_process(false);scene._ship.set_physics_process(false)
	return scene

func clean(scene:Sortie)->void:
	scene._core_sfx.reset()
	for audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stop();audio.stream=null
	scene.queue_free();await process_frame

func emitter_witness(scene:Sortie,late:bool)->void:
	var waves:=scene._waves
	play_row(scene,true,8,"fast",6000,true)
	var wave:=scene.encounter.waves[waves.wave_index]
	check(wave.curves.any(func(c):return c.physical_origin),"Actually reached physical emitter wave")
	if not wave.curves.any(func(c):return c.physical_origin):return
	var ev=wave.curves[0]
	var launched:=[]
	var seen:=func(curve:Gravity):
		if curve.emitter_id==ev.emitter:launched.append(curve)
	waves.curve_launched.connect(seen)
	var owner:Sortie.WaveDirector.LiveEnemy
	for i in 60:
		scene._physics_process(STEP)
		owner=waves._member(ev.emitter,scene.run.elapsed_time)
		if owner!=null:break
	check(owner!=null and waves.field_shield_active(owner),"Actual finite shield")
	if owner==null:return
	var hp:=owner.health
	var origin:=owner.position
	scene._range.hit_target(origin,origin+Vector2.UP,1,null,true)
	check(owner.health==hp,"Actual shield rejects contact")
	for i in 240:
		scene._physics_process(STEP)
		owner=waves._member(ev.emitter,scene.run.elapsed_time)
		if owner!=null and not waves.field_shield_active(owner) and (not late or not launched.is_empty()):break
	check(owner!=null and not waves.field_shield_active(owner) and (not launched.is_empty())==late,"Actual timed vulnerability before/after commit")
	if owner==null:return
	var at:=owner.position
	var prior:=scene._bolts.duplicate()
	for i in owner.health:scene._range.hit_target(at,at+Vector2.UP,1,null,true)
	check(not waves.live_enemies.has(owner),"Actual emitter kill after shield timeout")
	if late:
		check(launched.size()==1 and launched[0].position_at(0)==origin and prior.any(func(b):return scene._bolts.has(b) and b.curve==launched[0]),"Actual frozen source and retained committed curve")
	else:
		for i in 90:scene._physics_process(STEP)
		check(launched.is_empty(),"Actual precommit interruption prevents new curve")
	waves.curve_launched.disconnect(seen)

func verify()->void:
	root.size=Vector2i(720,960)
	check(Scope.editor_requested(),"Private source scope")
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	var lab:=Lab.fresh()
	if lab==null:quit(1);return
	var initial:Dictionary=lab.profile.duplicate(true)
	for i in range(1,5):
		var c:=Dynamic.compile(Fit.HORIZON,"%016x"%i,"r22_horizon")
		print("R22 compile ",c.get("reason",c.get("error","")), " q=",c.get("total_q")," gates=",c.get("gates"))
		check(c.ok and Dynamic.verify(c) and c.total_q==1324 and c.gates=={&"lagrange_pocket":515,&"anchor_bridge":1065},"Exact source and fixed gate debit")
	var count:=0;var high:=0;var min_high:=INF;var max_quiet:=0.0
	for rank in [1,5,8,10]:
		for mouse in [false,true]:
			var scene:=launch_case(lab,rank,mouse)
			if scene==null:quit(1);return
			var manifest:=scene.private_rc2_manifest()
			check(Dynamic.verify(manifest),"Actual verified physical emitter source")
			var row:=play_row(scene,mouse,rank,"careful" if rank==1 else "fast",18000)
			print("R22 actual ",JSON.stringify(row))
			check(row.clear and row.settled_q==1324,"Actual paid complete Horizon")
			if rank>=8:
				high+=1;min_high=minf(min_high,row.seconds);max_quiet=maxf(max_quiet,row.quiet)
				check(row.clear and row.seconds>=120,"Actual high fast duration minimum")
			count+=1;await clean(scene)
	for late in [false,true]:
		var scene:=launch_case(lab,8,true)
		if scene==null:quit(1);return
		emitter_witness(scene,late);await clean(scene)
	check(lab.profile==initial and live.profile==untouched and count==8 and high==4,"Actual completed no bank")
	print("R22 Horizon actual rows=%d high=%d min_high=%.3f quiet=%.3f failures=%d"%[count,high,min_high,max_quiet,failures])
	lab.free();await process_frame;await process_frame;quit(int(failures>0))
