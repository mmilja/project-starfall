extends "l06_encounter_matrix.gd"
## Base-first benchmark, actual isolated source packets. Rank is the
## authored sector starting rank, not Tier 1 or packet-local finish rank.
## The geometry-aware aim is an opt-in alternative; the L06 default
## control remains unchanged. This pilot uses real stock secondary
## charges and active dodge, normal pickup/recovery and shield rules.
const PressureObserver:=preload("cyclic_pressure_observer.gd")
const CyclicPolicy:=preload("res://combat/strategy/cyclic_flight.gd")
const MemoPacing:=preload("res://combat/pressure/hardening_pacing.gd")
const MemoPlan:=preload("res://combat/strategy/cyclic_source_plan.gd")
const Carry:=preload("res://profile/campaign_rank_carry.gd")
const NormalSession:=preload("res://profile/normal_campaign_session.gd")
const MODES:=["Normal","Bullet Hell","Bullet Hell ×2"]

# Preserve baseline grouping keys for paired comparisons, and separately
# record the actual pre-flight source roster (including never-seen actors).
# This observes verified runtime resources only; it cannot change the pilot.
func source_census(scene:Sortie,wave_id:StringName)->Array[Dictionary]:
	var selected:=scene._waves._encounter.waves.filter(func(w):return w.id==wave_id)
	if selected.size()!=1:return []
	var rows:Array[Dictionary]=[]
	for actor in selected[0].spawns:
		var hull:EnemyDefinition=scene._waves._catalog.enemies.get(actor.enemy_id)
		if hull==null:return []
		rows.append({"slot":actor.id,"model":hull.model_key()})
	rows.sort_custom(func(a,b):return String(a.slot)<String(b.slot))
	return rows

func source_tuning(scene:Sortie,wave_id:StringName)->Array[Dictionary]:
	var selected:=scene._waves._encounter.waves.filter(func(w):return w.id==wave_id)
	if selected.size()!=1:return []
	var rows:Array[Dictionary]=[]
	var wave:WaveDefinition=selected[0]
	for actor in wave.spawns:
		var hull:EnemyDefinition=scene._waves._catalog.enemies.get(actor.enemy_id)
		if hull==null:return []
		rows.append({"slot":actor.id,"health":hull.health,"interval_scale":actor.firing_interval_scale,"rate":actor.firing_rate_multiplier,"attack_interval":actor.attack_interval_seconds})
	for group in wave.groups:
		rows.append({"slot":String(group.coordinator)+"_group","health":0,"interval_scale":group.firing_interval_scale,"rate":group.firing_rate_multiplier,"attack_interval":float(group.escorts.size())*group.lead+group.rest})
	rows.sort_custom(func(a,b):return String(a.slot)<String(b.slot))
	return rows

# Read-only audit: keep the original bolt counter unchanged; special
# objects and all accepted contacts are classified from production signals.
func hazard_census(scene:Sortie,wave_id:StringName)->Dictionary:
	var selected:=scene._waves._encounter.waves.filter(func(w):return w.id==wave_id)
	if selected.size()!=1:return {}
	var wave:WaveDefinition=selected[0]
	var demos:Array[Dictionary]=[]
	for actor in wave.spawns:
		if not actor.demonstration_module.is_empty():
			demos.append({"slot":actor.id,"module":actor.demonstration_module})
	demos.sort_custom(func(a,b):return String(a.slot)<String(b.slot))
	return {"demonstrations":demos,"rails":wave.rails.size(),"curves":wave.curves.size(),"tethers":wave.tethers.size(),"groups":wave.groups.size(),"ambushes":wave.ambushes.size()}

func attach_hazard_observation(scene:Sortie)->Dictionary:
	var out:={"accepted_contacts":[],"nonbolt_attacks":{},"equipment_pod_starts":0,"equipment_intercept_activations":0}
	var increment:=func(key:String):
		out.nonbolt_attacks[key]=int(out.nonbolt_attacks.get(key,0))+1
	scene.run.core_damage_accepted.connect(func(event:Dictionary):out.accepted_contacts.append(event.duplicate()))
	scene.equipment_demonstration_secondary_started.connect(func(value):increment.call(String(value.module)))
	scene.equipment_demonstration_beam_started.connect(func(_beam):increment.call("threadbeam"))
	# Pod rays already appear in ordinary bolt commits; starts are context,
	# not additional damage projectiles. Intercepts remove friendly shots.
	scene.equipment_demonstration_pod_started.connect(func(_pod):out.equipment_pod_starts+=1)
	scene.equipment_demonstration_intercepted.connect(func(_source,_index,_removed):out.equipment_intercept_activations+=1)
	return out

