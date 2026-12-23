extends "r16_core_balance_baseline.gd"

const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Journey:=preload("res://profile/expert_journey.gd")
const BJ:=preload("res://profile/bullet_hell_journey.gd")
const ER:=preload("res://profile/expert_campaign_records.gd")
const BR:=preload("res://profile/bullet_hell_records.gd")

func set_integrated(store:Node)->void:
	store.set_meta("starfall_private_rc",true)
	store.set_meta("starfall_hardened_pacing",true)
	store.set_meta("starfall_rc2_integrated",true)

func choose(store:Node,route:String)->Dictionary:
	return Fit.inspect(store,route,Fit.current_draft(store),true).fit

func proof(scene:Sortie,recipe:String)->bool:
	var source:=scene.private_rc2_manifest()
	return not source.is_empty() and source.recipe==recipe and Dynamic.verify(source) and scene._rc2_integrated_recovery and scene._manifest_recovery!=null and scene._manifest_recovery.physical_drop_origins


func physical_proof(scene:Sortie)->int:
	var count:=0
	for event in scene._manifest_recovery.trace:
		if String(event.get("id","")).begins_with("rc2.new:") and event.get("outcome")==Drop.Outcome.OFFERED:
			check(event.get("proof")==&"kill" and event.get("placement_policy")=="physical_origin_v2" and event.get("position")==event.get("source_position"),"New actual kill offer at exact physical source")
			count+=1
	return count

func close_scene(scene:Node)->void:
	if is_instance_valid(scene):
		if scene is Sortie:
			if scene._core_sfx!=null:scene._core_sfx.reset()
			for audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stop();audio.stream=null
		scene.queue_free()
	await process_frame

