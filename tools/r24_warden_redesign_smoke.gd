extends "r16_core_balance_baseline.gd"

func launch_case(lab:Node,rank:int,mouse:bool)->Sortie:
	var scene:=Lab.mount(lab,"Normal",Fit.ROUTE,rank,Fit.current_draft(lab),false,"r18_orbital") as Sortie
	if scene==null:return null
	scene._normal_campaign._diagnostic_seed=Seed.derive("0000000000000000000000000000000"+("1" if mouse else "2"),Seed.NORMAL)
	root.add_child(scene);scene.set_physics_process(false);scene._ship.set_physics_process(false)
	return scene

func clean(scene:Sortie)->void:
	scene._core_sfx.reset()
	for audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stop();audio.stream=null
	scene.queue_free();await process_frame

func movement_witness(scene:Sortie,risk:bool)->void:
	play_row(scene,true,8,"fast",14000,false,false,true)
	var boss:=scene._terminal as Warden
	check(boss!=null and boss.rc2_redesign and boss.hp==Warden.MAX_HP,"Actual redesigned boss, unchanged entry HP")
	if boss==null:return
	var starting:=boss.target_center(Warden.Part.SHIELD)
	var maximum_move:=0.0;var changed:=0;var frozen:=0
	var actual_contacts:=boss.contacts
	var before:=boss.target_center(Warden.Part.CORE)
	for i in 420:
		var old_beat:=boss.beat
		var goal:=250.0 if risk and boss.beat in [Warden.Beat.PLASMA_WARNING,Warden.Beat.SWEEP] else 640.0
		if boss.beat in [Warden.Beat.MISSILE_WARNING,Warden.Beat.VOLLEY] and absf(goal-boss.missile_lane)<70:goal=520.0
		steer(scene,goal,true)
		scene._physics_process(STEP)
		var center:=boss.target_center(Warden.Part.CORE)
		var moved:=center.distance_to(before)
		maximum_move=maxf(maximum_move,moved)
		if moved>0.001:
			changed+=1
			check(old_beat in [Warden.Beat.REST_ONE,Warden.Beat.REST_TWO],"Only moves in actual rest")
			check(boss.previous_contact_center(Warden.Part.CORE,Vector2.ZERO)==before,"Actual prior contact center")
		elif old_beat in [Warden.Beat.PLASMA_WARNING,Warden.Beat.SWEEP,Warden.Beat.MISSILE_WARNING,Warden.Beat.VOLLEY]:frozen+=1
		before=center
		if boss.beat==Warden.Beat.MISSILE_WARNING and absf(boss.rc2_offset)>70:break
	check(changed>0 and frozen>0 and maximum_move<=Warden.RC2_REST_SPEED*STEP+.001,"Actual bounded moving pose and frozen attack")
	check((boss.contacts>actual_contacts)==risk,"Actual accepted versus avoided sweep")
	var now:=boss.target_center(Warden.Part.SHIELD)
	var hp:int=boss.hp[Warden.Part.SHIELD]
	check(now.distance_to(starting)>70,"Actual displaced target")
	scene._range.hit_target(starting,starting+Vector2.UP,1,boss,true)
	check(boss.hp[Warden.Part.SHIELD]==hp,"Old silhouette is not collision geometry")
	scene._range.hit_target(now,now+Vector2.UP,1,boss,true)
	check(boss.hp[Warden.Part.SHIELD]==hp-1,"Actual displaced physical mount accepts hit")
	check(boss.salvage_ids()[Warden.Part.SHIELD]==&"warden_shield_core","Historical salvage retained")
	var row:=play_row(scene,true,scene.run.primary_tier,"fast",5000)
	check(row.clear,"Actual moved boss can be defeated")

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
			print("R24 actual ",JSON.stringify(row))
			check(row.clear and scene._terminal.rc2_redesign and row.settled_q==656 and row.capsules==3,"Actual low/high relocated flagship and carrier parity")
			if rank==10:
				min_high=minf(min_high,row.seconds)
				check(row.seconds>=120,"Actual high duration minimum persists")
			count+=1;await clean(scene)
	for risk in [false,true]:
		var scene:=launch_case(lab,8,true)
		if scene==null:quit(1);return
		movement_witness(scene,risk);await clean(scene)
	check(lab.profile==initial and live.profile==untouched and count==4,"Actual completed no bank")
	print("R24 Warden actual rows=%d high_min=%.3f movement_witnesses=2 failures=%d"%[count,min_high,failures])
	AudioServer.set_bus_mute(effects,original_mute)
	lab.free();await process_frame;await process_frame;quit(int(failures>0))
