extends "s19_strategy_rank_matrix_smoke.gd"
## Lab-only controlled experiment: change the selected live actor's HP once.
## This does not ship a new manifest or change a certified source catalog.

const EnemyDef := preload("res://combat/encounters/enemy_definition.gd")

func role_for(scene:Sortie,wave:int,id:StringName)->String:
	var w:=scene.encounter.waves[wave]
	for spawn in w.spawns:
		if spawn.id!=id:continue
		if not spawn.reward_id.is_empty() or not spawn.demonstration_module.is_empty() or not spawn.controlled_attack_id.is_empty():return ""
		if id in scene._waves._catalog.clears[w.clear_id].required_carriers:return ""
		if scene.sector_id==Fit.HIVE:
			for group in w.groups:
				if group.coordinator==id:return "coordinator"
				if id in group.escorts:return "escort"
		elif scene._waves._catalog.enemies[spawn.enemy_id].behavior==EnemyDef.Behavior.ROOK:return "rook"
	return ""

func trial(scene:Sortie,mouse:bool,rank:int,factor:float)->Dictionary:
	var waves:=scene._waves
	var actors:Dictionary={}
	var holder:Dictionary={"wave":-1,"roles":{}}
	var cached_role:=func(wave:int,id:StringName)->String:
		if holder.wave!=wave:
			holder.wave=wave
			holder.roles={}
		if not holder.roles.has(id):holder.roles[id]=role_for(scene,wave,id)
		return holder.roles[id]
	var first_hit:=func(wave:int,id:StringName,serial:int):
		if cached_role.call(wave,id).is_empty():return
		check(actors.has(serial),"Selected actor measured before first accepted hit: "+String(id))
		if actors.has(serial) and actors[serial].first_hit<0:
			actors[serial].first_hit=scene.run.elapsed_time
	var killed:=func(serial:int):
		if actors.has(serial):
			actors[serial].outcome="defeated"
			actors[serial].end=scene.run.elapsed_time
	var record_shot:=func(source):
		if source==null:return
		if actors.has(source.instance_serial):
			var actor:Dictionary=actors[source.instance_serial]
			actor.shots+=1
			if actor.first_shot<0:actor.first_shot=source.committed_at
	var lane:=func(_at:Vector2):record_shot.call(scene._threats.emitting_source)
	var group:=func(_id:StringName,_at:Vector2,_time:float):record_shot.call(waves.emitting_linked_source)
	var entered:=func(wave:int,enemy):
		var role:String=cached_role.call(wave,enemy.spawn.id)
		if role.is_empty():return
		check(enemy.health==enemy.max_health-enemy.spawn.starting_damage,"Only unhit actors can be admitted")
		var hp:int=enemy.max_health
		enemy.max_health=ceili(hp*factor)
		enemy.health=enemy.max_health-enemy.spawn.starting_damage
		actors[enemy.serial]={"id":enemy.spawn.id,"wave":scene.encounter.waves[wave].id,"role":role,"stock_hp":hp,"max_hp":enemy.max_health,"start":enemy.started_at,"first_hit":-1.0,"first_shot":-1.0,"shots":0,"withdraw":false,"outcome":"active","end":-1.0}
	var active:Dictionary={}
	var observe:=func(_scene:Sortie,_tick:int):
		var seen:Dictionary={}
		for enemy in waves.live_enemies:
			if not actors.has(enemy.serial):continue
			seen[enemy.serial]=true
			if enemy.withdrawing():actors[enemy.serial].withdraw=true
		for serial in active:
			var actor:Dictionary=actors[serial]
			if not seen.has(serial) and actor.outcome=="active":
				actor.outcome="withdrew" if actor.withdraw else "left"
				actor.end=scene.run.elapsed_time
		active.clear()
		active.merge(seen)
	waves.enemy_entered.connect(entered)
	waves.authored_enemy_hit.connect(first_hit)
	waves.enemy_defeated.connect(killed)
	waves.linked_fired.connect(group)
	scene._threats.lane_fired.connect(lane)
	var row:=play_row(scene,mouse,rank,"careful",33000,false,false,false,true,&"",observe)
	waves.enemy_entered.disconnect(entered)
	waves.authored_enemy_hit.disconnect(first_hit)
	waves.enemy_defeated.disconnect(killed)
	waves.linked_fired.disconnect(group)
	scene._threats.lane_fired.disconnect(lane)
	row["durability"]=factor
	row["actors"]=actors.values()
	return row

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	check(Scope.editor_requested(),"Private editor scope")
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var store:=CurrentLab.fresh()
	store.set_meta("starfall_rc3_lab_strategy",true)
	var lab_before:Dictionary=store.profile.duplicate(true)
	var choices:=Array(OS.get_cmdline_user_args()).filter(func(a):return a.begins_with("--q02-case="))
	if choices.size()!=1:
		check(false,"Q02 requires case MODE:SECTOR:RANK_CLASS:INPUT");quit(1);return
	var args:=String(choices[0]).get_slice("=",1).split(":")
	if args.size()!=4 or not args[0].is_valid_int() or not args[1].is_valid_int() or int(args[0]) not in range(4) or int(args[1]) not in [0,3] or args[2] not in ["low","expected","high"] or args[3] not in ["keyboard","mouse"]:
		check(false,"Invalid Q02 case");quit(1);return
	var mode:=int(args[0]);var i:=int(args[1])
	var expert:=mode in [1,3]
	var base:int=(Carry.EXPERT_BASE if expert else Carry.NORMAL_BASE)[i]
	var rank:=maxi(1,base-2) if args[2]=="low" else ((15 if expert else 10) if args[2]=="high" else base)
	var sig:=""
	for factor in [1.0,1.5,2.0]:
		var draft:=Fit.current_draft(store)
		var scene:=CurrentLab.mount_current(store,ModeNames[mode],Session.CHAIN[i],rank,draft) as Sortie
		check(scene!=null,"Admit live private campaign Lab route")
		if scene==null:quit(1);return
		var seed:=Seed.derive("%032x"%(19001+mode*100+i),Domains[mode])
		if scene._normal_campaign!=null:scene._normal_campaign._diagnostic_seed=seed
		else:scene._expert_foundation._diagnostic_seed=seed
		root.add_child(scene)
		await quiet(scene)
		var source:=scene.private_strategy_manifest()
		check(source.get("ok",false) and Grammar.verify(source) and source.seed==seed and scene.run.primary_tier==rank and scene.is_private_lab(),"Exact strategic source and rank")
		if not source.get("ok",false):quit(1);return
		if sig.is_empty():sig=source.source_signature
		check(sig==source.source_signature,"All three variants match the exact admitted source")
		var row:=trial(scene,args[3]=="mouse",rank,factor)
		row["mode"]=ModeNames[mode]
		row["rank_class"]=args[2]
		row["source_signature"]=sig
		check(not row.actors.is_empty(),"Matched source actually supplied target roles")
		check(not scene._victory_saved and store.profile==lab_before and live.profile==untouched and not FileAccess.file_exists(store.save_path),"Zero Lab banking")
		print("Q02 row ",JSON.stringify(row))
		await close_scene(scene)
	store.free()
	print("Q02 matched durability cases=3 failures=%d"%failures)
	quit(1 if failures>0 else 0)
