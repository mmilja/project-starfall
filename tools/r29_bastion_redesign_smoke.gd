extends "r16_core_balance_baseline.gd"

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

func stationary_compare(scene:Sortie,dynamic:bool)->void:
	play_row(scene,true,10,"fast",18000,false,false,true)
	var boss:=scene._terminal as Command
	check(boss!=null and boss.rc2_redesign and boss.hp==[24,3,3,3],"Actual Bastion unchanged entry HP")
	if boss==null:return
	# Matched real boss, same source and fired weapon. This local nonbanking
	# control disables only the uncommitted redesign; no HP or timer mutation.
	boss.rc2_redesign=dynamic
	var fire:=scene.control_action(&"primary_fire")
	for i in 720:
		if boss.outcome!=Terminal.Outcome.FIGHTING:break
		steer(scene,360,true);Input.action_press(fire);scene._physics_process(STEP)
	Input.action_release(fire)
	check((boss.outcome==Terminal.Outcome.VICTORY)==not dynamic,"Actual stationary high Pulse comparison")
	print("R29 stationary dynamic=",dynamic," core_hp=",boss.hp[0]," outcome=",boss.outcome)
	if dynamic:
		var row:=play_row(scene,true,scene.run.primary_tier,"fast",5000)
		check(row.clear,"Actual steered flank succeeds after stationary failure")

func link_witness(scene:Sortie)->void:
	play_row(scene,true,10,"fast",18000,false,false,true)
	var boss:=scene._terminal as Command
	if boss==null:check(false,"Actual Bastion entry");return
	var previous:=boss.target_center(0);var moved_ticks:=0;var max_step:=0.0
	var emitted:=[];var links:=[]
	var launch:=func(curve:Gravity):emitted.append([curve,curve.preview(),boss.target_center(3)])
	var bolt:=func(origin:Vector2,_direction:Vector2):
		if boss.cycle==Command.Cycle.LINK:links.append([origin,boss.target_center(2)])
	boss.curve_launched.connect(launch);boss.bolt_launched.connect(bolt)
	for i in 1300:
		var old:=boss.elapsed
		steer(scene,360,true);scene._physics_process(STEP)
		var center:=boss.target_center(0)
		var moved:=center.distance_to(previous);max_step=maxf(max_step,moved)
		if moved>.001:
			moved_ticks+=1
			check(old>=Command.SECOND and old<Command.OPEN,"Actual move only after committed volleys before exposure")
			check(boss.previous_contact_center(0,Vector2.ZERO)==previous,"Shared previous core position")
		previous=center
		if not emitted.is_empty():check(emitted[0][0].preview()==emitted[0][1],"Actual committed curve stays immutable")
		if boss.cycle==Command.Cycle.CURVE and boss.exposed(0):break
	check(moved_ticks>0 and max_step<=Command.RC2_SPEED*STEP+.001,"Actual bounded flank movement")
	check(links.size()==2 and links[0][0]==links[0][1] and links[1][0]==links[1][1]+Vector2.RIGHT*58,"Actual two physical link barrels")
	check(emitted.size()==1 and emitted[0][0].position_at(0)==emitted[0][2],"Actual physical gravity mount origin")
	var now:=boss.target_center(0);var hp:int=boss.hp[0]
	scene._range.hit_target(Vector2(360,now.y),Vector2(360,now.y-1),1,boss,true)
	check(boss.hp[0]==hp,"Center bypass rejected")
	scene._range.hit_target(now,now+Vector2.UP,1,boss,true)
	check(boss.hp[0]==hp-1,"Actual displaced flank core accepted")
	boss.curve_launched.disconnect(launch);boss.bolt_launched.disconnect(bolt)
	var row:=play_row(scene,true,scene.run.primary_tier,"fast",5000)
	check(row.clear and boss.outcome==Terminal.Outcome.VICTORY,"Actual genuine terminal victory")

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
	var count:=0;var min_high:=INF
	for rank in [1,10]:
		for mouse in [false,true]:
			var scene:=launch_case(lab,rank,mouse)
			if scene==null:quit(1);return
			var row:=play_row(scene,mouse,rank,"careful" if rank==1 else "fast",18000)
			print("R29 actual ",JSON.stringify(row))
			check(row.clear and scene._terminal.rc2_redesign and row.settled_q==1430,"Actual low/high relocated Bastion")
			if rank==10:
				min_high=minf(min_high,row.seconds)
				check(row.seconds>=120,"Actual high duration minimum persists")
			count+=1;await clean(scene)
	for dynamic in [false,true]:
		var scene:=launch_case(lab,10,true)
		if scene==null:quit(1);return
		stationary_compare(scene,dynamic);await clean(scene)
	var scene:=launch_case(lab,10,true)
	if scene==null:quit(1);return
	link_witness(scene);await clean(scene)
	check(lab.profile==initial and live.profile==untouched and count==4,"Actual completed no bank")
	print("R29 Bastion actual rows=%d high_min=%.3f stationary_pairs=1 link_witness=1 failures=%d"%[count,min_high,failures])
	AudioServer.set_bus_mute(effects,original_mute)
	lab.free();await process_frame;await process_frame;quit(int(failures>0))
