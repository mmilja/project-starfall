extends "s19_strategy_rank_matrix_smoke.gd"
const Evidence:=preload("res://profile/strategy_source_evidence.gd")
const Present:=preload("res://combat/enemy_presentation.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Director:=preload("res://combat/wave_director.gd")
const Pattern:=preload("res://combat/strategy/brood_carrier_pattern.gd")
const SLOTS:=[&"r21_1_2",&"r21_4_2",&"r21_5_4"]

func packet(source:CombatEncounter,id:StringName)->CombatEncounter:
	var out:=source.duplicate(false) as CombatEncounter
	var selected:Array[WaveDefinition]=[]
	for w in source.waves:
		if w.id==id:selected.append(w)
	out.waves=selected;out.requires_terminal=false;out.timed_drops=[]
	return out

func physical_case(enc:CombatEncounter,kill_at:float)->void:
	var w:WaveDefinition=enc.waves[0];var cat:=Catalog.new(enc)
	check(cat.errors.is_empty(),"Actual physical convoy packet catalog")
	var id:=StringName(String(w.id)+"_carrier")
	var d:=Director.new(enc);d.reset()
	var commits:Array[Dictionary]=[];var children:Dictionary={};var killed:=false;var shield_seen:=false
	d.convoy_deployed.connect(func(owner,serial,bay,ids):
		if owner==id:commits.append({"serial":serial,"bay":bay,"ids":ids.duplicate()}))
	for tick in range(1,601):
		var time:=float(tick)/60.0
		d.advance(time)
		var owner=d.belt_member(id)
		if owner!=null:
			if d.field_shield_active(owner) and owner.position.y>=0.0:shield_seen=true
			if kill_at>=0.0 and time>=kill_at and not killed:
				check(d.can_damage(owner),"Actual vulnerable opening before source destruction")
				d.damage(owner,owner.health);killed=true
		for e in d.live_enemies:
			if e.spawn.id in [&"unused",StringName(String(w.id)+"_port"),StringName(String(w.id)+"_starboard")] and not children.has(e.spawn.id):
				children[e.spawn.id]={"position":e.position,"serial":e.serial,"origin":e.route.points[0]}
		d.resolve_specials();d.resolve_groups()
	var wanted:=0 if kill_at>0.0 and kill_at<3.4 else 1
	check(shield_seen and commits.size()==wanted and children.size()==wanted*2,"Actual pre/postcommit pair consequence")
	if wanted==1 and commits.size()==1:
		var record:=commits[0];var def:EnemyDefinition=cat.enemies[w.spawns[0].enemy_id]
		for i in 2:
			var child=children.get(record.ids[i],{})
			check(not child.is_empty() and child.origin.is_equal_approx(Pattern.bay(record.bay,def.radius,i)) and child.serial!=record.serial,"Actual physical distinct bay and child identity")

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	var store:=CurrentLab.fresh();store.set_meta("starfall_rc3_lab_strategy",true);var before:Dictionary=store.profile.duplicate(true)
	var models:=0;var clears:=0;var cases:=0
	var budgets:Array=[]
	for mode_name in Evidence.MODES:budgets.append(Evidence.expected(mode_name,3,Evidence.current_version(mode_name,3)))
	for mode in 4:
		var rank:int=(Carry.EXPERT_BASE if mode in [1,3] else Carry.NORMAL_BASE)[3]
		var seed:=Seed.derive("%032x"%(19004+mode*100),Domains[mode])
		var scene:=CurrentLab.mount_current(store,ModeNames[mode],"the_hive",rank,Fit.current_draft(store)) as Sortie
		check(scene!=null,"Authenticated current Hive route")
		if scene==null:quit(1);return
		if scene._normal_campaign!=null:scene._normal_campaign._diagnostic_seed=seed
		else:scene._expert_foundation._diagnostic_seed=seed
		root.add_child(scene);await quiet(scene)
		var manifest:=scene.private_strategy_manifest()
		check(manifest.get("ok",false) and Grammar.verify(manifest) and manifest.seed==seed and manifest.total_q==budgets[mode],"Exact real Hive budget and seed")
		if not manifest.get("ok",false):quit(1);return
		var seen:Dictionary={};var planned:=0;var cat:=Catalog.new(manifest.encounter)
		for w in manifest.encounter.waves:
			for spawn in w.spawns:
				if cat.enemies[spawn.enemy_id].model_key()==&"brood_carrier":
					check(w.id in SLOTS and spawn.id==StringName(String(w.id)+"_carrier"),"Named physical Brood sources")
					planned+=1
		check(planned==3,"Exactly three finite Brood Carrier source slots")
		var observe:=func(s:Sortie,_tick:int):
			for e in s._waves.live_enemies:
				if e.definition.model_key()==&"brood_carrier" and e.position.y>=0 and e.visibility>=1.0:
					check(Present.role_key(e.definition)=="brood_carrier","Actual distinct shielded carrier hull")
					seen[e.spawn.id]=true
		var outcome:=play_row(scene,mode%2==1,rank,"careful",33000,false,false,false,true,&"",observe)
		check(outcome.clear and outcome.source_q==outcome.settled_q and outcome.seconds>=120 and outcome.quiet<=4.0 and seen.size()==3,"Real paid sector and all three models")
		check(store.profile==before and live.profile==untouched and not scene._victory_saved,"No career writes")
		for id in SLOTS:
			for kill_at in [-1.0,2.8,3.42]:
				var actual:=packet(manifest.encounter,id)
				check(actual.waves.size()==1,"Actual named source retained")
				if actual.waves.size()==1:physical_case(actual,kill_at);cases+=1
		models+=seen.size();clears+=int(outcome.clear)
		print("V13 live ",ModeNames[mode]," visible=",seen.size()," clear=",outcome.clear," seconds=",outcome.seconds," q=",manifest.total_q)
		await close_scene(scene)
	print("V13 Hive clears=%d visible=%d source_cases=%d failures=%d"%[clears,models,cases,failures]);store.free();quit(int(failures>0))
