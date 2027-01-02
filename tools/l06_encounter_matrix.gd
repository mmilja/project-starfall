extends "l02_encounter_lab_smoke.gd"
## Real fixed-step, no-bank encounter flights. Plan manifest is external and
## validated by the report tool; exact packet/seed/source admission by Lab.
const Pacing:=preload("res://combat/pressure/hardening_pacing.gd")
const FitContract:=preload("res://profile/core_fit_contract.gd")
const Model:=preload("res://combat/encounters/enemy_definition.gd")
const Threats:=preload("res://combat/enemy_threats.gd")
const ReactionBuffer:=preload("l40_reaction_buffer.gd")
const POLICIES:=["commander","escort","threat","center"]
const MAX_FLIGHT_TICKS:=5400 # per-packet evidence ceiling (90 simulated s), not a full verification timeout

# Optional matched diagnostic only. The existing pilot policy is unchanged unless explicitly supplied by a study.
var diagnostic_aim_projection:Callable
var diagnostic_persist_target := false
var diagnostic_target_observer: Callable
var diagnostic_opening_aim: Callable

func diagnostic_targetable(scene: Sortie, enemy) -> bool:
	return enemy.visibility >= 1.0 and scene.field_rect.has_point(enemy.position) and enemy.position.y < scene._ship.position.y and scene._waves.can_damage(enemy)

func option(name:String,default_value:String)->String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(name+"="):return arg.trim_prefix(name+"=")
	return default_value

func use_fit(lab:Node,item:Dictionary)->Dictionary:
	var fit:=FitContract.current_draft(lab)
	fit.gear={"primary":item.primary,"secondary":item.secondary,"utility":item.utility}
	fit.secondary_path=item.secondary_path;fit.utility_path=item.utility_path
	return fit

func emit_secondary(scene:Sortie)->void:
	var e:=InputEventAction.new();e.action=scene.control_action(&"secondary_fire");e.pressed=true
	scene._unhandled_input(e)
	var release:=InputEventAction.new();release.action=e.action;release.pressed=false
	scene._unhandled_input(release)

func median(values:Array)->Variant:
	if values.is_empty():return null
	values.sort()
	var mid:=values.size()/2
	return snappedf(float(values[mid]) if values.size()%2==1 else (values[mid-1]+values[mid])/2.0,.001)

