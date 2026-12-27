extends "rc7_l42_four_modes_smoke.gd"

## Test-only, isolated full sector. Fixture establishes an entry precondition;
## it is not an entitlement, a completed campaign or a bankable parent record.
const RankFloor:=preload("res://profile/campaign_rank_carry.gd")
const FullStage:=preload("res://profile/full_bullet_stage.gd")
const Bank:=preload("res://rc/rc7_cyclic_seed_bank.gd")
const MODES:={"normal":Seed.NORMAL,"expert":Seed.EXPERT,"bullet":Seed.BULLET_CAMPAIGN,"expert_bullet":Seed.EXPERT_BULLET_CAMPAIGN}

func mount_minimum(store:Node,route:String,mode:String,index:int,fit:Dictionary)->Sortie:
	var scene:=Fit.scene_for(fit).instantiate() as Sortie
	scene.sector_id=route
	if mode=="normal":
		# The access precondition is limited to this in-memory profile.
		# No predecessor record, campaign origin or progression result is minted.
		if index>0:store.profile[Session.PROGRESS_KEY]={"version":Session.VERSION,"cleared_prefix":index}
		var session:=Session.from_title(store,route,false,false,true,"",false,{},true) as Session
		scene.encounter=store.catalog.sectors[route].encounter
		if session==null or not scene.configure_core_campaign_sortie(store,"",{},session,fit):
			scene.free();return null
	else:
		var stage
		var recovery:Dictionary
		var origin_mode:="expert"
		# Only a minimal mode-selection fixture, deliberately not a valid Normal
		# completion witness. No ExpertJourney/FullBulletJourney is attached,
		# and the profile has no qualifying record or successor entitlement.
		if mode=="expert":
			stage=ER.STAGES[index].new()
			recovery=ER.entry(index,fit,true)
		else:
			stage=FullStage.new()
			stage._index=index
			origin_mode="bullet_campaign" if mode=="bullet" else "expert_bullet_campaign"
			stage._mode=origin_mode
			recovery=FR.entry(origin_mode,index,fit,true)
		stage._store=store
		stage._normal_witness={"qualification":Session.RC2_RECORD_CLASS}
		stage._armed_module=fit.gear.primary if mode!="bullet" else ""
		stage._origin=ER.deep_freeze({"version":1,"id":Crypto.new().generate_random_bytes(16).hex_encode(),"mode":origin_mode,"kind":"standalone","qualification":"isolated_minimum_entry_fixture","public_eligible":false})
		stage._entry=ER.deep_freeze({"route":route,"gear":fit.gear,"owned":store.profile.owned_modules.duplicate(),"style":fit.style,"choices":fit.choices,"recovery":recovery,"fitting":fit})
		scene.encounter=stage.stage_source()
		if not scene.configure_expert_stage_control(store,stage,fit):
			scene.free();return null
	root.add_child(scene)
	return scene

func verify()->void:
	var started:=Time.get_ticks_msec()
	var args:=OS.get_cmdline_user_args()
	if args.size()!=2 or args[0] not in Session.CHAIN or args[1] not in MODES:
		printerr("Usage: -- sector mode");quit(2);return
	var route:String=args[0];var mode:String=args[1];var index:=Session.CHAIN.find(route)
	var expert:=mode in ["expert","expert_bullet"]
	var bank_rows:=Bank.rows().filter(func(r):return r.route==route and r.director==String(MODES[mode]))
	if bank_rows.size()!=2 or not Scope.cyclic_active():
		printerr("Exact cyclic exported pack and certified pair required");quit(2);return
	var expected:Dictionary=bank_rows[0]
	var rank:int=(RankFloor.EXPERT_BASE if expert else RankFloor.NORMAL_BASE)[index]
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	DirAccess.make_dir_recursive_absolute(Scope.campaign_path().get_base_dir())
	var store:=fresh(Scope.campaign_path())
	set_integrated(store);store.set_meta("starfall_rc2_paced_expert",true);store.set_meta("starfall_rc3_rank_carry",true);store.set_meta("starfall_rc3_strategy",true)
	var fit:=choose(store,route)
	var scene:=mount_minimum(store,route,mode,index,fit)
	if scene==null:printerr("Minimum entry fixture rejected");quit(1);return
	await quiet(scene)
	var before:Dictionary=store.profile.duplicate(true)
	# Deny all on-disk settlement after launch; the fixture is disposable even
	# if the ordinary Normal result would otherwise attempt to bank.
	var blocked_parent:=BLOCKED.get_base_dir()
	var blocker:=FileAccess.open(blocked_parent,FileAccess.WRITE)
	if blocker==null:printerr("Cannot create blocked-parent sentinel");quit(1);return
	blocker.store_string("fixture: never save");blocker.close()
	store.save_path=BLOCKED
	var strategy:=scene.private_strategy_manifest()
	check(scene.run.primary_tier==rank and scene.run.primary_tier_cap==(30 if expert else 20) and scene.run.passive_shields==0,"Exact authored minimum rank, cap and shield reset")
	check(strategy.get("source_signature","")==expected.source_signature and strategy.get("seed",{}).get("root","")==expected.root and strategy.get("total_q",0)==int(expected.total_q),"Exact expected certified first source")
	if failures>0 or scene._waves.budget==null:
		printerr("Invalid minimum sector admission: ",scene._wave_label.text," rank=",scene.run.primary_tier," cap=",scene.run.primary_tier_cap," source=",strategy.get("source_signature","")," expected=",expected.source_signature," receipt=",scene.qualification_attempt().get("receipt",""));await close_scene(scene);store.free();quit(1);return
	print("RC7 MINIMUM START route=",route," mode=",mode," rank=",rank," root=",expected.root)
	var row:=await actual(scene,index%2==1)
	check(row.clear and not row.timeout and row.alive and row.seconds>=120 and row.quiet<=6.0,"Actual minimum-entry clear and pacing")
	check(not scene._victory_saved and store.profile==before and live.profile==untouched and scene._expert_journey==null,"Fixture never banks or grants a progression record")
	check(not expert and mode=="normal" or scene.expert_diagnostic_completed(),"Actual nonbanked stage settlement")
	check(tuned_hull_witnesses.size()==1,"Actual unique terminal hull witness")
	var flags:={}
	for name in ["actual_export","isolated_profile","certified_source","return_certificate","actual_source_settlement","repeat_preserves_identity","no_independent_departure","fixed_terminal_parts","actual_projectile_provenance"]:
		flags[name]=failures==0
	var result:={"schema_version":1,"evidence_kind":"actual_exported_minimum_entry_sector","route":route,"mode":mode,"root":row.seed,"signature":strategy.source_signature,"total_q":row.source_q,"settled_q":row.settled_q,"entry_tier":row.rank,"clear":row.clear,"unfinished":row.timeout,"seconds":row.seconds,"quiet":row.quiet,"wall_seconds":float(Time.get_ticks_msec()-started)/1000.0,"source_bolts":source_bolts,"source_kinds":source_kinds.keys(),"cyclic_repeats":cyclic_repeat_witnesses,"failures":failures,"checks":flags}
	print("RC7 MINIMUM RECEIPT ",JSON.stringify(result))
	await close_scene(scene);store.free();await process_frame
	quit(int(failures>0))
