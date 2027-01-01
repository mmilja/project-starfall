extends "l22_sector_entry_matrix.gd"
## Natural terminal audit: actual approach, phase/exposure, physical attacks,
## destroyed-part recovery and intact salvage. No injected state.
const COHORTS:=[
	{"mode":"Normal","route":"dead_colony","root":2002,"primary":"pulse_cannon","policy":"ordinary"},
	{"mode":"Normal","route":"crimson_nebula","root":2003,"primary":"plasma_spreader","policy":"ordinary"},
	{"mode":"Normal","route":"crimson_nebula","root":2003,"primary":"plasma_spreader","policy":"recovery_focus"},
	{"mode":"Normal","route":"event_horizon","root":2005,"primary":"pulse_cannon","policy":"ordinary"},
	{"mode":"Bullet Hell","route":"event_horizon","root":2005,"primary":"pulse_cannon","policy":"ordinary"},
	{"mode":"Normal","route":"final_armada","root":2006,"primary":"pulse_cannon","policy":"ordinary"},
	{"mode":"Normal","route":"dead_colony","root":2002,"primary":"pulse_cannon","policy":"recovery_focus"},
	{"mode":"Normal","route":"event_horizon","root":2005,"primary":"pulse_cannon","policy":"hold_boss_primary"},
]
var active_policy:="ordinary"
var recovery_requests:={}
func point(p:Vector2)->Array:return [p.x,p.y]
func curve_safe_target(scene:Sortie,desired:float)->float:
	var target:=desired
	if active_policy=="recovery_focus" and scene._terminal!=null:
		for p in scene._range._pickups:
			if p.provenance!=&"terminal_part_destroyed" or p.position.y<scene._ship.position.y-210.0 or p.position.y>scene._ship.position.y+26.0:continue
			var key:=String(p.origin_id)
			if not recovery_requests.has(key):recovery_requests[key]={"source":key,"count":0,"first_step":scene.run._core_step,"last_step":scene.run._core_step,"example":{"position":point(p.position),"ship":point(scene._ship.position),"reference":desired}}
			recovery_requests[key].count+=1;recovery_requests[key].last_step=scene.run._core_step;target=p.position.x;break
	return super.curve_safe_target(scene,target)
