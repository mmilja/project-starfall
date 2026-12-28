extends "rc7_l42_four_modes_smoke.gd"

## Progression contract fixture, separate from the independent full-sector
## matrix. The historical profile must come from the pinned real reference
## run. Never treat its prior stage receipts as current combat evidence.
const RankFloor:=preload("res://profile/campaign_rank_carry.gd")
const Bank:=preload("res://rc/rc7_cyclic_seed_bank.gd")
const MODES:={"normal":["","",""],"expert":["ExpertCampaign","ExpertJourneyBriefing","LaunchExpertStage"],"bullet":["BulletHellCampaign","FullBulletBriefing","LaunchFullBulletStage"],"expert_bullet":["ExpertBulletHellCampaign","FullBulletBriefing","LaunchFullBulletStage"]}

func configure_fixture(store:Node)->void:
	set_integrated(store)
	store.set_meta("starfall_rc2_paced_expert",true)
	store.set_meta("starfall_rc3_rank_carry",true)
	store.set_meta("starfall_rc3_strategy",true)

func loaded_history(path:String,store:Node)->Dictionary:
	# Production validation, including deep source and mode records; no
	# arbitrary file deserialization with objects and no user save access.
	var p:Dictionary=store._read_valid(path)
	check(not p.is_empty(),"Historical reference profile passes current validation")
	if p.is_empty():return {}
	check(Records.valid(p[Records.KEY],p) and ER.valid(p[ER.KEY],p,store) and FR.valid(p[FR.KEY],p,store) and not Records.publicly_eligible(p),"Actual saved record validators and isolation")
	return p

func flags_for(menu:Node,expert:bool,bullet:bool,expert_bullet:bool)->bool:
	return menu.options.get_node("ExpertCampaign").disabled==not expert and menu.options.get_node("BulletHellCampaign").disabled==not bullet and menu.options.get_node("ExpertBulletHellCampaign").disabled==not expert_bullet

func rank_links(rows:Array,mode:String)->int:
	var expert:=mode in ["expert","expert_bullet"]
	var bases:Array=RankFloor.EXPERT_BASE if expert else RankFloor.NORMAL_BASE
	var cap:=30 if expert else 20
	check(rows.size()==6,"Six historic "+mode+" receipts")
	if rows.size()!=6:return 0
	var count:=0;var prior:Dictionary={};var prior_id:=""
	for i in rows.size():
		var row:Dictionary=rows[i]
		var core:Dictionary=row if mode=="normal" else row.core
		var proof:Dictionary=row.rank_carry
		var valid:bool=core.route==Session.CHAIN[i] and RankFloor.linked(proof,bases[i],cap,prior,prior_id)
		check(valid,"Historical ordered "+mode+" rank link "+str(i))
		if i>0 and valid:count+=1
		prior=proof;prior_id=core.receipt
	return count