func flight(scene:Sortie,policy:String,observation_hold_ticks:=0,reaction_ticks:=0,observer:Callable=Callable(),ceiling_ticks:=MAX_FLIGHT_TICKS)->Dictionary:
	var waves:=scene._waves;var ship:=scene._ship;var action:=scene.control_action(&"primary_fire")
	var wave:WaveDefinition=scene.encounter.waves[waves.wave_index]
	var chain:Array=scene._lab_packet_spec.get("chain_rows",[])
	var commanders:={};var escorts:={}
	for group in wave.groups:
		commanders[group.coordinator]=true
		for id in group.escorts:escorts[id]=true
	for spawn in wave.spawns:
		if not spawn.escort_id.is_empty():escorts[spawn.escort_id]=true
		for id in spawn.reinforcement_ids:escorts[id]=true
		if not spawn.protected_spawn_ids.is_empty():
			for id in spawn.protected_spawn_ids:escorts[id]=true
	# Actual model-specific group roles count too; no guessed role by color.
	var has_commander:=not commanders.is_empty()
	var has_escort:=not escorts.is_empty()
	for spawn in wave.spawns:
		var def:EnemyDefinition=waves._catalog.enemies[spawn.enemy_id]
		if def.model_key()==&"coordinator":commanders[spawn.id]=true;has_commander=true
		if def.model_key()==&"escort":escorts[spawn.id]=true;has_escort=true
	var fallback:=policy=="commander" and not has_commander or policy=="escort" and not has_escort
	var effective:="threat" if fallback else policy
	var volleys:=[0];var hits:=[0];var primary_hits:=[0];var beam_ticks:=0;var opportunity_counts:={};var observed_attack_due:={}
	var volley:=func():volleys[0]+=1
	var primary_damage:=func(_id:StringName):primary_hits[0]+=1
	scene._cannon.fired.connect(volley);scene._range.primary_enemy_damage.connect(primary_damage)
	var seen:={};var model_seen:={};var actors:={};var model_attacks:={};var source_kinds:={};var warnings:={};var missing:=[0];var bolt_commits:=[0];var kills:=[0];var exits:=[0];var hit_at:={};var kill_times:Array=[]
	var register:=func(_w:int,actor):actors[actor.serial]=actor.definition.model_key()
	var bolt:=func(projectile):
		bolt_commits[0]+=1
		if projectile.threat_source==null:missing[0]+=1;return
		var source=projectile.threat_source
		var key:=str(source.kind);source_kinds[key]=int(source_kinds.get(key,0))+1
		var model=actors.get(source.instance_serial,&"")
		if not String(model).is_empty():model_attacks[model]=int(model_attacks.get(model,0))+1
	var hit:=func(_w:int,id:StringName,_serial:int):
		hits[0]+=1
		if not hit_at.has(id):hit_at[id]=scene.run.elapsed_time
	var kill:=func(_w:int,id:StringName,_pos:Vector2):
		kills[0]+=1
		if hit_at.has(id):kill_times.append(scene.run.elapsed_time-hit_at[id])
	var leave:=func(_w:int,_id:StringName,_pos:Vector2):exits[0]+=1
	waves.enemy_entered.connect(register);waves.authored_enemy_hit.connect(hit);waves.authored_enemy_defeated.connect(kill);waves.authored_enemy_exited.connect(leave);scene.hostile_bolt_committed.connect(bolt)
	var reaction=ReactionBuffer.new(reaction_ticks) if reaction_ticks>0 else null
	var selected_serial := -1
	var peak:=0;var occupancy:=0.0;var rail_safe:=0;var rail_contact:=0;var ammo_spent:=0;var last_secondary_tick:=-180;var shot_ticks:=0
	for tick in ceiling_ticks:
		if scene._trial_finished or not scene.run.is_alive():break
		if not chain.is_empty():wave=scene.encounter.waves[waves.wave_index]
		var target:=360.0;var cost:=INF;var visible:=false
		var winner := -1
		var persistent := -1
		var persistent_x := 0.0
		var override := ""
		for enemy in waves.live_enemies:
			if enemy.position.y>=0 and enemy.visibility>=1.0:
				visible=true;actors[enemy.serial]=enemy.definition.model_key()
				if not seen.has(enemy.serial):seen[enemy.serial]=true;var model=enemy.definition.model_key();model_seen[model]=int(model_seen.get(model,0))+1
				if enemy.lane_locked:warnings["%d:%s"%[enemy.serial,str(enemy.next_attack_at)]]=true
				if tick<observation_hold_ticks and enemy.next_attack_at>0.0 and scene.run.elapsed_time+STEP>=enemy.next_attack_at:
					var due_key:="%d:%s"%[enemy.serial,str(enemy.next_attack_at)]
					if not observed_attack_due.has(due_key):
						observed_attack_due[due_key]=true
						var model_key:=enemy.definition.model_key();opportunity_counts[model_key]=int(opportunity_counts.get(model_key,0))+1
			if not waves.can_damage(enemy):continue
			var travel:=primary_travel(scene,ship.position.y-enemy.position.y)
			var age:=scene.run.elapsed_time-enemy.started_at+travel
			if enemy.ambush!=null:age-=enemy.ambush.reveal_start
			var future:Vector2=waves.cyclic_position_at(enemy,scene.run.elapsed_time+travel) if enemy.cyclic else enemy.route.position_at(age)
			if diagnostic_aim_projection.is_valid():future=diagnostic_aim_projection.call(scene,enemy,travel,future)
			var aim_x:=primary_target_x(scene,future)
			var distance:=absf(ship.position.x-aim_x)-(720.0 if enemy.required else 0.0)
			if effective=="commander" and commanders.has(enemy.spawn.id):distance-=1500.0
			elif effective=="escort" and escorts.has(enemy.spawn.id):distance-=1500.0
			elif effective=="threat" and enemy.definition.behavior in [Model.Behavior.RAIL_TENDER,Model.Behavior.DRIFT_PYLON,Model.Behavior.MENDER,Model.Behavior.MINE_LAYER,Model.Behavior.DREADNOUGHT,Model.Behavior.WELLWRIGHT,Model.Behavior.RELAY]:distance-=400.0
			if distance < cost:
				cost = distance
				target = aim_x
				winner = enemy.serial
			if diagnostic_persist_target and enemy.serial == selected_serial and diagnostic_targetable(scene, enemy):
				persistent = enemy.serial
				persistent_x = aim_x
		selected_serial = persistent if persistent >= 0 else winner
		if persistent >= 0:
			target = persistent_x
		if diagnostic_opening_aim.is_valid():
			var opening: Dictionary = diagnostic_opening_aim.call(scene, tick, selected_serial, target)
			selected_serial = opening.selected
			target = opening.aim
		var aim := target
		if effective!="center":
			for pickup in scene._range._pickups:
				if pickup.position.y>ship.position.y-200 and pickup.position.y<ship.position.y+26:target=pickup.position.x;override="pickup";break
			for capsule in scene._range._capsules:
				if capsule.position.y>ship.position.y-210 and capsule.position.y<ship.position.y+26:target=capsule.position.x;override="capsule";break
			for enemy in waves.live_enemies:
				if enemy.definition.behavior==Model.Behavior.WRAITH and scene.run.elapsed_time-enemy.started_at<4.4 and enemy.position.y>690:target=610.0 if enemy.route.points[0].x<360 else 110.0;override="wraith";break
			var rail:=waves.current_rail()
			if rail!=null:target=rail.escape_x;override="rail"
			var safe := curve_safe_target(scene,target)
			if safe != target:override="curve"
			target = safe
		else:target=360.0
		var rail:=waves.current_rail()
		if rail!=null:warnings["rail:%s"%wave.rails.find(rail)]=true
		if waves.warning_curve!=null:warnings["curve:%s"%str(waves._next_curve)]=true
		if reaction==null:
			if tick>=observation_hold_ticks:Input.action_press(action);shot_ticks+=1
			else:Input.action_release(action)
			var aligned:=absf(ship.position.x-target)<90.0
			if tick>=observation_hold_ticks and tick-last_secondary_tick>=180 and scene.run.missile_charges>0 and effective!="center" and ((scene._secondary=="interceptor_pod" and scene._bolts.any(func(b):return b.position.distance_to(ship.position)<145.0 and b.shieldable)) or (scene._secondary!="interceptor_pod" and visible and aligned)):
				var before:=scene.run.missile_charges
				emit_secondary(scene);last_secondary_tick=tick
				if scene._secondary!="interceptor_pod":ammo_spent+=maxi(0,before-scene.run.missile_charges)
		else:
			# Compute the exact original decisions at this tick. Store all three
			# commands together; never re-aim or re-dodge on the execution tick.
			var fire_now:=tick>=observation_hold_ticks
			var aligned:=absf(ship.position.x-target)<90.0
			var secondary_now:=fire_now and tick-last_secondary_tick>=180 and scene.run.missile_charges>0 and effective!="center" and ((scene._secondary=="interceptor_pod" and scene._bolts.any(func(b):return b.position.distance_to(ship.position)<145.0 and b.shieldable)) or (scene._secondary!="interceptor_pod" and visible and aligned))
			if secondary_now:last_secondary_tick=tick
			var command:Dictionary=reaction.step(tick,target,fire_now,secondary_now)
			if diagnostic_target_observer.is_valid():
				diagnostic_target_observer.call(scene, tick, winner, selected_serial, aim, override, target, command)
			if command.is_empty():
				target=ship.position.x
				Input.action_release(action)
			else:
				target=float(command.target)
				if command.fire:Input.action_press(action);shot_ticks+=1
				else:Input.action_release(action)
				if command.secondary:
					var before:=scene.run.missile_charges
					emit_secondary(scene)
					if scene._secondary!="interceptor_pod":ammo_spent+=maxi(0,before-scene.run.missile_charges)
		var old_x:=ship.position.x;var before_step_ammo:=scene.run.missile_charges
		steer(scene,target,true);scene._physics_process(STEP)
		if observer.is_valid():observer.call(scene,tick)
		if scene._beam_enemy!=null:beam_ticks+=1
		if scene._secondary=="interceptor_pod":ammo_spent+=maxi(0,before_step_ammo-scene.run.missile_charges)
		var active:=waves.current_rail()
		if active!=null and waves.rail_active(active):
			if maxf(old_x,ship.position.x)+12.0>=active.left and minf(old_x,ship.position.x)-12.0<=active.right:rail_contact+=1
			else:rail_safe+=1
		peak=maxi(peak,scene._bolts.size());occupancy+=scene._bolts.size()*STEP
	for key in [action,&"steer_left",&"steer_right"]:Input.action_release(key)
	waves.enemy_entered.disconnect(register);waves.authored_enemy_hit.disconnect(hit);waves.authored_enemy_defeated.disconnect(kill);waves.authored_enemy_exited.disconnect(leave);scene.hostile_bolt_committed.disconnect(bolt)
	scene._cannon.fired.disconnect(volley);scene._range.primary_enemy_damage.disconnect(primary_damage)
	var recovery=scene._manifest_recovery
	var offers:=0;var collected:=0
	if recovery!=null:
		offers=recovery.trace.filter(func(r):return r.get("outcome")==Drop.Outcome.OFFERED).size()
		collected=recovery.trace.filter(func(r):return r.get("removed")==&"collected").size()
	var error:=""
	var unfinished:=not scene._trial_finished and scene.run.is_alive()
	# A stationary or poor fitting that survives without resolving a required
	# target is an observed censored outcome, not a harness/source failure.
	if not waves.validation_errors.is_empty():error="; ".join(waves.validation_errors)
	if missing[0]>0:error+=" missing hostile bolt source"
	if scene._victory_saved or scene._terminal!=null or waves.budget.ended and waves.lab_packet_finished:error+=" invalid isolated completion"
	var events:=waves.budget.events()
	if chain.is_empty():
		if events.is_empty() or events[0].event!="commit" or events.size()>2:error+=" invalid isolated receipt history"
	else:
		if events.is_empty() or events.size()>chain.size()*2:error+=" invalid chain receipt history"
		for i in events.size():
			var idx:=int(i/2);var entry:Dictionary=events[i]
			var receipt:Dictionary=waves.budget._receipts[int(chain[idx].index)] if idx<chain.size() else {}
			if receipt.is_empty() or entry.packet!=receipt.id or entry.variant!=receipt.variant or entry.kind!=receipt.kind or entry.committed_q!=receipt.end_q or (i%2==0 and entry.event!="commit") or (i%2==1 and entry.event not in ["settle","loss"]):error+=" chain receipt identity/order mismatch"
			if entry.event=="settle" and entry.resolved_q!=receipt.end_q:error+=" chain settlement mismatch"
			if entry.event=="loss" and i!=events.size()-1:error+=" continued after chain loss"
		if waves.lab_packet_finished and (events.size()!=chain.size()*2 or events.back().event!="settle"):error+=" incomplete chain clear"
	var result:Dictionary={"clear":waves.lab_packet_finished,"alive":scene.run.is_alive(),"unfinished":unfinished,"seconds":snappedf(scene.run.elapsed_time,.001),"visible":seen.size(),"kills":kills[0],"exits":exits[0],"first_damage_kill_median":median(kill_times),"bolt_commits":bolt_commits[0],"peak_bolts":peak,"bolt_occupancy_seconds":snappedf(occupancy,.001),"unshielded_contacts":scene.run.core_unshielded_contacts,"shields_spent":scene._core_absorbed,"pickup_offered":offers,"pickup_collected":collected,"capsules_collected":scene._range.capsule_trace.filter(func(r):return r.get("outcome")=="collected").size(),"secondary_spent":ammo_spent,"end_tier":scene.run.primary_tier,"enemy_attack_counts":model_attacks,"model_seen_counts":model_seen,"source_kind_counts":source_kinds,"warning_count":warnings.size(),"observed_safe_rail_ticks":rail_safe,"rail_contact_ticks":rail_contact,"policy_fallback":fallback,"effective_policy":effective,"primary_volley_events":volleys[0],"accepted_enemy_hit_events":hits[0],"primary_projectile_damage_events":primary_hits[0],"primary_fire_seconds":snappedf(shot_ticks*STEP,.001),"beam_lock_seconds":snappedf(beam_ticks*STEP,.001),"observation_hold_ticks":observation_hold_ticks,"model_attack_opportunity_counts":opportunity_counts,"error":error}
	if reaction!=null:
		var audit:Dictionary=reaction.evidence()
		result["reaction"]=audit
		if audit.violations!=0 or audit.applied!=maxi(0,audit.submitted-reaction_ticks) or audit.pending!=mini(audit.submitted,reaction_ticks) or (audit.applied>0 and (audit.first_applied_tick!=reaction_ticks or audit.min_delay!=reaction_ticks or audit.max_delay!=reaction_ticks)):
			result.error+=" invalid reaction command timing"
	return result

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	check(Scope.editor_requested(),"Private source scope")
	var path:=option("--plan","");var f:=FileAccess.open(path,FileAccess.READ)
	if f==null:printerr("L06 plan missing");quit(1);return
	var plan:Variant=JSON.parse_string(f.get_as_text())
	if not plan is Dictionary or not plan.get("situations") is Array:printerr("L06 invalid plan");quit(1);return
	var shard:=int(option("--shard","0"));var shards:=int(option("--shards","1"))
	var cycle:=option("--cycle","baseline")
	if cycle not in ["baseline","post"]:quit(1);return
	if shards<1 or shard<0 or shard>=shards:quit(1);return
	var lab:=Lab.fresh();lab.set_meta("starfall_rc3_lab_strategy",true)
	var before:Dictionary=lab.profile.duplicate(true);var live:=root.get_node("LocalProfile");var live_before:Dictionary=live.profile.duplicate(true)
	var cases:=0;var situations:=0
	for i in plan.situations.size():
		if i%shards!=shard:continue
		var scenario:Dictionary=plan.situations[i]
		var spec:=ELab.choose(scenario.mode,scenario.route,int(scenario.seed),StringName(scenario.packet))
		if spec.is_empty():printerr("L06 scenario unavailable "+JSON.stringify(scenario));quit(1);return
		situations+=1
		for band in scenario.ranks:
			for fit_id in scenario.fits:
				for policy in scenario.policies:
					var fitting:Dictionary=scenario.fits[fit_id]
					var scene:=Lab.mount_encounter_spec(lab,int(scenario.ranks[band]),use_fit(lab,fitting),spec) as Sortie
					if scene==null:printerr("L06 fitting/packet unavailable "+JSON.stringify(scenario));quit(1);return
					prep(scene);await process_frame
					if scene._waves.budget==null or scene._waves.wave_index!=spec.row.index or not ELab.matches(scene.private_strategy_manifest(),spec) or not scene._waves.validation_errors.is_empty():printerr("L06 invalid actual admission "+scene._wave_label.text);quit(1);return
					var variant:=String(spec.row.variant);if variant.is_empty():variant="authored"
					var signature:=Pacing.signature(scene.encounter.waves[spec.row.index])
					if cycle=="baseline" and (scenario.get("baseline_source_signature",spec.signature)!=spec.signature or scenario.get("baseline_packet_signature",signature)!=signature or scenario.get("baseline_variant",variant)!=variant or scenario.get("baseline_debit_q",spec.row.debit_q)!=spec.row.debit_q):printerr("L06 baseline exact source pin mismatch "+scenario.packet);quit(1);return
					var row:=flight(scene,policy,int(scenario.get("observation_hold_ticks",0)))
					row.merge({"route":scenario.route,"mode":scenario.mode,"packet":scenario.packet,"seed":int(scenario.seed),"family":scenario.get("family",[]),"target_models":scenario.get("target_models",[]),"band":band,"rank":int(scenario.ranks[band]),"fit":fit_id,"policy":policy,"variant":variant,"source_signature":spec.signature,"packet_signature":signature,"debit_q":spec.row.debit_q})
					row.merge(fitting)
					print("L06 row "+JSON.stringify(row));cases+=1
					if not row.error.is_empty():failures+=1
					await close_scene(scene)
	check(lab.profile==before and live.profile==live_before and not FileAccess.file_exists(lab.save_path),"L06 no banking or profile edits")
	lab.free()
	print("L06 matrix shard=%d/%d situations=%d cases=%d failures=%d"%[shard,shards,situations,cases,failures]);quit(int(failures>0))
