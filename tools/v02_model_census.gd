extends "s19_strategy_rank_matrix_smoke.gd"
## RC7 V02: distinguish source actor, low-level behavior, context-derived model
## candidate and current rendered hull. This diagnostic changes no gameplay.
const ModelPresentation := preload("res://combat/enemy_presentation.gd")
const ModelCatalog := preload("res://combat/encounters/encounter_catalog.gd")

func intended(wave: WaveDefinition, spawn: SpawnEvent, def: EnemyDefinition) -> String:
	# Audit classification uses authored formation/physical curve membership,
	# not string suffixes or a replacement renderer. TARGET remains generic.
	if def.behavior!=EnemyDefinition.Behavior.TARGET:return ModelPresentation.role_key(def)
	if not spawn.demo_rail_panel_for.is_empty():return "escort"
	for group in wave.groups:
		if group.coordinator==spawn.id:return "coordinator"
		if spawn.id in group.escorts:return "escort"
	for curve in wave.curves:
		if curve.physical_origin and curve.emitter==spawn.id:return "lens"
	return ModelPresentation.role_key(def)

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	check(Scope.editor_requested(),"Private source scope")
	var chosen:=-1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--role-sector="):chosen=int(arg.get_slice("=",1))
	check(chosen in [-1,0,1,2,3,4,5],"Valid role sector")
	if failures>0:quit(1);return
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var store:=CurrentLab.fresh()
	store.set_meta("starfall_rc3_lab_strategy",true)
	var lab_before:Dictionary=store.profile.duplicate(true)
	var count:=0
	for mode in 4:
		for sector in 6:
			if chosen>=0 and chosen!=sector:continue
			var route:String=Session.CHAIN[sector]
			var expert:=mode in [1,3]
			var rank:int=(Carry.EXPERT_BASE if expert else Carry.NORMAL_BASE)[sector]
			var seed:=Seed.derive("%032x"%(19001+mode*100+sector),Domains[mode])
			var draft:=Fit.current_draft(store)
			draft.gear.primary="pulse_cannon"
			var scene:=CurrentLab.mount_current(store,ModeNames[mode],route,rank,draft) as Sortie
			check(scene!=null,"Actual role fixture")
			if scene==null:quit(1);return
			if scene._normal_campaign!=null:scene._normal_campaign._diagnostic_seed=seed
			else:scene._expert_foundation._diagnostic_seed=seed
			root.add_child(scene);await quiet(scene)
			var manifest:=scene.private_strategy_manifest()
			var valid:bool=manifest.get("ok",false) and Grammar.verify(manifest) and manifest.seed==seed and scene.run.primary_tier==rank
			check(valid,"Exact source")
			if not valid:
				await close_scene(scene)
				store.free()
				quit(1)
				return
			var encounter:CombatEncounter=manifest.encounter
			var catalog:=ModelCatalog.new(encounter)
			check(catalog.errors.is_empty(),"Materialized catalog valid")
			var planned:Dictionary={}
			for wi in encounter.waves.size():
				var wave:WaveDefinition=encounter.waves[wi]
				for spawn:SpawnEvent in wave.spawns:
					var def:EnemyDefinition=catalog.enemies[spawn.enemy_id]
					var key:="%d:%s"%[wi,spawn.id]
					check(not planned.has(key),"Unique materialized actor")
					planned[key]={"wave":String(wave.id),"actor":String(spawn.id),"definition":String(def.id),"behavior":EnemyDefinition.Behavior.keys()[def.behavior],"hull":ModelPresentation.role_key(def),"context_model":intended(wave,spawn,def),"reward":String(spawn.reward_id),"demo":String(spawn.demonstration_module),"entry_seconds":spawn.at_seconds,"health":def.health}
			var actors:Dictionary={}
			var hit_times:Dictionary={}
			var deaths:Dictionary={}
			var bolts:Dictionary={}
			var key_for:Dictionary={}
			var hit:=func(_wave:int,_id:StringName,serial:int):
				if not hit_times.has(serial):hit_times[serial]=scene.run.elapsed_time
			var killed:=func(wave:int,id:StringName,_pos:Vector2):
				var key:="%d:%s"%[wave,id]
				if key_for.has(key):deaths[key_for[key]]=scene.run.elapsed_time
			var emitted:=func(b):
				if b.threat_source!=null and scene._terminal==null:
					var serial:int=b.threat_source.instance_serial
					bolts[serial]=int(bolts.get(serial,0))+1
			var observe:=func(s:Sortie,_tick:int):
				if s._terminal!=null:return
				for e in s._waves.live_enemies:
					var serial:int=e.serial
					if not actors.has(serial):
						var key:="%d:%s"%[s._waves.wave_index,e.spawn.id]
						# Returns can be conditional runtime actors; report unbound records
						# rather than silently assign an unrelated model.
						var entry:Dictionary=planned.get(key,{})
						actors[serial]={"role":EnemyDefinition.Behavior.keys()[e.definition.behavior],"actor":String(e.spawn.id),"definition":String(e.definition.id),"hull":ModelPresentation.role_key(e.definition),"context_model":entry.get("context_model","unbound"),"wave":key,"visible":false,"health":e.max_health,"required":e.required,"first_seen":s.run.elapsed_time,"last_seen":s.run.elapsed_time,"return":e.return_source_serial>=0}
						key_for[key]=serial
					actors[serial].last_seen=s.run.elapsed_time
					if e.visibility>=1.0 and e.position.y>=0.0:actors[serial].visible=true
			scene._waves.authored_enemy_hit.connect(hit)
			scene._waves.authored_enemy_defeated.connect(killed)
			scene.hostile_bolt_committed.connect(emitted)
			var outcome:=play_row(scene,(mode+sector)%2==1,rank,"careful",33000,false,false,false,true,&"",observe)
			scene._waves.authored_enemy_hit.disconnect(hit)
			scene._waves.authored_enemy_defeated.disconnect(killed)
			scene.hostile_bolt_committed.disconnect(emitted)
			var roles:Dictionary={}
			for serial in actors:
				var a:Dictionary=actors[serial]
				var role:String=a.role
				if not roles.has(role):roles[role]={"observed":0,"visible":0,"visible_bolt_sources":0,"committed_bolts":0,"max_health":[],"first_hit_to_defeat_seconds":[]}
				var r:Dictionary=roles[role]
				r.observed+=1;r.visible+=int(a.visible)
				r.visible_bolt_sources+=int(a.visible and bolts.get(serial,0)>0)
				r.committed_bolts+=int(bolts.get(serial,0))
				if a.health not in r.max_health:r.max_health.append(a.health)
				if hit_times.has(serial) and deaths.has(serial) and deaths[serial]>=hit_times[serial]:r.first_hit_to_defeat_seconds.append(snappedf(deaths[serial]-hit_times[serial],.001))
			check(not scene._victory_saved and store.profile==lab_before and live.profile==untouched and not FileAccess.file_exists(store.save_path),"No banking")
			check(outcome.source_q==manifest.total_q and (not outcome.clear or outcome.settled_q==outcome.source_q),"Actual source settlement")
			var unobserved_bolt_sources:=0
			for serial in bolts:
				if not actors.has(serial):unobserved_bolt_sources+=1
			var observed:Array=[]
			for serial in actors:
				var a:Dictionary=actors[serial]
				a.serial=serial;a.bolts=bolts.get(serial,0);a.defeated=deaths.has(serial)
				a.first_hit=hit_times.get(serial,-1.0);a.death=deaths.get(serial,-1.0)
				observed.append(a)
			print("V02 row ",JSON.stringify({"planned":planned,"observed":observed,"class_events":scene._waves.class_plan_events(),"support_events":scene._waves.support_plan_events(),"returns":scene._waves.return_events(),"id":"role/%d/%d"%[mode,sector],"mode":ModeNames[mode],"route":route,"source_signature":manifest.source_signature,"rank":rank,"roles":roles,"unobserved_bolt_sources":unobserved_bolt_sources,"outcome":outcome}))
			count+=1
			await close_scene(scene)
	check(count==(24 if chosen<0 else 4),"Complete representative role rows")
	store.free()
	print("V02 complete rows=%d failures=%d"%[count,failures])
	quit(int(failures>0))
