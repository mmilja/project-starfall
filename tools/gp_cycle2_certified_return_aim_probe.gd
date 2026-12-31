extends "l22_sector_entry_matrix.gd"
## Optional matched study only. No campaign runtime/pilot default changes.
## Compare the present target prediction with a narrowly corrected projection
## of an already certified return boundary. Everything else in
## the real 300ms pilot (target policy, dodge, controls, rank) remains unchanged.
const CycleModel:=preload("res://combat/strategy/cyclic_flight.gd")
var experimental:=false
var pending_measurements:={}
var statistics:={}

func reset_measurements()->void:
	pending_measurements.clear()
	statistics={"calls":0,"projected_changes":0,"projected_max_delta":0.0,"observed":0,"unobserved":0,"old_error_sum":0.0,"experimental_error_sum":0.0,"old_max_error":0.0,"experimental_max_error":0.0}

func certified_projection(scene:Sortie,actor,time:float,old:Vector2)->Vector2:
	if not actor.cyclic or actor.returning() or actor.cycle_period_ticks<=0:return old
	# A pending commander junction could change the outbound route before
	# return; exclude it instead of predicting that policy's future choice.
	if actor.command_route!=null:return old
	var d:=scene._waves
	var reveal:=float(actor.ambush.reveal_start) if actor.ambush!=null else 0.0
	# Mender's authored repair tell holds the movement clock by .6s.
	var hold:=float(preload("res://combat/wave_director.gd").SPECIAL_WARNING) if actor.definition.behavior==Model.Behavior.MENDER else 0.0
	var boundary:=ceilf((actor.started_at+reveal+hold+actor.cycle_seconds-Run.TIME_EPSILON)*60.0)/60.0
	if time<boundary:return old
	var start_tick:=ceili((actor.arrived_at-d._wave_started_at)*60.0-Run.TIME_EPSILON)
	var next_at:=d._wave_started_at+float(start_tick+(actor.cycle_index+1)*actor.cycle_period_ticks)/60.0
	var path:=CycleModel.certified_return_path(actor.route) if actor.volatile_selected else CycleModel.actor_return_path(actor.route,actor.definition,scene.field_rect)
	var duration:=maxf(CycleModel.return_seconds(path),next_at-boundary)
	if time<=boundary+duration:return CycleModel.return_position(path,maxf(0.0,time-boundary),duration)
	# For completeness, a sufficiently long shot lead can project into the
	# first movement after the return. The ordinary pilot's practical leads
	# are shorter; no repeated projection or other special role is modified.
	return actor.admitted_route.position_at(maxf(0.0,time-boundary-duration-reveal))

func project(scene:Sortie,actor,travel:float,old:Vector2)->Vector2:
	statistics.calls+=1
	var time:=scene.run.elapsed_time+travel
	var alternative:=certified_projection(scene,actor,time,old)
	var delta:=old.distance_to(alternative)
	if delta>.001:
		statistics.projected_changes+=1
		statistics.projected_max_delta=maxf(statistics.projected_max_delta,delta)
		# Independently observe actual future actor position at the nearest
		# real fixed simulation tick. Never replace or reset the actor.
		var sample_tick:=roundi(time*60.0)
		if sample_tick>roundi(scene.run.elapsed_time*60.0):
			var sample_time:=sample_tick/60.0
			var old_sample:=scene._waves.cyclic_position_at(actor,sample_time)
			var candidate_sample:=certified_projection(scene,actor,sample_time,old_sample)
			if not pending_measurements.has(sample_tick):pending_measurements[sample_tick]=[]
			pending_measurements[sample_tick].append({"serial":actor.serial,"old":old_sample,"new":candidate_sample})
	return alternative if experimental else old

