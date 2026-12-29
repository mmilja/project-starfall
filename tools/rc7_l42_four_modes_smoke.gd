extends "r32_integrated_candidate_smoke.gd"
const FullJ:=preload("res://profile/full_bullet_journey.gd")
const FR:=preload("res://profile/full_bullet_records.gd")
const Grammar:=preload("res://combat/strategy/strategy_grammar.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")

const CyclePolicy:=preload("res://combat/strategy/cyclic_flight.gd")
var cyclic_repeat_witnesses:=0
const Source := preload("res://combat/threat_source.gd")
var source_bolts := 0
var source_stages := 0
var source_kinds := {}
var orbital_hull_witnesses:Dictionary={}
var tuned_hull_witnesses:Dictionary={}
const NORMAL_TUNED_TERMINALS := [[90,16,16,16],[60,12,12],[100,16],[120,16,16],[64,12],[140,16,16,16]]
const EXPERT_TUNED_TERMINALS := [[80,10,10],[105,12,12],[90,10,10],[130,12,12],[120,12,12],[132,12,12]]

var allow_stall_risk:=true
var risk_serial:=-1
var risk_hp:=-1
var risk_ticks:=0
var risk_blocked:=0
var risk_remaining:=0
var risk_events:Array[Dictionary]=[]

func reset_stall_risk()->void:
	risk_serial=-1;risk_hp=-1;risk_ticks=0;risk_blocked=0;risk_remaining=0
	risk_events.clear()

func curve_safe_target(scene:Sortie,desired:float)->float:
	var safe:=super.curve_safe_target(scene,desired)
	if not allow_stall_risk:return safe
	var w=scene._waves
	if scene._terminal!=null or w.live_enemies.size()!=1 or w.current_rail()!=null:
		risk_serial=-1;risk_ticks=0;risk_blocked=0;risk_remaining=0
		return safe
	var e=w.live_enemies[0]
	if not w.can_damage(e) or e.position.y<0 or e.position.y>scene._ship.position.y:
		risk_serial=-1;risk_ticks=0;risk_blocked=0;risk_remaining=0
		return safe
	var ahead:=primary_travel(scene,scene._ship.position.y-e.position.y)
	var age:float=scene.run.elapsed_time-e.started_at+ahead
	if e.ambush!=null:age-=e.ambush.reveal_start
	var future:Vector2=w.cyclic_position_at(e,scene.run.elapsed_time+ahead) if e.cyclic else e.route.position_at(age)
	var aim:=primary_target_x(scene,future)
	if risk_serial!=e.serial:
		risk_serial=e.serial;risk_hp=e.health;risk_ticks=0;risk_blocked=0;risk_remaining=0
	if risk_remaining>0:
		risk_remaining-=1
		if risk_remaining==0:
			risk_hp=e.health;risk_ticks=0;risk_blocked=0
		return aim
	# Do not steal a deliberate pickup/recovery/other tactic target.
	if absf(desired-aim)>1.0 or e.health!=risk_hp:
		risk_hp=e.health;risk_ticks=0;risk_blocked=0
		return safe
	risk_ticks+=1
	if absf(safe-aim)>20.0:risk_blocked+=1
	if risk_ticks>=1800:
		if risk_blocked*10>=risk_ticks*9:
			risk_events.append({"time":scene.run.elapsed_time,"wave":scene.encounter.waves[w.wave_index].id,"serial":e.serial,"actor":e.spawn.id,"hp":e.health,"observed_ticks":risk_ticks,"avoid_veto_ticks":risk_blocked,"aim":aim,"safe":safe,"commit_ticks":96})
			risk_remaining=95
			return aim
		risk_ticks=0;risk_blocked=0
	return safe


