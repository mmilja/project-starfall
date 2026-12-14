extends "x13_expert_armada_stage_smoke.gd"

const Journey:=preload("res://profile/expert_journey.gd")
const ExpandedRecords:=preload("res://profile/expert_campaign_records.gd")

func wait_new_scene(old:Node)->Sortie:
	for i in 120:
		await process_frame
		if current_scene!=null and current_scene!=old and current_scene is Sortie:
			var scene:=current_scene as Sortie
			await quiet(scene)
			return scene
	return null

func option_select(p:OptionButton,id:String)->bool:
	for i in p.item_count:
		if p.get_item_metadata(i)==id:p.select(i);p.item_selected.emit(i);return true
	return false

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var store:=fresh("user://c16-probe/x14-auth.save")
	check(not ExpandedRecords.unlocked(store,Fit.ROUTE),"No expanded replay without actual completed campaign")
	var auth:=await normal_warden_chain(store)
	if auth==null:quit(1);return
	var normal_scene:=current_scene as Sortie
	var baseline:Dictionary=store.profile.duplicate(true)
	var normal_witness:=auth.attest_live_completion(store)
	var prior_roots:=stage_roots();var colony_roots:=foundry_roots();var crimson_shapes:=crimson_roots();var hive_shapes:=expert_hive_roots();var horizon_shapes:=expert_horizon_roots();var armada_shapes:=expert_armada_roots()
	var roots:={Fit.ROUTE:prior_roots.left_first,Fit.COLONY:colony_roots.left_first,Fit.CRIMSON:crimson_shapes.left_first,Fit.HIVE:hive_shapes.left_first,Fit.HORIZON:horizon_shapes.left_first,Fit.ARMADA:armada_shapes.left_first}
	var starter:=Fit.inspect(store,Fit.ROUTE,Fit.current_draft(store),true)
	var wrong:=fresh("user://c16-probe/x14-wrong.save")
	check(Journey.campaign(wrong,auth,starter.fit,roots)==null,"Wrong store cannot reuse Normal witness")
	wrong.free()
	var start:=Journey.offer_campaign(normal_scene,store,auth,roots,175)
	check(start!=null,"Explicit private Expert briefing after full Normal")
	if start==null:quit(1);return
	start.pressed.emit()
	var panel:=normal_scene.get_node_or_null("ExpertJourneyBriefing")
	check(panel!=null,"Visible private fitting panel")
	if panel==null:quit(1);return
	var launch:=panel.find_child("LaunchExpertStage",true,false) as Button
	check(launch!=null and not launch.disabled,"Owned starter valid")
	launch.pressed.emit()
	var scene:=await wait_new_scene(normal_scene)
	if scene==null:quit(1);return
	var journey:=scene._expert_journey as Journey
	var origin:=journey.origin()
	check(origin.kind=="campaign" and origin.normal_origin==normal_witness.origin_id,"Actual same-origin candidate")
	var rows:Array[Dictionary]=[]
	var retry_exact:=false
	var bank_exact:=false
	for i in 6:
		check(scene.expert_foundation_attempt().origin==origin and scene.expert_foundation_attempt().revision==i and scene.run.primary_tier==ExpandedRecords.ENTRIES[i] and scene.run.primary_tier_cap==15 and scene.run.passive_shields==0 and scene.run.passive_shield_cap==3,"Exact stage entry/cap/origin")
		if i==2:
			var previous:=scene.expert_foundation_attempt()
			var chain:Array=journey.completed_rows()
			scene.run.primary_tier=1;scene.run.passive_shields=0;scene.run.invulnerability_remaining=0
			scene._launch_terminal_bolt(scene._ship.position,Vector2.DOWN);scene._physics_process(STEP)
			check(not scene.run.is_alive() and scene._expert_foundation.stage_receipt().is_empty() and journey.next_route(scene)=="","Actual fatal cannot continue")
			scene.get_node("%RetryButton").pressed.emit();await quiet(scene)
			var after:=scene.expert_foundation_attempt()
			retry_exact=after.origin==previous.origin and after.revision==previous.revision and after.seed.root!=previous.seed.root and after.seed.enemy!=previous.seed.enemy and after.seed.loot!=previous.seed.loot and journey.completed_rows()==chain and scene.run.primary_tier==ExpandedRecords.ENTRIES[i]
			check(retry_exact,"Actual independent retry, prefix unchanged")
		var result:Dictionary
		if i==5:store.save_path=BLOCKED
		match i:
			0:result=guide_stage(scene,false,ExpandedRecords.ENTRIES[i],"interrupt",false,true)
			1:result=guide_foundry(scene,true,ExpandedRecords.ENTRIES[i],"interrupt",false,true)
			2:result=guide_marshal(scene,false,ExpandedRecords.ENTRIES[i],"interrupt")
			3:result=guide_sovereign(scene,true,ExpandedRecords.ENTRIES[i],"interrupt")
			4:result=guide_horizon_warden(scene,false,ExpandedRecords.ENTRIES[i],"interrupt")
			5:result=guide_admiral(scene,true,ExpandedRecords.ENTRIES[i],"cross",false,true)
		rows.append(result)
		check(result.complete and result.accepted and not result.banked,"Each actual stage clear accepted before whole-campaign settlement")
		if not result.accepted:quit(1);return
		if i<5:
			check(store.profile==baseline and journey.next_route(scene)==Session.CHAIN[i+1] and scene.get_node("%NextSector").visible and not scene.get_node("%SaveRetry").visible,"Intermediate stage cannot bank")
			check(journey.next_scene(scene,{})==null,"Unapproved fit cannot consume prior")
			scene.get_node("%NextSector").pressed.emit()
			panel=scene.get_node_or_null("ExpertJourneyBriefing")
			if panel==null:check(false,"Explicit next briefing absent");quit(1);return
			if i==4:
				check(option_select(panel.find_child("ExpertFitPrimary",true,false),"warden_plasma_cannon") and option_select(panel.find_child("ExpertFitUtility",true,false),"engine_accelerator") and option_select(panel.find_child("ExpertSecondaryPath",true,false),"A") and option_select(panel.find_child("ExpertUtilityPath",true,false),"A"),"Actual compatible earned fit")
			launch=panel.find_child("LaunchExpertStage",true,false) as Button
			check(not launch.disabled,"Selected next fit admitted")
			var old:=scene;launch.pressed.emit();scene=await wait_new_scene(old)
			if scene==null:quit(1);return
			check(scene._expert_journey==journey and journey.completed_rows().size()==i+1,"One exact predecessor consumed")
		else:
			var frozen:=journey.frozen_record()
			check(not frozen.is_empty() and frozen.stages.size()==6 and frozen.is_read_only() and not journey.settled() and store.profile==baseline and scene.get_node("%SaveRetry").visible,"Failed atomic final bank holds exact six receipt witness")
			if frozen.is_empty():quit(1);return
			var copy:=ExpandedRecords.deep_freeze(frozen) as Dictionary
			check(store.bank_expert_expanded(copy,journey)==ERR_INVALID_DATA,"Copied snapshot cannot authorize bank")
			scene.retry();check(is_same(frozen,journey.frozen_record()),"Retry cannot recapture pending result")
			store.save_path="user://c16-probe/x14-auth.save";scene.get_node("%SaveRetry").pressed.emit()
			bank_exact=journey.settled() and scene._victory_saved and is_same(frozen,journey.frozen_record()) and store.profile.get(ExpandedRecords.KEY,{}).get("campaigns",[])==[frozen]
			check(bank_exact,"Exact Retry Save commits once")
			if not bank_exact:quit(1);return
			var expected:Dictionary=store.profile.duplicate(true)
			var other:Dictionary=expected.duplicate(true);other.erase(ExpandedRecords.KEY)
			check(other==baseline and not Records.publicly_eligible(store.profile),"Normal/gear/Legacy unchanged")
			check(store.bank_expert_expanded(frozen,journey)==OK and expected==store.profile,"Exact bank idempotent")
			var invalid:Dictionary=expected.duplicate(true);invalid[ExpandedRecords.KEY].campaigns[0].stages[1].core.route=Fit.HIVE
			check(store.save_profile(invalid)==ERR_INVALID_DATA and store.profile==expected,"Corrupted route denied")
			var cold:=Store.new();cold.save_path=store.save_path
			check(cold.load_profile()==OK and cold.profile==expected and ExpandedRecords.unlocked(cold,Fit.ARMADA),"Cold valid full campaign")
			cold.free()
	# Standalone replay from stored actual completion, separate record path.
	var fit:=Fit.inspect(store,Fit.ROUTE,Fit.current_draft(store),true)
	var replay:=Journey.standalone(store,Fit.ROUTE,fit.fit,prior_roots.right_first) as Journey
	check(replay!=null and replay.origin().kind=="standalone","Unlocked explicit standalone replay")
	if replay==null:quit(1);return
	var replay_scene:=replay.first_scene() as Sortie
	check(replay_scene!=null,"Actual replay mounted")
	if replay_scene==null:quit(1);return
	scene._normal_transition=true
	scene.queue_free();await process_frame
	root.add_child(replay_scene);await quiet(replay_scene)
	var saved_before:Dictionary=store.profile.duplicate(true)
	store.save_path=BLOCKED
	var actual:=guide_stage(replay_scene,true,ExpandedRecords.ENTRIES[0],"interrupt",false,true)
	check(actual.complete and actual.accepted and not actual.banked and store.profile==saved_before and replay.next_route(replay_scene)=="","No standalone successor or campaign credit")
	store.save_path="user://c16-probe/x14-auth.save"
	replay_scene.get_node("%SaveRetry").pressed.emit()
	check(replay.settled() and replay_scene._victory_saved and store.profile[ExpandedRecords.KEY].campaigns==saved_before[ExpandedRecords.KEY].campaigns and store.profile[ExpandedRecords.KEY].standalone.size()==1,"Actual separate replay record")
	var final_profile:Dictionary=store.profile.duplicate(true)
	var without:Dictionary=final_profile.duplicate(true);without.erase(ExpandedRecords.KEY)
	check(without==baseline and live.profile==untouched,"Private mode does not mutate public or prior records")
	# Write a corrupt primary, then cold load the earlier atomic backup.
	var f:=FileAccess.open(store.save_path,FileAccess.WRITE);f.store_string("invalid");f.close()
	var cold:=Store.new();cold.save_path=store.save_path
	check(cold.load_profile()==OK and ExpandedRecords.unlocked(cold,Fit.ROUTE),"Actual backup recovery preserves valid prior campaign")
	cold.free();replay_scene.queue_free();await process_frame;store.free()
	var proof:={"stages":rows.size(),"standalone":1,"retry_fresh":retry_exact,"frozen_bank":bank_exact,"all_accepted":rows.all(func(r):return r.accepted),"separate_records":true}
	print("X14 cohesive authority ",JSON.stringify(proof))
	print("X14 expanded Expert campaign stages=",rows.size()," standalone=1 failures=",failures)
	quit(int(failures>0))