func measure(scene:Sortie,_tick:int)->void:
	var t:=roundi(scene.run.elapsed_time*60.0)
	for row in pending_measurements.get(t,[]):
		var live=scene._waves.live_enemies.filter(func(e):return e.serial==row.serial)
		if live.size()!=1:statistics.unobserved+=1;continue
		var actual:Vector2=live[0].position
		var before:float=actual.distance_to(row.old)
		var after:float=actual.distance_to(row.new)
		statistics.observed+=1
		statistics.old_error_sum+=before;statistics.experimental_error_sum+=after
		statistics.old_max_error=maxf(statistics.old_max_error,before)
		statistics.experimental_max_error=maxf(statistics.experimental_max_error,after)
	pending_measurements.erase(t)

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	check(Scope.editor_requested(),"Private source scope")
	var route:=option("--route","orbital_defense")
	var packet:=StringName(option("--packet","r18_dive_screen"))
	var primary:=option("--primary","plasma_spreader")
	var mode:=option("--mode","Normal")
	var rank_index:=NormalSession.CHAIN.find(route)
	if rank_index<0 or mode not in MODES:quit(1);return
	var root_arg:=option("--root",str(240001+rank_index))
	var roots:=[int(root_arg)] if root_arg!="both" else [240001+rank_index,250001+rank_index]
	var rank:int=Carry.NORMAL_BASE[rank_index]
	var lab:=Lab.fresh();lab.set_meta("starfall_rc3_lab_strategy",true)
	var before:Dictionary=lab.profile.duplicate(true);var live:=root.get_node("LocalProfile");var live_before:Dictionary=live.profile.duplicate(true)
	roster_geometry_aim=true
	var selected:=0
	for seed_number in roots:
		var offer:Dictionary=ELab.preview(mode,route,seed_number,20)
		var match_rows:Array=offer.get("rows",[]).filter(func(row):return row.wave==packet)
		if match_rows.size()!=1:check(false,"Missing real packet");continue
		var spec:={"mode":mode,"route":route,"number":seed_number,"seed":offer.seed,"signature":offer.signature,"row":match_rows[0],"pressure_revision":20,"base_signature":offer.base_signature}
		var item:={"primary":primary,"secondary":"missile_burst","utility":"standard_shield","secondary_path":"Stock","utility_path":"Stock"}
		var original_cert:={}
		var no_hook_row:={}
		var no_hook_contacts:=[]
		for variant in ["no_hook","baseline","experimental"]:
			if variant=="no_hook" and option("--include-no-hook","1")!="1":continue
			var scene:=Lab.mount_encounter_spec(lab,rank,use_fit(lab,item),spec) as Sortie
			if scene==null:check(false,"Missing actual mounted scene");continue
			prep(scene);await process_frame
			var d:=scene._waves
			if scene.run.primary_tier!=rank or not ELab.matches(scene.private_strategy_manifest(),spec) or not d.validation_errors.is_empty():check(false,"Invalid actual source admission");await close_scene(scene);continue
			var cert:=d.certify_cyclic_lab_packet(lab)
			if not cert.get("ok",false):check(false,"Uncertified source");await close_scene(scene);continue
			if original_cert.is_empty():original_cert=cert
			else:check(original_cert==cert,"Matched independently admitted certificates")
			var observation:=attach_hazard_observation(scene)
			reset_measurements()
			experimental=variant=="experimental"
			diagnostic_aim_projection=project if variant!="no_hook" else Callable()
			var row:=flight(scene,"threat",0,18,measure if variant!="no_hook" else Callable(),300*60)
			diagnostic_aim_projection=Callable()
			for due in pending_measurements.values():statistics.unobserved+=due.size()
			check(row.error.is_empty(),"Actual flight succeeded technically: "+row.error)
			check(row.reaction.delay_ticks==18 and row.reaction.violations==0 and absf(row.seconds-row.reaction.submitted/60.0)<=.001,"Exact 18-tick pilot and independent frame count")
			if variant=="no_hook":
				no_hook_row=row.duplicate(true);no_hook_contacts=observation.accepted_contacts.duplicate(true)
			elif variant=="baseline" and not no_hook_row.is_empty():
				check(no_hook_row==row and no_hook_contacts==observation.accepted_contacts,"Read-only reference study must not alter any flight or damage outcome")
			check(statistics.projected_changes==statistics.observed+statistics.unobserved,"Every altered projection has an observed or explicitly censored physical witness")
			check(observation.accepted_contacts.filter(func(e):return not e.absorbed).size()==row.unshielded_contacts and observation.accepted_contacts.filter(func(e):return e.absorbed).size()==row.shields_spent,"Actual accepted contact counts match")
			print("GP AIM STUDY "+JSON.stringify({"variant":variant,"route":route,"packet":packet,"mode":mode,"root":seed_number,"rank":rank,"primary":primary,"source":spec.signature,"seed":spec.seed,"cert":cert,"row":row,"observed":statistics.duplicate(true),"contacts":observation.accepted_contacts}))
			selected+=1
			await close_scene(scene)
	check(lab.profile==before and live.profile==live_before and not FileAccess.file_exists(lab.save_path),"No profile banking")
	lab.free()
	check(selected==roots.size()*(3 if option("--include-no-hook","1")=="1" else 2),"Selected study complete")
	print("GP AIM STUDY SUMMARY selected=",selected," failures=",failures)
	quit(int(failures>0))
