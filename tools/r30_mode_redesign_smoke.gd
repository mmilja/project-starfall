extends "r16_core_balance_baseline.gd"
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")

func launch_case(lab:Node,mode:String,route:String,rank:int,mouse:bool,recipe:String)->Sortie:
	var scene:=Lab.mount(lab,mode,route,rank,Fit.current_draft(lab),false,recipe) as Sortie
	if scene==null:return null
	scene._expert_foundation._diagnostic_seed=Seed.derive("0000000000000000000000000000000"+("1" if mouse else "2"),Seed.EXPERT if mode=="Expert" else Seed.BULLET)
	root.add_child(scene);scene.set_physics_process(false);scene._ship.set_physics_process(false)
	return scene

func clean(scene:Sortie)->void:
	scene._core_sfx.reset()
	for audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stop();audio.stream=null
	scene.queue_free();await process_frame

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
	var expert_count:=0;var expert_min:=INF;var expected_count:=0
	for route in Session.CHAIN:
		for mouse in [false,true]:
			var scene:=launch_case(lab,"Expert",route,15,mouse,"r30_expert")
			if scene==null:quit(1);return
			var manifest:=scene.private_rc2_manifest()
			check(Dynamic.verify(manifest) and scene.run.primary_tier_cap==15,"Actual Expert expanded manifest and cap")
			if manifest.is_empty():quit(1);return
			var row:=play_row(scene,mouse,15,"fast",24000)
			print("R30 Expert ",JSON.stringify(row))
			check(row.clear and row.seconds>=120 and row.settled_q==manifest.total_q,"Actual Expert full duration and paid ledger "+route)
			expert_count+=1;expert_min=minf(expert_min,row.seconds);await clean(scene)
		var rank:int=Lab.Records.ENTRIES[Session.CHAIN.find(route)]
		var entry:=launch_case(lab,"Expert",route,rank,true,"r30_expert")
		if entry==null:quit(1);return
		var candidate:=entry.private_rc2_manifest()
		var expected_row:=play_row(entry,true,rank,"careful",24000)
		print("R30 Expert entry ",JSON.stringify(expected_row))
		check(expected_row.clear and expected_row.settled_q==candidate.total_q,"Actual expected starting rank viable "+route)
		expected_count+=1;await clean(entry)
	var bullet_count:=0;var bullet_min:=INF
	for recipe in ["r30_bullet_45","r30_bullet_90","r30_bullet_full"]:
		for mouse in ([false,true] if recipe=="r30_bullet_full" else [true]):
			var scene:=launch_case(lab,"Bullet Hell",Fit.ARMADA,10,mouse,recipe)
			if scene==null:quit(1);return
			var manifest:=scene.private_rc2_manifest()
			check(Dynamic.verify(manifest) and scene.run.primary_tier_cap==10,"Actual Bullet expanded manifest and cap")
			if manifest.is_empty():quit(1);return
			var row:=play_row(scene,mouse,10,"fast",24000)
			print("R30 Bullet ",recipe," ",JSON.stringify(row))
			check(row.clear and row.settled_q==manifest.total_q,"Actual Bullet paid ledger")
			if recipe=="r30_bullet_full":
				bullet_count+=1;bullet_min=minf(bullet_min,row.seconds)
				check(row.clear and row.seconds>=120,"Actual complete Bullet sector minimum duration")
			await clean(scene)
	# Deliberate actual less-careful crossing comparison, not a balance
	# claim or fake immunity. Full difficulty must punish ignoring sweeps.
	var reckless:=launch_case(lab,"Bullet Hell",Fit.ARMADA,10,true,"r30_bullet_full")
	if reckless==null:quit(1);return
	var risk:=play_row(reckless,true,10,"reckless",24000)
	print("R30 Bullet reckless ",JSON.stringify(risk))
	check(risk.hits>=3 and (not risk.clear or risk.end_tier<10),"Actual Bullet pressure punishes careless crossings")
	await clean(reckless)
	check(lab.profile==initial and live.profile==untouched and expert_count==12 and expected_count==6 and bullet_count==2,"Actual separate mode Lab, no bank")
	print("R30 actual Expert rows=%d min=%.3f expected=%d Bullet rows=%d min=%.3f reckless_hits=%d failures=%d"%[expert_count,expert_min,expected_count,bullet_count,bullet_min,risk.hits,failures])
	AudioServer.set_bus_mute(effects,original_mute)
	lab.free();await process_frame;await process_frame;quit(int(failures>0))
