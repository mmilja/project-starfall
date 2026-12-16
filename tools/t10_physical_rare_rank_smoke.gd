extends "r16_core_balance_baseline.gd"

const LEAD:=&"orbital.scout.lead"

# Search only a deterministic diagnostic seed, not a live reward override.
# A one-basis-point sample is within even the smallest admitted chance.
func rare_seed(mode:StringName,start:int)->Dictionary:
	for i in range(start,start+200000):
		var seed:=Seed.derive("%032x"%i,mode)
		if Drop.sample_uint32(seed.loot,LEAD)*Drop.SCALE<Drop.UINT32_RANGE:return seed
	return {}

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var lab:=Lab.fresh()
	var before:Dictionary=lab.profile.duplicate(true)
	var collected:=0
	var physical:=0
	for mode in Lab.DISPLAY_MODES:
		var expert:bool=mode in ["Expert","Expert Bullet Hell"]
		var cap:=30 if expert else 20
		var seed:=rare_seed(Seed.EXPERT if expert else Seed.NORMAL,1000)
		if seed.is_empty():check(false,"Bounded rare seed search "+mode);quit(1);return
		var scene:=Lab.mount_current(lab,mode,Fit.ROUTE,cap-1,Fit.current_draft(lab)) as Sortie
		if scene==null:check(false,"Actual current Lab "+mode);quit(1);return
		if expert:scene._expert_foundation._diagnostic_seed=seed
		else:scene._normal_campaign._diagnostic_seed=seed
		root.add_child(scene);await quiet(scene)
		check(scene.run.primary_tier==cap-1 and scene.run.primary_tier_cap==cap and scene.is_private_lab(),"Actual admitted rare-rank fixture "+mode)
		var slot:Array=[]
		for row in scene._manifest_recovery._slots:
			if row[0]==LEAD:slot=row;break
		if slot.is_empty():check(false,"Actual mapped first recovery actor "+mode);quit(1);return
		var kill_origin:=[Vector2.INF]
		scene._waves.authored_enemy_defeated.connect(func(wave:int,id:StringName,at:Vector2):if wave==slot[1] and id==slot[2]:kill_origin[0]=at)
		var action:=scene.control_action(&"primary_fire")
		var found:=false
		var tracked:=false
		for tick in 900:
			var x:=360.0
			for actor in scene._waves.live_enemies:
				if actor.spawn.id==slot[2] and scene._waves.wave_index==slot[1] and scene._waves.can_damage(actor):
					x=actor.position.x
					tracked=true
					break
			if tracked and kill_origin[0]==Vector2.INF:Input.action_press(action)
			else:Input.action_release(action)
			steer(scene,x,true);scene._physics_process(STEP)
			for pickup in scene._range._pickups:
				if pickup.adaptive_id==LEAD:
					check(pickup.birth_position==kill_origin[0] and pickup.physical and pickup.provenance==&"kill","Actual pickup born where live enemy died "+mode)
					physical+=1
					found=true
					break
			if found:break
		Input.action_release(action)
		check(found and kill_origin[0]!=Vector2.INF,"Actual rare physical offer with live weapon fire "+mode)
		var event:Dictionary={}
		for entry in scene._manifest_recovery.trace:
			if entry.get("id")==LEAD and entry.has("chance"):event=entry;break
		check(event.get("outcome")==Drop.Outcome.OFFERED and event.get("effective_rank")==cap-1 and event.get("chance",0)>0 and event.get("sample",-1)==Drop.sample_uint32(seed.loot,LEAD) and not event.get("forced",true),"Exact high rank seeded roll without pity "+mode)
		for tick in 900:
			var x:=360.0
			for pickup in scene._range._pickups:
				if pickup.adaptive_id==LEAD:x=pickup.position.x;break
			steer(scene,x,true);scene._physics_process(STEP)
			if scene.run.primary_tier==cap:break
		check(scene.run.primary_tier==cap and scene.run.is_alive() and not scene._range.has_adaptive_offer(),"Actual falling pickup collection reaches supported maximum "+mode)
		collected+=int(scene.run.primary_tier==cap)
		check(not scene._victory_saved and lab.profile==before and live.profile==untouched,"No bank or ordinary save change "+mode)
		print("T10 mode=",mode," cap=",cap," chance=",event.get("chance")," seed=",seed.root," source=",kill_origin[0]," actual_tier=",scene.run.primary_tier)
		scene.queue_free();await process_frame
	lab.free()
	print("T10 actual rare maximum-rank collected modes=%d physical_origins=%d failures=%d"%[collected,physical,failures])
	quit(int(failures>0))
