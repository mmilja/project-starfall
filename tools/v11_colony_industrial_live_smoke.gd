extends "s19_strategy_rank_matrix_smoke.gd"
const Evidence:=preload("res://profile/strategy_source_evidence.gd")
const Present:=preload("res://combat/enemy_presentation.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Director:=preload("res://combat/wave_director.gd")
const INDUSTRIAL:={&"r19_salvage_dive":&"mine",&"r19_gantry_rail":&"rail",&"r19_gantry_dive":&"mender",&"r19_furnace_flank":&"barge"}

func real_packet(source:CombatEncounter,id:StringName)->CombatEncounter:
	var out:=source.duplicate(false) as CombatEncounter
	var selected:Array[WaveDefinition]=[]
	for w in source.waves:
		if w.id==id:selected.append(w)
	out.waves=selected
	out.requires_terminal=false;out.timed_drops=[]
	return out

func physical_case(enc:CombatEncounter,model:StringName,kill_at:float)->Dictionary:
	var w:WaveDefinition=enc.waves[0];var cat:=Catalog.new(enc)
	check(cat.errors.is_empty(),"Actual industrial source catalog")
	var owner_id:=StringName(String(w.id)+"_lead")
	var d:=Director.new(enc);d.reset()
	var releases:Array[bool]=[];var rail_commits:Array[bool]=[]
	d.belt.resolved.connect(func(_id,accepted,_at):releases.append(accepted))
	d.controller_resolved.connect(func(_id,_attack,accepted,_at):rail_commits.append(accepted))
	var killed:=false;var mine_active:=false;var rail_active:=false;var repaired:=false;var damaged:=false;var prior_hp:=0;var seen:Dictionary={}
	for tick in range(1,721):
		var time:=float(tick)/60.0
		d.advance(time)
		var owner=d.belt_member(owner_id)
		if owner!=null:
			if model==&"barge" and owner.position.y<0.0:check(not d.can_damage(owner),"Cargo hull cannot be killed offscreen")
			if owner.position.y>=0.0:seen[owner_id]=true
			if kill_at>=0.0 and time>=kill_at and not killed:
				d.damage(owner,owner.health);killed=true
		var target=d.belt_member(StringName(String(w.id)+"_relief"))
		if model==&"mender" and target!=null and time>=5.4 and not damaged:
			d.damage(target,2);prior_hp=target.health;damaged=true
		d.resolve_controllers();d.resolve_belt();d.resolve_specials();d.resolve_groups()
		if model==&"mender" and damaged and target!=null and target.health>prior_hp:repaired=true
		if model==&"mine" and d.mines.any(func(m):return m.active and m.deploying_enemy_id==owner_id):mine_active=true
		if model==&"rail" and d.current_rail()!=null and d.rail_active(d.current_rail()):rail_active=true
		for e in d.live_enemies:
			if e.position.y>=0.0:seen[e.spawn.id]=true
	check(d.mines.is_empty(),"No unbounded industrial effect")
	return {"mine":mine_active,"rail":rail_active,"repair":repaired,"release":releases,"controller":rail_commits,"seen":seen,"killed":killed}

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	var store:=CurrentLab.fresh();store.set_meta("starfall_rc3_lab_strategy",true);var before:Dictionary=store.profile.duplicate(true)
	var count:=0;var models:=0;var effects:=0
	var budgets:Array=[]
	for mode_name in Evidence.MODES:budgets.append(Evidence.expected(mode_name,1,Evidence.current_version(mode_name,1)))
	for mode in 4:
		var rank:int=(Carry.EXPERT_BASE if mode in [1,3] else Carry.NORMAL_BASE)[1]
		var seed:=Seed.derive("%032x"%(19002+mode*100),Domains[mode])
		var scene:=CurrentLab.mount_current(store,ModeNames[mode],"dead_colony",rank,Fit.current_draft(store)) as Sortie
		check(scene!=null,"Actual current Colony source")
		if scene==null:quit(1);return
		if scene._normal_campaign!=null:scene._normal_campaign._diagnostic_seed=seed
		else:scene._expert_foundation._diagnostic_seed=seed
		root.add_child(scene);await quiet(scene)
		var manifest:=scene.private_strategy_manifest()
		check(manifest.get("ok",false) and Grammar.verify(manifest) and manifest.seed==seed and manifest.total_q==budgets[mode],"Exact real Colony source budget")
		if not manifest.get("ok",false):quit(1);return
		var catalog:=Catalog.new(manifest.encounter)
		var visible:Dictionary={}
		var observe:=func(s:Sortie,_tick:int):
			for enemy in s._waves.live_enemies:
				var model=enemy.definition.model_key()
				if model in INDUSTRIAL.values() and enemy.position.y>=0 and enemy.visibility>=1.0:
					check(Present.role_key(enemy.definition)==String(model),"Actual unambiguous industrial hull")
					visible[model]=true
		var outcome:=play_row(scene,mode%2==1,rank,"careful",33000,false,false,false,true,&"",observe)
		check(outcome.clear and outcome.source_q==outcome.settled_q and outcome.seconds>=120 and outcome.quiet<=4.0 and visible.size()==4,"Actual four visible models and viable paid full sector "+str(visible))
		check(store.profile==before and live.profile==untouched and not scene._victory_saved,"No career writes")
		for id in INDUSTRIAL:
			var model:StringName=INDUSTRIAL[id]
			var packet:=real_packet(manifest.encounter,id)
			check(packet.waves.size()==1,"Named actor materialized")
			if packet.waves.size()!=1:continue
			var alive:=physical_case(packet,model,-1.0);var killed:=physical_case(packet,model,2.1 if model!=&"mender" else 4.8)
			check(alive.seen.has(StringName(String(id)+"_lead")) and killed.killed,"Actual physical source at visible entry and interrupt")
			match model:
				&"mine":check(alive.mine and not killed.mine,"Actual paid mine commitment or cancellation")
				&"rail":check(alive.rail and not killed.rail and alive.controller==[true] and killed.controller==[false],"Actual Tender controls physical rail")
				&"mender":check(alive.repair and not killed.repair,"Actual linked Mender heals once or is interrupted")
				&"barge":check(alive.release==[true,true] and killed.release==[false,false],"Actual paid staggered cargo releases or cancellation")
			effects+=2
		print("V11 live ",ModeNames[mode]," visible=",visible.size()," clear=",outcome.clear," seconds=",outcome.seconds," q=",manifest.total_q)
		count+=1;models+=visible.size();await close_scene(scene)
	print("V11 Colony live modes=%d visible=%d effect_cases=%d failures=%d"%[count,models,effects,failures]);store.free();quit(int(failures>0))
