extends SceneTree
const Director := preload("res://combat/wave_director.gd")
const Catalog := preload("res://combat/encounters/encounter_catalog.gd")
const Factory := preload("res://combat/strategy/support_role_plan.gd")
const Seed := preload("res://combat/core_attempt_seed.gd")
const Dynamic := preload("res://combat/pressure/rc2_dynamic_library.gd")
var failures:=0
func check(ok:bool,label:String)->void:
	if not ok:failures+=1;printerr(label)

func case_source(name:String)->CombatEncounter:
	if name=="relay":
		var base:=load("res://combat/encounters/opening_waves.tres") as CombatEncounter
		var copy:=base.duplicate(false) as CombatEncounter
		copy.waves=[base.waves.filter(func(w):return w.id==&"relay_formation")[0]]
		copy.requires_terminal=false
		return copy
	if name=="hive_dynamic":
		var enc:=CombatEncounter.new();enc.id=&"hive_dynamic_fixture"
		enc.waves.append(Dynamic.add_packet(enc,"s05_hive","hive_assembly","base",false))
		return enc
	if name=="lens":
		var enc:=CombatEncounter.new();enc.id=&"lens_fixture"
		enc.waves.append(Dynamic.add_packet(enc,"s05_lens","lens_escort","base",false))
		return enc
	return load("res://combat/encounters/"+name+"_fixture.tres") as CombatEncounter

func facts(d:Director)->Dictionary:
	var actors:Array=[]
	for a in d.live_enemies:
		actors.append([a.spawn.id,a.health,a.spent,a.position,a.plate_normal,a.opening_index,a.withdraw_at])
	var mines:Array=[]
	for mine in d.mines:
		mines.append([mine.spawn.id,mine.origin,mine.active,mine.active_at,mine.ends_at])
	var activations:Array=[]
	for id in d.activations:
		var s=d.activations[id]
		activations.append([id,s.resolved,s.committed])
	var tethers:Array=[]
	for state in d.belt.tethers+d.belt.releases:
		tethers.append([state.event.id,state.resolved,state.committed])
	var pending:Array=[]
	for id in d.pending_pairs:pending.append([id,d.pending_pairs[id].size()])
	return {"actors":actors,"mines":mines,"activations":activations,"belt":tethers,"pending":pending}

func run_case(source:CombatEncounter,selected:Array,planned:bool,kill:StringName,kill_at:float)->Dictionary:
	var d:=Director.new(source)
	var traces:Array=[]
	var emitted:Array=[]
	var kills:=[0]
	var injured:=[false]
	var seen_ids:={}
	var withdrawal:={}
	var tether_contact_ticks:=0
	var seed:=Seed.derive("%032x"%5201,Seed.NORMAL)
	check(d.validation_errors.is_empty(),"Fixture valid "+String(source.id))
	d.reset()
	d.physical_equipment_recovery=true
	if planned:
		check(not d.install_support_role_plans(source.id,seed,{source.waves[0].id:[&"missing_actor"]}),"Unknown support slot refused")
		check(d.install_support_role_plans(source.id,seed,{source.waves[0].id:selected}),"Actual support plan install "+String(source.id))
		check(not d.install_support_role_plans(source.id,seed,{source.waves[0].id:selected}),"Duplicate support install refused")
	d.controller_resolved.connect(func(id,attack,committed,at):emitted.append(["controller",id,attack,committed,at]))
	d.curve_launched.connect(func(c):emitted.append(["curve",c.position_at(0),c.launched_at,c.threat_source.authored_id]))
	d.linked_fired.connect(func(id,at,t):emitted.append(["linked",id,at,t]))
	d.belt.resolved.connect(func(id,committed,at):emitted.append(["belt",id,committed,at]))
	d.pickup_spawned.connect(func(kind,at):emitted.append(["pickup",kind,at]))
	d.recovery_capsule_spawned.connect(func(id,_name,at,proof):emitted.append(["capsule",id,at,proof]))
	d.authored_enemy_defeated.connect(func(_w,id,_pos):emitted.append(["death",id]))
	for tick in range(1,481):
		var time:=tick/60.0
		d.advance(time)
		for a in d.live_enemies:
			seen_ids[a.spawn.id]=true
			if a.withdrawing():withdrawal[a.spawn.id]=true
		if source.id==&"mender_fixture" and not injured[0]:
			for actor in d.live_enemies:
				if actor.spawn.id==&"escort" and d.can_damage(actor):
					d.damage(actor,5);injured[0]=true
		if not kill.is_empty() and time>=kill_at and kills[0]==0:
			for actor in d.live_enemies.duplicate():
				if actor.spawn.id==kill and d.can_damage(actor):
					d.damage(actor,actor.health);kills[0]=1;break
		d.resolve_controllers()
		d.resolve_belt()
		if not d.belt.contact_sources(Vector2(360,864),Vector2(360,864),time-1.0/60.0,time,12.0).is_empty():tether_contact_ticks+=1
		d.resolve_specials()
		d.resolve_groups()
		traces.append(facts(d))
	var records:=d.support_plan_events()
	var commits:=records.filter(func(e):return e.has("source_kind"))
	for c in commits:check(c.is_read_only() and c.recipients.is_read_only() and c.fact.is_read_only(),"Immutable actual support evidence")
	var invalid:=records.filter(func(e):return e.reason in [&"unconfirmed_commit",&"invalid_actor_or_clock",&"not_visible",&"source_fact_mismatch"])
	if not invalid.is_empty():print("S05 invalid ",source.id," ",JSON.stringify(invalid))
	check(invalid.is_empty(),"No missed valid owned support effect "+String(source.id))
	var result:={"trace":JSON.stringify(traces).sha256_text(),"emitted":emitted,"commits":commits,"kills":kills[0],"seen":seen_ids,"withdrawal":withdrawal,"tether_contact_ticks":tether_contact_ticks}
	if d._support_role_plans!=null:d._support_role_plans.close()
	for sig in [d.controller_resolved,d.curve_launched,d.linked_fired,d.belt.resolved,d.pickup_spawned,d.recovery_capsule_spawned,d.authored_enemy_defeated]:
		for connection in sig.get_connections():sig.disconnect(connection.callable)
	return result

