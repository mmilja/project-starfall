extends "r16_core_balance_baseline.gd"
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")

func launch_case(lab:Node,recipe:String,rank:int,mouse:bool,style:String)->Dictionary:
	var draft:=Fit.current_draft(lab)
	if style=="selected":draft.gear.primary="plasma_spreader"
	var scene:=Lab.mount(lab,"Normal",Fit.CRIMSON,rank,draft,false,recipe) as Sortie
	if scene==null:check(false,"Actual route unavailable");return {}
	scene._normal_campaign._diagnostic_seed=Seed.derive("0000000000000000000000000000000"+("1" if mouse else "2"),Seed.NORMAL)
	root.add_child(scene);scene.set_physics_process(false);scene._ship.set_physics_process(false)
	var manifest:=scene.private_rc2_manifest()
	check(Dynamic.verify(manifest),"Actual verified Crimson source")
	var actual_marks:={}
	var on_hit:=func(_wave:int,id:StringName,_serial:int):
		var enemy=scene._waves._member(id,scene.run.elapsed_time)
		if enemy!=null and enemy.ambush!=null and String(id).begins_with("r20_"):
			check(enemy.visibility>=1.0 and scene.run.elapsed_time-enemy.started_at>=enemy.ambush.reveal_end-0.017,"Actual marked enemy visible before accepted hit")
			actual_marks[id]=true
	scene._waves.authored_enemy_hit.connect(on_hit)
	var row:=play_row(scene,mouse,rank,style,18000)
	scene._waves.authored_enemy_hit.disconnect(on_hit)
	row.recipe=recipe;row.marked_hits=actual_marks.size()
	print("R20 actual ",JSON.stringify(row))
	check(row.clear and row.settled_q==manifest.total_q and row.marked_hits>0,"Actual paid complete ambush route")
	scene._core_sfx.reset()
	for audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stop();audio.stream=null
	scene.queue_free();await process_frame
	return row

func verify()->void:
	root.size=Vector2i(720,960)
	check(Scope.editor_requested(),"Private source scope")
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	var lab:=Lab.fresh()
	if lab==null:quit(1);return
	var initial:Dictionary=lab.profile.duplicate(true)
	for i in range(1,5):
		for recipe in ["r20_crimson_2x","r20_crimson_3x","r20_crimson"]:
			var c:=Dynamic.compile(Fit.CRIMSON,"%016x"%i,recipe)
			check(c.ok and Dynamic.verify(c),"Actual seeded Crimson source")
			if not c.ok:continue
			var total:=361 if recipe=="r20_crimson_2x" else (593 if recipe=="r20_crimson_3x" else 766)
			check(c.total_q==total and c.gates.size()==2,"Exact calibrated route debit")
			if recipe=="r20_crimson":check(c.gates=={&"escort_blind":310,&"beacon_approach":611} and c.added.size()==20,"Fixed gates and real paid expansion")
	var intermediate:=[]
	for recipe in ["r20_crimson_2x","r20_crimson_3x"]:
		var row:=await launch_case(lab,recipe,8,true,"fast")
		if row.is_empty():quit(1);return
		intermediate.append(row.preboss)
	var count:=0;var high:=0;var min_high:=INF;var min_pre:=INF;var max_pre:=0.0;var max_quiet:=0.0
	for rank in [1,5,8,10]:
		for mouse in [false,true]:
			var row:=await launch_case(lab,"r20_crimson",rank,mouse,"careful" if rank==1 else "fast")
			if row.is_empty():quit(1);return
			count+=1
			if rank>=8:
				high+=1;min_high=minf(min_high,row.seconds);min_pre=minf(min_pre,row.preboss);max_pre=maxf(max_pre,row.preboss);max_quiet=maxf(max_quiet,row.quiet)
				check(row.clear and row.seconds>=120,"Actual high fast duration minimum")
	var selected:=await launch_case(lab,"r20_crimson",8,true,"selected")
	check(selected.get("clear",false),"Actual selected Spreader with visible Veil timing")
	var stationary:=await launch_case(lab,"r20_crimson",8,false,"stationary")
	check(int(stationary.contact_waves.get("r20_final_cross",0))>0,"Actual stationary center punished by visible late crossing")
	check(intermediate[0]<intermediate[1] and intermediate[1]<min_pre,"Actual staged active-duration increase")
	check(lab.profile==initial and live.profile==untouched and count==8 and high==4,"Actual completed no bank")
	print("R20 Crimson actual rows=%d high=%d min_high=%.3f pre=%.3f..%.3f quiet=%.3f intermediate=%s failures=%d"%[count+4,high,min_high,min_pre,max_pre,max_quiet,str(intermediate),failures])
	lab.free();await process_frame;await process_frame;quit(int(failures>0))