# Harness-only memoization. No production path accepts cached fixture data.
# Same actual admitted resource signature, proof inputs and recovery membership
# are required before reusing a result produced in this process.
func cyclic_memo_key(scene:Sortie,store:Node)->String:
	var d:=scene._waves
	var m:=scene.private_strategy_manifest()
	if not Scope.lab_store(store) or d._time!=0.0 or not d.live_enemies.is_empty() or d._lab_packet_index<0 or d._lab_packet_index!=d._lab_packet_end or not d.validation_errors.is_empty() or not m.get("ok",false) or not m.get("lab_seed",false):
		return ""
	if MemoPacing.signature(m.encounter)!=m.source_signature:return ""
	var wave:=d._encounter.waves[d._lab_packet_index]
	var raw:Dictionary=m.base.base if m.base.has("mode") else m.base
	var rewards:Array=Array(d.core_sector_rewards.get(wave.id,{}).keys())
	rewards.sort()
	return MemoPacing.signature({"version":MemoPlan.VERSION,"source":m.source_signature,"wave":wave.id,"seed":m.seed,"base_revision":m.base.get("pressure_revision"),"base_added":raw.get("added",{}).has(wave.id),"cells":m.get("cells",{}).get(wave.id,[]),"commanders":m.get("commanders",{}).get(wave.id,{}),"proofs":m.get("proofs",{}).get(wave.id,{}),"proof_present":m.get("proofs",{}).has(wave.id),"rules":m.get("rules",{}).get(wave.id,{}),"rule_present":m.get("rules",{}).has(wave.id),"reprise":m.get("reprise_rules",{}).get(wave.id,{}),"reprise_present":m.get("reprise_rules",{}).has(wave.id),"demos":m.get("demo_specs",[]),"demo_rules":m.get("demo_rules",[]),"return_rules":m.get("return_rules",[]),"rewards":rewards})

