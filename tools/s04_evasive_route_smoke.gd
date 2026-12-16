extends "r32_integrated_candidate_smoke.gd"
const Family := preload("res://combat/strategy/evasive_family.gd")
const EvasiveRoute := preload("res://combat/strategy/evasive_route.gd")
const Catalog := preload("res://combat/encounters/encounter_catalog.gd")
const Director := preload("res://combat/wave_director.gd")
const Threats := preload("res://combat/enemy_threats.gd")
const Pricing := preload("res://combat/pressure/quarter_pricing.gd")
const Pacing := preload("res://combat/pressure/hardening_pacing.gd")

func packet(right:bool)->CombatEncounter:
	var enc:=CombatEncounter.new()
	enc.id=&"orbital_defense"
	var wave:=Dynamic.add_packet(enc,"s04_pincer","pincer_dive","base",right)
	enc.waves.append(wave)
	return enc

func find_choice_seed(source:CombatEncounter,index:int,expert:=false)->Dictionary:
	var spawn:SpawnEvent=source.waves[0].spawns.filter(func(s):return s.id==&"s04_pincer_needle")[0]
	for i in range(4000,4064):
		var seed:=Seed.derive("%032x"%i,Seed.EXPERT if expert else Seed.NORMAL)
		if Family.select_index(seed,source.id,source.waves[0].id,spawn.id,roundi(spawn.at_seconds*60.0))==index:return seed
	return {}

func chosen_route(candidate:Dictionary)->EvasiveRoute:
	var catalog:=Catalog.new(candidate.encounter)
	var actor:SpawnEvent=candidate.encounter.waves[0].spawns.filter(func(s):return s.id==candidate.actor)[0]
	return catalog.routes[actor.route_id] as EvasiveRoute

func crossing_x(route:EvasiveRoute)->float:
	var x:=360.0
	var best:=INF
	for tick in range(0,roundi(route.travel_seconds*60.0)):
		var pos:=route.position_at(tick/60.0)
		if pos.x>=72 and pos.x<=648 and absf(pos.y-864.0)<best:
			best=absf(pos.y-864.0);x=pos.x
	return x

func source_motion(candidate:Dictionary,seed:Dictionary)->Dictionary:
	var enc:CombatEncounter=candidate.encounter
	var actual_route:=chosen_route(candidate)
	var director:=Director.new(enc)
	var threats:=Threats.new()
	var x:=crossing_x(actual_route)
	var seen:=[0,0,0]
	var tell_beats:={}
	var path:=PackedVector2Array()
	var contacts:Array[int]=[]
	var needle_serial:=[-1]
	director.reset()
	check(director.install_existing_role_plans(enc.id,seed,{candidate.wave:[candidate.actor]}),"Explicit existing role plan uses selected finite source")
	threats.dive_contact_source.connect(func(serial:int,_fraction:float):if serial==needle_serial[0]:contacts.append(serial))
	director.authored_enemy_exited.connect(func(_w:int,id:StringName,_p:Vector2):if id==candidate.actor:seen[2]+=1)
	for tick in range(1,1200):
		var time:=tick/60.0
		director.advance(time)
		for actor in director.live_enemies:
			if actor.spawn.id!=candidate.actor:continue
			needle_serial[0]=actor.serial
			var age:=time-actor.started_at
			check(actor.route==actual_route and actor.position.is_equal_approx(actual_route.position_at(age)),"Real runtime uses selected path, no hidden steering")
			path.append(actor.position)
			var tell:=actual_route.local_turn_tell(age)
			if not tell.is_empty() and actor.position.y>=0.0:
				var p:Vector2=actual_route.points[tell.junction+1]-actual_route.points[tell.junction]
				check(tell.anchor.is_equal_approx(actor.position) and tell.direction.is_equal_approx(p.normalized()) and age<tell.beat and tell.beat-age<=EvasiveRoute.TURN_LEAD+0.00001,"Physical turn cue matches actual local path junction")
				tell_beats[tell.junction]=true;seen[0]+=1
		threats.advance(director.live_enemies,time,Vector2(x,864),Vector2(x,864))
		director.resolve_clear()
		if director.wave_index>=enc.waves.size():break
	var events:=director.class_plan_events()
	var committed:=events.filter(func(e):return e.has("source_kind") and str(e.source_kind)=="route_motion_fact")
	check(committed.size()==1 and contacts.size()==1 and seen[2]==1 and seen[0]>0 and path.size()>0,"Real motion commit, swept contact, finite exit and local tell")
	check(events.filter(func(e):return e.reason in [&"unconfirmed_commit",&"invalid_actor_or_clock",&"not_visible"]).is_empty(),"No hidden/failed plan")
	return {"path":path,"contacts":contacts.size(),"tells":tell_beats.size(),"exit":seen[2]}

