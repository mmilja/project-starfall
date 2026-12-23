extends "r32_integrated_candidate_smoke.gd"
const FullJ:=preload("res://profile/full_bullet_journey.gd")
const FR:=preload("res://profile/full_bullet_records.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var effects:=AudioServer.get_bus_index(&"Effects")
	AudioServer.set_bus_mute(effects,true)
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	var store:=Store.new();store.save_path=Scope.campaign_path();set_integrated(store);store.profile=store.fresh_profile()
	check(FullJ.campaign(store,FR.MODES[0],choose(store,Fit.ROUTE))==null and FullJ.campaign(store,FR.MODES[1],choose(store,Fit.ROUTE))==null,"Fresh profile denies either full Bullet mode")
	# This save must come from the preceding actual integrated R32 six-stage
	# Normal/Expert gate in the same isolated data root. No seeded receipts.
	check(store.load_profile()==OK and Records.private_live_candidate_completed(store) and ER.unlocked(store,Fit.ROUTE),"Cold genuine R32 six-stage parents")
	var original:Dictionary=store.profile.duplicate(true)
	var count:=0;var min_time:=INF;var replay_count:=0
	var root_id:="00000000000000000000000000000101"
	check(Seed.derive(root_id,Seed.BULLET_CAMPAIGN).enemy!=Seed.derive(root_id,Seed.EXPERT_BULLET_CAMPAIGN).enemy and Seed.derive(root_id,Seed.BULLET_CAMPAIGN).loot!=Seed.derive(root_id,Seed.BULLET).loot,"Independent new seed domains")
	for mode in FR.MODES:
		check(not FR.parent_witness(store,mode).is_empty() and not FR.unlocked(store,mode,Fit.ROUTE),"Parent admits campaign but not standalone "+mode)
		var roots:={}
		for i in Session.CHAIN.size():roots[Session.CHAIN[i]]="%032x"%(900+i+100*FR.MODES.find(mode))
		var j:=FullJ.campaign(store,mode,choose(store,Fit.ROUTE),roots)
		check(j!=null,"Admitted actual parent "+mode)
		if j==null:quit(1);return
		var scene:=j.first_scene() as Sortie
		if scene==null:check(false,"Mount first");quit(1);return
		for i in Session.CHAIN.size():
			var route:String=Session.CHAIN[i]
			root.add_child(scene);await quiet(scene)
			var dense:Dictionary=scene.full_bullet_manifest()
			check(not dense.is_empty() and Density.verify(dense) and dense.mode==mode and dense.route==route and scene.run.primary_tier_cap==(15 if mode==FR.MODES[1] else 10),"Actual full pressure install "+mode+" "+route)
			if dense.is_empty():quit(1);return
			if i==0:
				var before:String=scene.qualification_attempt().receipt
				scene.retry();await quiet(scene)
				check(scene.qualification_attempt().receipt!=before and Density.verify(scene.full_bullet_manifest()),"Actual reroll with independent density")
			if i==5:store.save_path=BLOCKED
			var row:=await actual(scene,i%2==1)
			print("R36 actual ",mode," ",route," active=",row.seconds," complete=",scene.expert_diagnostic_completed())
			check(row.clear and row.seconds>=120 and scene.expert_diagnostic_completed() and row.settled_q==scene.full_bullet_manifest().total_q,"Actual live exact stage "+mode+" "+route)
			if not scene.expert_diagnostic_completed():quit(1);return
			count+=1;min_time=minf(min_time,row.seconds)
			if i<5:
				check(j.next_route(scene)==Session.CHAIN[i+1] and not j.settled() and not FR.unlocked(store,mode,route),"Only contiguous live route advances")
				var next:=j.next_scene(scene,choose(store,Session.CHAIN[i+1])) as Sortie
				if next==null:check(false,"Actual same-origin continuation");quit(1);return
				await close_scene(scene);scene=next
			else:
				check(not j.settled() and scene.get_node("%SaveRetry").visible and j.frozen_record().is_read_only(),"Actual frozen failed bank")
				var frozen:Dictionary=j.frozen_record();store.save_path=Scope.campaign_path()
				check(store.bank_full_bullet(frozen.duplicate(true),j)!=OK,"Copied snapshot denied")
				scene.get_node("%SaveRetry").pressed.emit()
				check(j.settled() and FR.unlocked(store,mode,Fit.ARMADA) and is_same(frozen,j.frozen_record()),"Actual exact independent bank and standalone entitlement")
				if not j.settled():quit(1);return
				await close_scene(scene)
		var persisted:Dictionary=store.profile.duplicate(true)
		var tamper:Dictionary=persisted[FR.KEY].duplicate(true)
		tamper[mode].campaigns.back().stages[0].resolved_q+=1
		check(not FR.valid(tamper,persisted,store),"Malformed source receipt rejected")
		tamper=persisted[FR.KEY].duplicate(true);tamper[mode].campaigns.back().stages.reverse()
		check(not FR.valid(tamper,persisted,store),"Reordered chain rejected")
		store.free();store=Store.new();store.save_path=Scope.campaign_path();set_integrated(store)
		check(store.load_profile()==OK and store.profile==persisted and FR.valid(store.profile[FR.KEY],store.profile,store),"Cold independent mode records")
		var replay:=FullJ.standalone(store,mode,Fit.ROUTE,choose(store,Fit.ROUTE),"%032x"%(1200+FR.MODES.find(mode)))
		check(replay!=null,"Unlocked standalone authority")
		if replay==null:quit(1);return
		scene=replay.first_scene() as Sortie;root.add_child(scene)
		var replay_row:=await actual(scene,true)
		check(replay_row.clear and replay.settled() and replay.next_route(scene).is_empty() and store.profile[FR.KEY][mode].campaigns==persisted[FR.KEY][mode].campaigns and store.profile[FR.KEY][mode].standalone.size()==1,"Actual replay cannot mint campaign progress")
		replay_count+=1;await close_scene(scene)
	var without:Dictionary=store.profile.duplicate(true);without.erase(FR.KEY)
	check(without==original and live.profile==untouched and not Records.publicly_eligible(store.profile),"No ordinary records, gear, save or public authority mutation")
	print("R36 actual full Bullet stages=%d min=%.3f replays=%d failures=%d"%[count,min_time,replay_count,failures])
	store.free();await process_frame;await process_frame;quit(int(failures>0))
