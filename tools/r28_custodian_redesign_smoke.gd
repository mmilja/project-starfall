extends "r16_core_balance_baseline.gd"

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

func source_witness(scene:Sortie,late:bool)->void:
	play_row(scene,true,8,"fast",20000,false,false,true)
	var boss:=scene._terminal as Custodian
	check(boss!=null and boss.rc2_redesign and boss.hp==[24,5],"Actual Custodian unchanged entry HP")
	if boss==null:return
	var starting:=boss.target_center(0)
	var source:=boss.target_center(1)
	var emitted:=[]
	var launch:=func(curve:Gravity):emitted.append(curve)
	boss.curve_launched.connect(launch)
	var hits:=[0]
	var hit:=func(row:Dictionary):
		if row.source==Run.ContactSource.BOLT:hits[0]+=1
	scene.run.core_damage_accepted.connect(hit)
	for i in 12:
		steer(scene,504.0 if late else 95.0,true);scene._physics_process(STEP)
	check(boss.preview!=null and boss.preview.position_at(0)==source,"Actual warning is attached to physical regulator")
	if late:
		for i in 120:
			steer(scene,504,true);scene._physics_process(STEP)
			if not emitted.is_empty():break
		check(emitted.size()==1 and emitted[0].position_at(0)==source,"Actual committed physical origin")
	var path:PackedVector2Array=emitted[0].preview() if late and not emitted.is_empty() else PackedVector2Array()
	for i in int(boss.hp[1]):scene._range.hit_target(source,source+Vector2.UP,1,boss,true)
	check(boss.hp[1]==0,"Actual regulator destroyed")
	if late:
		check(scene._bolts.any(func(b):return b.curve==emitted[0]),"Actual committed curve remains alive")
	var previous:=boss.target_center(0);var moved_ticks:=0;var max_step:=0.0
	for i in 350:
		var old:=boss.elapsed
		steer(scene,504.0 if late and boss.elapsed<Custodian.OPEN_AT else 95.0,true);scene._physics_process(STEP)
		var center:=boss.target_center(0)
		var moved:=center.distance_to(previous);max_step=maxf(max_step,moved)
		if moved>.001:
			moved_ticks+=1
			check(old>=Custodian.OPEN_AT,"Actual motion only after curve traversal")
			check(boss.previous_contact_center(0,Vector2.ZERO)==previous,"Shared previous core position")
		previous=center
		if late and not emitted.is_empty():check(emitted[0].preview()==path,"Committed curve remains immutable")
		if boss.elapsed>=Custodian.OPEN_AT and center.distance_to(starting)>70:break
	check(moved_ticks>0 and max_step<=Custodian.RC2_SPEED*STEP+.001,"Actual bounded rest relocation")
	check(emitted.size()==(1 if late else 0) and hits[0]==(1 if late else 0),"Actual precommit stop or committed accepted landing")
	var now:=boss.target_center(0);var hp:int=boss.hp[0]
	scene._range.hit_target(starting,starting+Vector2.UP,1,boss,true)
	check(boss.hp[0]==hp,"Old silhouette rejected")
	scene._range.hit_target(now,now+Vector2.UP,1,boss,true)
	check(boss.hp[0]==hp-1,"Actual displaced open core accepted")
	check(boss.salvage_ids()[1]==&"flux_regulator","Existing salvage retained")
	boss.curve_launched.disconnect(launch);scene.run.core_damage_accepted.disconnect(hit)
	var row:=play_row(scene,true,scene.run.primary_tier,"fast",5000)
	check(row.clear,"Actual moving Custodian can be defeated")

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
			var row:=play_row(scene,mouse,rank,"careful" if rank==1 else "fast",20000)
			print("R28 actual ",JSON.stringify(row))
			check(row.clear and scene._terminal.rc2_redesign and row.settled_q==1324,"Actual low/high relocated Custodian")
			if rank==10:
				min_high=minf(min_high,row.seconds)
				check(row.seconds>=120,"Actual high duration minimum persists")
			count+=1;await clean(scene)
	for late in [false,true]:
		var scene:=launch_case(lab,8,true)
		if scene==null:quit(1);return
		source_witness(scene,late);await clean(scene)
	check(lab.profile==initial and live.profile==untouched and count==4,"Actual completed no bank")
	print("R28 Custodian actual rows=%d high_min=%.3f source_witnesses=2 failures=%d"%[count,min_high,failures])
	AudioServer.set_bus_mute(effects,original_mute)
	lab.free();await process_frame;await process_frame;quit(int(failures>0))
