extends "l02_encounter_lab_smoke.gd"
## Real chosen paid packet; no position/health/timer mutation. Hold primary
## until the actual signature has a chance to commit, then complete normally.
const Source:=preload("res://combat/threat_source.gd")
const Picket:=preload("res://combat/strategy/picket_pattern.gd")
const Ghost:=preload("res://combat/strategy/ghostwing_pattern.gd")
const Dread:=preload("res://combat/strategy/dreadnought_pattern.gd")
const Field:=preload("res://combat/combat_field.gd")
const CASES:=[
	["picket","orbital_defense","r18_entry_patrol",19001,"Normal",8,4.2],
	["ghostwing","crimson_nebula","r20_2_1",19003,"Normal",9,3.8],
	["dreadnought","final_armada","r23_2_1",19006,"Normal",10,3.8],
	["mine","dead_colony","r19_salvage_dive",19002,"Normal",8,4.5],
	["grappler","event_horizon","r22_2_4",19005,"Normal",10,4.6],
	["rail","dead_colony","r19_gantry_rail",19002,"Normal",8,3.8,"band"],
	["rail","dead_colony","r19_gantry_rail",45002,"Normal",8,3.8,"band"],
	["rail","dead_colony","r19_gantry_rail",19002,"Normal",8,3.8,"charge"],
	["rail","dead_colony","r19_gantry_rail",45002,"Normal",8,3.8,"charge"],
	["rail","dead_colony","r19_gantry_rail",19002,"Normal",8,3.8,"cancel"],
	["intercept","the_hive","r21_1_3",19004,"Normal",9,9.5],
	["intercept","the_hive","r21_1_3",45004,"Normal",9,9.5],
	["rail","dead_colony","r19_gantry_rail",19002,"Normal",8,3.8,"cancel_charge"],
]
func vector(v:Vector2)->Array:return [snappedf(v.x,.001),snappedf(v.y,.001)]
func since(t:float)->float:return snappedf(t,.001)
func observed(scene:Sortie,c:Array)->Dictionary:
	var model:String=c[0];var style:String=c[7] if c.size()>7 else "hold"
	var response_delay:=.25 if "--l07-rail-delay" in OS.get_cmdline_user_args() else 0.0
	var waves:=scene._waves;var ship:=scene._ship;var action:=scene.control_action(&"primary_fire")
	var wave:WaveDefinition=scene.encounter.waves[waves.wave_index]
	var owner_id:StringName=&"";var spawn:SpawnEvent
	for a in wave.spawns:
		var def:EnemyDefinition=waves._catalog.enemies[a.enemy_id]
		if (model=="intercept" and a.demonstration_module==&"interceptor_pod") or def.model_key()==StringName(model):owner_id=a.id;spawn=a;break
	check(not owner_id.is_empty(),"L07 exact requested actual actor")
	var r:={"actor":owner_id,"model":model,"style":style,"response_delay":response_delay,"entry":null,"first_visible":null,"cue":null,"bolts":[],"mine":null,"mine_active":null,"tether_warning":null,"tether_commit":null,"rail_charge":null,"rail_band":null,"rail_active":null,"rail_commit":null,"rail_cancel":null,"rail_contact_ticks":0,"rail_clear_ticks":0,"interceptions":[],"actor_death":null,"actor_exit":null}
	var entry:=func(_w,actor):
		if actor.spawn.id==owner_id:r.entry={"t":since(scene.run.elapsed_time),"position":vector(actor.position),"serial":actor.serial,"model":actor.definition.model_key()}
	var bolt:=func(projectile):
		var s:Source=projectile.threat_source
		if s==null or s.authored_id!=owner_id:return
		var live=waves._member(owner_id,scene.run.elapsed_time)
		check(s.is_valid() and live!=null and live.serial==s.instance_serial and s.launch_anchor.is_equal_approx(projectile.position),"L07 exact physical direct launch")
		r.bolts.append({"t":since(s.committed_at),"source":s.authored_id,"serial":s.instance_serial,"origin":vector(s.launch_anchor),"position":vector(live.position) if live!=null else [],"visible":live!=null and live.visibility>=1.0,"ship":vector(ship.position)})
	var resolved:=func(id,commit,at):
		if wave.tethers.any(func(t):return t.id==id):r.tether_commit={"id":id,"commit":commit,"t":since(at),"ship":vector(ship.position)}
	var controller:=func(id,_attack,commit,at):
		if id!=owner_id:return
		var row={"t":since(at),"ship":vector(ship.position)}
		if commit:r.rail_commit=row
		else:r.rail_cancel=row
	var intercept:=func(s,_index,removed):
		if s.authored_id==owner_id:r.interceptions.append({"t":since(s.committed_at),"source":s.authored_id,"origin":vector(s.launch_anchor),"removed":removed.size(),"ship":vector(ship.position)})
	var death:=func(_w,id,pos):
		if id==owner_id:r.actor_death={"t":since(scene.run.elapsed_time),"position":vector(pos)}
	var exited:=func(_w,id,pos):
		if id==owner_id:r.actor_exit={"t":since(scene.run.elapsed_time),"position":vector(pos)}
	waves.enemy_entered.connect(entry);scene.hostile_bolt_committed.connect(bolt);waves.belt.resolved.connect(resolved);waves.controller_resolved.connect(controller);scene.equipment_demonstration_intercepted.connect(intercept);waves.authored_enemy_defeated.connect(death);waves.authored_enemy_exited.connect(exited)
	for tick in roundi(float(c[6])*60):
		if scene._trial_finished or not scene.run.is_alive():break
		var time:=scene.run.elapsed_time;var a=waves._member(owner_id,time)
		var target:=110.0 if a==null or a.position.x>360.0 else 610.0
		var fire:=false
		if a!=null:
			if a.visibility>=1.0 and Field.CLASSIC.has_point(a.position) and r.first_visible==null:r.first_visible={"t":since(time),"position":vector(a.position)}
			var lead:float=a.next_attack_at-time
			var expected:=0.0
			match model:
				"picket":expected=Picket.WARNING
				"ghostwing":expected=Ghost.WARNING
				"dreadnought":expected=Dread.WARNING
			if expected>0.0 and a.lane_locked and a.visibility>=1.0 and lead>0.0 and lead<=expected and r.cue==null:r.cue={"t":since(time),"actor":vector(a.position),"due":since(a.next_attack_at),"ship":vector(ship.position)}
		if model=="rail":
			var rail:=wave.rails[0];var activation=waves.activations.get(rail.attack_id)
			var projector=waves.rail_projector(rail)
			if activation!=null and activation.charging and r.rail_charge==null and a!=null:
				r.rail_charge={"t":since(time),"actor":vector(a.position),"projector":vector(projector.muzzle),"ship":vector(ship.position)}
			var shown:=waves.current_rail()
			if shown!=null and r.rail_band==null:r.rail_band={"t":since(time),"left":shown.left,"right":shown.right,"ship":vector(ship.position),"projector":vector(projector.muzzle)}
			if shown!=null and waves.rail_active(shown) and r.rail_active==null:r.rail_active={"t":since(time),"ship":vector(ship.position)}
			target=648.0 if rail.escape_x<360.0 else 72.0
			if (style=="charge" and r.rail_charge!=null and time>=float(r.rail_charge.t)+response_delay-.0001) or (style=="band" and r.rail_band!=null and time>=float(r.rail_band.t)+response_delay-.0001):target=rail.escape_x
			if style in ["cancel","cancel_charge"] and a!=null:target=a.route.position_at(time-a.started_at+maxf(0.0,ship.position.y-a.position.y)/800.0).x;fire=style=="cancel" or time>=.95
		elif model=="grappler":
			var t=wave.tethers[0];target=t.escape_x
			var age:=time-waves.belt.wave_started
			var mate=waves.belt_member(t.anchor_id)
			if age>=t.warning_at and age<t.active_at() and a!=null and mate!=null and r.tether_warning==null:r.tether_warning={"t":since(time),"owner":vector(a.position),"anchor":vector(mate.position),"visible":a.visibility>=1.0 and mate.visibility>=1.0,"ship":vector(ship.position),"escape_x":t.escape_x}
		elif model=="mine":
			for m in waves.mines:
				if m.deploying_enemy_id!=owner_id:continue
				check(m.threat_source!=null and m.threat_source.is_valid() and m.threat_source.launch_anchor.is_equal_approx(m.origin),"L07 actual mine exact origin")
				if r.mine==null:r.mine={"t":since(time),"source":m.threat_source.authored_id,"origin":vector(m.origin),"active_at":since(m.active_at),"ends_at":since(m.ends_at),"ship":vector(ship.position)}
				if m.active and r.mine_active==null:r.mine_active={"t":since(time),"ship":vector(ship.position)}
		elif model=="intercept":
			# Aim only at the protected actual demo carrier. Genuine player
			# pulses can enter its cone; do not inject fake projectile objects.
			if a!=null:target=a.route.position_at(time-a.started_at+maxf(0.0,ship.position.y-a.position.y)/800.0).x;fire=true
		var previous:=ship.position
		if fire:Input.action_press(action)
		else:Input.action_release(action)
		steer(scene,target,true);scene._physics_process(STEP)
		var rail_now:=waves.current_rail()
		if rail_now!=null and waves.rail_active(rail_now):
			if maxf(previous.x,ship.position.x)+12.0>=rail_now.left and minf(previous.x,ship.position.x)-12.0<=rail_now.right:r.rail_contact_ticks+=1
			else:r.rail_clear_ticks+=1
	for key in [action,&"steer_left",&"steer_right"]:Input.action_release(key)
	r.observation_contacts=scene.run.core_unshielded_contacts;r.observation_shield_spent=scene._core_absorbed;r.observation_rank=scene.run.primary_tier
	var remainder:=fly_packet(scene,true,0) if not scene._trial_finished and scene.run.is_alive() else {"clear":waves.lab_packet_finished,"contacts":scene.run.core_unshielded_contacts,"tier":scene.run.primary_tier,"seconds":since(scene.run.elapsed_time)}
	r.outcome=remainder;r.demo_events=waves.equipment_demo_events()
	waves.enemy_entered.disconnect(entry);scene.hostile_bolt_committed.disconnect(bolt);waves.belt.resolved.disconnect(resolved);waves.controller_resolved.disconnect(controller);scene.equipment_demonstration_intercepted.disconnect(intercept);waves.authored_enemy_defeated.disconnect(death);waves.authored_enemy_exited.disconnect(exited)
	return r

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	check(Scope.editor_requested(),"L07 private source scope")
	var selected:=-1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--l07-case="):selected=int(arg.get_slice("=",1))
	var live:=root.get_node("LocalProfile");var initial:Dictionary=live.profile.duplicate(true)
	var lab:=Lab.fresh();lab.set_meta("starfall_rc3_lab_strategy",true);var before:Dictionary=lab.profile.duplicate(true)
	var count:=0
	for i in CASES.size():
		if selected>=0 and selected!=i:continue
		if "--l07-rail-delay" in OS.get_cmdline_user_args() and i not in [5,6,7,8]:continue
		var c:Array=CASES[i];var spec:=ELab.choose(c[4],c[1],int(c[3]),StringName(c[2]))
		if spec.is_empty():check(false,"L07 exact packet unavailable");quit(1);return
		var scene:=Lab.mount_encounter_spec(lab,int(c[5]),Fit.current_draft(lab),spec) as Sortie
		if scene==null:check(false,"L07 exact admitted scene");quit(1);return
		prep(scene);await process_frame
		check(ELab.matches(scene.private_strategy_manifest(),spec) and scene._waves.wave_index==spec.row.index,"L07 exact actual source")
		var row:=observed(scene,c);row.merge({"case":i,"packet":c[2],"route":c[1],"seed":c[3],"mode":c[4],"rank":c[5],"source_signature":spec.signature,"receipt":spec.row})
		var events:=scene._waves.budget.events();row.receipts=events
		check(scene._waves.validation_errors.is_empty() and not scene._victory_saved and scene._terminal==null and events.size()<=2 and events[0].event=="commit","L07 valid isolated receipt, no terminal/bank")
		if row.outcome.clear:check(events.size()==2 and events[1].event=="settle" and events[1].resolved_q==spec.row.end_q,"L07 actual paid packet settlement")
		print("L07 observation "+JSON.stringify(row));count+=1
		await close_scene(scene)
	check(lab.profile==before and live.profile==initial and not FileAccess.file_exists(lab.save_path),"L07 no save/profile banking")
	lab.free();print("L07 observations=%d failures=%d"%[count,failures]);quit(int(failures>0))
