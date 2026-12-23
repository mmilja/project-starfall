extends "s19_strategy_rank_matrix_smoke.gd"
const Evidence:=preload("res://profile/strategy_source_evidence.gd")
const Present:=preload("res://combat/enemy_presentation.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Director:=preload("res://combat/wave_director.gd")
const Threat:=preload("res://combat/enemy_threats.gd")
const Ghost:=preload("res://combat/strategy/ghostwing_pattern.gd")
const SLOTS:=[&"r20_1_1",&"r20_2_1",&"r20_4_3"]

func packet(source:CombatEncounter,id:StringName)->CombatEncounter:
	var out:=source.duplicate(false) as CombatEncounter
	var selected:Array[WaveDefinition]=[]
	for w in source.waves:
		if w.id==id:selected.append(w)
	out.waves=selected;out.requires_terminal=false;out.timed_drops=[]
	return out

func physical_case(enc:CombatEncounter,kill:bool)->void:
	var w:WaveDefinition=enc.waves[0];var cat:=Catalog.new(enc)
	check(cat.errors.is_empty(),"Actual production source copied, not invented")
	var id:=StringName(String(w.id)+"_lead")
	var d:=Director.new(enc);d.reset();var threats:=Threat.new()
	var origins:Array[Vector2]=[];var serials:Array[int]=[];var actual:=Vector2.ZERO;var crossed:=false;var interrupted:=false
	threats.ghostwing_fired.connect(func(at):
		if threats.emitting_source!=null and threats.emitting_source.authored_id==id:
			origins.append(at);serials.append(threats.emitting_source.instance_serial))
	for tick in range(1,501):
		var time:=float(tick)/60.0
		d.advance(time)
		var actor=d.belt_member(id)
		if actor!=null and actor.lane_locked:
			if actual==Vector2.ZERO:actual=actor.lane_origin
			if kill and not interrupted:d.damage(actor,actor.health);interrupted=true
		if actor!=null and actor.position.x>=0 and actor.position.x<=720:
			crossed=crossed or absf(actor.position.x-actor.route.points[0].x)>=180.0
		threats.advance(d.live_enemies,time,Vector2(360,864),Vector2(360,864))
		d.resolve_specials();d.resolve_groups()
	check(crossed and actual!=Vector2.ZERO,"Authentic visible lateral entrance and endpoint tell")
	check(origins.size()==(0 if kill else 1),"Exactly one finite actual fan or interrupted source")
	if not kill and origins.size()==1:check(actual.is_equal_approx(origins[0]) and serials[0]>=0,"Exact live physical origin and identity")

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	var store:=CurrentLab.fresh();store.set_meta("starfall_rc3_lab_strategy",true);var before:Dictionary=store.profile.duplicate(true)
	var models:=0;var clears:=0;var cases:=0
	var budgets:Array=[]
	for mode_name in Evidence.MODES:budgets.append(Evidence.expected(mode_name,2,Evidence.current_version(mode_name,2)))
	for mode in 4:
		var rank:int=(Carry.EXPERT_BASE if mode in [1,3] else Carry.NORMAL_BASE)[2]
		var seed:=Seed.derive("%032x"%(19003+mode*100),Domains[mode])
		var scene:=CurrentLab.mount_current(store,ModeNames[mode],"crimson_nebula",rank,Fit.current_draft(store)) as Sortie
		check(scene!=null,"Current authentic Crimson route")
		if scene==null:quit(1);return
		if scene._normal_campaign!=null:scene._normal_campaign._diagnostic_seed=seed
		else:scene._expert_foundation._diagnostic_seed=seed
		root.add_child(scene);await quiet(scene)
		var manifest:=scene.private_strategy_manifest()
		check(manifest.get("ok",false) and Grammar.verify(manifest) and manifest.seed==seed and manifest.total_q==budgets[mode],"Exact real Crimson budget and seed")
		if not manifest.get("ok",false):quit(1);return
		var seen:Dictionary={};var planned:=0;var cat:=Catalog.new(manifest.encounter)
		for w in manifest.encounter.waves:
			for spawn in w.spawns:
				if cat.enemies[spawn.enemy_id].model_key()==&"ghostwing":
					check(w.id in SLOTS and spawn.id==StringName(String(w.id)+"_lead"),"No unrelated model substitution")
					planned+=1
		check(planned==3,"Exactly three source-owned Ghostwing slots")
		var observe:=func(s:Sortie,_tick:int):
			for e in s._waves.live_enemies:
				if e.definition.behavior==EnemyDefinition.Behavior.GHOSTWING and e.position.x>=0 and e.position.x<=720 and e.position.y>=0 and e.visibility>=1.0:
					check(Present.role_key(e.definition)=="ghostwing","Actual visible asymmetrical hull")
					seen[e.spawn.id]=true
		var outcome:=play_row(scene,mode%2==1,rank,"careful",33000,false,false,false,true,&"",observe)
		check(outcome.clear and outcome.source_q==outcome.settled_q and outcome.seconds>=120 and outcome.quiet<=4.0 and seen.size()==3,"Real paid sector and all three models")
		check(store.profile==before and live.profile==untouched and not scene._victory_saved,"No career writes")
		for id in SLOTS:
			for kill in [false,true]:
				var actual:=packet(manifest.encounter,id)
				check(actual.waves.size()==1,"Actual named source retained")
				if actual.waves.size()==1:physical_case(actual,kill);cases+=1
		models+=seen.size();clears+=int(outcome.clear)
		print("V12 live ",ModeNames[mode]," visible=",seen.size()," clear=",outcome.clear," seconds=",outcome.seconds," q=",manifest.total_q)
		await close_scene(scene)
	print("V12 Crimson clears=%d visible=%d source_cases=%d failures=%d"%[clears,models,cases,failures]);store.free();quit(int(failures>0))
