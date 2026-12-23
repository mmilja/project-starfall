extends "s19_strategy_rank_matrix_smoke.gd"
const Evidence:=preload("res://profile/strategy_source_evidence.gd")
const Present:=preload("res://combat/enemy_presentation.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Director:=preload("res://combat/wave_director.gd")
const Well:=preload("res://combat/strategy/wellwright_pattern.gd")
const Source:=preload("res://combat/threat_source.gd")
const SLOTS:={&"r22_1_4":&"wellwright",&"r22_4_2":&"wellwright",&"r22_2_1":&"pylon",&"r22_5_2":&"pylon",&"r22_2_4":&"grappler",&"r22_4_4":&"grappler"}
const MODELS:=[&"wellwright",&"pylon",&"grappler",&"scout"]

func packet(source:CombatEncounter,id:StringName)->CombatEncounter:
	var out:=source.duplicate(false) as CombatEncounter
	var selected:Array[WaveDefinition]=[]
	for w in source.waves:
		if w.id==id:selected.append(w)
	out.waves=selected;out.requires_terminal=false;out.timed_drops=[]
	return out

func physical_case(enc:CombatEncounter,model:StringName,branch:String)->void:
	var w:WaveDefinition=enc.waves[0];var cat:=Catalog.new(enc)
	check(cat.errors.is_empty(),"Actual physical source catalog")
	var suffix:="well" if model==&"wellwright" else String(model)
	var id:=StringName(String(w.id)+"_"+suffix)
	var anchor_id:=StringName(String(w.id)+("_lens" if model==&"pylon" else "_scout"))
	var d:=Director.new(enc);d.reset()
	var curves:Array[Dictionary]=[];var tethers:Array[bool]=[];var fields:Dictionary={}
	var killed:=false;var post_tail:=false;var first_seen:=false
	d.curve_launched.connect(func(c):curves.append({"source":c.threat_source,"origin":c.position_at(0.0)}))
	d.belt.resolved.connect(func(_id,accepted,_time):tethers.append(accepted))
	for tick in range(1,601):
		var time:=float(tick)/60.0
		d.advance(time)
		var owner=d.belt_member(id);var anchor=d.belt_member(anchor_id)
		if owner!=null:
			first_seen=first_seen or owner.position.y>=0.0
			if branch=="before_owner" and time>=2.9 and not killed:d.damage(owner,owner.health);killed=true
			elif branch=="after_owner" and not killed and (not fields.is_empty() or not curves.is_empty() or not tethers.is_empty() and tethers[0]):d.damage(owner,owner.health);killed=true
		if branch=="before_anchor" and anchor!=null and time>=2.9 and not killed:d.damage(anchor,anchor.health);killed=true
		d.resolve_controllers();d.resolve_belt();d.resolve_specials();d.resolve_groups()
		for f in d.mines:
			if f.field_pulse_index>=0:
				fields[f.field_pulse_index]=true
				check(f.active and f.threat_source.kind==Source.Kind.ENEMY_MUZZLE and f.threat_source.authored_id==id and f.threat_source.launch_anchor.is_equal_approx(f.origin) and is_equal_approx(f.ends_at-f.active_at,Well.DURATION),"Physical fitted lens pulse and exact finite window")
				if killed:post_tail=true
		if model==&"grappler" and not tethers.is_empty() and tethers[0]:
			var x:float=w.tethers[0].x_at(time)
			if not d.belt.contact_sources(Vector2(x,864),Vector2(x,864),time-STEP,time,12.0).is_empty():post_tail=true
	check(first_seen,"Physical source visible")
	var success:bool=branch in ["alive","after_owner"]
	match model:
		&"wellwright":
			var expected:=2 if branch=="alive" else (1 if branch=="after_owner" else 0)
			check(fields.size()==expected and (branch!="after_owner" or post_tail),"Two paid pulses, committed tail retained and next canceled")
		&"pylon":
			check(curves.size()==int(success),"Actual Pylon/Lens commitment or interruption")
			if success and curves.size()==1:check(curves[0].source.authored_id==anchor_id and curves[0].source.launch_anchor.is_equal_approx(curves[0].origin),"Actual named Lens muzzle")
		&"grappler":
			check(tethers.size()==1 and tethers[0]==success and post_tail==success,"Actual two-source tether cancels or retains real sweep")

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	var store:=CurrentLab.fresh();store.set_meta("starfall_rc3_lab_strategy",true);var before:Dictionary=store.profile.duplicate(true)
	var models:=0;var clears:=0;var cases:=0
	var budgets:Array=[]
	for mode_name in Evidence.MODES:budgets.append(Evidence.expected(mode_name,4,Evidence.current_version(mode_name,4)))
	for mode in 4:
		var rank:int=(Carry.EXPERT_BASE if mode in [1,3] else Carry.NORMAL_BASE)[4]
		var seed:=Seed.derive("%032x"%(19005+mode*100),Domains[mode])
		var scene:=CurrentLab.mount_current(store,ModeNames[mode],"event_horizon",rank,Fit.current_draft(store)) as Sortie
		check(scene!=null,"Authenticated current Horizon route")
		if scene==null:quit(1);return
		if scene._normal_campaign!=null:scene._normal_campaign._diagnostic_seed=seed
		else:scene._expert_foundation._diagnostic_seed=seed
		root.add_child(scene);await quiet(scene)
		var manifest:=scene.private_strategy_manifest()
		check(manifest.get("ok",false) and Grammar.verify(manifest) and manifest.seed==seed and manifest.total_q==budgets[mode],"Exact real Horizon budget and seed")
		if not manifest.get("ok",false):quit(1);return
		var seen:Dictionary={};var planned:=0;var cat:=Catalog.new(manifest.encounter)
		for w in manifest.encounter.waves:
			for spawn in w.spawns:
				if cat.enemies[spawn.enemy_id].model_key() in MODELS:
					check(SLOTS.has(w.id),"Named physical Horizon sources")
					planned+=1
		check(planned==8,"Exactly eight finite source/physical anchor models")
		var observe:=func(s:Sortie,_tick:int):
			for e in s._waves.live_enemies:
				if e.definition.model_key() in MODELS and e.position.y>=0 and e.visibility>=1.0:
					check(Present.role_key(e.definition)==String(e.definition.model_key()),"Authentic distinct source hull")
					seen[e.spawn.id]=true
		var outcome:=play_row(scene,mode%2==1,rank,"careful",33000,false,false,false,true,&"",observe)
		check(outcome.clear and outcome.source_q==outcome.settled_q and outcome.seconds>=120 and outcome.quiet<=4.0 and seen.size()==8,"Real paid sector and eight visible models")
		check(store.profile==before and live.profile==untouched and not scene._victory_saved,"No career writes")
		for id in SLOTS:
			var model:StringName=SLOTS[id]
			for branch in ["alive","before_owner","after_owner"]+(["before_anchor"] if model!=&"wellwright" else []):
				var actual:=packet(manifest.encounter,id)
				check(actual.waves.size()==1,"Actual named source retained")
				if actual.waves.size()==1:physical_case(actual,model,branch);cases+=1
		models+=seen.size();clears+=int(outcome.clear)
		print("V14 live ",ModeNames[mode]," visible=",seen.size()," clear=",outcome.clear," seconds=",outcome.seconds," q=",manifest.total_q)
		await close_scene(scene)
	print("V14 Horizon clears=%d visible=%d source_cases=%d failures=%d"%[clears,models,cases,failures]);store.free();quit(int(failures>0))
