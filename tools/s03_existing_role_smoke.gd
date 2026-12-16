extends "r32_integrated_candidate_smoke.gd"
const Factory := preload("res://combat/strategy/existing_role_plan.gd")
const Catalog := preload("res://combat/encounters/encounter_catalog.gd")
const Director := preload("res://combat/wave_director.gd")
const Threats := preload("res://combat/enemy_threats.gd")
const Enemy := preload("res://combat/encounters/enemy_definition.gd")
const Reference := preload("res://combat/pressure/authored_reference.gd")
const Source := preload("res://combat/threat_source.gd")

func role_fixture(behavior: Enemy.Behavior)->CombatEncounter:
	var sources := ["opening_waves","dead_colony","crimson_nebula","hive","event_horizon","final_armada","broadside_fixture"]
	var fallback: Dictionary={}
	for name in sources:
		var original:=load("res://combat/encounters/"+name+".tres") as CombatEncounter
		var catalog:=Catalog.new(original)
		for wave in original.waves:
			for spawn in wave.spawns:
				var enemy:EnemyDefinition=catalog.enemies[spawn.enemy_id]
				var flight:FlightRoute=catalog.routes[spawn.route_id]
				if enemy.behavior!=behavior or wave.ambushes.any(func(a):return a.spawn_id==spawn.id):continue
				if Factory.compile(spawn,enemy,flight)!=null:
					return isolated(original,wave,spawn,flight)
				if fallback.is_empty() and not flight.exits_on_completion and behavior in [Enemy.Behavior.TARGET,Enemy.Behavior.BASTION,Enemy.Behavior.BROADSIDE]:
					fallback={"source":original,"wave":wave,"spawn":spawn,"flight":flight}
	if fallback.is_empty():return null
	# Existing held-actor fixture, isolated into a finite test-only departure.
	# Retain the actual actor, muzzle pattern, authored attack clocks and
	# position up to departure; no new campaign source or pricing.
	var f:=fallback.flight.duplicate(false) as FlightRoute
	var last:Vector2=f.points[f.points.size()-1]
	f.points=PackedVector2Array([last,last,last,last,Vector2(last.x,-60)])
	f.travel_seconds=12.0;f.exits_on_completion=true
	return isolated(fallback.source,fallback.wave,fallback.spawn,f)

func isolated(original:CombatEncounter,wave:WaveDefinition,spawn:SpawnEvent,flight:FlightRoute)->CombatEncounter:
	var fixture:=original.duplicate(false) as CombatEncounter
	var copied:=wave.duplicate(false) as WaveDefinition
	var clear:=WaveClear.new();clear.id=&"s03_clear"
	copied.clear_id=clear.id;copied.spawns=[spawn];copied.ambushes=[];copied.groups=[];copied.rails=[];copied.curves=[];copied.drops=[];copied.tethers=[];copied.escort_releases=[];copied.terminal_encounter=null
	var routes:Array[FlightRoute]=fixture.routes.duplicate()
	for i in routes.size():
		if routes[i].id==flight.id:routes[i]=flight;break
	fixture.routes=routes;fixture.clear_conditions=[clear];fixture.waves=[copied];fixture.timed_drops=[];fixture.requires_terminal=false
	return fixture

