extends "l06_encounter_matrix.gd"
## Match every Bullet Hell packet to an experimental, nonbanking ×2 run.
## The parent flight policy is unmodified. Genuine loss differs from
## surviving the packet ceiling; neither is an infrastructure error.
func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	check(Scope.editor_requested(),"Private source scope")
	var f:=FileAccess.open(option("--plan",""),FileAccess.READ)
	if f==null:quit(1);return
	var plan:Dictionary=JSON.parse_string(f.get_as_text())
	var situations:Array=plan.situations.filter(func(s):return s.mode=="Bullet Hell")
	var shards:=int(option("--shards","1"));var shard:=int(option("--shard","0"))
	var limit:=int(option("--limit","0"))
	var lab:=Lab.fresh();lab.set_meta("starfall_rc3_lab_strategy",true)
	var before:Dictionary=lab.profile.duplicate(true);var live:=root.get_node("LocalProfile");var live_before:Dictionary=live.profile.duplicate(true)
	var cases:=0;var selected:=0
	for i in situations.size():
		if i%shards!=shard:continue
		if limit>0 and selected>=limit:break
		selected+=1
		var scenario:Dictionary=situations[i]
		var base:=ELab.choose("Bullet Hell",scenario.route,int(scenario.seed),StringName(scenario.packet))
		var stress:=ELab.choose(Lab.STRESS_MODE,scenario.route,int(scenario.seed),StringName(scenario.packet))
		if base.is_empty() or stress.is_empty() or base.seed!=stress.seed or base.row!=stress.row or base.signature!=stress.signature:
			printerr("L12 source mismatch "+JSON.stringify(scenario));quit(1);return
		for band in scenario.ranks:
			for fit_id in scenario.fits:
				for policy in scenario.policies:
					var fitting:Dictionary=scenario.fits[fit_id]
					for spec in [base,stress]:
						var scene:=Lab.mount_encounter_spec(lab,int(scenario.ranks[band]),use_fit(lab,fitting),spec) as Sortie
						if scene==null:printerr("L12 admission failed");quit(1);return
						prep(scene);await process_frame
						if scene._waves.budget==null or not ELab.matches(scene.private_strategy_manifest(),spec) or not scene._waves.validation_errors.is_empty():
							printerr("L12 runtime source failed");quit(1);return
						var row:=flight(scene,policy)
						row.merge({"mode":spec.mode,"route":scenario.route,"packet":scenario.packet,"seed":int(scenario.seed),"band":band,"rank":int(scenario.ranks[band]),"fit":fit_id,"policy":policy,"source_signature":spec.signature,"debit_q":spec.row.debit_q,"target_models":scenario.target_models,"family":scenario.family})
						print("L12 row "+JSON.stringify(row));cases+=1
						if not row.error.is_empty():failures+=1
						await close_scene(scene)
	check(lab.profile==before and live.profile==live_before and not FileAccess.file_exists(lab.save_path),"L12 no banking")
	lab.free()
	print("L12 matrix shard=%d/%d situations=%d cases=%d failures=%d"%[shard,shards,selected,cases,failures]);quit(int(failures>0))
