extends "l22_sector_entry_matrix.gd"
## Optional read-only source census accompanying the two actual policy flights.
func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	if not Scope.editor_requested():quit(1);return
	var lab:=Lab.fresh();lab.set_meta("starfall_rc3_lab_strategy",true)
	var before:Dictionary=lab.profile.duplicate(true);var live:=root.get_node("LocalProfile");var live_before:Dictionary=live.profile.duplicate(true)
	var spec:=ELab.choose("Normal","the_hive",240004,&"queens_corridor",20)
	var fit:={"primary":"plasma_spreader","secondary":"missile_burst","utility":"standard_shield","secondary_path":"Stock","utility_path":"Stock"}
	var scene:=Lab.mount_encounter_spec(lab,8,use_fit(lab,fit),spec) as Sortie
	if scene==null:quit(1);return
	prep(scene);await process_frame
	check(ELab.matches(scene.private_strategy_manifest(),spec) and scene.is_private_lab() and scene.run.primary_tier==8 and scene.run.passive_shields==0,"Exact group source and start tier")
	var row:=scene._waves._encounter.waves[scene._waves.wave_index]
	var groups:Array[Dictionary]=[]
	for group in row.groups:groups.append({"coordinator":group.coordinator,"escorts":group.escorts})
	var observed:=hazard_census(scene,row.id)
	var cert:=scene._waves.certify_cyclic_lab_packet(lab)
	check(cert.ok and groups.size()==1 and observed.groups==1 and groups[0].escorts.size()==2,"Actual compiled conductor group")
	check(lab.profile==before and live.profile==live_before and not FileAccess.file_exists(lab.save_path),"Nonbanking source census")
	print("GROUP_CENSUS "+JSON.stringify({"wave":row.id,"source_signature":spec.signature,"group_members":groups,"actual_source_slots":source_census(scene,row.id),"hazard_census":observed,"certificate":cert,"failures":failures}))
	await close_scene(scene);lab.free();quit(int(failures>0))
