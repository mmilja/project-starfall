extends "l22_sector_entry_matrix.gd"
## Optional actual route-prefix resource witness. No synthetic pickups, kills,
## rank credit or state resets. Existing movement/primary decisions and a separate
## paid-secondary decision stream both retain the same 18-tick latency.
const COHORTS:=[
	{"route":"orbital_defense","mode":"Normal","root":1501,"secondary":"missile_burst","secondary_path":"B","utility":"standard_shield","utility_path":"Stock"},
	{"route":"orbital_defense","mode":"Normal","root":1501,"secondary":"missile_burst","secondary_path":"B","utility":"standard_shield","utility_path":"B"},
	{"route":"orbital_defense","mode":"Normal","root":1501,"secondary":"interceptor_pod","secondary_path":"B","utility":"warden_shield_core","utility_path":"B"},
	{"route":"dead_colony","mode":"Bullet Hell","root":1502,"secondary":"rail_capacitor","secondary_path":"B","utility":"quick_charge_cell","utility_path":"B"},
]
const OBSERVATION_SECONDS:=1200

func ranked_snapshot(scene:Sortie)->Dictionary:
	var secondary_consumed:Array=scene._ledger._consumed.keys();secondary_consumed.sort()
	var utility_accepted:Array=scene._utility._accepted.keys();utility_accepted.sort()
	return {"secondary_rank":scene._ledger.rank(),"secondary_consumed":secondary_consumed,"utility_rank":scene._utility.rank,"utility_accepted":utility_accepted}

