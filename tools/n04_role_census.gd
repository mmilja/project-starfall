extends "s19_strategy_rank_matrix_smoke.gd"
## Representative actual ordinary role telemetry. A visible actor is sampled
## before each step; a bolt-emitting role is distinct from a dive/field hazard.
## No claim of human reaction rates or opportunity from invisible actors.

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
						actors[serial]={"role":EnemyDefinition.Behavior.keys()[e.definition.behavior],"actor":String(e.spawn.id),"visible":false,"health":e.max_health,"required":e.required}
						key_for["%d:%s"%[s._waves.wave_index,e.spawn.id]]=serial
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
			print("N04 row ",JSON.stringify({"id":"role/%d/%d"%[mode,sector],"mode":ModeNames[mode],"route":route,"source_signature":manifest.source_signature,"rank":rank,"roles":roles,"unobserved_bolt_sources":unobserved_bolt_sources,"outcome":outcome}))
			count+=1
			await close_scene(scene)
	check(count==(24 if chosen<0 else 4),"Complete representative role rows")
	store.free()
	print("N04 complete rows=%d failures=%d"%[count,failures])
	quit(int(failures>0))
