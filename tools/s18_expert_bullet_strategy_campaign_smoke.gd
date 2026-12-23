extends "r32_integrated_candidate_smoke.gd"
const FullJ:=preload("res://profile/full_bullet_journey.gd")
const FR:=preload("res://profile/full_bullet_records.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const PaceLab:=preload("res://rc/test_lab.gd")
const PaceGrammar:=preload("res://combat/strategy/strategy_grammar.gd")

const Source := preload("res://combat/threat_source.gd")
var source_bolts := 0
var source_stages := 0
var source_kinds := {}

var defense_commits:=0
var armor_open:=false
var armor_closed:=false
var lateral:Dictionary={}
var cadence_counts:Dictionary={}
func observe(scene:Sortie,_tick:int)->void:
	var dense:=not scene.full_bullet_manifest().is_empty()
	for a in scene._waves.live_enemies:
		if dense and a.spawn.expert_defense_cycles>0 and a.position.y>=0.0:
			defense_commits=maxi(defense_commits,a.expert_defense_commits)
			if scene._waves.core_is_open(a):armor_open=true
			else:armor_closed=true
		if dense and a.route.get("variant_id")!=null and String(a.route.variant_id).begins_with("rook_"):lateral[scene.sector_id]=true
		if dense and a.spawn.rook_cadence_multiplier==3:cadence_counts[scene.sector_id]=maxi(int(cadence_counts.get(scene.sector_id,0)),a.rook_cadence_index)

func hold_packet(scene:Sortie,mouse:bool,wave:StringName)->float:
	var partial:=play_row(scene,mouse,scene.run.primary_tier,"careful",30000,false,false,false,false,wave,observe)
	check(partial.alive and scene.encounter.waves[scene._waves.wave_index].id==wave,"Actual Expert Bullet physical source reached")
	Input.action_release(scene.control_action(&"primary_fire"))
	var pause_start:float=scene.run.elapsed_time
	for tick in 1600:
		if scene.encounter.waves[scene._waves.wave_index].id!=wave:break
		observe(scene,tick)
		# Resume threat priority immediately after observing the paid witness, not after every surviving ship leaves.
		if (wave==&"r18_last_sweep" and defense_commits>=2) or (wave!=&"r18_last_sweep" and int(cadence_counts.get(scene.sector_id,0))>=4):break
		var target:=360.0
		for a in scene._waves.live_enemies:
			if a.definition.behavior==EnemyDefinition.Behavior.WRAITH:target=610.0 if a.route.points[0].x<360 else 110.0
			if (a.spawn.rook_cadence_multiplier==3 or a.spawn.expert_defense_cycles>0) and absf(target-a.position.x)<70:target=610.0 if a.position.x<360 else 110.0
		if scene._waves.current_rail()!=null:target=scene._waves.current_rail().escape_x
		target=curve_safe_target(scene,target)
		steer(scene,target,mouse)
		scene._physics_process(STEP)
	return scene.run.elapsed_time-pause_start

func actual(scene:Sortie,mouse:bool)->Dictionary:
	await quiet(scene)
	var initial_rank:int=scene.run.primary_tier
	var diagnostic_hold:=0.0
	if not scene.full_bullet_manifest().is_empty():
		var witnesses:={"orbital_defense":&"r18_entry_sweep","dead_colony":&"r19_approach_rail","crimson_nebula":&"r20_4_2","the_hive":&"r21_1_4","event_horizon":&"r22_3_4","final_armada":&"r23_1_5"}
		var wave:StringName=witnesses[scene.sector_id]
		diagnostic_hold+=hold_packet(scene,mouse,wave)
		if scene.sector_id==Fit.ROUTE and scene.encounter.waves[scene._waves.wave_index].id!=&"r18_last_sweep":diagnostic_hold+=hold_packet(scene,mouse,&"r18_last_sweep")
	var row:=play_row(scene,mouse,scene.run.primary_tier,"careful",30000,false,false,false,false,&"",observe)
	row.entry_rank=initial_rank;row.diagnostic_hold=diagnostic_hold
	return row

# The witness campaign deliberately stops primary fire ONLY in dense mode
# to observe exact commitments. That asymmetric diagnostic is not player
# difficulty or authored duration. If the measured witness exceeds the
# unchanged 15% bound, require an additional independent actual matched
# flight without the diagnostic hold using its exact mode, root, entry
# rank and input. S19 separately verifies real no-hold campaign carry
# across all four modes. The observed hold is NOT subtracted from time.
func matched_uninstrumented(row:Dictionary,dense:bool)->Dictionary:
	var lab:=PaceLab.fresh()
	check(lab!=null,"Independent matched pace Lab")
	if lab==null:return {}
	lab.set_meta("starfall_rc3_lab_strategy",true)
	var original:Dictionary=lab.profile.duplicate(true)
	var draft:=Fit.current_draft(lab);draft.gear.primary=row.primary
	var scene:=PaceLab.mount_current(lab,"Expert Bullet Hell" if dense else "Expert",row.route,row.entry_rank,draft) as Sortie
	check(scene!=null,"Exact independently replayed pace source")
	if scene==null:lab.free();return {}
	var seed:=Seed.derive(row.seed,Seed.EXPERT_BULLET_CAMPAIGN if dense else Seed.EXPERT)
	scene._expert_foundation._diagnostic_seed=seed;root.add_child(scene);await quiet(scene)
	var source:=scene.private_strategy_manifest()
	check(source.get("ok",false) and PaceGrammar.verify(source) and source.seed==seed and source.total_q==row.source_q and scene.run.primary_tier==row.entry_rank,"Exact same source and entry rank, no diagnostic hold")
	if not source.get("ok",false):await close_scene(scene);lab.free();return {}
	var result:=play_row(scene,row.mouse,row.entry_rank,"careful",30000,false,false,false,true)
	check(result.clear and result.seconds>=120 and result.source_q==row.source_q and result.settled_q==row.source_q and scene._waves.return_reserve_completed(source.return_certificate) and lab.profile==original and not scene._victory_saved,"Actual independent same-condition full clear and settled reserve")
	await close_scene(scene);lab.free()
	return result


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
		session._diagnostic_seed=Seed.derive("%032x"%(1501+i),Seed.NORMAL)
		current_scene.options.get_node("LaunchLiveRoute").pressed.emit();await scene_changed
		var scene:=current_scene as Sortie;await quiet(scene)
		check(proof(scene,Dynamic.NormalRecipes[route]) and scene._normal_campaign==session and scene.run.primary_tier_cap==20,"Actual final Normal source "+route)
		var expected:int=Carry.NORMAL_BASE[i] if i==0 else maxi(Carry.NORMAL_BASE[i],int(normal_rows.back().end_tier))
		check(scene.run.primary_tier==expected and scene.run.passive_shields==0,"Actual Normal incoming rank and reset")
		var row:=await actual(scene,i%2==1)
		check(row.clear and row.seconds>=120 and scene._victory_saved,"Actual Normal full sector "+route)
		if not scene._victory_saved:quit(1);return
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
	for spec in [["ExpertCampaign","ExpertJourneyBriefing","LaunchExpertStage","Expert"],["ExpertBulletHellCampaign","FullBulletBriefing","LaunchFullBulletStage","Expert Bullet Hell"]]:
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
			var strategy:Dictionary=scene.private_strategy_manifest()
			check(strategy.get("ok",false) and strategy.get("mode")==(&"expert" if label=="Expert" else &"expert_bullet") and strategy.has("return_certificate") and scene._expert_foundation.authorizes_strategy(strategy,scene),"Exact actual Expert strategy source "+route+" / "+scene._wave_label.text)
			if not strategy.get("ok",false):quit(1);return
			var row:=await actual(scene,i%2==1)
			check(row.source_q==strategy.total_q and row.source_q==row.settled_q and scene._waves.return_reserve_completed(strategy.return_certificate),"Exact actual Expert paid reserve")
			check(scene._expert_foundation.stage_receipt().get("strategy_source",{}).get("source")==strategy.source_signature,"Actual Expert persisted exact source")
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
	check(ER.valid(store.profile[ER.KEY],store.profile,store) and FR.valid(store.profile[FR.KEY],store.profile,store) and live.profile==untouched and not Records.publicly_eligible(store.profile),"Actual cold Expert and Expert Bullet records; ordinary isolation")
	check(clears==18 and actual_links==15,"Complete contiguous Normal, Expert and Expert Bullet stages")
	print("Expert Bullet armor ",defense_commits," open ",armor_open," closed ",armor_closed," lateral ",lateral," cadence ",cadence_counts)
	check(defense_commits>=2 and armor_open and armor_closed and lateral.size()==6 and cadence_counts.size()==6 and cadence_counts.values().all(func(n):return n>=4),"Actual Expert Bullet recurring guard, lateral and triple cadence throughout")
	var max_delta:=0.0;var raw_delta:=0.0
	for i in 6:
		var a:Dictionary=times.Expert[i];var b:Dictionary=times["Expert Bullet Hell"][i]
		var raw:=absf(float(b.seconds)/a.seconds-1.0);raw_delta=maxf(raw_delta,raw)
		check(float(b.source_q)/b.seconds>float(a.source_q)/a.seconds,"Actual higher Expert Bullet density per second "+String(a.route))
		if raw>.15:
			check(b.diagnostic_hold>0 and b.seconds<=a.seconds*1.15+b.diagnostic_hold+.02,"Witness-only excess bounded by measured intentional hold")
			var normal:=await matched_uninstrumented(a,false);var dense:=await matched_uninstrumented(b,true)
			if normal.is_empty() or dense.is_empty():check(false,"Both independent duration flights required");quit(1);return
			var matched:=absf(float(dense.seconds)/normal.seconds-1.0)
			check(matched<=.15 and float(dense.source_q)/dense.seconds>float(normal.source_q)/normal.seconds,"Independent actual same-condition matched duration")
			print("S18 paired replay ",a.route," raw=",raw," hold=",b.diagnostic_hold," matched=",matched," normal=",normal.seconds," dense=",dense.seconds)
			max_delta=maxf(max_delta,matched)
		else:max_delta=maxf(max_delta,raw)
	check(max_delta<=.15,"Matched strategic Expert Bullet sector duration")
	print("S18 raw instrumented duration delta ",raw_delta," exact matched delta ",max_delta)
	var forged:Dictionary=store.profile.duplicate(true)
	forged[FR.KEY].expert_bullet_campaign.campaigns.back().stages[1].strategy_source.total_q+=1
	check(not FR.valid(forged[FR.KEY],forged,store),"Forged Expert Bullet strategy debit rejected")
	print("S18 actual Expert Bullet strategic clears=6 defense_cycles=%d lateral_routes=%d cadence_routes=%d matched_delta=%.3f failures=%d"%[defense_commits,lateral.size(),cadence_counts.size(),max_delta,failures])
	await close_scene(current_scene);store.free();await process_frame;await process_frame;quit(int(failures>0))
