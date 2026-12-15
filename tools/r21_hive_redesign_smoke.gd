extends "r16_core_balance_baseline.gd"
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")

func mount_case(lab:Node,rank:int,mouse:bool)->Sortie:
	var scene:=Lab.mount(lab,"Normal",Fit.HIVE,rank,Fit.current_draft(lab),false,"r21_hive") as Sortie
	if scene==null:return null
	scene._normal_campaign._diagnostic_seed=Seed.derive("0000000000000000000000000000000"+("1" if mouse else "2"),Seed.NORMAL)
	root.add_child(scene);scene.set_physics_process(false);scene._ship.set_physics_process(false)
	return scene

func clean(scene:Sortie)->void:
	scene._core_sfx.reset()
	for audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stop();audio.stream=null
	scene.queue_free();await process_frame

# Genuine play of preceding packets, then an isolated accepted hit on
# the actual living leader before or after actual group commitment.
func group_witness(scene:Sortie,late:bool)->void:
	var waves:=scene._waves
	var fire:=scene.control_action(&"primary_fire")
	for i in 3000:
		if not scene.run.is_alive():break
		if waves.wave_index<scene.encounter.waves.size() and String(scene.encounter.waves[waves.wave_index].id).begins_with("r21_") and not waves.sequences.is_empty():break
		var goal:=360.0
		for enemy in waves.live_enemies:
			if waves.can_damage(enemy):goal=enemy.position.x;break
		steer(scene,safe_target(scene,goal),false)
		Input.action_press(fire);scene._physics_process(STEP)
	Input.action_release(fire)
	check(not waves.sequences.is_empty(),"Actual reached assembled group")
	if waves.sequences.is_empty():return
	var seq=waves.sequences[0]
	var group=seq.group
	var fired:=[]
	var announced:=[]
	var emitted:=func(id:StringName,at:Vector2,time:float):
		if id in group.escorts:fired.append([id,at,time])
	var cue:=func(id:StringName,time:float):
		if id in group.escorts:announced.append([id,time])
	waves.linked_fired.connect(emitted);waves.linked_announced.connect(cue)
	var leader:Sortie.WaveDirector.LiveEnemy
	for i in 300:
		leader=waves._member(group.coordinator,scene.run.elapsed_time)
		if leader!=null and leader.position.y>=0 and (not late or not fired.is_empty()):break
		scene._physics_process(STEP)
	check(leader!=null and (fired.size()>0)==late,"Real pre/postcommit leader window")
	if leader==null:return
	var living:=[]
	for id in group.escorts:
		var escort=waves._member(id,scene.run.elapsed_time)
		if escort!=null:living.append(escort)
	check(living.size()==2,"Actual assembled physical escorts")
	var prior_bolts:=scene._bolts.duplicate()
	var hp:=leader.health
	var at:=leader.position
	for i in hp:scene._range.hit_target(at,at+Vector2.UP,1,null,true)
	check(not waves.live_enemies.has(leader),"Accepted real leader hit/death")
	for escort in living:check(escort.withdrawing() and escort not in waves.clear_blockers(),"Only own finite escort disengages without cleanup")
	check(scene.run.pending_unlocks.is_empty(),"Withdrawal no phantom equipment")
	if late:
		check(not fired.is_empty() and prior_bolts.any(func(b):return scene._bolts.has(b)),"Committed projectile not erased by leader loss")
	else:
		var before:=fired.size()
		for i in 60:scene._physics_process(STEP)
		check(fired.size()==before and before==0,"Precommit interruption prevents actual linked launch")
	waves.linked_fired.disconnect(emitted);waves.linked_announced.disconnect(cue)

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
	var totals:={}
	for i in range(1,5):
		var c:=Dynamic.compile(Fit.HIVE,"%016x"%i,"r21_hive")
		check(c.ok and Dynamic.verify(c),"Exact seeded Hive source")
		if not c.ok:continue
		totals[c.total_q]=true
		check(c.total_q==1054 and c.gates=={&"feeding_lane":385,&"queens_corridor":801} and c.added.size()==22,"Actual gate identities and paid group expansion")
	check(totals.size()==1,"Exact gate budget across seed")
	var count:=0;var high:=0;var min_high:=INF;var max_quiet:=0.0
	for rank in [1,5,8,10]:
		for mouse in [false,true]:
			var scene:=mount_case(lab,rank,mouse)
			if scene==null:quit(1);return
			var manifest:=scene.private_rc2_manifest()
			check(Dynamic.verify(manifest),"Actual verified runtime Hive manifest")
			var row:=play_row(scene,mouse,rank,"careful" if rank==1 else "fast",18000)
			print("R21 actual ",JSON.stringify(row))
			check(row.clear and row.settled_q==manifest.total_q,"Actual live paid group route")
			if rank>=8:
				high+=1;min_high=minf(min_high,row.seconds);max_quiet=maxf(max_quiet,row.quiet)
				check(row.clear and row.seconds>=120 and row.quiet<=3.005,"Actual high fast duration and quiet target")
			count+=1;await clean(scene)
	for late in [false,true]:
		var scene:=mount_case(lab,8,true)
		if scene==null:quit(1);return
		group_witness(scene,late);await clean(scene)
	check(lab.profile==initial and live.profile==untouched and count==8 and high==4,"Actual completed no bank")
	print("R21 Hive actual rows=%d high=%d min_high=%.3f quiet=%.3f failures=%d"%[count,high,min_high,max_quiet,failures])
	AudioServer.set_bus_mute(effects,original_mute)
	lab.free();await process_frame;await process_frame;quit(int(failures>0))