# Candidate-only actual scene, deliberately no Lab/campaign entitlement
# injection before S08/S09. Rank cap here is a scoped fixture diagnostic;
# T09 continues to cover genuine current four-mode rank access authority.
func rare_fixture(candidate:Dictionary,seed:Dictionary,rank:int)->int:
	var scene:=load("res://combat/c01_survival_fixture.tscn").instantiate() as Sortie
	scene.encounter=candidate.encounter
	scene.fixture_hazards=false
	scene.fixture_results=true
	scene.preserve_curved_fixture=false
	root.add_child(scene);await quiet(scene)
	scene._activate_extended_ranks(rank)
	scene.run.reset(rank)
	var selected:=chosen_route(candidate)
	var x:=crossing_x(selected)
	check(scene.run.primary_tier==rank and scene.run.primary_tier_cap==rank,"Rare-rank candidate diagnostic")
	check(scene._waves.install_existing_role_plans(scene.encounter.id,seed,{candidate.wave:[candidate.actor]}),"Real scene selected finite plan")
	var accepted:Array[Dictionary]=[]
	var serial:=[-1]
	var witness:=func(e:Dictionary):if e.source==Run.ContactSource.DIVE:accepted.append(e)
	scene.run.core_damage_accepted.connect(witness)
	for tick in 1000:
		steer(scene,x,true)
		scene._physics_process(STEP)
		for actor in scene._waves.live_enemies:
			if actor.spawn.id==candidate.actor:serial[0]=actor.serial
		if scene._waves.wave_index>=scene.encounter.waves.size():break
	scene.run.core_damage_accepted.disconnect(witness)
	check(accepted.size()==1 and accepted[0].serial==serial[0] and accepted[0].before==rank and accepted[0].after==rank-1 and scene.run.is_alive(),"Real named rare-rank dive collision spends exactly one tier")
	check(not scene._victory_saved,"No authority/bank in isolated candidate")
	await close_scene(scene)
	return accepted.size()

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var variants:=0
	var physical:=0
	var tells:=0
	var rare:=0
	var original_paths:Array[PackedVector2Array]=[]
	for right in [false,true]:
		var source:=packet(right)
		var base_signature:=Pacing.signature(source)
		var distinct:={}
		var actual_paths:Array[PackedVector2Array]=[]
		for index in Family.LABELS.size():
			var seed:=find_choice_seed(source,index,right)
			check(not seed.is_empty(),"Fresh fixed-entry seed reaches each branch")
			var c:=Family.compile(source,source.id,&"s04_pincer",&"s04_pincer_needle",seed)
			if not c.ok:check(false,"All legal mirrored branches "+str(c));quit(1);return
			var replay:=Family.compile(source,source.id,&"s04_pincer",&"s04_pincer_needle",seed)
			check(Family.verify(c,source,source.id,&"s04_pincer",&"s04_pincer_needle",seed) and replay.ok and replay.signature==c.signature and replay.variant==c.variant and c.evidence.size()==3 and c.base_signature==base_signature and Pacing.signature(source)==base_signature and Seed.reproduce(seed)==seed,"Same fixed source/seed reproduces without source/loot mutation")
			var selected:=chosen_route(c)
			check(c.variant==Family.LABELS[index] and selected.exits_on_completion,"Real compiled selected route")
			distinct[selected.variant_id]=true
			if not right:original_paths.append(selected.points)
			else:
				for i in selected.points.size():check(selected.points[i].is_equal_approx(Family.mirrored(original_paths[index][i],true)),"Real mirrored finite path geometry")
			var actual:=source_motion(c,seed)
			check(actual.path not in actual_paths,"Distinct real actor trajectories")
			actual_paths.append(actual.path)
			if index==0:
				var stale:CombatEncounter=replay.encounter
				var changed:=chosen_route(replay)
				changed.points[1]+=Vector2(1,0)
				check(not Family.verify(replay,source,source.id,&"s04_pincer",&"s04_pincer_needle",seed),"Stale changed materialized path rejected")
				check(stale!=source and Pacing.signature(source)==base_signature,"Candidate edits do not mutate originating source")
			physical+=actual.contacts;tells+=actual.tells;variants+=actual.exit
			if index==0:
				rare+=await rare_fixture(c,seed,30 if right else 20)
			print("S04 variant=",c.variant," mirror=",right," q=",c.q," contacts=",actual.contacts," tells=",actual.tells)
		check(distinct.size()==3,"Distinct finite branch selection")
		check(not Family.compile(source,source.id,&"s04_pincer",&"missing",{}).ok,"Unknown slot refused")
		check(not Family.compile(source,&"wrong",&"s04_pincer",&"s04_pincer_needle",{}).ok,"Mismatched route identity refused")
		check(not Family.compile(source,source.id,&"s04_pincer",&"s04_pincer_needle",{}).ok,"Malformed attempt seed refused")
		var invalid:=FlightRoute.new();invalid.points=PackedVector2Array([Vector2.ZERO,Vector2(200,100)])
		invalid.travel_seconds=1.0;invalid.exits_on_completion=true
		check(Family.options(invalid).is_empty(),"Unsupported source geometry refused")
	check(variants==6 and physical==6 and tells>=6 and rare==2 and live.profile==untouched,"Actual six variant paths, two rare contacts and no profile mutation")
	print("S04 actual variants=%d contacts=%d tell_beats=%d rare_hits=%d failures=%d"%[variants,physical,tells,rare,failures])
	await process_frame
	await process_frame
	quit(int(failures>0))
