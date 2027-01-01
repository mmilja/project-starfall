extends "l22_sector_entry_matrix.gd"
## Optional actual linked-group policy diagnostic. No production changes.
const COHORTS:=[
	{"route":"the_hive","packet":"split_brood","root":240004,"mode":"Normal","primaries":["pulse_cannon","crossline_cannon"]},
	{"route":"the_hive","packet":"split_brood","root":240004,"mode":"Bullet Hell ×2","primaries":["pulse_cannon","crossline_cannon"]},
	{"route":"final_armada","packet":"relay_wall","root":240006,"mode":"Expert","primaries":["warden_plasma_cannon","threadbeam"]},
	{"route":"final_armada","packet":"relay_wall","root":240006,"mode":"Expert Bullet Hell","primaries":["warden_plasma_cannon","threadbeam"]},
]
const PRIORITIES:=["commander","escort"]
const CEILING_SECONDS:=180

func event_key(id:StringName,serial:int,time:float)->String:
	return "%s/%d/%d"%[id,serial,roundi(time*1000000.0)]

func group_census(wave:WaveDefinition)->Array[Dictionary]:
	var rows:Array[Dictionary]=[]
	for group in wave.groups:
		rows.append({"coordinator":String(group.coordinator),"escorts":Array(group.escorts),"lead":group.lead,"rate":group.firing_rate_multiplier,"interval_scale":group.firing_interval_scale})
	return rows

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	if not Scope.editor_requested() or not ReactionBuffer.new(18).check_contract():quit(1);return
	var arg:=option("--cohort","")
	if not arg.is_valid_int() or int(arg)<0 or int(arg)>=COHORTS.size():quit(1);return
	var c:Dictionary=COHORTS[int(arg)]
	var idx:int=NormalSession.CHAIN.find(c.route)
	var rank:int=(Carry.EXPERT_BASE if c.mode in ["Expert","Expert Bullet Hell"] else Carry.NORMAL_BASE)[idx]
	var spec:=ELab.choose(c.mode,c.route,c.root,StringName(c.packet),20)
	if spec.is_empty():printerr("Group cohort source unavailable: "+str(c));quit(1);return
	roster_geometry_aim=true
	var lab:=Lab.fresh();lab.set_meta("starfall_rc3_lab_strategy",true)
	var before:Dictionary=lab.profile.duplicate(true);var live:=root.get_node("LocalProfile");var live_before:Dictionary=live.profile.duplicate(true)
	var matched:Dictionary={};var completed:=0
	for primary in c.primaries:
		for policy in PRIORITIES:
			var item:={"primary":primary,"secondary":"missile_burst","utility":"standard_shield","secondary_path":"Stock","utility_path":"Stock"}
			var scene:=Lab.mount_encounter_spec(lab,rank,use_fit(lab,item),spec) as Sortie
			if scene==null:check(false,"Group Lab mount");quit(1);return
			prep(scene);await process_frame
			var d:=scene._waves;var wave:WaveDefinition=d._encounter.waves[d.wave_index]
			if not ELab.matches(scene.private_strategy_manifest(),spec) or not scene.is_private_lab() or d.budget==null or not d.validation_errors.is_empty() or scene.run.primary_tier!=rank or scene.run.passive_shields!=0:
				check(false,"Exact group source, rank, empty shield");await close_scene(scene);quit(1);return
			var cert:=d.certify_cyclic_lab_packet(lab)
			if not cert.ok:printerr("Group certificate rejected: "+str(cert.get("reason","")));await close_scene(scene);quit(1);return
			var groups:=group_census(wave)
			var group_by_escort:={};var member_ids:={}
			for group in wave.groups:
				member_ids[group.coordinator]=true
				for escort in group.escorts:
					check(not group_by_escort.has(escort),"Unique escort group ownership")
					group_by_escort[escort]=group;member_ids[escort]=true
			check(not groups.is_empty(),"Actual authored linked group exists")
			var identity:={"source_signature":spec.signature,"base_signature":spec.base_signature,"variant":spec.row.variant,"debit_q":spec.row.debit_q,"enemy_seed":spec.seed.enemy,"pressure_revision":20,"actual_source_slots":source_census(scene,wave.id),"actual_source_tuning":source_tuning(scene,wave.id),"hazard_census":hazard_census(scene,wave.id),"certificate":cert,"entry_rank":rank,"groups":groups}
			if matched.is_empty():matched=identity.duplicate(true)
			check(identity==matched and not identity.actual_source_slots.is_empty(),"Matched group source independent of fitting/policy")
			var obs:=attach_hazard_observation(scene)
			var cues:Array[Dictionary]=[];var fires:Array[Dictionary]=[];var bolts:Array[Dictionary]=[];var departures:Array[Dictionary]=[]
			var cue_by_key:={};var consumed:={};var bolt_by_key:={};var errors:Array[String]=[]
			var cue:=func(id:StringName,time:float):
				var group:ConductorGroup=group_by_escort.get(id)
				var escort=d._member(id,time)
				var leader=d._member(group.coordinator,time) if group!=null else null
				if group==null or escort==null or leader==null:errors.append("cue absent group/member");return
				var key:=event_key(id,escort.serial,time)
				if cue_by_key.has(key):errors.append("duplicate cue "+key)
				var fact:={"id":String(id),"serial":escort.serial,"coordinator":String(group.coordinator),"coordinator_serial":leader.serial,"time":time,"key":key}
				cue_by_key[key]=fact;cues.append(fact)
			var on_bolt:=func(projectile):
				var s=d.emitting_linked_source
				if s==null:return
				if not is_same(s,projectile.threat_source):errors.append("linked physical bolt missing exact object");return
				var key:=event_key(s.authored_id,s.instance_serial,s.committed_at)
				if bolt_by_key.has(key):errors.append("duplicate linked bolt "+key)
				var fact:={"id":String(s.authored_id),"serial":s.instance_serial,"time":s.committed_at,"anchor":[s.launch_anchor.x,s.launch_anchor.y],"bolt_serial":projectile.serial,"key":key}
				if not is_equal_approx(projectile.linked_at,s.committed_at) or not projectile.position.is_equal_approx(s.launch_anchor):errors.append("linked physical bolt launch mismatch")
				bolt_by_key[key]=fact;bolts.append(fact)
			var fire:=func(id:StringName,at:Vector2,time:float):
				var s=d.emitting_linked_source;var group:ConductorGroup=group_by_escort.get(id)
				var escort=d._member(id,time)
				var leader=d._member(group.coordinator,time) if group!=null else null
				if s==null or group==null or escort==null or leader==null:errors.append("fire absent exact source/member");return
				var key:=event_key(id,escort.serial,time);var pending:=event_key(id,escort.serial,time-group.lead)
				if s.authored_id!=id or s.instance_serial!=escort.serial or not s.launch_anchor.is_equal_approx(at) or not is_equal_approx(s.committed_at,time):errors.append("fire source identity mismatch")
				if not cue_by_key.has(pending) or consumed.has(pending) or cue_by_key.get(pending,{}).get("coordinator_serial",-1)!=leader.serial:errors.append("fire lacks unique matching member cue "+pending)
				if not bolt_by_key.has(key):errors.append("fire lacks physical bolt "+key)
				consumed[pending]=true
				fires.append({"id":String(id),"serial":escort.serial,"coordinator":String(group.coordinator),"coordinator_serial":leader.serial,"time":time,"lead":group.lead,"anchor":[at.x,at.y],"cue_key":pending,"key":key})
			var on_kill:=func(_w:int,id:StringName,_pos:Vector2):
				if member_ids.has(id):departures.append({"id":String(id),"kind":"defeated","time":scene.run.elapsed_time})
			var on_exit:=func(_w:int,id:StringName,_pos:Vector2):
				if member_ids.has(id):departures.append({"id":String(id),"kind":"exited","time":scene.run.elapsed_time})
			d.linked_announced.connect(cue);d.linked_fired.connect(fire);scene.hostile_bolt_committed.connect(on_bolt)
			d.authored_enemy_defeated.connect(on_kill);d.authored_enemy_exited.connect(on_exit)
			var crowd:=PressureObserver.new();var gap:={"ticks":0,"live_ticks":0,"maximum":0,"since_progress":0};var progress:=[false]
			var hit:=func(_w:int,_id:StringName,_serial:int):progress[0]=true
			d.authored_enemy_hit.connect(hit)
			var sample:=func(s:Sortie,tick:int):
				crowd.sample(s,tick);gap.ticks+=1
				if s._waves.live_enemies.any(func(e):return s._waves.can_damage(e) and e.visibility>=1.0 and s.field_rect.grow(e.radius).has_point(e.position)):
					gap.live_ticks+=1
					if progress[0]:gap.since_progress=0
					else:gap.since_progress+=1;gap.maximum=maxi(gap.maximum,gap.since_progress)
				else:gap.since_progress=0
				progress[0]=false
			var row:=flight(scene,policy,0,18,sample,CEILING_SECONDS*60)
			d.linked_announced.disconnect(cue);d.linked_fired.disconnect(fire);scene.hostile_bolt_committed.disconnect(on_bolt)
			d.authored_enemy_defeated.disconnect(on_kill);d.authored_enemy_exited.disconnect(on_exit);d.authored_enemy_hit.disconnect(hit)
			check(errors.is_empty() and fires.size()==bolts.size() and consumed.size()==fires.size(),"Actual linked cue/fire/bolt ownership: "+str(errors))
			check(row.error.is_empty() and not row.policy_fallback and row.unshielded_contacts==obs.accepted_contacts.filter(func(e):return not e.absorbed).size() and row.shields_spent==obs.accepted_contacts.filter(func(e):return e.absorbed).size(),"Matched contact receipt counts")
			check(not scene._victory_saved and lab.profile==before and live.profile==live_before and not FileAccess.file_exists(lab.save_path),"Nonbanking exact profile retained")
			row.merge(identity,true);row.merge({"cohort":int(arg),"route":c.route,"packet":c.packet,"root":c.root,"mode":c.mode,"fit":item,"reaction_ms":300,"hazard_observation":obs,"crowd":crowd.report(),"stagnation":gap,"linked_cues":cues,"linked_fires":fires,"linked_bolts":bolts,"group_departures":departures,"linked_errors":errors,"observation_limit_seconds":CEILING_SECONDS},true)
			print("GROUP_POLICY_ROW "+JSON.stringify(row));completed+=1
			await close_scene(scene)
	lab.free();check(completed==c.primaries.size()*PRIORITIES.size(),"Complete group cohort")
	print("GROUP_POLICY_COMPLETE cohort=%s rows=%d failures=%d"%[arg,completed,failures]);quit(int(failures>0))