func actual(scene:Sortie,mouse:bool)->Dictionary:
	await quiet(scene)
	var rank:=scene.run.primary_tier
	var row:=play_row(scene,mouse,rank,"careful",26000,false,false,false,false)
	return row

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var effects:=AudioServer.get_bus_index(&"Effects")
	var original_mute:=AudioServer.is_bus_mute(effects)
	AudioServer.set_bus_mute(effects,true)
	check(Scope.editor_requested(),"Private editor scope")
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	DirAccess.make_dir_recursive_absolute(Scope.campaign_path().get_base_dir())
	var store:=fresh(Scope.campaign_path());set_integrated(store)
	check(not Records.private_live_candidate_completed(store) and Journey.from_saved_normal(store,choose(store,Fit.ROUTE))==null and BJ.from_saved_normal(store,choose(store,Fit.ARMADA))==null,"Fresh isolated profile cannot bypass Normal")
	Route.open_normal_title(self,store);await scene_changed
	current_scene.options.get_node("Campaign").pressed.emit();await process_frame
	check(current_scene.options.get_node("ExpertCampaign").disabled and current_scene.options.get_node("BulletHellCampaign").disabled and current_scene.options.get_node("ReplayDeadColony").disabled,"Actual fresh campaign UI gating")
	current_scene.options.get_node("StartNormalRouteQualification").pressed.emit();await scene_changed
	var session:Session=current_scene._normal_campaign
	check(session!=null and session.is_rc2_candidate(),"Actual title minted integrated origin")
	var normal_min:=INF;var expert_min:=INF;var normal_count:=0;var expert_count:=0;var new_offers:=0
	var scene:Sortie
	for i in Session.CHAIN.size():
		var route:String=Session.CHAIN[i]
		var brief:=current_scene
		# Deterministic diagnostic roots are unique for every real route;
		# no terminal or reward injection, actual campaign session remains.
		session._diagnostic_seed=Seed.derive("%032x"%(i+1),Seed.NORMAL)
		brief.options.get_node("LaunchLiveRoute").pressed.emit();await scene_changed
		scene=current_scene as Sortie
		if scene==null:quit(1);return
		await quiet(scene)
		check(proof(scene,Dynamic.NormalRecipes[route]) and scene._normal_campaign==session,"Actual integrated Normal source "+route)
		if i==0:
			var first:String=scene.qualification_attempt().receipt
			scene.retry();await quiet(scene)
			check(scene.qualification_attempt().receipt!=first and proof(scene,Dynamic.NormalRecipes[route]),"Actual integrated retry rerolls")
			session._diagnostic_seed=Seed.derive("%032x"%101,Seed.NORMAL)
			scene.retry();await quiet(scene)
		if i==1:store.save_path=BLOCKED
		var row:=await actual(scene,i%2==1)
		if i==1:
			check(row.clear and not scene._victory_saved and scene.get_node("%SaveRetry").visible,"Actual Normal frozen failed save")
			store.save_path=Scope.campaign_path()
			scene.get_node("%SaveRetry").pressed.emit()
		print("R32 Normal ",JSON.stringify(row)," bank=",scene._victory_saved)
		check(row.clear and row.seconds>=120 and scene._victory_saved and row.settled_q==scene.private_rc2_manifest().total_q,"Actual full banked Normal "+route)
		new_offers+=physical_proof(scene)
		normal_count+=1;normal_min=minf(normal_min,row.seconds)
		if not scene._victory_saved:quit(1);return
		if i==0:
			# Actual standalone clear of the now unlocked sector cannot
			# grant the next entitlement. Keep original campaign origin.
			var standalone:=Session.from_title(store,Fit.COLONY,false,false,true,"",false,{},true) as Session
			check(standalone!=null and not Session.unlocked(store,Fit.CRIMSON),"Actual standalone availability after first clear")
			if standalone==null:quit(1);return
			var fit:=choose(store,Fit.COLONY)
			var other:=Fit.scene_for(fit).instantiate() as Sortie
			other.sector_id=Fit.COLONY;other.encounter=store.catalog.sectors[Fit.COLONY].encounter
			check(other.configure_core_campaign_sortie(store,"",{},standalone,fit),"Real standalone source admitted")
			standalone._diagnostic_seed=Seed.derive("%032x"%102,Seed.NORMAL)
			root.add_child(other)
			var replay:=await actual(other,true)
			check(replay.clear and replay.seconds>=120 and other._victory_saved and not Session.unlocked(store,Fit.CRIMSON) and standalone.next_route(store).is_empty(),"Actual standalone clear cannot unlock next")
			print("R32 standalone ",JSON.stringify(replay))
			await close_scene(other)
		if i<Session.CHAIN.size()-1:
			scene.get_node("%NextSector").pressed.emit();await scene_changed
	var witness:=session.attest_live_completion(store)
	check(witness.get("qualification")==Session.RC2_RECORD_CLASS and witness.get("ordered_receipts",[]).size()==6 and new_offers>0,"Actual contiguous v3 witness and new physical offers")
	if witness.is_empty():quit(1);return
	var original:Dictionary=store.profile.duplicate(true)
	await close_scene(current_scene);store.free()
	store=Store.new();store.save_path=Scope.campaign_path();set_integrated(store)
	check(store.load_profile()==OK and store.profile==original and Records.private_live_candidate_completed(store),"Actual cold integrated Normal witness")
	Route.open_normal_title(self,store);await scene_changed
	current_scene.options.get_node("Campaign").pressed.emit();await process_frame
	var menu:=current_scene
	check(not menu.options.get_node("ExpertCampaign").disabled and not menu.options.get_node("BulletHellCampaign").disabled,"Actual both mode offers independently enabled")
	# Prior one-sector B02/R32 source is retained as a historical actual
	# callable proof. The private title now launches full Bullet, tested in R37.
	var historical:=BJ.from_saved_normal(store,choose(store,Fit.ARMADA)) as BJ
	if historical==null:check(false,"Historical actual Bullet authority missing");quit(1);return
	var prior_scene:=historical.first_scene()
	if prior_scene==null:check(false,"Historical actual Bullet mount missing");quit(1);return
	change_scene_to_node(prior_scene);await scene_changed
	scene=current_scene as Sortie;await quiet(scene)
	var panel:Node
	var bullet:=scene._expert_journey as BJ
	check(proof(scene,"r30_bullet_full") and bullet!=null and scene.run.primary_tier==9,"Actual saved Bullet full source")
	scene._expert_foundation._diagnostic_seed=Seed.derive("%032x"%301,Seed.BULLET)
	scene.retry();await quiet(scene)
	store.save_path=BLOCKED
	var bullet_row:=await actual(scene,true)
	print("R32 Bullet ",JSON.stringify(bullet_row))
	physical_proof(scene)
	check(bullet_row.clear and bullet_row.seconds>=120 and scene.expert_diagnostic_completed() and not bullet.settled() and scene.get_node("%SaveRetry").visible,"Actual Bullet frozen failed save")
	store.save_path=Scope.campaign_path()
	scene.get_node("%SaveRetry").pressed.emit()
	check(bullet.settled() and store.profile.get(BR.KEY,{}).get("runs",[]).size()==1,"Actual Bullet independent bank")
	var without:Dictionary=store.profile.duplicate(true);without.erase(BR.KEY)
	check(without==original,"Bullet did not mutate Normal or Expert")
	var after_bullet:Dictionary=store.profile.duplicate(true)
	await close_scene(scene);store.free()
	store=Store.new();store.save_path=Scope.campaign_path();set_integrated(store)
	check(store.load_profile()==OK and store.profile==after_bullet,"Actual Bullet cold persisted")
	Route.open_normal_title(self,store);await scene_changed
	current_scene.options.get_node("Campaign").pressed.emit();await process_frame
	menu=current_scene
	check(not menu.options.get_node("ExpertCampaign").disabled and not menu.options.get_node("BulletHellCampaign").disabled,"Both remain enabled after Bullet")
	menu.options.get_node("ExpertCampaign").pressed.emit();await process_frame
	panel=menu.get_node_or_null("ExpertJourneyBriefing")
	if panel==null:check(false,"Actual Expert briefing missing");quit(1);return
	panel.find_child("LaunchExpertStage",true,false).pressed.emit();await scene_changed
	scene=current_scene as Sortie;await quiet(scene)
	var journey:=scene._expert_journey as Journey
	if journey==null:check(false,"Expert journey missing");quit(1);return
	for i in Session.CHAIN.size():
		var route:String=Session.CHAIN[i]
		check(proof(scene,"r30_expert") and scene.sector_id==route and scene._expert_journey==journey and scene.run.primary_tier_cap==15,"Actual Expert source "+route)
		scene._expert_foundation._diagnostic_seed=Seed.derive("%032x"%(401+i),Seed.EXPERT)
		scene.retry();await quiet(scene)
		if i==Session.CHAIN.size()-1:store.save_path=BLOCKED
		var row:=await actual(scene,i%2==1)
		if i==Session.CHAIN.size()-1:
			check(row.clear and scene.expert_diagnostic_completed() and not journey.settled() and scene.get_node("%SaveRetry").visible,"Actual Expert final frozen failed save")
			store.save_path=Scope.campaign_path()
			scene.get_node("%SaveRetry").pressed.emit()
		print("R32 Expert ",JSON.stringify(row)," accepted=",scene.expert_diagnostic_completed())
		physical_proof(scene)
		check(row.clear and row.seconds>=120 and scene.expert_diagnostic_completed(),"Actual Expert accepted stage "+route)
		expert_count+=1;expert_min=minf(expert_min,row.seconds)
		if not scene.expert_diagnostic_completed():quit(1);return
		if i<Session.CHAIN.size()-1:
			var next:=journey.next_scene(scene,choose(store,Session.CHAIN[i+1])) as Sortie
			if next==null:check(false,"Actual same-origin Expert transition");quit(1);return
			await close_scene(scene)
			root.add_child(next);scene=next
	check(journey.settled() and store.profile.get(ER.KEY,{}).get("campaigns",[]).size()==1,"Actual six Expert stages banked")
	if not journey.settled():quit(1);return
	var all_records:Dictionary=store.profile.duplicate(true);all_records.erase(ER.KEY)
	check(all_records==after_bullet,"Expert bank did not mutate Normal or Bullet")
	var final:Dictionary=store.profile.duplicate(true)
	await close_scene(scene);store.free()
	store=Store.new();store.save_path=Scope.campaign_path();set_integrated(store)
	check(store.load_profile()==OK and store.profile==final and ER.valid(store.profile[ER.KEY],store.profile,store) and BR.valid(store.profile[BR.KEY],store.profile,store),"Actual cold separate integrated mode records")
	check(not Records.publicly_eligible(store.profile) and live.profile==untouched,"No ordinary progress or public eligibility")
	print("R32 actual Normal=%d min=%.3f Expert=%d min=%.3f Bullet=%.3f physical_offers=%d failures=%d"%[normal_count,normal_min,expert_count,expert_min,bullet_row.seconds,new_offers,failures])
	AudioServer.set_bus_mute(effects,original_mute)
	store.free();await process_frame;await process_frame;quit(int(failures>0))