func admit_memo(scene:Sortie,store:Node,cert:Dictionary,expected_key:String)->bool:
	var d:=scene._waves
	var actual_key:=cyclic_memo_key(scene,store)
	if actual_key.is_empty() or actual_key!=expected_key or not cert.get("ok",false) or cert.get("version")!=MemoPlan.VERSION or cert.get("source_signature")!=scene.private_strategy_manifest().source_signature:return false
	var wave:=d._encounter.waves[d._lab_packet_index]
	if cert.wave!=wave.id:return false
	var required:=MemoPlan.requires_recurring(wave,d._catalog,d.core_sector_rewards.get(wave.id,{}))
	if not required:return cert.get("unchanged",false)
	if cert.get("unchanged",false) or not cert.get("proof",{}).get("ok",false) or cert.proof.periods.is_empty():return false
	return d.enable_cyclic_flight_fixture({wave.id:cert.proof.periods})

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	check(Scope.editor_requested(),"Private source scope")
	var f:=FileAccess.open(option("--plan",""),FileAccess.READ)
	if f==null:quit(1);return
	var plan:Dictionary=JSON.parse_string(f.get_as_text())
	var shards:=int(option("--shards","1"));var shard:=int(option("--shard","0"))
	var limit:=int(option("--limit","0"))
	var revision:=int(option("--revision","2"))
	if revision not in [1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,19,20]:
		printerr("L22 unsupported pressure revision: ",revision);quit(1);return
	var source_only:=option("--source-only","0")=="1"
	var cyclic_mode:=option("--cyclic-mode","none")
	var observation_seconds:=int(option("--cyclic-observation-seconds","300"))
	if cyclic_mode not in ["none","preflight","flight"] or observation_seconds<1 or cyclic_mode!="none" and (revision!=20 or source_only):quit(1);return
	var cyclic_verified:=0
	var reaction_ms_arg:=option("--reaction-ms","0")
	if reaction_ms_arg not in ["0","150","300"]:
		printerr("L22 unsupported reaction latency: ",reaction_ms_arg);quit(1);return
	var reaction_ticks:=roundi(float(reaction_ms_arg)/1000.0/STEP)
	if cyclic_mode!="none" and reaction_ticks!=18:quit(1);return
	if reaction_ticks>0:
		if not ReactionBuffer.new(reaction_ticks).check_contract():
			printerr("L40 reaction FIFO self-test failed");quit(1);return
		print("L40 reaction FIFO contract passed: 9 and 18 ticks")
	if shards<1 or shard<0 or shard>=shards or plan.modes!=MODES or plan.contexts.size()!=36 or plan.primaries!=FitContract.Modules.SLOT_MODULES.primary:quit(1);return
	roster_geometry_aim=true
	var lab:=Lab.fresh();lab.set_meta("starfall_rc3_lab_strategy",true)
	var before:Dictionary=lab.profile.duplicate(true);var live:=root.get_node("LocalProfile");var live_before:Dictionary=live.profile.duplicate(true)
	var cases:=0;var selected:=0;var contexts:=0;var cache:={}
	for i in plan.contexts.size():
		if i%shards!=shard:continue
		if limit>0 and selected>=limit:break
		selected+=1
		var scenario:Dictionary=plan.contexts[i]
		var j:=NormalSession.CHAIN.find(scenario.route)
		if j<0 or int(scenario.entry_rank)!=Carry.NORMAL_BASE[j]:quit(1);return
		for number in scenario.roots:
			var dense_source:Dictionary={}
			for mode in MODES:
				var k:="%s:%s:%d"%[mode,scenario.route,int(number)]
				if not cache.has(k):cache[k]=ELab.preview(mode,scenario.route,int(number),revision)
				var offer:Dictionary=cache[k]
				var match_rows:Array=offer.get("rows",[]).filter(func(row):return String(row.wave)==String(scenario.packet))
				if match_rows.size()!=1:
					printerr("L22 unavailable "+JSON.stringify({"mode":mode,"route":scenario.route,"packet":scenario.packet,"root":number}));failures+=1;continue
				var spec:={"mode":mode,"route":scenario.route,"number":int(number),"seed":offer.seed,"signature":offer.signature,"row":match_rows[0],"pressure_revision":revision,"base_signature":offer.base_signature}
				if mode=="Bullet Hell":dense_source=spec
				if mode==Lab.STRESS_MODE and (dense_source.is_empty() or dense_source.seed!=spec.seed or dense_source.base_signature!=spec.base_signature or dense_source.row.debit_q>spec.row.debit_q):
					printerr("L22 invalid stress parent");failures+=1;continue
				contexts+=1
				print("L22 context "+JSON.stringify({"mode":mode,"route":scenario.route,"packet":scenario.packet,"root":int(number),"rank":int(scenario.entry_rank),"source_signature":spec.signature,"base_signature":spec.base_signature,"pressure_revision":revision,"debit_q":spec.row.debit_q,"variant":spec.row.variant,"enemy_seed":spec.seed.enemy}))
				if source_only:continue
				var memo:Dictionary={}
				var memo_key:=""
				for primary in (plan.primaries.slice(0,1) if cyclic_mode=="preflight" else plan.primaries):
					var item:={"primary":primary,"secondary":"missile_burst","utility":"standard_shield","secondary_path":"Stock","utility_path":"Stock"}
					var scene:=Lab.mount_encounter_spec(lab,int(scenario.entry_rank),use_fit(lab,item),spec) as Sortie
					if scene==null:printerr("L22 source admission failed");quit(1);return
					prep(scene);await process_frame
					if scene._waves.budget==null or not ELab.matches(scene.private_strategy_manifest(),spec) or not scene._waves.validation_errors.is_empty() or scene.run.primary_tier!=int(scenario.entry_rank):
						printerr("L22 actual source admission failed");quit(1);return
					var certificate:={}
					var pressure_observer:RefCounted
					var illegal_exits:=[]
					var exit_watcher:Callable
					if cyclic_mode!="none":
						if memo.is_empty():
							memo_key=cyclic_memo_key(scene,lab)
							certificate=scene._waves.certify_cyclic_lab_packet(lab)
							if certificate.get("ok",false) and not memo_key.is_empty():memo=certificate.duplicate(true)
						else:
							if not admit_memo(scene,lab,memo,memo_key):
								printerr("L22 memo source mismatch");quit(1);return
							certificate=memo.duplicate(true)
							print("L22 memo receipt "+memo_key)
						var identity:={"mode":mode,"route":scenario.route,"packet":scenario.packet,"root":int(number),"rank":int(scenario.entry_rank),"source":spec.signature}
						if not certificate.ok:
							identity.reason=certificate.get("reason","Unknown cyclic proof failure")
							print("L22 cyclic rejected "+JSON.stringify(identity))
							failures+=1;await close_scene(scene);continue
						if cyclic_mode=="preflight":
							identity.certificate=certificate
							print("L22 cyclic context "+JSON.stringify(identity))
							cyclic_verified+=1;await close_scene(scene);continue
						pressure_observer=PressureObserver.new()
						var director:=scene._waves
						exit_watcher=func(w,id,_position):
							var actual_wave:WaveDefinition=director._encounter.waves[w]
							var actor:SpawnEvent
							for spawn in actual_wave.spawns:
								if spawn.id==id:actor=spawn;break
							if actor==null:
								illegal_exits.append(String(id));return
							var clear:WaveClear=director._catalog.clears[actual_wave.clear_id]
							if CyclicPolicy.completion(actual_wave,actor,actor.id in clear.required_carriers or not director.sector_recovery(actor.id).is_empty())==CyclicPolicy.Completion.REPEAT:illegal_exits.append(String(id))
						director.authored_enemy_exited.connect(exit_watcher)
					var source_slots:=source_census(scene,StringName(scenario.packet))
					if source_slots.is_empty():printerr("L22 source roster unavailable");quit(1);return
					var tuning:=source_tuning(scene,StringName(scenario.packet)) if revision>=9 else []
					var observation:=attach_hazard_observation(scene) if revision>=13 else {}
					var hazards:=hazard_census(scene,StringName(scenario.packet)) if revision>=13 else {}
					var row:=flight(scene,"threat",0,reaction_ticks,pressure_observer.sample if pressure_observer!=null else Callable(),observation_seconds*60 if cyclic_mode=="flight" else MAX_FLIGHT_TICKS)
					if cyclic_mode=="flight":
						scene._waves.authored_enemy_exited.disconnect(exit_watcher)
						row.cyclic_certificate=certificate
						row.crowd=pressure_observer.report()
						row.observation_limit_seconds=observation_seconds
						row.cyclic_unchanged=certificate.get("unchanged",false)
						if not illegal_exits.is_empty():row.error+=" independent route exit "+JSON.stringify(illegal_exits)
					if revision>=13:
						row.hazard_census=hazards
						row.hazard_observation=observation
						if observation.accepted_contacts.filter(func(e):return not e.absorbed).size()!=row.unshielded_contacts or observation.accepted_contacts.filter(func(e):return e.absorbed).size()!=row.shields_spent:row.error+=" contact receipt count mismatch"
					row.actual_source_slots=source_slots
					if revision>=9:row.actual_source_tuning=tuning
					row.merge({"mode":mode,"route":scenario.route,"packet":scenario.packet,"root":int(number),"entry_rank":int(scenario.entry_rank),"fit_primary":primary,"fit_secondary":item.secondary,"fit_utility":item.utility,"aim":"geometry","policy":"threat","source_signature":spec.signature,"base_signature":spec.base_signature,"pressure_revision":revision,"debit_q":spec.row.debit_q,"variant":spec.row.variant,"enemy_seed":spec.seed.enemy,"source_models":scenario.source_models,"source_families":scenario.source_families})
					print("L22 row "+JSON.stringify(row));cases+=1
					if not row.error.is_empty():failures+=1
					await close_scene(scene)
	check(lab.profile==before and live.profile==live_before and not FileAccess.file_exists(lab.save_path),"L22 no banking")
	lab.free()
	if cyclic_mode=="preflight":
		check(contexts==selected*6 and cyclic_verified==contexts,"L22 complete cyclic source coverage")
		print("L22 CYCLIC PREFLIGHT shard=%d/%d selected=%d contexts=%d certified=%d failures=%d"%[shard,shards,selected,contexts,cyclic_verified,failures])
		quit(int(failures>0));return
	check(contexts==selected*6 and (source_only or cases==contexts*6),"L22 complete, no missing packet/mode")
	print("L22 matrix shard=%d/%d selected=%d contexts=%d cases=%d failures=%d"%[shard,shards,selected,contexts,cases,failures]);quit(int(failures>0))