func resource_changed(a:Dictionary,b:Dictionary)->bool:
	return a.primary!=b.primary or a.shield!=b.shield or a.missiles!=b.missiles

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	if not Scope.editor_requested() or not ReactionBuffer.new(18).check_contract():quit(1);return
	var arg:=option("--cohort","")
	if not arg.is_valid_int() or int(arg)<0 or int(arg)>=COHORTS.size():quit(1);return
	var c:Dictionary=COHORTS[int(arg)];var rank:int=Carry.NORMAL_BASE[NormalSession.CHAIN.find(c.route)]
	var seed:=ELab.attempt_seed(c.mode,c.root)
	var lab:=Lab.fresh();lab.set_meta("starfall_rc3_lab_strategy",true)
	var before:Dictionary=lab.profile.duplicate(true);var live:=root.get_node("LocalProfile");var live_before:Dictionary=live.profile.duplicate(true)
	var item:={"primary":"pulse_cannon","secondary":c.secondary,"utility":c.utility,"secondary_path":c.secondary_path,"utility_path":c.utility_path}
	var scene:=Lab.mount_current(lab,c.mode,c.route,rank,use_fit(lab,item)) as Sortie
	if scene==null:check(false,"Actual selected resource fixture mount");quit(1);return
	scene._lab_pressure_revision=20;scene._normal_campaign._diagnostic_seed=seed
	root.add_child(scene);await quiet(scene)
	var d:=scene._waves;var manifest:=scene.private_strategy_manifest()
	if not manifest.get("ok",false) or manifest.seed!=seed or manifest.base.get("pressure_revision",0)!=20 or scene.run.primary_tier!=rank or not scene.is_private_lab() or not d.validation_errors.is_empty() or scene._ledger==null:
		check(false,"Exact resource route, fit and ledger admission");await close_scene(scene);quit(1);return
	var cert:=d.certify_cyclic_lab_route(lab)
	if not cert.ok:printerr("Resource route certificate unavailable: "+str(cert.get("failures",{})));await close_scene(scene);quit(1);return
	var certified:Array=cert.certified.keys();certified.sort()
	var unchanged:Array=cert.unchanged.duplicate();unchanged.sort()
	var initial:Dictionary=scene.run.pickup_values();var caps:={"primary":scene.run.primary_tier_cap,"shield":scene.run.passive_shield_cap,"missiles":scene.run.missile_capacity}
	check(initial.primary==rank and initial.shield==0 and initial.missiles==caps.missiles,"Actual entry values, no injected shield or ammo")
	var last:=[initial.duplicate()];var transitions:Array[Dictionary]=[];var pickups:Array[Dictionary]=[];var contacts:Array[Dictionary]=[];var facts:Array[Dictionary]=[];var issued:Array[Dictionary]=[]
	var first_rank:=ranked_snapshot(scene);var last_rank:=[first_rank];var ranks:Array[Dictionary]=[]
	var rules:={"secondary":scene._ledger._rules.duplicate(true),"utility_waves":scene._utility._wave_proofs.duplicate(),"utility_priority":scene._utility._priority_proofs.duplicate()}
	check(first_rank.secondary_rank==1 and first_rank.utility_rank==1 and first_rank.secondary_consumed.is_empty() and first_rank.utility_accepted.is_empty(),"No precredited module progression")
	var on_change:=func():
		var state:Dictionary=scene.run.pickup_values()
		if resource_changed(last[0],state):transitions.append({"step":scene.run._core_step,"before":last[0],"after":state.duplicate()})
		last[0]=state
	var on_pickup:=func(kind:int,b:Dictionary,a:Dictionary):
		pickups.append({"step":scene.run._core_step,"kind":kind,"before":b.duplicate(),"after":a.duplicate()})
	var on_contact:=func(event:Dictionary):contacts.append(event.duplicate())
	var on_clear:=func(index:int):facts.append({"step":scene.run._core_step,"kind":"clear","wave":String(d._encounter.waves[index].id),"source":""})
	var on_priority:=func(wave:StringName,source:StringName,early:bool):
		if early:facts.append({"step":scene.run._core_step,"kind":"priority","wave":String(wave),"source":String(source)})
	# Secondary priority is any authored defeat of the designated actor;
	# utility priority is specifically before-first-attack. Observe both.
	var on_defeat:=func(index:int,source:StringName,_pos:Vector2):facts.append({"step":scene.run._core_step,"kind":"defeat","wave":String(d._encounter.waves[index].id),"source":String(source)})
	scene.run.loadout_changed.connect(on_change);scene.run.pickup_applied.connect(on_pickup);scene.run.core_damage_accepted.connect(on_contact)
	d.wave_cleared.connect(on_clear);d.priority_defeated.connect(on_priority);d.authored_enemy_defeated.connect(on_defeat)
	var secondary_fifo:=ReactionBuffer.new(18);var last_decision:=[-180]
	var observe:=func(s:Sortie,tick:int):
		var current:=ranked_snapshot(s)
		if current!=last_rank[0]:ranks.append({"step":s.run._core_step,"state":current});last_rank[0]=current
		var eligible:=false
		if s.run.missile_charges>0 and tick-last_decision[0]>=180:
			if s._secondary=="interceptor_pod":eligible=s._bolts.any(func(b):return b.shieldable and b.position.distance_to(s._ship.position)<145.0)
			else:eligible=s._waves.live_enemies.any(func(e):return s._waves.can_damage(e) and e.visibility>=1.0 and e.position.y>=0.0 and e.position.y<s._ship.position.y and absf(e.position.x-s._ship.position.x)<90.0)
		if eligible:last_decision[0]=tick
		var command:Dictionary=secondary_fifo.step(tick,s._ship.position.x,false,eligible)
		if not command.is_empty() and command.secondary:
			issued.append({"decided":command.decided,"applied":tick,"step":s.run._core_step,"ammo_before":s.run.missile_charges})
			emit_secondary(s)
	roster_geometry_aim=true
	var row:=play_row(scene,true,rank,"n04_priority",OBSERVATION_SECONDS*60,false,false,true,true,&"",observe,&"",&"",&"",18)
	var ending_rank:=ranked_snapshot(scene)
	if ending_rank!=last_rank[0]:ranks.append({"step":scene.run._core_step,"state":ending_rank})
	var final:Dictionary=scene.run.pickup_values()
	scene.run.loadout_changed.disconnect(on_change);scene.run.pickup_applied.disconnect(on_pickup);scene.run.core_damage_accepted.disconnect(on_contact);d.wave_cleared.disconnect(on_clear);d.priority_defeated.disconnect(on_priority);d.authored_enemy_defeated.disconnect(on_defeat)
	var status:="boss_entry" if scene._terminal!=null and scene.run.is_alive() else ("censored" if scene.run.is_alive() else "defeat")
	check(status!="boss_entry" or scene._terminal.outcome==Terminal.Outcome.FIGHTING,"Preboss observation never claims victory")
	check(not scene._victory_saved and lab.profile==before and live.profile==live_before and not FileAccess.file_exists(lab.save_path),"Nonbanking resource evidence")
	check(not resource_changed(last[0],final) and contacts.size()==row.hits and contacts.filter(func(e):return e.absorbed).size()==row.shields_spent,"Exact physical event count and final observed resources")
	row.merge({"cohort":int(arg),"mode":c.mode,"root":c.root,"fit":item,"source_signature":manifest.source_signature,"pressure_revision":20,"certificate_hash":JSON.stringify(cert).sha256_text(),"certified":certified,"unchanged":unchanged,"outcome":status,"observation_seconds":OBSERVATION_SECONDS,"initial":initial,"final":final,"caps":caps,"resource_changes":transitions,"pickup_receipts":pickups,"contact_receipts":contacts,"secondary_commands":issued,"secondary_reaction":secondary_fifo.evidence(),"initial_ranks":first_rank,"final_ranks":ending_rank,"rank_changes":ranks,"proof_rules":rules,"proof_facts":facts,"budget_events":d.budget.events()},true)
	print("ROUTE_RESOURCE_ROW "+JSON.stringify(row))
	await close_scene(scene);lab.free()
	print("ROUTE_RESOURCE_COMPLETE cohort=%s rows=1 failures=%d"%[arg,failures]);quit(int(failures>0))
