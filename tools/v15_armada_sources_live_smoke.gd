extends "s19_strategy_rank_matrix_smoke.gd"
const Evidence:=preload("res://profile/strategy_source_evidence.gd")
const Present:=preload("res://combat/enemy_presentation.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Pattern:=preload("res://combat/strategy/dreadnought_pattern.gd")
const Source:=preload("res://combat/threat_source.gd")
const SLOTS:={&"r23_2_1":&"dreadnought",&"r23_3_4":&"dreadnought",&"r23_3_8":&"dreadnought",&"r23_1_7":&"broadside",&"r23_3_2":&"broadside",&"r23_1_3":&"bulwark",&"r23_2_4":&"bulwark"}
const MODELS:=[&"dreadnought",&"broadside",&"bulwark"]

func packet(source:CombatEncounter,id:StringName)->CombatEncounter:
	var out:=source.duplicate(false) as CombatEncounter
	var selected:Array[WaveDefinition]=[]
	for w in source.waves:
		if w.id==id:selected.append(w)
	out.waves=selected;out.requires_terminal=false;out.timed_drops=[]
	return out

func physical_case(enc:CombatEncounter,model:StringName,branch:int)->void:
	var w:WaveDefinition=enc.waves[0];var cat:=Catalog.new(enc)
	check(cat.errors.is_empty(),"Admitted physical Armada source")
	var suffix:="dread" if model==&"dreadnought" else String(model)
	var id:=StringName(String(w.id)+"_"+suffix)
	var ally_id:=StringName(String(w.id)+"_ally")
	var spec:SpawnEvent
	for spawn in w.spawns:
		if spawn.id==id:spec=spawn
	check(spec!=null,"Named actual lead source")
	if spec==null:return
	var path:FlightRoute=cat.routes[spec.route_id]
	var center:=path.position_at(3.0)
	var safe_x:=648.0 if center.x<360.0 else 72.0
	# The full route above retains every paid escort/overlay. Isolate only
	# these two unchanged actual sources for the screen's ray geometry: an
	# unrelated crossing density wing can absorb a test ray first.
	var fixture:=enc
	if model==&"bulwark":
		fixture=enc.duplicate(false) as CombatEncounter
		var pair:=w.duplicate(false) as WaveDefinition
		var members:Array[SpawnEvent]=[]
		for spawn in w.spawns:
			if spawn.id in [id,ally_id]:members.append(spawn)
		pair.spawns=members;fixture.waves=[pair]
		check(members.size()==2 and Catalog.new(fixture).errors.is_empty(),"Exact physical pair isolated for screen ray geometry")
	var scene=load("res://combat/c01_survival_fixture.tscn").instantiate() as Sortie
	scene.encounter=fixture;scene.fixture_hazards=false;scene.fixture_results=true;scene.preserve_curved_fixture=false
	root.add_child(scene);await quiet(scene)
	var records:Array[Dictionary]=[];var first_seen:=false;var origin:=Vector2.ZERO;var radius:=0.0;var killed:=false
	scene.hostile_bolt_committed.connect(func(b):
		if b.threat_source!=null and b.threat_source.authored_id==id:records.append({"origin":b.position,"velocity":b.velocity,"source":b.threat_source}))
	if model==&"bulwark":
		for tick in 160:
			steer(scene,safe_x,true);scene._physics_process(STEP)
		var d=scene._waves;var owner=d.belt_member(id);var ally=d.belt_member(ally_id)
		check(owner!=null and ally!=null and d.bulwark_ally(owner)==ally,"Physical linked ally is screened")
		if owner!=null and ally!=null:
			var at:Vector2=ally.position;var hp:int=ally.health
			check(scene._range.hit_target(at+Vector2(0,200),at-Vector2(0,30),1) and ally.health==hp,"Real centered ray intercepted")
			var flank:=at+Vector2(ally.radius*.85,0)
			check(scene._range.hit_target(flank+Vector2(0,200),flank-Vector2(0,30),1) and ally.health==hp-1,"Exposed right flank takes hit")
			if branch==0:
				while scene.run.elapsed_time<4.2:
					steer(scene,safe_x,true);scene._physics_process(STEP)
				check(d.bulwark_ally(owner)==null,"Finite screen expires")
				at=ally.position
				check(scene._range.hit_target(at+Vector2(0,200),at-Vector2(0,30),1) and ally.health==hp-2,"Exposed centered approach")
			elif branch==1:
				d.damage(owner,owner.health)
				check(d.bulwark_ally(owner)==null and scene._range.hit_target(at+Vector2(0,200),at-Vector2(0,30),1) and ally.health==hp-2,"Owner death removes physical screen")
			else:
				d.damage(ally,ally.health)
				check(d.bulwark_ally(owner)==null and owner in d.live_enemies,"Ally death removes screen, owner remains")
	else:
		for tick in 575:
			steer(scene,safe_x,true);scene._physics_process(STEP)
			var actor=scene._waves.belt_member(id)
			if actor==null:continue
			first_seen=first_seen or actor.position.y>=0.0
			if model==&"dreadnought" and actor.lane_locked:
				if origin==Vector2.ZERO:origin=actor.lane_origin;radius=actor.radius
				check(actor.lane_origin==origin,"Physical locked ports remain fixed")
				if actor.lane_index==branch and not killed:scene._waves.damage(actor,actor.health);killed=true
			elif model==&"broadside" and not killed:
				if (branch==0 and tick>=145) or (branch==1 and records.size()>=2):scene._waves.damage(actor,actor.health);killed=true
		check(first_seen,"Visible real lead before interruption")
		if model==&"dreadnought":
			var expected:Array[Dictionary]=[]
			for index in branch:expected.append_array(Pattern.rays(origin,radius,index))
			check(origin!=Vector2.ZERO and records.size()==expected.size(),"Exact three-step Dreadnought interruption count "+str([branch,records.size()]))
			for i in mini(records.size(),expected.size()):
				var row:=records[i];var ray:=expected[i];var threat:Source=row.source
				check(threat.kind==Source.Kind.ENEMY_MUZZLE and threat.launch_anchor.is_equal_approx(ray.origin) and row.origin.is_equal_approx(ray.origin) and row.velocity.is_equal_approx(ray.direction*Pattern.SPEED),"True fitted Dreadnought origin")
		else:
			check(records.size()==branch*2,"Two finite alternating Broadside volleys "+str([branch,records.size()]))
			for i in mini(records.size(),4):
				var lane:=spec.broadside_lanes[i/2];var at:=center+Vector2(lane.x+(-7 if i%2==0 else 7),cat.enemies[spec.enemy_id].radius)
				check(records[i].origin.is_equal_approx(at) and records[i].source.launch_anchor.is_equal_approx(at),"Physical side muzzle "+str([records[i].origin,at]))
	await close_scene(scene)

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	var store:=CurrentLab.fresh();store.set_meta("starfall_rc3_lab_strategy",true);var before:Dictionary=store.profile.duplicate(true)
	var models:=0;var clears:=0;var cases:=0
	var budgets:Array=[]
	for mode_name in Evidence.MODES:budgets.append(Evidence.expected(mode_name,5,Evidence.current_version(mode_name,5)))
	for mode in 4:
		var rank:int=(Carry.EXPERT_BASE if mode in [1,3] else Carry.NORMAL_BASE)[5]
		var seed:=Seed.derive("%032x"%(19006+mode*100),Domains[mode])
		var scene:=CurrentLab.mount_current(store,ModeNames[mode],"final_armada",rank,Fit.current_draft(store)) as Sortie
		check(scene!=null,"Authenticated current Armada route")
		if scene==null:quit(1);return
		if scene._normal_campaign!=null:scene._normal_campaign._diagnostic_seed=seed
		else:scene._expert_foundation._diagnostic_seed=seed
		root.add_child(scene);await quiet(scene)
		var manifest:=scene.private_strategy_manifest()
		check(manifest.get("ok",false) and Grammar.verify(manifest) and manifest.seed==seed and manifest.total_q==budgets[mode],"Exact real Armada budget and seed")
		if not manifest.get("ok",false):quit(1);return
		var seen:Dictionary={};var planned:=0;var cat:=Catalog.new(manifest.encounter)
		for w in manifest.encounter.waves:
			for spawn in w.spawns:
				if cat.enemies[spawn.enemy_id].model_key() in MODELS:
					check(SLOTS.has(w.id),"Named physical Armada sources")
					planned+=1
		check(planned==7,"Exactly seven finite command/line/screen leads")
		var observe:=func(s:Sortie,_tick:int):
			for e in s._waves.live_enemies:
				if e.definition.model_key() in MODELS and e.position.y>=0 and e.visibility>=1.0:
					check(Present.role_key(e.definition)==String(e.definition.model_key()),"Authentic distinct source hull")
					seen[e.spawn.id]=true
		var outcome:=play_row(scene,mode%2==1,rank,"careful",33000,false,false,false,true,&"",observe)
		check(outcome.clear and outcome.source_q==outcome.settled_q and outcome.seconds>=120 and outcome.quiet<=4.0 and seen.size()==7,"Real paid sector and seven visible models")
		check(store.profile==before and live.profile==untouched and not scene._victory_saved,"No career writes")
		for id in SLOTS:
			var model:StringName=SLOTS[id]
			for branch in (4 if model==&"dreadnought" else 3):
				var actual:=packet(manifest.encounter,id)
				check(actual.waves.size()==1,"Actual named source retained")
				if actual.waves.size()==1:await physical_case(actual,model,branch);cases+=1
		models+=seen.size();clears+=int(outcome.clear)
		print("V15 live ",ModeNames[mode]," visible=",seen.size()," clear=",outcome.clear," seconds=",outcome.seconds," q=",manifest.total_q)
		await close_scene(scene)
	print("V15 Armada clears=%d visible=%d source_cases=%d failures=%d"%[clears,models,cases,failures]);store.free();quit(int(failures>0))