func actual(scene:Sortie, mouse:bool)->Dictionary:
	await quiet(scene)
	var strategy:=scene.private_strategy_manifest()
	check(Scope.cyclic_active() and strategy.get("base",{}).get("pressure_revision",0)==20 and scene.private_rc2_manifest().get("pressure_revision",0)==20 and scene._waves._cyclic_flights and not scene._waves._cyclic_periods.is_empty(),"Exact isolated RC7 L42 cyclic campaign source")
	reset_stall_risk()
	hold_boss_primary=true

	check(strategy.get("ok",false) and Grammar.verify(strategy) and strategy.has("return_certificate"),"Authentic strategic source and return certificate")
	var before := source_bolts
	var director=scene._waves
	var arrivals:Dictionary={}
	for actor in director.live_enemies:
		arrivals[actor.serial]={"wave":director.wave_index,"id":actor.spawn.id,"cycle":actor.cycle_index}
	var repeats:=[0]
	var on_enter:=func(wave:int,actor):
		check(not arrivals.has(actor.serial),"Distinct arrival serial in actual campaign")
		arrivals[actor.serial]={"wave":wave,"id":actor.spawn.id,"cycle":actor.cycle_index}
	var on_repeat:=func(wave:int,source:StringName,serial:int,cycle:int):
		var origin:Dictionary=arrivals.get(serial,{})
		var same:Array=director.live_enemies.filter(func(e):return e.serial==serial and e.spawn.id==source and e.cyclic and e.health>0)
		check(not origin.is_empty() and origin.wave==wave and origin.id==source and cycle==int(origin.cycle)+1 and same.size()==1,"Real cyclic actor retained original serial across circuit")
		if not origin.is_empty():origin.cycle=cycle
		repeats[0]+=1
	var on_exit:=func(wave:int,source:StringName,_pos:Vector2):
		var actual_wave:WaveDefinition=director._encounter.waves[wave]
		var actors:Array=actual_wave.spawns.filter(func(a):return a.id==source)
		if actors.size()!=1:check(false,"Unattributed actual cyclic exit");return
		var clear:WaveClear=director._catalog.clears[actual_wave.clear_id]
		check(CyclePolicy.completion(actual_wave,actors[0],source in clear.required_carriers or not director.sector_recovery(source).is_empty())!=CyclePolicy.Completion.REPEAT,"No independent actor simply exits actual cyclic campaign")
	director.enemy_entered.connect(on_enter)
	director.enemy_flight_repeated.connect(on_repeat)
	director.authored_enemy_exited.connect(on_exit)
	var on_commit := func(bolt):
		var source: Source = bolt.threat_source
		check(source != null and source.is_valid(), "Every actual campaign bolt has physical provenance")
		if source == null:
			return
		check(source.launch_anchor.is_equal_approx(bolt.position), "Immutable source anchor is launch position")
		if source.kind == Source.Kind.ENEMY_MUZZLE:
			var actors := scene._waves.live_enemies.filter(func(e): return e.serial == source.instance_serial and e.spawn.id == source.authored_id)
			check(actors.size() == 1, "Muzzle belongs to actual named live actor")
		elif source.kind == Source.Kind.TERMINAL_HARDPOINT:
			check(scene._terminal != null, "Terminal hardpoint has live terminal")
		elif source.kind == Source.Kind.WORLD_FIXTURE and scene._terminal == null:
			check(scene._waves.world_projectors.any(func(projector): return projector.id == source.authored_id and projector.muzzle.is_equal_approx(source.launch_anchor)), "Source curve begins at its visible world fixture")
		source_kinds[source.kind] = int(source_kinds.get(source.kind, 0)) + 1
		source_bolts += 1
	scene.hostile_bolt_committed.connect(on_commit)
	# Capture the live spawn before any incoming projectile can touch it.
	var on_terminal:=func(child:Node):
		if child!=scene._terminal:return
		var mode:StringName=strategy.mode
		var route_index:=Session.CHAIN.find(scene.sector_id)
		check(route_index>=0 and mode in [&"normal",&"expert",&"bullet",&"expert_bullet"],"Live terminal belongs to an admitted route and mode")
		if route_index<0:return
		var initial:Array=scene._terminal.hp.duplicate()
		var expected:Array=(NORMAL_TUNED_TERMINALS if mode in [&"normal",&"bullet"] else EXPERT_TUNED_TERMINALS)[route_index]
		if Scope.cyclic_active():expected=expected.map(func(h):return roundi(h*1.6288946267774415))

		var key:="%s/%s"%[mode,scene.sector_id]
		check(initial==expected and not tuned_hull_witnesses.has(key),"Exact fixed route flagship hull and parts "+key)
		tuned_hull_witnesses[key]=initial
		if scene.sector_id=="orbital_defense":orbital_hull_witnesses[mode]=initial
	scene.child_entered_tree.connect(on_terminal)
	var row := play_row(scene,mouse,scene.run.primary_tier,"careful",144000,false,false,false,false)
	director.enemy_entered.disconnect(on_enter)
	director.enemy_flight_repeated.disconnect(on_repeat)
	director.authored_enemy_exited.disconnect(on_exit)
	cyclic_repeat_witnesses+=repeats[0]
	print("L42 ACTUAL CYCLIC WITNESS route=%s mode=%s repeats=%d"%[scene.sector_id,strategy.mode,repeats[0]])
	check(row.seconds<=1200.0,"20 minute candidate sector design limit")
	check(not row.timeout,"No unfinished candidate sector")
	scene.child_entered_tree.disconnect(on_terminal)
	check(row.source_q==strategy.total_q and row.source_q==row.settled_q and scene._waves.return_reserve_completed(strategy.return_certificate),"Actual paid strategic source and settlement")
	if scene._expert_foundation!=null:check(scene._expert_foundation.stage_receipt().get("strategy_source",{}).get("source")==strategy.source_signature,"Actual banked source signature")
	scene.hostile_bolt_committed.disconnect(on_commit)
	check(source_bolts > before, "Stage exercised real sourced projectile emission")
	source_stages += 1
	return row

