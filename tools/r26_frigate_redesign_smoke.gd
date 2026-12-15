extends "r16_core_balance_baseline.gd"

func launch_case(lab:Node,rank:int,mouse:bool)->Sortie:
	var scene:=Lab.mount(lab,"Normal",Fit.CRIMSON,rank,Fit.current_draft(lab),false,"r20_crimson") as Sortie
	if scene==null:return null
	scene._normal_campaign._diagnostic_seed=Seed.derive("0000000000000000000000000000000"+("1" if mouse else "2"),Seed.NORMAL)
	root.add_child(scene);scene.set_physics_process(false);scene._ship.set_physics_process(false)
	return scene

func clean(scene:Sortie)->void:
	scene._core_sfx.reset()
	for audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stop();audio.stream=null
	scene.queue_free();await process_frame

func reveal_witness(scene:Sortie,interrupt:bool)->void:
	play_row(scene,true,8,"fast",17000,false,false,true)
	var boss:=scene._terminal as Frigate
	check(boss!=null and boss.rc2_redesign and boss.hp==[24,6],"Actual Frigate unchanged entry HP")
	if boss==null:return
	var previous:=boss.target_center(0);var transitions:=0;var max_step:=0.0
	var origins:=[]
	var launch:=func(origin:Vector2,_direction:Vector2):origins.append(origin)
	boss.bolt_launched.connect(launch)
	var checked_marked:=false;var checked_open:=false;var marked_at:=Vector2.ZERO
	for i in 720:
		var old:=boss.phase
		steer(scene,95,true)
		scene._physics_process(STEP)
		var center:=boss.target_center(0)
		max_step=maxf(max_step,center.distance_to(previous))
		if boss.phase!=old:transitions+=1
		previous=center
		if boss.phase==Frigate.Phase.MARKED and not checked_marked:
			checked_marked=true;marked_at=center
			check(center==Frigate.BEACONS[boss.exit_index],"Marked actual physical beacon")
			var hp:int=boss.hp[0]
			scene._range.hit_target(center,center+Vector2.UP,1,boss,true)
			check(boss.hp[0]==hp and not boss.exposed(0),"Marked silhouette not prematurely vulnerable")
		if boss.phase==Frigate.Phase.OPEN and center.distance_to(marked_at)>47 and not checked_open:
			checked_open=true
			var hp:int=boss.hp[0]
			scene._range.hit_target(marked_at,marked_at+Vector2.UP,1,boss,true)
			check(boss.hp[0]==hp,"Old reveal pose not collision geometry")
			scene._range.hit_target(center,center+Vector2.UP,1,boss,true)
			check(boss.hp[0]==hp-1,"Actual displaced exposed core accepted")
			if interrupt:
				var em:=boss.target_center(Frigate.Part.EMITTER);var amount:int=boss.hp[Frigate.Part.EMITTER]
				for j in amount:scene._range.hit_target(em,em+Vector2.UP,1,boss,true)
				check(boss.hp[Frigate.Part.EMITTER]==0,"Actual emitter destruction")
		if origins.size()>0 and boss.phase==Frigate.Phase.OPEN and boss.exit_index==1:break
	check(checked_marked and checked_open and transitions>=5 and max_step<3.6,"Actual continuous covered/marked/open route without jump")
	check(origins.size()==1 and origins[0]==Frigate.CENTER,"Actual shot originates at committed end of open pass")
	check(is_equal_approx(boss.duration,3.5 if interrupt else 2.3),"Actual original emitter-dependent opening")
	check(boss.salvage_ids()[Frigate.Part.EMITTER]==&"flare_cannon","Existing salvage identity retained")
	boss.bolt_launched.disconnect(launch)
	var row:=play_row(scene,true,scene.run.primary_tier,"fast",5000)
	check(row.clear,"Actual moving revealed boss can be defeated")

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
			print("R26 actual ",JSON.stringify(row))
			check(row.clear and scene._terminal.rc2_redesign and row.settled_q==766,"Actual low/high relocated Frigate")
			if rank==10:
				min_high=minf(min_high,row.seconds)
				check(row.seconds>=120,"Actual high duration minimum persists")
			count+=1;await clean(scene)
	for interrupt in [false,true]:
		var scene:=launch_case(lab,8,true)
		if scene==null:quit(1);return
		reveal_witness(scene,interrupt);await clean(scene)
	check(lab.profile==initial and live.profile==untouched and count==4,"Actual completed no bank")
	print("R26 Frigate actual rows=%d high_min=%.3f reveal_witnesses=2 failures=%d"%[count,min_high,failures])
	AudioServer.set_bus_mute(effects,original_mute)
	lab.free();await process_frame;await process_frame;quit(int(failures>0))
