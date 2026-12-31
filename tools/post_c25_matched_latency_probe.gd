extends "l22_sector_entry_matrix.gd"
## Optional matched sensitivity diagnostic: no production changes and no reassignment
## of the original 300 ms difficulty calibration. Run one bounded context shard.
const COHORTS:=[
	{"route":"orbital_defense","packet":"r18_dive_screen","roots":[240001,250001],"primary":"flare_cannon"},
	{"route":"the_hive","packet":"r21_4_3","roots":[240004,250004],"primary":"plasma_spreader"},
]
const DELAYS:=[0,150,300]
const CEILING_SECONDS:=180

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	if not Scope.editor_requested() or not ReactionBuffer.new(18).check_contract():quit(1);return
	var index_str:=option("--cohort","")
	var root_str:=option("--root-index","")
	var mode:=option("--mode","")
	if not index_str.is_valid_int() or not root_str.is_valid_int() or int(index_str)<0 or int(index_str)>=COHORTS.size() or int(root_str)<0 or int(root_str)>=2 or mode not in MODES:quit(1);return
	var cohort:Dictionary=COHORTS[int(index_str)]
	var number:int=cohort.roots[int(root_str)]
	var rank:int=Carry.NORMAL_BASE[NormalSession.CHAIN.find(cohort.route)]
	var spec:=ELab.choose(mode,cohort.route,number,StringName(cohort.packet),20)
	if spec.is_empty():quit(1);return
	roster_geometry_aim=true
	var lab:=Lab.fresh();lab.set_meta("starfall_rc3_lab_strategy",true)
	var before:Dictionary=lab.profile.duplicate(true);var live:=root.get_node("LocalProfile");var live_before:Dictionary=live.profile.duplicate(true)
	var matched:Dictionary={}
	var completed:=0
	for ms in DELAYS:
		var item:={"primary":cohort.primary,"secondary":"missile_burst","utility":"standard_shield","secondary_path":"Stock","utility_path":"Stock"}
		var scene:=Lab.mount_encounter_spec(lab,rank,use_fit(lab,item),spec) as Sortie
		if scene==null:check(false,"Matched Lab mount");break
		prep(scene);await process_frame
		if not ELab.matches(scene.private_strategy_manifest(),spec) or not scene.is_private_lab() or scene._waves.budget==null or not scene._waves.validation_errors.is_empty() or scene.run.primary_tier!=rank or scene.run.passive_shields!=0:
			check(false,"Exact source, sector starting rank and zero-shield fixture");await close_scene(scene);break
		var certificate:=scene._waves.certify_cyclic_lab_packet(lab)
		if not certificate.ok:
			check(false,"Cyclic packet proof: "+str(certificate.get("reason","")));await close_scene(scene);break
		var identity:={"source_signature":spec.signature,"base_signature":spec.base_signature,"variant":spec.row.variant,"debit_q":spec.row.debit_q,"enemy_seed":spec.seed.enemy,"pressure_revision":20,"actual_source_slots":source_census(scene,StringName(cohort.packet)),"actual_source_tuning":source_tuning(scene,StringName(cohort.packet)),"hazard_census":hazard_census(scene,StringName(cohort.packet)),"certificate":certificate,"entry_rank":rank,"fit":item}
		if matched.is_empty():matched=identity.duplicate(true)
		check(not identity.actual_source_slots.is_empty() and identity==matched,"Source and certified geometry stable across reaction profiles")
		var obs:=attach_hazard_observation(scene)
		var crowd:=PressureObserver.new()
		var stagnation:={"ticks":0,"max_without_progress_ticks":0,"live_ticks":0,"last_progress_tick":0}
		var progress:= [false]
		var on_hit:=func(_w:int,_id:StringName,_serial:int):progress[0]=true
		var on_kill:=func(_w:int,_id:StringName,_pos:Vector2):progress[0]=true
		scene._waves.authored_enemy_hit.connect(on_hit)
		scene._waves.authored_enemy_defeated.connect(on_kill)
		var sample:=func(s:Sortie,_tick:int):
			crowd.sample(s,_tick)
			stagnation.ticks+=1
			var live_target:bool=s._waves.live_enemies.any(func(e):return s._waves.can_damage(e) and e.visibility>=1.0 and s.field_rect.grow(e.radius).has_point(e.position))
			if live_target:
				stagnation.live_ticks+=1
				if progress[0]:stagnation.last_progress_tick=stagnation.ticks
				else:stagnation.max_without_progress_ticks=maxi(stagnation.max_without_progress_ticks,stagnation.ticks-stagnation.last_progress_tick)
			else:stagnation.last_progress_tick=stagnation.ticks
			progress[0]=false
		var row:=flight(scene,"threat",0,ms*60/1000,sample,CEILING_SECONDS*60)
		scene._waves.authored_enemy_hit.disconnect(on_hit);scene._waves.authored_enemy_defeated.disconnect(on_kill)
		row.merge(identity,true)
		row.merge({"cohort":int(index_str),"root_index":int(root_str),"root":number,"route":cohort.route,"packet":cohort.packet,"mode":mode,"reaction_ms":ms,"fit_primary":item.primary,"fit_secondary":item.secondary,"fit_utility":item.utility,"hazard_observation":obs,"crowd":crowd.report(),"stagnation":stagnation,"observation_limit_seconds":CEILING_SECONDS},true)
		check(row.error.is_empty() and not row.policy_fallback and row.unshielded_contacts==obs.accepted_contacts.filter(func(e):return not e.absorbed).size() and row.shields_spent==obs.accepted_contacts.filter(func(e):return e.absorbed).size(),"Matched physical receipt counts")
		check(not scene._victory_saved and lab.profile==before and live.profile==live_before and not FileAccess.file_exists(lab.save_path),"Nonbanking exact profile retained")
		print("MATCHED_LATENCY_ROW "+JSON.stringify(row));completed+=1
		await close_scene(scene)
	lab.free()
	check(completed==DELAYS.size(),"Complete matched triplet")
	print("MATCHED_LATENCY_COMPLETE cohort=%s root=%s mode=%s rows=%d failures=%d"%[index_str,root_str,mode,completed,failures]);quit(int(failures>0))
