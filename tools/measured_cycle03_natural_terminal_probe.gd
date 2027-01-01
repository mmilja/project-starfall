extends "l22_sector_entry_matrix.gd"
## Actual certified full Lab sortie with natural approach, component damage,
## physical recovery and terminal settlement. No HP/rank/reward injection.
const Loot:=preload("res://combat/terminal_recovery.gd")
const COHORTS:=[
	{"mode":"Normal","route":"orbital_defense","root":1701,"primary":"pulse_cannon","style":"n04_priority"},
	{"mode":"Normal","route":"orbital_defense","root":1701,"primary":"pulse_cannon","style":"careful"},
	{"mode":"Normal","route":"the_hive","root":1702,"primary":"pulse_cannon","style":"n04_priority"},
	{"mode":"Expert","route":"orbital_defense","root":1703,"primary":"crossline_cannon","style":"n04_priority"},
]
func point(p:Vector2)->Array:return [p.x,p.y]
func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	var arg:=option("--cohort","")
	if not Scope.editor_requested() or not ReactionBuffer.new(18).check_contract() or not arg.is_valid_int() or int(arg)<0 or int(arg)>=COHORTS.size():quit(1);return
	var c:Dictionary=COHORTS[int(arg)];var index:=NormalSession.CHAIN.find(c.route)
	if index<0:quit(1);return
	var rank:int=(Carry.EXPERT_BASE if c.mode=="Expert" else Carry.NORMAL_BASE)[index]
	var seed:=ELab.attempt_seed(c.mode,c.root)
	var lab:=Lab.fresh();lab.set_meta("starfall_rc3_lab_strategy",true)
	var before:Dictionary=lab.profile.duplicate(true);var live:=root.get_node("LocalProfile");var live_before:Dictionary=live.profile.duplicate(true)
	var fit:={"primary":c.primary,"secondary":"missile_burst","utility":"standard_shield","secondary_path":"Stock","utility_path":"Stock"}
	var scene:=Lab.mount_current(lab,c.mode,c.route,rank,use_fit(lab,fit)) as Sortie
	if scene==null:quit(1);return
	scene._lab_pressure_revision=20
	if scene._normal_campaign!=null:scene._normal_campaign._diagnostic_seed=seed
	else:scene._expert_foundation._diagnostic_seed=seed
	root.add_child(scene);await quiet(scene)
	var d:=scene._waves;var manifest:=scene.private_strategy_manifest()
	if not manifest.get("ok",false) or manifest.seed!=seed or manifest.base.get("pressure_revision",0)!=20 or scene.run.primary_tier!=rank or not scene.is_private_lab() or not d.validation_errors.is_empty():quit(1);return
	var cert:=d.certify_cyclic_lab_route(lab)
	if not cert.ok:printerr("Natural terminal certificate unavailable: "+str(cert.get("failures",{})));quit(1);return
	var certified:Array=cert.certified.keys();certified.sort()
	var entry:={};var damage:Array[Dictionary]=[];var launches:Array[Dictionary]=[];var contacts:Array[Dictionary]=[];var pickups:Array[Dictionary]=[];var traces:Array[Dictionary]=[];var transitions:Array[Dictionary]=[];var observed:={};var last_hp:=[];var last_open:=[];var recovery_count:=[0]
	var on_bolt:=func(b):
		if scene._terminal==null:return
		var source=b.threat_source
		launches.append({"step":scene.run._core_step,"serial":b.serial,"curve":b.curve!=null,"source":String(source.authored_id) if source!=null else "","source_kind":int(source.kind) if source!=null else -1,"source_valid":source!=null and source.is_valid(),"position":point(b.position),"anchor":point(source.launch_anchor) if source!=null else [],"at":source.committed_at if source!=null else -1.0})
	var on_hit:=func(e):
		if scene._terminal!=null:contacts.append(e.duplicate())
	var on_pickup:=func(kind:int,b:Dictionary,a:Dictionary):
		if scene._terminal!=null:pickups.append({"step":scene.run._core_step,"kind":kind,"before":b.duplicate(),"after":a.duplicate()})
	scene.hostile_bolt_committed.connect(on_bolt);scene.run.core_damage_accepted.connect(on_hit);scene.run.pickup_applied.connect(on_pickup)
	var sample:=func(s:Sortie,_tick:int):
		var boss:=s._terminal
		if boss==null:return
		if entry.is_empty():
			entry.merge({"scene":boss.scene_file_path,"step":s.run._core_step,"time":s.run.elapsed_time,"rank":s.run.primary_tier,"hp":boss.hp.duplicate(),"cap":s.run.primary_tier_cap,"expected_centi":s._manifest_recovery.terminal_expected_rank_centi(),"recovery":s._terminal_recovery!=null,"loot_seed":str(seed.loot)})
			last_hp.assign(boss.hp)
			boss.actual_part_damage.connect(func(part:int,destroyed:bool):
				damage.append({"step":s.run._core_step,"part":part,"before":last_hp[part],"after":boss.hp[part],"destroyed":destroyed,"center":point(s.to_local(boss.to_global(boss.target_center(part)))),"rank":s.run.primary_tier,"exposed":boss.exposed(part)})
				last_hp[part]=boss.hp[part])
		var opened:=[]
		for i in boss.hp.size():
			if boss.exposed(i):opened.append(i)
		if opened!=last_open or transitions.is_empty():transitions.append({"step":s.run._core_step,"open":opened.duplicate()});last_open.assign(opened)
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
	var fire_policy:=option("--boss-fire","open")
	if fire_policy not in ["open","hold"]:quit(1);return
	hold_boss_primary=fire_policy=="hold"
	roster_geometry_aim=true
	var row:=play_row(scene,true,rank,c.style,1200*60,false,false,false,true,&"",sample,&"",&"",&"",18)
	sample.call(scene,-1)
	var terminal:=scene._terminal;var ending:={}
	if terminal!=null:ending={"hp":terminal.hp.duplicate(),"outcome":int(terminal.outcome),"survivors":Array(terminal.survivors),"offered_salvage":Array(terminal._offered_salvage),"confirmed_id":String(terminal.confirmed_id),"recovery_remaining":scene._range.has_adaptive_offer(),"rank":scene.run.primary_tier}
	check(not scene._victory_saved and lab.profile==before and live.profile==live_before and not FileAccess.file_exists(lab.save_path),"Nonbanking natural boss evidence")
	row.merge({"cohort":int(arg),"boss_fire":fire_policy,"mode":c.mode,"root":c.root,"fit":fit,"source_signature":manifest.source_signature,"pressure_revision":20,"certificate_hash":JSON.stringify(cert).sha256_text(),"certified":certified,"entry":entry,"ending":ending,"part_damage":damage,"boss_launches":launches,"boss_contacts":contacts,"boss_pickups":pickups,"recovery_trace":traces,"physical_recovery":observed.values(),"exposure_changes":transitions,"failures":failures},true)
	print("NATURAL_TERMINAL_ROW "+JSON.stringify(row))
	await close_scene(scene);lab.free();print("NATURAL_TERMINAL_COMPLETE cohort=%s failures=%d"%[arg,failures]);quit(int(failures>0))