func contract_checks(store:Node,history:Dictionary)->Dictionary:
	var flags:={}
	var menu:=await title_for(store)
	flags.fresh_modes_locked=flags_for(menu,false,false,false)
	check(flags.fresh_modes_locked,"Fresh title locked")
	var normal:=history.duplicate(true);normal.erase(ER.KEY);normal.erase(FR.KEY)
	check(store.save_profile(normal)==OK,"Save validated Normal-only fixture")
	await close_scene(current_scene);menu=await title_for(store)
	flags.normal_unlocks_independent_modes=flags_for(menu,true,true,false)
	check(flags.normal_unlocks_independent_modes,"Actual Normal-only menu unlocks")
	var expert:=history.duplicate(true);expert.erase(FR.KEY)
	check(store.save_profile(expert)==OK,"Save validated Expert-only fixture")
	await close_scene(current_scene);menu=await title_for(store)
	flags.expert_bullet_unlock_independent_of_normal_bullet=flags_for(menu,true,true,true)
	check(flags.expert_bullet_unlock_independent_of_normal_bullet,"Actual Expert-only title unlock")
	check(store.save_profile(history)==OK,"Save full validated historical fixture")
	flags.all_records_valid=Records.valid(history[Records.KEY],history) and ER.valid(history[ER.KEY],history,store) and FR.valid(history[FR.KEY],history,store)
	check(flags.all_records_valid,"Historical saved record contracts")
	var counts:={"normal":rank_links(history[Records.KEY].access_prefix_evidence,"normal"),"expert":rank_links(history[ER.KEY].campaigns.back().stages,"expert"),"bullet":rank_links(history[FR.KEY].bullet_campaign.campaigns.back().stages,"bullet"),"expert_bullet":rank_links(history[FR.KEY].expert_bullet_campaign.campaigns.back().stages,"expert_bullet")}
	var bad:=history.duplicate(true)
	bad[ER.KEY].campaigns.back().stages[1].rank_carry.prior="f".repeat(32)
	flags.forged_expert_predecessor_rejected=not ER.valid(bad[ER.KEY],bad,store)
	bad=history.duplicate(true);bad[FR.KEY].bullet_campaign.campaigns.back().stages[1].rank_carry.prior="f".repeat(32)
	flags.forged_bullet_predecessor_rejected=not FR.valid(bad[FR.KEY],bad,store)
	bad=history.duplicate(true);bad[FR.KEY].expert_bullet_campaign.campaigns.back().stages[1].rank_carry="invalid"
	flags.malformed_expert_bullet_rejected=not FR.valid(bad[FR.KEY],bad,store)
	for k in ["forged_expert_predecessor_rejected","forged_bullet_predecessor_rejected","malformed_expert_bullet_rejected"]:check(flags[k],k)
	# Exercise the authored floor and a stronger prior rank through the
	# production helper, not a bespoke calculation of the expected result.
	for mode in MODES:
		var is_expert:bool=mode in ["expert","expert_bullet"]
		var bases:Array=RankFloor.EXPERT_BASE if is_expert else RankFloor.NORMAL_BASE
		var cap:=30 if is_expert else 20
		for i in range(1,6):
			var prev:=RankFloor.capture(bases[i-1],1,cap,"",bases[i-1])
			var floor_proof:=RankFloor.capture(bases[i],bases[i],cap,"a".repeat(32),bases[i])
			check(RankFloor.linked(floor_proof,bases[i],cap,prev,"a".repeat(32)),"Floor preserved "+mode)
			var high:=RankFloor.capture(bases[i-1],cap,cap,"",bases[i-1])
			var carried:=RankFloor.capture(cap,cap,cap,"a".repeat(32),bases[i])
			check(RankFloor.linked(carried,bases[i],cap,high,"a".repeat(32)) and not RankFloor.linked(floor_proof,bases[i],cap,high,"a".repeat(32)),"Higher earned rank preserved "+mode)
	var reopened:=await cold(store)
	flags.cold_reload=reopened.profile==history
	check(flags.cold_reload,"Historical profile exact cold reload")
	reopened.free()
	return {"checks":flags,"historical_rank_links":counts}

