extends "l06_encounter_matrix.gd"
# Local-only counter-strategy and carried-in shield sensitivity. No production change.
func primary_travel(scene:Sortie,dy:float)->float:
	return super.primary_travel(scene,dy)+float(option("--lead","0"))
func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	roster_geometry_aim=true
	var seed:=int(option("--root","240001"))
	var mode:=option("--mode","Normal")
	var packet:=StringName(option("--packet","r18_dive_screen"))
	var primary:=option("--primary","flare_cannon")
	var lab:=Lab.fresh();lab.set_meta("starfall_rc3_lab_strategy",true)
	var before:Dictionary=lab.profile.duplicate(true);var live:=root.get_node("LocalProfile");var old:Dictionary=live.profile.duplicate(true)
	var spec:=ELab.choose(mode,option("--route","the_hive"),seed,packet,20)
	var item:={"primary":primary,"secondary":"missile_burst","utility":"standard_shield","secondary_path":"Stock","utility_path":"Stock"}
	var scene:=Lab.mount_encounter_spec(lab,int(option("--rank","8")),use_fit(lab,item),spec) as Sortie
	if scene==null:quit(1);return
	prep(scene);await process_frame
	if not ELab.matches(scene.private_strategy_manifest(),spec):quit(1);return
	var proof:Dictionary=scene._waves.certify_cyclic_lab_packet(lab)
	if not proof.ok:quit(1);return
	var initial_shields:int=scene.run.passive_shields
	var carry:=int(option("--carry","0"))
	if carry<0 or carry>scene.run.passive_shield_cap:quit(1);return
	# Counterfactual carried-in resource; the original isolated case starts empty.
	for n in carry:
		if not scene.run.collect_pickup(preload("res://combat/run_state.gd").Pickup.SHIELD):quit(1);return
	var commits:Dictionary={}
	var contacts:Array=[]
	var w=scene._waves
	scene.hostile_bolt_committed.connect(func(b):
		var s=b.threat_source
		if s==null:return
		var cycle:int=-1
		for e in w.live_enemies:
			if e.serial==s.instance_serial and e.spawn.id==s.authored_id:cycle=e.cycle_index;break
		commits[b.serial]={"source":s.authored_id,"actor_serial":s.instance_serial,"cycle":cycle,"launch":s.launch_anchor,"commit_t":s.committed_at,"kind":s.kind})
	scene.run.core_damage_accepted.connect(func(e):
		var rec:Dictionary=e.duplicate()
		rec["projectile"]=commits.get(e.serial,{})
		rec["ship"]=scene._ship.position
		contacts.append(rec)
		print("CONTACT "+JSON.stringify(rec)))
	var row:=flight(scene,option("--policy","threat"),0,18,Callable(),18000)
	row["contacts"]=contacts;row["root"]=seed;row["certificate"]=proof;row["route"]=option("--route","the_hive");row["primary"]=primary;row["lead"]=float(option("--lead","0"));row["original_shields"]=initial_shields;row["carried_in_shields"]=carry;row["remaining_shields"]=scene.run.passive_shields;row["policy"]=option("--policy","threat")
	print("CONTACT RESULT "+JSON.stringify(row))
	check(row.error.is_empty() and lab.profile==before and live.profile==old,"Exact real flight, no bank")
	await close_scene(scene);lab.free();quit(int(failures>0))
