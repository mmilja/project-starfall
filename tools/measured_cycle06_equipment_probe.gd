extends "l22_sector_entry_matrix.gd"
## Optional actual full-route-prefix recovery witness. No synthetic kills,
## grants, credits, or pre-owned equipment. The ordinary pilot uses 300ms FIFO.
const Demo:=preload("res://combat/strategy/equipment_demo_patterns.gd")
const COHORTS:=[
	{"route":"dead_colony","mode":"Normal","root":2002,"primary":"pulse_cannon"},
	{"route":"crimson_nebula","mode":"Normal","root":2003,"primary":"plasma_spreader"},
	{"route":"the_hive","mode":"Normal","root":2004,"primary":"pulse_cannon"},
	{"route":"final_armada","mode":"Normal","root":2006,"primary":"crossline_cannon"},
	{"route":"dead_colony","mode":"Bullet Hell","root":2002,"primary":"pulse_cannon"},
]
func point(p:Vector2)->Array:return [p.x,p.y]
func converted(r:Dictionary)->Dictionary:
	var copy:=r.duplicate(true)
	if copy.has("position"):copy.position=point(copy.position)
	return copy
func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	var arg:=option("--cohort","")
	var policy:=option("--policy","ordinary")
	if not Scope.editor_requested() or not ReactionBuffer.new(18).check_contract() or not arg.is_valid_int() or int(arg)<0 or int(arg)>=COHORTS.size() or policy not in ["ordinary","recovery_focus"]:quit(1);return
	var c:Dictionary=COHORTS[int(arg)];var rank:int=Carry.NORMAL_BASE[NormalSession.CHAIN.find(c.route)]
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
	if not cert.ok:printerr("Equipment source certification unavailable");quit(1);return
	var certified:Array=cert.certified.keys();certified.sort()
	var specs:Array[Dictionary]=[];var gates:Dictionary=d._equipment_demo_gates
	for module in gates:
		var g=gates[module]
		specs.append({"module":String(module),"intro_wave":g.intro_wave,"intro_actor":String(g.intro_actor),"carrier_wave":g.carrier_wave,"carrier_actor":String(g.carrier_actor),"terminal":g.terminal_scene_path,"required":Demo.count(module),"valid":g.valid})
	check(scene._range.physical_drop_origins and scene._range.owned_recovery.is_empty() and scene.run.pending_unlocks.is_empty(),"Actual unowned nonbanking physical gear initial state")
	var actors:={};var defeats:Array[Dictionary]=[];var last_serial:={};var capsules:Array[Dictionary]=[];var events:Array[Dictionary]=[];var launches:Array[Dictionary]=[];var picked:Array[Dictionary]=[];var cap_signal:Array[Dictionary]=[];var last_events:={};var last_trace:=[0];var initial:Dictionary=scene.run.pickup_values()
	d.enemy_entered.connect(func(w:int,a):
		last_serial["%d/%s"%[w,a.spawn.id]]=a.serial
		actors[a.serial]={"wave":w,"actor":String(a.spawn.id),"serial":a.serial,"module":String(a.spawn.demonstration_module),"step":scene.run._core_step})
	d.authored_enemy_defeated.connect(func(w:int,id:StringName,at:Vector2):
		defeats.append({"step":scene.run._core_step,"wave":w,"actor":String(id),"serial":last_serial.get("%d/%s"%[w,id],-1),"position":point(at)}))
	d.recovery_capsule_spawned.connect(func(id:StringName,_label:String,at:Vector2,proof:StringName):
		cap_signal.append({"id":String(id),"step":scene.run._core_step,"wave":d.wave_index,"position":point(at),"proof":String(proof)}))
	scene._range.equipment_collected.connect(func(id:StringName,_label:String):
		picked.append({"id":String(id),"step":scene.run._core_step,"pending":scene.run.pending_unlocks.has(id),"ship":point(scene._ship.position)}))
	scene.hostile_bolt_committed.connect(func(b):
		var source=b.threat_source
		if source!=null and actors.has(source.instance_serial) and not actors[source.instance_serial].module.is_empty():
			launches.append({"serial":b.serial,"source":String(source.authored_id),"source_serial":source.instance_serial,"step":scene.run._core_step,"valid":source.is_valid(),"birth":point(b.position)}))
	var sample:=func(s:Sortie,_tick:int):
		for module in gates:
			var g=gates[module]
			for i in range(last_events.get(module,0),g.events.size()):
				var r:Dictionary=g.events[i].duplicate(true);r.step=s.run._core_step;events.append(r)
			last_events[module]=g.events.size()
		while last_trace[0]<s._range.capsule_trace.size():
			var r:=converted(s._range.capsule_trace[last_trace[0]]);r.step=s.run._core_step
			capsules.append(r);last_trace[0]+=1
	roster_geometry_aim=true
	prefer_moved_recovery=policy=="recovery_focus"
	safe_rail_pickup_focus=prefer_moved_recovery
	var row:=play_row(scene,true,rank,"n04_priority",1200*60,false,false,true,true,&"",sample,&"", &"", &"",18)
	sample.call(scene,-1)
	var pending:Array=scene.run.pending_unlocks.keys();pending.sort()
	check(not scene._victory_saved and lab.profile==before and live.profile==live_before and not FileAccess.file_exists(lab.save_path),"No bank or live profile mutation")
	check(d.validation_errors.is_empty() and scene.run.pending_unlocks.keys().all(func(id):return picked.any(func(p):return p.id==String(id) and p.pending)),"Pending gear derives from actual collection")
	row.merge({"cohort":int(arg),"policy":policy,"mode":c.mode,"root":c.root,"fit":fit,"source_signature":manifest.source_signature,"pressure_revision":20,"certificate_hash":JSON.stringify(cert).sha256_text(),"certified":certified,"specs":specs,"actors":actors.values(),"defeats":defeats,"capsule_signals":cap_signal,"capsule_trace":capsules,"demonstration_events":events,"demonstrator_bolts":launches,"collection_signals":picked,"pending":pending,"initial":initial,"final":scene.run.pickup_values(),"stage":"boss_entry" if scene._terminal!=null and scene.run.is_alive() else ("censored" if scene.run.is_alive() else "defeat"),"failures":failures},true)
	print("EQUIPMENT_ROW "+JSON.stringify(row));await close_scene(scene);lab.free()
	print("EQUIPMENT_COMPLETE cohort=%s policy=%s rows=1 failures=%d"%[arg,policy,failures]);quit(int(failures>0))
