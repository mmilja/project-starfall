extends "l22_sector_entry_matrix.gd"
## Separate preliminary candidate live probe. L42's frozen workflow, fixtures,
## source revision and results remain independent. This calls the existing
## actual nonbanking mount, not a bespoke enemy or surrogate combat model.
const PressureObserver:=preload("cyclic_pressure_observer.gd")
const FlightPolicy:=preload("res://combat/strategy/cyclic_flight.gd")
const PROBE_MODES:=["Normal","Bullet Hell","Bullet Hell ×2","Expert","Expert Bullet Hell"]
const ROUTE_PACKETS:=[&"r18_entry_patrol",&"r19_approach_rail",&"r20_1_2",&"r21_1_1",&"r22_1_1",&"r23_1_2"]

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	check(Scope.editor_requested(),"Private source scope")
	var route:=option("--route","")
	var idx:=NormalSession.CHAIN.find(route)
	if idx<0:quit(1);return
	var lab:=Lab.fresh()
	lab.set_meta("starfall_rc3_lab_strategy",true)
	var before:Dictionary=lab.profile.duplicate(true)
	var live:=root.get_node("LocalProfile")
	var live_before:Dictionary=live.profile.duplicate(true)
	var selected:=0
	var requested:=option("--mode","")
	var primary:=option("--primary","pulse_cannon")
	roster_geometry_aim=true
	for mode:String in PROBE_MODES:
		if not requested.is_empty() and mode!=requested:continue
		var expert:=mode in ["Expert","Expert Bullet Hell"]
		var seed_number:=240001+idx
		var rank:int=Carry.EXPERT_BASE[idx] if expert else Carry.NORMAL_BASE[idx]
		var offer:Dictionary=ELab.preview(mode,route,seed_number,20)
		if offer.is_empty():printerr("CYCLE PROBE unavailable ",route," ",mode);failures+=1;continue
		var rows:Array=offer.rows
		var packet:=StringName(option("--packet",String(ROUTE_PACKETS[idx])))
		var matching:=rows.filter(func(r):return r.wave==packet)
		if matching.size()!=1 and expert:
			rows.sort_custom(func(a,b):return a.debit_q>b.debit_q)
			matching=[rows[0]]
		if matching.size()!=1:printerr("CYCLE PROBE packet unavailable ",route," ",mode);failures+=1;continue
		var spec:={ "mode":mode,"route":route,"number":seed_number,"seed":offer.seed,"signature":offer.signature,"row":matching[0],"pressure_revision":20,"base_signature":offer.base_signature}
		var item:={"primary":primary,"secondary":"missile_burst","utility":"standard_shield","secondary_path":"Stock","utility_path":"Stock"}
		var scene:=Lab.mount_encounter_spec(lab,rank,use_fit(lab,item),spec) as Sortie
		if scene==null:printerr("CYCLE PROBE mount failed ",route," ",mode);failures+=1;continue
		prep(scene);await process_frame
		var d:=scene._waves
		if not ELab.matches(scene.private_strategy_manifest(),spec) or not d.validation_errors.is_empty() or scene.run.primary_tier!=rank:
			printerr("CYCLE PROBE source admission failed ",route," ",mode);failures+=1;await close_scene(scene);continue
		var certificate:={}
		if option("--certified","0")=="1":
			certificate=d.certify_cyclic_lab_packet(lab)
			if not certificate.ok:
				printerr("CYCLE PROBE recurring proof rejected ",route," ",mode," ",certificate.get("reason",""));failures+=1;await close_scene(scene);continue
			print("CYCLE CERTIFIED "+JSON.stringify(certificate))
		elif not d.enable_cyclic_flight_fixture():
			printerr("CYCLE PROBE fixture admission failed ",route," ",mode);failures+=1;await close_scene(scene);continue
		var arrivals:={}
		var by_id:={}
		var outcomes:={}
		var repeat_count:={}
		var models:={}
		var errors:=[]
		var arrived:=func(_w,actor):
			if arrivals.has(actor.serial) or by_id.has(actor.spawn.id):errors.append("duplicate entrant")
			var wave:WaveDefinition=d._encounter.waves[d.wave_index]
			var classification:=FlightPolicy.completion(wave,actor.spawn,actor.required or not d.sector_recovery(actor.spawn.id).is_empty())
			arrivals[actor.serial]={"id":actor.spawn.id,"model":actor.definition.model_key(),"policy":classification,"cyclic":actor.cyclic}
			by_id[actor.spawn.id]=actor.serial
			models[actor.definition.model_key()]=true
		var kill:=func(serial):outcomes[serial]="kill"
		var depart:=func(_w,id,_pos):
			var serial:int=by_id.get(id,-1)
			if not arrivals.has(serial):errors.append("exit without source")
			elif arrivals[serial].policy==FlightPolicy.Completion.REPEAT:errors.append("independent route exit")
			outcomes[serial]="panel_expiry" if arrivals.get(serial,{}).get("policy")==FlightPolicy.Completion.DEMONSTRATION_PANEL else "formation_exit"
		var withdraw:=func(_w,_id,serial,_pos):
			if not arrivals.has(serial) or arrivals[serial].policy!=FlightPolicy.Completion.FORMATION_RETREAT:errors.append("non-formation withdrawal")
			outcomes[serial]="formation_withdrawal"
		var panel:=func(_w,_id,serial):outcomes[serial]="panel_destroyed"
		var repeated:=func(_w,_id,serial,cycle):
			if not arrivals.has(serial) or arrivals[serial].policy!=FlightPolicy.Completion.REPEAT or int(repeat_count.get(serial,0))+1!=cycle:errors.append("invalid repeat identity")
			repeat_count[serial]=cycle
		d.enemy_entered.connect(arrived);d.enemy_defeated.connect(kill);d.authored_enemy_exited.connect(depart);d.authored_enemy_withdrew.connect(withdraw);d.authored_panel_removed.connect(panel);d.enemy_flight_repeated.connect(repeated)
		var observation:=attach_hazard_observation(scene)
		var crowd:=PressureObserver.new()
		var result:=flight(scene,"threat",0,18,crowd.sample)
		if not result.has("clear"):
			printerr("CYCLE PROBE incomplete flight result");quit(1);return
		for actor in d.live_enemies:
			if actor.serial not in outcomes:outcomes[actor.serial]="live"
		for serial in arrivals:
			if serial not in outcomes:errors.append("unclassified source "+str(serial))
			elif result.clear and outcomes[serial]=="live":errors.append("clear with live actor "+str(serial))
		if not result.error.is_empty():errors.append(result.error)
		var census:={}
		for disposition in outcomes.values():census[disposition]=int(census.get(disposition,0))+1
		var planned_errors:=d.class_plan_events().filter(func(e):return e.reason in [&"unconfirmed_commit",&"invalid_actor_or_clock",&"not_visible",&"source_fact_mismatch"])
		planned_errors.append_array(d.support_plan_events().filter(func(e):return e.reason in [&"unconfirmed_commit",&"invalid_actor_or_clock",&"not_visible",&"source_fact_mismatch"]))
		if not planned_errors.is_empty():errors.append("unconfirmed plan "+JSON.stringify(planned_errors))
		print("CYCLE PROBE "+JSON.stringify({"mode":mode,"route":route,"packet":spec.row.wave,"seed":seed_number,"rank":rank,"primary":primary,"source":spec.signature,"revision":20,
			"seconds":result.seconds,"clear":result.clear,"alive":result.alive,"unfinished":result.unfinished,"bolts":result.bolt_commits,"hits":result.unshielded_contacts,"shields":result.shields_spent,
			"arrivals":arrivals.size(),"dispositions":census,"repeats":repeat_count,"models":models.keys(),"errors":errors,"reaction":result.reaction,"hazards":observation,"certificate":certificate,"pressure_allowance":d.cycle_pressure_allowance,"crowd":crowd.report()}))
		if not errors.is_empty():failures+=1
		selected+=1
		d.enemy_entered.disconnect(arrived);d.enemy_defeated.disconnect(kill);d.authored_enemy_exited.disconnect(depart);d.authored_enemy_withdrew.disconnect(withdraw);d.authored_panel_removed.disconnect(panel);d.enemy_flight_repeated.disconnect(repeated)
		await close_scene(scene)
	check(lab.profile==before and live.profile==live_before and not FileAccess.file_exists(lab.save_path),"No banking")
	lab.free()
	check(selected==(5 if requested.is_empty() else 1),"Every selected mode observed")
	print("CYCLE PROBE SUMMARY route=",route," count=",selected," failures=",failures)
	quit(int(failures>0))