func run_fixture(source:CombatEncounter,planned:bool)->Dictionary:
	var director:=Director.new(source)
	var threats:=Threats.new()
	var shots:Array[Dictionary]=[]
	var contacts:Array[int]=[]
	var path:Array[Vector2]=[]
	var exits:=[0]
	var seed:=Seed.derive("%032x"%3011,Seed.NORMAL)
	var wave:=source.waves[0]
	var spawn:=wave.spawns[0]
	var catalog:=Catalog.new(source)
	var flight:FlightRoute=catalog.routes[spawn.route_id]
	check(director.validation_errors.is_empty(),"Valid actual source fixture "+String(spawn.id))
	director.reset()
	if planned:
		check(not director.install_existing_role_plans(source.id,seed,{wave.id:[&"missing_actor"]}),"Unknown source slot refused")
		check(director.install_existing_role_plans(source.id,seed,{wave.id:[spawn.id]}),"Actual finite plan opt-in "+String(spawn.id))
		check(not director.install_existing_role_plans(source.id,seed,{wave.id:[spawn.id]}),"No duplicate fixture install")
	var capture:=func(at:Vector2):
		var s:=threats.emitting_source
		check(s!=null and s.is_valid(),"Actual muzzle source")
		if s!=null:shots.append({"t":snappedf(s.committed_at,.0001),"at":at,"serial":s.instance_serial})
	threats.lane_fired.connect(capture)
	threats.heavy_fired.connect(capture)
	threats.broadside_fired.connect(func(at:Vector2,_spread:float):capture.call(at))
	threats.dive_contact_source.connect(func(serial:int,_fraction:float):contacts.append(serial))
	director.authored_enemy_exited.connect(func(_w:int,_s:StringName,_p:Vector2):exits[0]+=1)
	# At the nearest real crossing of the classic ship line, the existing
	# swept collision may accept contact; both runs use the same input.
	var closest:=Vector2(360,864);var best:=INF
	for tick in range(0,roundi(flight.travel_seconds*60)):
		var pos:=flight.position_at(tick/60.0)
		if pos.x>=72 and pos.x<=648 and absf(pos.y-864)<best:best=absf(pos.y-864);closest.x=pos.x
	for tick in range(1,roundi((spawn.at_seconds+flight.travel_seconds+1)*60)):
		var time:=tick/60.0
		director.advance(time)
		if not director.live_enemies.is_empty():path.append(director.live_enemies[0].position)
		threats.advance(director.live_enemies,time,closest,closest)
		director.resolve_clear()
		if director.wave_index>=source.waves.size():break
	var result:={"shots":shots,"contacts":contacts,"path":path,"exits":exits[0],"events":director.class_plan_events()}
	for sig in [threats.lane_fired, threats.heavy_fired, threats.broadside_fired, threats.dive_contact_source]:
		for connection in sig.get_connections():sig.disconnect(connection.callable)
	return result

func selected_slots(scene:Sortie)->Dictionary:
	var catalog:=Catalog.new(scene.encounter)
	var slots:={}
	for wave in scene.encounter.waves:
		var clear:WaveClear=catalog.clears[wave.clear_id]
		var accepted:Array[StringName]=[]
		for spawn in wave.spawns:
			if spawn.id in clear.required_carriers or wave.ambushes.any(func(a):return a.spawn_id==spawn.id) or wave.groups.any(func(g):return g.coordinator==spawn.id or spawn.id in g.escorts):continue
			if Factory.compile(spawn,catalog.enemies[spawn.enemy_id],catalog.routes[spawn.route_id])!=null:accepted.append(spawn.id)
		if not accepted.is_empty():slots[wave.id]=accepted
	return slots

func actual_lab(lab:Node,route:String,rank:int,mouse:bool,planned:bool,seed:Dictionary)->Dictionary:
	var scene:=Lab.mount_current(lab,"Normal",route,rank,Fit.current_draft(lab)) as Sortie
	if scene==null:check(false,"Real Lab source mount");return {}
	scene._normal_campaign._diagnostic_seed=seed
	root.add_child(scene);await quiet(scene)
	var slots:=selected_slots(scene)
	check(not slots.is_empty(),"Existing actual finite plan slots")
	if planned:check(scene._waves.install_existing_role_plans(StringName(route),seed,slots),"Real current Lab plan opt-in")
	var physical:Array[Dictionary]=[]
	var witness:=func(bolt):
		var source: Source=bolt.threat_source
		if source!=null:physical.append({"id":source.authored_id,"serial":source.instance_serial,"t":source.committed_at})
	scene.hostile_bolt_committed.connect(witness)
	var row:=play_row(scene,mouse,rank,"careful",26000)
	scene.hostile_bolt_committed.disconnect(witness)
	var events:=scene._waves.class_plan_events()
	for event in events:
		if event.has("source_kind") and str(event.source_kind)!="route_motion_fact":
			check(physical.any(func(p):return p.id==event.source and p.serial==event.serial and is_equal_approx(p.t,event.committed_at)),"Real runtime planned muzzle commitment owns actual projectile")
	row["commits"]=events.filter(func(e):return e.has("source_kind")).size()
	row["cancels"]=events.filter(func(e):return not String(e.reason).is_empty() and not e.has("source_kind")).size()
	var invalid=events.filter(func(e):return e.reason in [&"invalid_actor_or_clock",&"unconfirmed_commit",&"not_visible"])
	row["invalid_plans"]=invalid.size()
	if not invalid.is_empty():print("S03 plan invalid ",JSON.stringify(invalid))
	check(invalid.is_empty(),"No missed owned commit or invalid clock on admitted fixture")

	row["slots"]=slots.size()
	check(not scene._victory_saved,"No bank in actual comparison")
	await close_scene(scene)
	return row