func title_for(store:Node)->Node:
	Route.open_normal_title(self,store);await scene_changed
	var title:=current_scene
	if not title.options.has_node("StartNormalRouteQualification"):
		title.options.get_node("Campaign").pressed.emit();await process_frame
	return title

func cold(store:Node)->Node:
	var snapshot:Dictionary=store.profile.duplicate(true)
	await close_scene(current_scene);store.free()
	var next:=Store.new();next.save_path=Scope.campaign_path();set_integrated(next);next.set_meta("starfall_rc2_paced_expert",true);next.set_meta("starfall_rc3_rank_carry",true);next.set_meta("starfall_rc3_strategy",true)
	check(next.load_profile()==OK and next.profile==snapshot,"Exact cold campaign profile")
	return next

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):
		if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	DirAccess.make_dir_recursive_absolute(Scope.campaign_path().get_base_dir())
	var store:=fresh(Scope.campaign_path());set_integrated(store);store.set_meta("starfall_rc2_paced_expert",true);store.set_meta("starfall_rc3_rank_carry",true);store.set_meta("starfall_rc3_strategy",true)
	var menu:=await title_for(store)
	for name in ["ExpertCampaign","BulletHellCampaign","ExpertBulletHellCampaign"]:
		check(menu.options.get_node(name).disabled,"Fresh mode locked "+name)
	var times:={};var worst_quiet:=0.0;var clears:=0
	menu.options.get_node("StartNormalRouteQualification").pressed.emit();await scene_changed
	var session:Session=current_scene._normal_campaign
	var normal_rows:=[]
	var actual_links:=0
	var Carry=preload("res://profile/campaign_rank_carry.gd")
	for i in Session.CHAIN.size():
		var route:String=Session.CHAIN[i]
		var expected:int=Carry.NORMAL_BASE[i] if i==0 else maxi(Carry.NORMAL_BASE[i],int(normal_rows.back().end_tier))
		var preview:=current_scene.options.find_child("PreviewWeaponTier",true,false) as SpinBox
		check(session.briefing_entry_tier(store,route)==expected and int(preview.value)==expected,"Actual carried briefing entry "+route)
		check("entry T%d / 20"%expected in current_scene.options.get_node("FitStatus").text,"Actual carried briefing caption "+route)
		session._diagnostic_seed=Seed.derive("%032x"%(1501+i),Seed.NORMAL)
		current_scene.options.get_node("LaunchLiveRoute").pressed.emit();await scene_changed
		var scene:=current_scene as Sortie;await quiet(scene)
		check(proof(scene,Dynamic.NormalRecipes[route]) and scene._normal_campaign==session and scene.run.primary_tier_cap==20,"Actual final Normal source "+route)
		check(scene.run.primary_tier==expected and scene.run.passive_shields==0,"Actual Normal incoming rank and reset")
		var row:=await actual(scene,i%2==1)
		check(row.clear and row.seconds>=120 and scene._victory_saved,"Actual Normal full sector "+route)
		if not scene._victory_saved:quit(1);return
		var saved:Dictionary=store.profile[Records.KEY].modes.normal.campaign[route]
		var actual_strategy:Dictionary=scene.private_strategy_manifest()
		check(saved.get("strategy_source",{}).get("source")==actual_strategy.source_signature and saved.get("strategy_source",{}).get("total_q")==actual_strategy.total_q,"Normal physically committed exact strategy receipt")
		print("R38 mode=Normal route=",route," seconds=",row.seconds," quiet=",row.quiet)
		var current:Dictionary=session._rank_evidence
		check(current.get("entry")==expected and current.get("end")==row.end_tier,"Normal actual frozen rank evidence")
		if i>0:actual_links+=1
		normal_rows.append(row);worst_quiet=maxf(worst_quiet,row.quiet);clears+=1
		if i<5:scene.get_node("%NextSector").pressed.emit();await scene_changed
	times.Normal=normal_rows
	check(session.attest_live_completion(store).get("qualification")==Session.RC2_RECORD_CLASS,"Actual Normal contiguous completion")
	store=await cold(store)
	menu=await title_for(store)
	check(not menu.options.get_node("ExpertCampaign").disabled and not menu.options.get_node("BulletHellCampaign").disabled and menu.options.get_node("ExpertBulletHellCampaign").disabled,"Normal alone exposes Expert and Bullet independently")
	# Expert first, proving Expert Bullet unlock does not depend on playing Normal Bullet.
	for spec in [["ExpertCampaign","ExpertJourneyBriefing","LaunchExpertStage","Expert"],["ExpertBulletHellCampaign","FullBulletBriefing","LaunchFullBulletStage","Expert Bullet Hell"],["BulletHellCampaign","FullBulletBriefing","LaunchFullBulletStage","Bullet Hell"]]:
		var button:String=spec[0];var label:String=spec[3]
		check(not menu.options.get_node(button).disabled,"Genuine campaign menu unlock "+label)
		menu.options.get_node(button).pressed.emit();await process_frame
		var panel:=menu.get_node_or_null(spec[1])
		if panel==null:check(false,"Briefing missing "+label);quit(1);return
		var rows:=[];var origin:=""
		for i in Session.CHAIN.size():
			var route:String=Session.CHAIN[i]
			panel.find_child(spec[2],true,false).pressed.emit();await scene_changed
			var scene:=current_scene as Sortie;await quiet(scene)
			var journey:RefCounted=scene._expert_journey
			if i==0:origin=journey.origin().id
			check(journey.origin().id==origin and scene.sector_id==route,"Same live campaign origin "+label+" "+route)
			var mode:StringName=Seed.EXPERT if label=="Expert" else (Seed.EXPERT_BULLET_CAMPAIGN if label=="Expert Bullet Hell" else Seed.BULLET_CAMPAIGN)
			var rank_offset:=1600 if label=="Expert" else (1700 if label=="Expert Bullet Hell" else 1800)
			scene._expert_foundation._diagnostic_seed=Seed.derive("%032x"%(rank_offset+i),mode)
			scene.retry();await quiet(scene)
			var source:Dictionary=scene.private_rc2_manifest()
			var expert:=label!="Bullet Hell"
			check(source.recipe==("r38_expert" if expert else Dynamic.NormalRecipes[route]) and scene.run.primary_tier_cap==(30 if expert else 20),"Actual final source and cap "+label)
			if label!="Expert":
				var full:Dictionary=scene.full_bullet_manifest()
				check(Density.verify(full) and full.version==(2 if expert else Density.VERSION) and full.total_q>source.total_q,"Actual versioned full dense source")
				if full.is_empty():quit(1);return
			if i==5:store.save_path=BLOCKED
			var bases:Array=Carry.EXPERT_BASE if expert else Carry.NORMAL_BASE
			var expected:int=bases[i] if i==0 else maxi(bases[i],int(rows.back().end_tier))
			check(scene.run.primary_tier==expected and scene.run.passive_shields==0,"Actual same-mode entry after Retry "+label)
			var row:=await actual(scene,i%2==1)
			check(row.clear and row.seconds>=120 and scene.expert_diagnostic_completed(),"Actual complete sector "+label+" "+route)
			if not scene.expert_diagnostic_completed():quit(1);return
			print("R38 mode=",label," route=",route," seconds=",row.seconds," quiet=",row.quiet," q=",row.source_q)
			var current:Dictionary=scene._expert_foundation.stage_receipt().get("rank_carry",{})
			check(current.get("entry")==expected and current.get("end")==row.end_tier,"Actual frozen mode rank evidence "+label)
			if i>0:actual_links+=1
			rows.append(row);worst_quiet=maxf(worst_quiet,row.quiet);clears+=1
			if i<5:
				check(not journey.settled() and scene.get_node("%NextSector").visible,"Actual Continue offered")
				scene.get_node("%NextSector").pressed.emit();await process_frame
				panel=scene.get_node_or_null(spec[1])
				if panel==null:check(false,"Continuation briefing missing "+label);quit(1);return
			else:
				check(not journey.settled() and scene.get_node("%SaveRetry").visible,"Actual final frozen Retry Save "+label)
				store.save_path=Scope.campaign_path();scene.get_node("%SaveRetry").pressed.emit()
				check(journey.settled(),"Exact final bank "+label)
				if not journey.settled():quit(1);return
		times[label]=rows
		store=await cold(store);menu=await title_for(store)
		if label=="Expert":check(not menu.options.get_node("ExpertBulletHellCampaign").disabled and store.profile.get(FR.KEY,{}).is_empty(),"Expert Bullet unlocked with no Normal Bullet completion")
	var max_delta:=0.0
	for labels in [["Normal","Bullet Hell"],["Expert","Expert Bullet Hell"]]:
		for i in 6:
			var a:Dictionary=times[labels[0]][i];var b:Dictionary=times[labels[1]][i]
			max_delta=maxf(max_delta,absf(float(b.seconds)/a.seconds-1.0))
			check(float(b.source_q)/b.seconds>float(a.source_q)/a.seconds,"Higher actual density per second "+String(a.route))
	# RC7 L42 cyclic playtest only: owner-approved pacing bounds, 2026-12-27.
	check(max_delta<=.25,"Configured entry four-mode durations broadly matched (RC7 cyclic 25%)")
	check(FR.valid(store.profile[FR.KEY],store.profile,store) and ER.valid(store.profile[ER.KEY],store.profile,store) and live.profile==untouched and not Records.publicly_eligible(store.profile),"Actual four cold records and no ordinary mutation")
	check(clears==24 and worst_quiet<=6.0,"Complete four-mode gameplay and bounded measured quiet (RC7 cyclic 6s)")
	check(source_stages == 24 and source_bolts > 0 and source_kinds.size() >= 6, "All actual current modes demonstrate at least six attributable projectile source kinds")
	var forged:Dictionary=store.profile.duplicate(true)
	forged[ER.KEY].campaigns.back().stages[1].rank_carry.prior="f".repeat(32)
	check(not ER.valid(forged[ER.KEY],forged,store),"Expert forged rank predecessor rejected")
	forged=store.profile.duplicate(true)
	forged[FR.KEY].bullet_campaign.campaigns.back().stages[1].rank_carry.prior="f".repeat(32)
	check(not FR.valid(forged[FR.KEY],forged,store),"Bullet forged rank predecessor rejected")
	forged=store.profile.duplicate(true)
	forged[FR.KEY].expert_bullet_campaign.campaigns.back().stages[1].rank_carry="invalid"
	check(not FR.valid(forged[FR.KEY],forged,store),"Expert Bullet malformed rank proof rejected")
	check(actual_links==20,"Exactly five true contiguous transitions per mode")
	check(cyclic_repeat_witnesses>0,"Actual exported campaign exercised authentic cyclic reentry")
	check(orbital_hull_witnesses.size()==4,"Observed a live authored Orbital flagship in each current mode")
	check(tuned_hull_witnesses.size()==24,"All six tuned flagship hulls in each of four live campaign modes")
	print("Q14 actual tuned terminal witnesses=%d failures=%d"%[tuned_hull_witnesses.size(),failures])
	print("Q08 actual Orbital hull witnesses=%d failures=%d"%[orbital_hull_witnesses.size(),failures])
	print("S09d2 actual four-mode rank carry stages=24 links=%d failures=%d"%[actual_links,failures])
	print("R48b actual four mode source stages=%d bolts=%d kinds=%d failures=%d" % [source_stages, source_bolts, source_kinds.size(), failures])
	print("R38 actual four mode clears=%d max_delta=%.3f worst_quiet=%.3f failures=%d"%[clears,max_delta,worst_quiet,failures])
	print("RC7 L42 actual four mode strategy clears=%d max_delta=%.3f worst_quiet=%.3f failures=%d"%[clears,max_delta,worst_quiet,failures])
	await close_scene(current_scene);store.free();await process_frame;await process_frame;quit(int(failures>0))