func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	var arg:=option("--cohort","")
	if not Scope.editor_requested() or not ReactionBuffer.new(18).check_contract() or not arg.is_valid_int() or int(arg)<0 or int(arg)>=COHORTS.size():quit(1);return
	var c:Dictionary=COHORTS[int(arg)];active_policy=c.policy
	var rank:int=Carry.NORMAL_BASE[NormalSession.CHAIN.find(c.route)]
	var seed:=ELab.attempt_seed(c.mode,c.root)
	var lab:=Lab.fresh();lab.set_meta("starfall_rc3_lab_strategy",true)
	var before:Dictionary=lab.profile.duplicate(true);var live:=root.get_node("LocalProfile");var live_before:Dictionary=live.profile.duplicate(true)
	var fit:={"primary":c.primary,"secondary":"missile_burst","utility":"standard_shield","secondary_path":"Stock","utility_path":"Stock"}
	var scene:=Lab.mount_current(lab,c.mode,c.route,rank,use_fit(lab,fit)) as Sortie
	if scene==null:quit(1);return
	scene._lab_pressure_revision=20;scene._normal_campaign._diagnostic_seed=seed
	root.add_child(scene);await quiet(scene)
	var d:=scene._waves;var manifest:=scene.private_strategy_manifest()
	if not manifest.get("ok",false) or manifest.seed!=seed or manifest.base.get("pressure_revision",0)!=20 or scene.run.primary_tier!=rank or not scene.is_private_lab() or not d.validation_errors.is_empty():quit(1);return
	var cert:=d.certify_cyclic_lab_route(lab)
	if not cert.ok:printerr("Natural terminal certificate unavailable");quit(1);return
	var certified:Array=cert.certified.keys();certified.sort()
	var entry:={};var damage:Array[Dictionary]=[];var launches:Array[Dictionary]=[];var curves:Array[Dictionary]=[];var contacts:Array[Dictionary]=[];var pickups:Array[Dictionary]=[];var traces:Array[Dictionary]=[];var transitions:Array[Dictionary]=[];var observed:={};var last_hp:=[];var last_open:=[];var recovery_count:=[0]
	var phase_ticks:={};var phase_keys:Array[String]=[];var rails:={};var boss_node:Array[Node]=[];var exposure_ticks:={};var recorded_errors:Array[String]=[]
	var on_part:=func(part:int,destroyed:bool):
		var boss:=scene._terminal
		damage.append({"step":scene.run._core_step,"part":part,"before":last_hp[part],"after":boss.hp[part],"destroyed":destroyed,"center":point(scene.to_local(boss.to_global(boss.target_center(part)))),"rank":scene.run.primary_tier,"exposed_after":boss.exposed(part)})
		last_hp[part]=boss.hp[part]
	var on_curve:=func(v):
		var source=v.threat_source
		if source==null:recorded_errors.append("Missing actual curve source");return
		curves.append({"step":scene.run._core_step,"source":String(source.authored_id),"kind":int(source.kind),"serial":source.instance_serial,"at":source.committed_at,"anchor":point(source.launch_anchor),"origin":point(v.position_at(0.0)),"valid":source.is_valid()})
	var on_bolt:=func(b):
		if scene._terminal==null:return
		var source=b.threat_source
		launches.append({"step":scene.run._core_step,"serial":b.serial,"curve":b.curve!=null,"source":String(source.authored_id) if source!=null else "","source_kind":int(source.kind) if source!=null else -1,"source_valid":source!=null and source.is_valid(),"position":point(b.position),"anchor":point(source.launch_anchor) if source!=null else [],"at":source.committed_at if source!=null else -1.0})
	var on_hit:=func(e):
		if scene._terminal!=null:contacts.append(e.duplicate())
	var on_pickup:=func(kind:int,b:Dictionary,a:Dictionary):
		if scene._terminal!=null:pickups.append({"step":scene.run._core_step,"kind":kind,"before":b.duplicate(),"after":a.duplicate()})
	scene.hostile_bolt_committed.connect(on_bolt);scene.run.core_damage_accepted.connect(on_hit);scene.run.pickup_applied.connect(on_pickup)
	var sample:=func(s:Sortie,tick:int):
		var boss:=s._terminal
		if boss==null:return
		if entry.is_empty():
			entry.merge({"scene":boss.scene_file_path,"step":s.run._core_step,"time":s.run.elapsed_time,"rank":s.run.primary_tier,"hp":boss.hp.duplicate(),"cap":s.run.primary_tier_cap,"expected_centi":s._manifest_recovery.terminal_expected_rank_centi(),"recovery":s._terminal_recovery!=null,"loot_seed":str(seed.loot),"resources":s.run.pickup_values(),"salvage_ids":boss.salvage_ids(),"firing_rate":boss.firing_rate_multiplier,"firing_interval_scale":boss.firing_interval_scale})
			last_hp.assign(boss.hp)
			boss_node.append(boss);boss.actual_part_damage.connect(on_part);boss.curve_launched.connect(on_curve)
			for key in ["phase","beat","cycle"]:
				if boss.get_property_list().any(func(p):return p.name==key):phase_keys.append(key)
		var opened:=[]
		for i in boss.hp.size():
			if boss.exposed(i):opened.append(i)
		if opened!=last_open or transitions.is_empty():transitions.append({"step":s.run._core_step,"open":opened.duplicate()});last_open.assign(opened)
		if tick>=0:
			var parts:=[]
			for key in phase_keys:parts.append("%s=%s"%[key,str(boss.get(key))])
			var phase:=",".join(parts) if not parts.is_empty() else "unlabelled"
			phase_ticks[phase]=int(phase_ticks.get(phase,0))+1
			for i in opened:exposure_ticks[i]=int(exposure_ticks.get(i,0))+1
			var rail:=boss.active_pressure_rail()
			if rail!=null:
				var key:="%d"%boss.pressure_rail_serial()
				if not rails.has(key):rails[key]={"serial":boss.pressure_rail_serial(),"left":rail.left,"right":rail.right,"ticks":0,"overlap_ticks":0}
				rails[key].ticks+=1;rails[key].overlap_ticks+=int(minf(s._previous_ship_position.x,s._ship.position.x)-12.0<=rail.right and maxf(s._previous_ship_position.x,s._ship.position.x)+12.0>=rail.left)
		if s._terminal_recovery!=null:
			var trace:=s._terminal_recovery.trace
			while recovery_count[0]<trace.size():
				var r:Dictionary=trace[recovery_count[0]].duplicate();r.step=s.run._core_step;r.rank=s.run.primary_tier
				if r.has("source_position"):r.source_position=point(r.source_position)
				traces.append(r);recovery_count[0]+=1
		for pickup in s._range._pickups:
			if pickup.provenance!=&"terminal_part_destroyed":continue
			var key:=String(pickup.origin_id)
			if not observed.has(key):observed[key]={"source":key,"birth":point(pickup.birth_position),"first_step":s.run._core_step,"physical":pickup.physical,"kind":pickup.kind,"birth_time":pickup.birth_time,"last_step":s.run._core_step}
			else:observed[key].last_step=s.run._core_step
	roster_geometry_aim=true;hold_boss_primary=active_policy=="hold_boss_primary"
	var row:=play_row(scene,true,rank,"n04_priority",1200*60,false,false,false,true,&"",sample,&"", &"", &"",18)
	sample.call(scene,-1)
	var terminal:=scene._terminal;var ending:={}
	if terminal!=null:ending={"hp":terminal.hp.duplicate(),"outcome":int(terminal.outcome),"survivors":Array(terminal.survivors),"offered_salvage":Array(terminal._offered_salvage),"confirmed_id":String(terminal.confirmed_id),"recovery_remaining":scene._range.has_adaptive_offer(),"rank":scene.run.primary_tier,"resources":scene.run.pickup_values(),"pending":scene.run.pending_unlocks.keys()}
	var status:="clear" if row.clear else ("censored" if row.alive else "defeat")
	check(not scene._victory_saved and lab.profile==before and live.profile==live_before and not FileAccess.file_exists(lab.save_path),"Nonbanking natural boss evidence")
	check(recorded_errors.is_empty() and d.validation_errors.is_empty(),"Actual physical source observations")
	row.merge({"cohort":int(arg),"policy":active_policy,"mode":c.mode,"root":c.root,"fit":fit,"source_signature":manifest.source_signature,"pressure_revision":20,"certificate_hash":JSON.stringify(cert).sha256_text(),"certified":certified,"stage":status,"entry":entry,"ending":ending,"part_damage":damage,"boss_launches":launches,"boss_curves":curves,"boss_contacts":contacts,"boss_pickups":pickups,"recovery_trace":traces,"physical_recovery":observed.values(),"exposure_changes":transitions,"phase_ticks":phase_ticks,"exposure_ticks":exposure_ticks,"pressure_rails":rails.values(),"recovery_requests":recovery_requests,"gate_events":d.equipment_demo_events(),"failures":failures},true)
	if terminal!=null:terminal.actual_part_damage.disconnect(on_part);terminal.curve_launched.disconnect(on_curve)
	scene.hostile_bolt_committed.disconnect(on_bolt);scene.run.core_damage_accepted.disconnect(on_hit);scene.run.pickup_applied.disconnect(on_pickup)
	print("TERMINAL_ROW "+JSON.stringify(row));await close_scene(scene);lab.free()
	print("TERMINAL_COMPLETE cohort=%s rows=1 failures=%d"%[arg,failures]);quit(int(failures>0))