func _initialize()->void:
	var cases:=[
		["relay",[&"relay_carrier"],&"relay_carrier",3.7],
		["mender",[&"mender"],&"mender",1.3],
		["mine_layer",[&"mine_layer"],&"mine_layer",1.3],
		["rail_tender",[&"rail_tender"],&"rail_tender",1.7],
		["drift_pylon",[&"drift_pylon"],&"drift_pylon",1.7],
		["guarded_approach",[&"screen"],&"screen",1.7],
		["courier_call",[&"signal_runner"],&"signal_runner",2.2],
		["grappler",[&"grappler_body"],&"grappler_body",3.2],
		["salvage_barge",[&"salvage_barge"],&"salvage_barge",2.2],
		["conductor",[&"queen",&"west",&"east"],&"queen",1.45],
		["hive_dynamic",[&"s05_hive_leader",&"s05_hive_left",&"s05_hive_right"],&"s05_hive_leader",2.8],
		["lens",[&"s05_lens_lens0"],&"s05_lens_lens0",2.3],
	]
	var alive_commits:=0
	var before_pairs:=0
	var after_pairs:=0
	var total:=0
	for entry in cases:
		var source:=case_source(entry[0])
		check(source!=null,"Known source")
		if source==null:continue
		for kill_mode in ["alive","before","after"]:
			var actor:StringName=&"" if kill_mode=="alive" else entry[2]
			var t:float=.15 if kill_mode=="before" else entry[3]
			var base:=run_case(source,entry[1],false,actor,t)
			var planned:=run_case(source,entry[1],true,actor,t)
			check(base.trace==planned.trace and base.emitted==planned.emitted and base.kills==planned.kills and base.seen==planned.seen and base.withdrawal==planned.withdrawal and base.tether_contact_ticks==planned.tether_contact_ticks,"Actual existing role effect/geometry/reserve and drop parity "+str([entry[0],kill_mode]))
			check(base.commits.is_empty(),"No planner in ordinary existing source")
			if kill_mode=="alive":
				check(not planned.commits.is_empty(),"Actual support commitment "+entry[0])
				alive_commits+=planned.commits.size()
				if entry[0]=="mender":
					var f:Dictionary=planned.commits[0].fact
					check(f.before==5 and f.after==7 and f.after-f.before==f.bound and f.after<=f.max_health,"Actual bounded repair 5→7")
				if entry[0]=="courier_call":
					check(planned.commits[0].fact.reserved_count==2 and planned.seen.has(&"port") and planned.seen.has(&"starboard"),"Actual reserved pair released")
				if entry[0]=="mine_layer":
					check(planned.commits[0].fact.ends_at>planned.commits[0].fact.active_at,"Actual finite physical mine")
				if entry[0]=="guarded_approach":
					check(planned.commits[0].fact.normal==Vector2.ZERO,"Actual guard opening")
			elif kill_mode=="before":
				check(planned.kills==1 and planned.commits.is_empty(),"Precommit destruction prevents plan effects "+entry[0])
				before_pairs+=1
			else:
				check(planned.kills==1 and not planned.commits.is_empty(),"Postcommit destruction preserves accepted records "+entry[0])
				after_pairs+=1
				if entry[0]=="grappler":check(planned.tether_contact_ticks>0,"Committed real tether tail survives lethal owner")
				if entry[0]=="salvage_barge":check(planned.seen.has(&"port_pod") and not planned.seen.has(&"starboard_pod"),"Committed real pod enters; later pod canceled")
				if entry[0]=="hive_dynamic":check(planned.withdrawal.size()>0,"Remaining actual finite formation withdraws after coordinator defeat")
				if entry[0]=="relay":check(planned.emitted.filter(func(e):return e[0]=="capsule").size()==1,"Actual existing recovery capsule once on owner death")
			print("S05 case=",entry[0]," path=",kill_mode," commits=",planned.commits.size()," actual_events=",planned.emitted.size()," kills=",planned.kills)
			total+=1
	var missing_pairs:=0
	for entry in [["mender",[&"mender"],&"escort"],["conductor",[&"queen",&"west",&"east"],&"west"]]:
		var source:=case_source(entry[0])
		var base:=run_case(source,entry[1],false,entry[2],.15)
		var planned:=run_case(source,entry[1],true,entry[2],.15)
		check(base.trace==planned.trace and base.emitted==planned.emitted and planned.kills==1,"Actual missing-member parity "+entry[0])
		if entry[0]=="mender":check(planned.commits.is_empty(),"No repair of absent target")
		else:
			check(planned.commits.size()==2 and planned.commits.all(func(c):return c.fact.emitter==&"east"),"Missing west member does not suppress later actual east slot")
		missing_pairs+=1
	print("S05 actual support cases=%d alive_commits=%d before=%d after=%d missing=%d failures=%d"%[total,alive_commits,before_pairs,after_pairs,missing_pairs,failures])
	quit(int(failures>0))
