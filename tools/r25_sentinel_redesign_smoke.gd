extends "r16_core_balance_baseline.gd"

func launch_case(lab:Node,rank:int,mouse:bool)->Sortie:
	var scene:=Lab.mount(lab,"Normal",Fit.COLONY,rank,Fit.current_draft(lab),false,"r19_colony") as Sortie
	if scene==null:return null
	scene._normal_campaign._diagnostic_seed=Seed.derive("0000000000000000000000000000000"+("1" if mouse else "2"),Seed.NORMAL)
	root.add_child(scene);scene.set_physics_process(false);scene._ship.set_physics_process(false)
	return scene

func clean(scene:Sortie)->void:
	scene._core_sfx.reset()
	for audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stop();audio.stream=null
	scene.queue_free();await process_frame

func movement_witness(scene:Sortie,risk:bool)->void:
	play_row(scene,true,8,"fast",16000,false,false,true)
	var boss:=scene._terminal as Sentinel
	check(boss!=null and boss.rc2_redesign and boss.hp==[24,6,6],"Actual gantry unchanged entry HP")
	if boss==null:return
	var starting:=boss.target_center(Sentinel.Part.CORE)
	var previous:=starting;var moved_ticks:=0;var max_step:=0.0
	var actual_contacts:=boss.contacts
	var origins:=[]
	var launch:=func(origin:Vector2,_direction:Vector2):
		origins.append(origin.distance_to(boss.target_center(Sentinel.Part.COIL)))
	boss.bolt_launched.connect(launch)
	for i in 420:
		var old_phase:=boss.phase
		var goal:=360.0 if risk and boss.phase in [Sentinel.Phase.WARNING,Sentinel.Phase.PULSE] else 95.0
		steer(scene,goal,true)
		scene._physics_process(STEP)
		var center:=boss.target_center(Sentinel.Part.CORE)
		var moved:=center.distance_to(previous);max_step=maxf(max_step,moved)
		if moved>.001:
			moved_ticks+=1
			check(old_phase==Sentinel.Phase.OPEN,"Actual gantry moves only in open vent window")
			check(boss.previous_contact_center(Sentinel.Part.CORE,Vector2.ZERO)==previous,"Shared previous core position")
		previous=center
		if boss.phase==Sentinel.Phase.OPEN and absf(center.x-starting.x)>48:break
	check(moved_ticks>0 and max_step<=Sentinel.RC2_GANTRY_SPEED*STEP+.001,"Actual bounded gantry transit")
	check((boss.contacts>actual_contacts)==risk,"Actual rail accepted versus safe flank")
	check(origins.size()==2 and origins.all(func(d):return d<.001),"Actual emitted coil bolts start exactly at mount")
	var hp:int=boss.hp[Sentinel.Part.CORE]
	var now:=boss.target_center(Sentinel.Part.CORE)
	scene._range.hit_target(starting,starting+Vector2.UP,1,boss,true)
	check(boss.hp[Sentinel.Part.CORE]==hp,"Old core pose misses")
	scene._range.hit_target(now,now+Vector2.UP,1,boss,true)
	check(boss.hp[Sentinel.Part.CORE]==hp-1,"Actual moving open core accepts hit")
	for i in 180:
		steer(scene,95,true);scene._physics_process(STEP)
		if boss.phase==Sentinel.Phase.WARNING:break
	check(boss.phase==Sentinel.Phase.WARNING and is_equal_approx(boss.target_center(0).x,Sentinel.BAYS[boss.bay]),"Actual next rail bay locked after bounded transit")
	boss.bolt_launched.disconnect(launch)
	check(boss.salvage_ids()[Sentinel.Part.COIL]==&"induction_coil","Existing salvage retained")
	var row:=play_row(scene,true,scene.run.primary_tier,"fast",5000)
	check(row.clear,"Actual moved Sentinel can be defeated")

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
			var row:=play_row(scene,mouse,rank,"careful" if rank==1 else "fast",16000)
			print("R25 actual ",JSON.stringify(row))
			check(row.clear and scene._terminal.rc2_redesign and row.settled_q==755 and row.capsules==1,"Actual low/high relocated rig and carrier")
			if rank==10:
				min_high=minf(min_high,row.seconds)
				check(row.seconds>=120,"Actual high duration minimum persists")
			count+=1;await clean(scene)
	for risk in [false,true]:
		var scene:=launch_case(lab,8,true)
		if scene==null:quit(1);return
		movement_witness(scene,risk);await clean(scene)
	check(lab.profile==initial and live.profile==untouched and count==4,"Actual completed no bank")
	print("R25 Sentinel actual rows=%d high_min=%.3f movement_witnesses=2 failures=%d"%[count,min_high,failures])
	AudioServer.set_bus_mute(effects,original_mute)
	lab.free();await process_frame;await process_frame;quit(int(failures>0))