func verify()->void:
	root.size=Vector2i(720,960)
	var roles:=0
	var real_shots:=0
	var real_motion:=0
	for role in Factory.EFFECT:
		var source:=role_fixture(role)
		check(source!=null,"Actual role fixture available "+str(role))
		if source==null:continue
		var a:=run_fixture(source,false);var b:=run_fixture(source,true)
		var commits:Array=b.events.filter(func(e):return e.has("source_kind"))
		check(a.shots==b.shots and a.contacts==b.contacts and a.path==b.path and a.exits==1 and b.exits==1,"Actual existing role timing, geometry, contact and finite exit parity "+str(role))
		check(not commits.is_empty(),"Real planned class effect committed "+str(role))
		for event in commits:
			if str(event.source_kind)=="route_motion_fact":real_motion+=1
			else:real_shots+=1
		check(a.events.is_empty(),"Unplanned source unchanged")
		roles+=1
		print("S03 role=",role," baseline_shots=",a.shots.size()," planned_shots=",b.shots.size()," contacts=",a.contacts.size()," motion_or_shot_commits=",commits.size()," exits=",b.exits)
	check(roles==6 and real_shots>0 and real_motion==3,"Six existing role families, actual motion/muzzle")
	print("S03 existing role actual roles=%d shots=%d motion=%d failures=%d"%[roles,real_shots,real_motion,failures])
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var lab:=Lab.fresh()
	if lab==null:check(false,"Private source scope");quit(1);return
	var before:Dictionary=lab.profile.duplicate(true)
	var pairs:=0
	var commits:=0
	var quick:=OS.get_environment("S03_QUICK")=="1"
	for route in [Fit.ROUTE,Fit.CRIMSON]:
		if quick and route!=Fit.ROUTE:continue
		for rank in [3,10]:
			if quick and rank!=3:continue
			for mouse in [false,true]:
				if quick and mouse:continue
				var seed:=Seed.derive("%032x"%(3300+Session.CHAIN.find(route)),Seed.NORMAL)
				var a:=await actual_lab(lab,route,rank,mouse,false,seed)
				var b:=await actual_lab(lab,route,rank,mouse,true,seed)
				if a.is_empty() or b.is_empty():quit(1);return
				check(a.source_q==b.source_q and a.settled_q==b.settled_q and a.clear and b.clear and minf(a.seconds,b.seconds)>=120.0,"Actual baseline vs planned identical budget, clear and duration floor")
				check(absf(a.seconds-b.seconds)<=12.0 and b.quiet<=4.0 and a.commits==0 and b.slots>0,"Actual current route parity and bound")
				check(live.profile==untouched and lab.profile==before,"No actual profile mutation")
				pairs+=1;commits+=b.commits
				print("S03 pair route=",route," rank=",rank," mouse=",mouse," commits=",b.commits," cancels=",b.cancels," seconds=",a.seconds,"/",b.seconds)
	check(pairs==(1 if quick else 8) and commits>0,"Actual planned scene matrix")
	print("S03 actual planned pairs=%d commits=%d failures=%d"%[pairs,commits,failures])
	lab.free()
	await process_frame
	await process_frame
	quit(int(failures>0))