func transition_check(store:Node,history:Dictionary,mode:String)->Dictionary:
	var flags:={}
	var normal_mode:=mode=="normal"
	var expert_mode:=mode in ["expert","expert_bullet"]
	if not normal_mode:
		var parent:=history.duplicate(true);parent.erase(FR.KEY)
		if mode!="expert_bullet":parent.erase(ER.KEY)
		check(store.save_profile(parent)==OK,"Admit current campaign against actual historical parent fixture")
	var before:Dictionary=store.profile.duplicate(true)
	var menu:=await title_for(store)
	var spec:Array=MODES[mode]
	var panel:Node=null
	if normal_mode:
		menu.options.get_node("StartNormalRouteQualification").pressed.emit();await scene_changed
		current_scene.options.get_node("LaunchLiveRoute").pressed.emit();await scene_changed
	else:
		check(not menu.options.get_node(spec[0]).disabled,"Actual title admits selected campaign")
		menu.options.get_node(spec[0]).pressed.emit();await process_frame
		panel=menu.get_node_or_null(spec[1])
		if panel==null:check(false,"Missing actual briefing");return {}
		panel.find_child(spec[2],true,false).pressed.emit();await scene_changed
	var scene:=current_scene as Sortie
	await quiet(scene)
	var origin:Dictionary=scene.qualification_attempt().origin
	var bases:Array=RankFloor.EXPERT_BASE if expert_mode else RankFloor.NORMAL_BASE
	check(scene.run.primary_tier==bases[0] and scene.run.passive_shields==0,"Actual first mode entry")
	if normal_mode:
		# Deliberately blocked save in a disposable location; use the actual UI
		# retry rather than reconstructing a successful result.
		var parent_path:=BLOCKED.get_base_dir()
		var blocker:=FileAccess.open(parent_path,FileAccess.WRITE)
		if blocker==null:check(false,"Cannot prepare blocked save");return {}
		blocker.store_string("fixture: never save");blocker.close()
		store.save_path=BLOCKED
	var row:=await actual(scene,false)
	check(row.clear and row.seconds>=120,"Actual first full sector")
	if normal_mode:
		var session:Session=scene._normal_campaign
		var frozen:=session._rank_evidence
		flags.failed_save_retry=not scene._victory_saved and store.profile==before and session.next_route(store).is_empty() and scene.get_node("%SaveRetry").visible
		check(flags.failed_save_retry,"Actual failed save freezes progression")
		store.save_path=Scope.campaign_path();scene.get_node("%SaveRetry").pressed.emit()
		flags.failed_save_retry=flags.failed_save_retry and scene._victory_saved and session._rank_evidence==frozen
		check(flags.failed_save_retry,"Actual retry commits identical frozen result")
		if not scene._victory_saved:return {}
		var fitting:=choose(store,Fit.COLONY)
		var standalone:=Session.from_title(store,Fit.COLONY,false,false,true,"",false,{},true) as Session
		var replay:=Fit.scene_for(fitting).instantiate() as Sortie
		replay.sector_id=Fit.COLONY;replay.encounter=store.catalog.sectors[Fit.COLONY].encounter
		var admitted:=standalone!=null and replay.configure_core_campaign_sortie(store,"",{},standalone,fitting)
		check(admitted,"Standalone source admitted after actual first clear")
		# Enter the real scene tree before cleanup: an unentered scene can
		# retain pre-ready UI resources. Exercise an actual standalone clear.
		root.add_child(replay)
		await quiet(replay)
		var replay_row:=await actual(replay,false)
		flags.standalone_cannot_unlock=admitted and replay_row.clear and replay._victory_saved and standalone.origin().kind=="standalone" and standalone.next_route(store).is_empty() and not Session.unlocked(store,Fit.CRIMSON) and not replay.get_node("%NextSector").visible
		check(flags.standalone_cannot_unlock,"Actual standalone clear cannot grant continuation or the next entitlement")
		await close_scene(replay)
		scene.get_node("%NextSector").pressed.emit();await scene_changed
		current_scene.options.get_node("LaunchLiveRoute").pressed.emit();await scene_changed
	else:
		check(scene.expert_diagnostic_completed() and store.profile==before and scene.get_node("%NextSector").visible,"Actual intermediate mode completion")
		scene.get_node("%NextSector").pressed.emit();await process_frame
		panel=scene.get_node_or_null(spec[1])
		if panel==null:check(false,"Missing actual continuation briefing");return {}
		panel.find_child(spec[2],true,false).pressed.emit();await scene_changed
	scene=current_scene as Sortie;await quiet(scene)
	var next:Dictionary=scene.qualification_attempt()
	var expected:int=maxi(bases[1],int(row.end_tier))
	flags.same_origin_continuation=next.origin==origin and scene.sector_id==Session.CHAIN[1]
	flags.minimum_and_carried_rank=scene.run.primary_tier==expected
	flags.shield_reset=scene.run.passive_shields==0
	check(flags.same_origin_continuation and flags.minimum_and_carried_rank and flags.shield_reset,"Actual second-stage same-origin carried rank")
	var first_root:String=next.seed.root
	scene.retry();await quiet(scene)
	var retry:Dictionary=scene.qualification_attempt()
	var bank:=Bank.rows().filter(func(r):return r.route==scene.sector_id and r.director==String(retry.seed.director))
	flags.retry_new_certified_source=retry.origin==origin and retry.seed.root!=first_root and bank.any(func(r):return r.root==retry.seed.root) and scene.run.primary_tier==expected
	check(flags.retry_new_certified_source,"Actual Retry retains rank and changes certified source")
	await close_scene(scene)
	store.free()
	return {"checks":flags,"actual_current_transitions":int(flags.same_origin_continuation and flags.minimum_and_carried_rank and flags.retry_new_certified_source and flags.shield_reset)}

func verify()->void:
	var started:=Time.get_ticks_msec()
	var args:=OS.get_cmdline_user_args()
	if args.size()!=2 or (args[0]!="contracts" and args[0] not in MODES) or not Scope.cyclic_active():
		printerr("Usage: -- contracts|mode historical-profile-path");quit(2);return
	var mode:String=args[0]
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	DirAccess.make_dir_recursive_absolute(Scope.campaign_path().get_base_dir())
	var store:=fresh(Scope.campaign_path());configure_fixture(store)
	var history:=loaded_history(args[1],store)
	if history.is_empty():quit(1);return
	var evidence:=await contract_checks(store,history) if mode=="contracts" else await transition_check(store,history,mode)
	if evidence.is_empty():quit(1);return
	evidence.checks.ordinary_profile_untouched=live.profile==untouched
	check(evidence.checks.ordinary_profile_untouched,"Ordinary profile unchanged")
	evidence.schema_version=1;evidence.evidence_kind="actual_progression_contract_with_historical_fixture";evidence.mode=mode;evidence.failures=failures;evidence.wall_seconds=float(Time.get_ticks_msec()-started)/1000.0
	print("RC7 PROGRESSION RECEIPT ",JSON.stringify(evidence))
	await process_frame
	await process_frame
	quit(int(failures>0))
