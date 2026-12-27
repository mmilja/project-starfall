extends "r16_core_balance_baseline.gd"
## Complete real nonbanking sector routes, with the established native
## full-stage reference policy. This is technical completion/relative
## duration evidence, not the 300 ms entry calibration.
const PressureObserver:=preload("cyclic_pressure_observer.gd")
const Cycle:=preload("res://combat/strategy/cyclic_flight.gd")
const Carry:=preload("res://profile/campaign_rank_carry.gd")
const ELab:=preload("res://rc/encounter_lab.gd")
const MODES:=["Normal","Expert","Bullet Hell","Expert Bullet Hell"]

func option(name:String,default_value:String)->String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(name+"="):return arg.trim_prefix(name+"=")
	return default_value

# Test-only progress policy. A 30-second observed stalemate with one
# damageable target and >=90% avoid-vetoed aim commands permits a finite
# 1.6-second aimed commitment. The existing reaction FIFO still delays
# every command; contacts/damage are real. No game state is overridden.
var allow_stall_risk:=false
var risk_serial:=-1
var risk_hp:=-1
var risk_ticks:=0
var risk_blocked:=0
var risk_remaining:=0
var risk_events:Array[Dictionary]=[]

func reset_stall_risk()->void:
	risk_serial=-1;risk_hp=-1;risk_ticks=0;risk_blocked=0;risk_remaining=0
	risk_events.clear()

func curve_safe_target(scene:Sortie,desired:float)->float:
	var safe:=super.curve_safe_target(scene,desired)
	if not allow_stall_risk:return safe
	var w=scene._waves
	if scene._terminal!=null or w.live_enemies.size()!=1 or w.current_rail()!=null:
		risk_serial=-1;risk_ticks=0;risk_blocked=0;risk_remaining=0
		return safe
	var e=w.live_enemies[0]
	if not w.can_damage(e) or e.position.y<0 or e.position.y>scene._ship.position.y:
		risk_serial=-1;risk_ticks=0;risk_blocked=0;risk_remaining=0
		return safe
	var ahead:=primary_travel(scene,scene._ship.position.y-e.position.y)
	var age:float=scene.run.elapsed_time-e.started_at+ahead
	if e.ambush!=null:age-=e.ambush.reveal_start
	var future:Vector2=w.cyclic_position_at(e,scene.run.elapsed_time+ahead) if e.cyclic else e.route.position_at(age)
	var aim:=primary_target_x(scene,future)
	if risk_serial!=e.serial:
		risk_serial=e.serial;risk_hp=e.health;risk_ticks=0;risk_blocked=0;risk_remaining=0
	if risk_remaining>0:
		risk_remaining-=1
		if risk_remaining==0:
			risk_hp=e.health;risk_ticks=0;risk_blocked=0
		return aim
	# Do not steal a deliberate pickup/recovery/other tactic target.
	if absf(desired-aim)>1.0 or e.health!=risk_hp:
		risk_hp=e.health;risk_ticks=0;risk_blocked=0
		return safe
	risk_ticks+=1
	if absf(safe-aim)>20.0:risk_blocked+=1
	if risk_ticks>=1800:
		if risk_blocked*10>=risk_ticks*9:
			risk_events.append({"time":scene.run.elapsed_time,"wave":scene.encounter.waves[w.wave_index].id,"serial":e.serial,"actor":e.spawn.id,"hp":e.health,"observed_ticks":risk_ticks,"avoid_veto_ticks":risk_blocked,"aim":aim,"safe":safe,"commit_ticks":96})
			risk_remaining=95
			return aim
		risk_ticks=0;risk_blocked=0
	return safe

func close_sector(scene:Sortie)->void:
	scene._core_sfx.reset()
	for audio in scene.find_children("*","AudioStreamPlayer",true,false):audio.stop();audio.stream=null
	scene.queue_free()
	await process_frame

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	check(Scope.editor_requested(),"Private source scope")
	var route:=option("--route","")
	var idx:=Session.CHAIN.find(route)
	if idx<0:quit(1);return
	var requested:=option("--mode","")
	var modes:Array=MODES.duplicate()
	if requested==Lab.STRESS_MODE or option("--include-stress","0")=="1":modes.append(Lab.STRESS_MODE)
	if not requested.is_empty() and requested not in modes:quit(1);return
	var selected:=option("--control","both")
	var observation_seconds:=int(option("--observation-seconds","2400"))
	if observation_seconds<=0:quit(1);return
	var reaction_ms:=int(option("--reaction-ms","0"))
	if reaction_ms not in [0,150,300]:quit(1);return
	var reaction_ticks:=roundi(reaction_ms*60.0/1000.0)
	var boss_fire:=option("--boss-fire","window")
	if boss_fire not in ["window","hold"]:quit(1);return
	hold_boss_primary=boss_fire=="hold"
	var seed_batch:=int(option("--seed-batch","0"))
	if seed_batch not in [0,1,2]:quit(1);return
	var stall_risk:=option("--stall-risk","never")
	if stall_risk not in ["never","allow"]:quit(1);return
	allow_stall_risk=stall_risk=="allow"
	if selected not in ["both","old","cyclic"]:quit(1);return
	var lab:=Lab.fresh()
	lab.set_meta("starfall_rc3_lab_strategy",true)
	var lab_before:Dictionary=lab.profile.duplicate(true)
	var live:=root.get_node("LocalProfile")
	var live_before:Dictionary=live.profile.duplicate(true)
	var count:=0
	var over_limit:=0
	var defeats:=0
	var unfinished:=0
	var pair_signature:={}
	for mode in modes:
		if not requested.is_empty() and mode!=requested:continue
		var rank:int=(Carry.EXPERT_BASE if mode in ["Expert","Expert Bullet Hell"] else Carry.NORMAL_BASE)[idx]
		var seed:=ELab.attempt_seed(mode,1501+idx+seed_batch*10000)
		for enabled in [false,true]:
			if selected=="old" and enabled or selected=="cyclic" and not enabled:continue
			var draft:=Fit.current_draft(lab)
			draft.gear.primary="pulse_cannon"
			var scene:=Lab.mount_current(lab,mode,route,rank,draft) as Sortie
			if scene==null:check(false,"Mount failed");continue
			scene._lab_pressure_revision=20
			if scene._normal_campaign!=null:scene._normal_campaign._diagnostic_seed=seed
			else:scene._expert_foundation._diagnostic_seed=seed
			root.add_child(scene);await quiet(scene)
			var manifest:=scene.private_strategy_manifest()
			var d:=scene._waves
			if not manifest.get("ok",false) or manifest.seed!=seed or scene.run.primary_tier!=rank or not scene.is_private_lab() or not d.validation_errors.is_empty():
				check(false,"Actual strict source admission failed");await close_sector(scene);continue
			var certificate:={}
			if enabled:
				if option("--certified","0")=="1":
					certificate=d.certify_cyclic_lab_route(lab)
					if not certificate.ok:
						print("CYCLE ROUTE CERTIFICATE "+JSON.stringify({"mode":mode,"route":route,"source":manifest.source_signature,"failures":certificate.get("failures",{}),"reason":certificate.get("reason",""),"certified":certificate.get("certified",{}).size(),"unchanged":certificate.get("unchanged",[])}))
						check(not d._cyclic_flights,"Incomplete route proof cannot enable recurrence")
						check(false,"Full route certificate incomplete");await close_sector(scene);continue
				elif not d.enable_cyclic_flight_fixture():
					check(false,"Cycle switch precondition failed");await close_sector(scene);continue
			if pair_signature.has(mode):check(pair_signature[mode]==manifest.source_signature,"Same source in matched full-sector pair")
			else:pair_signature[mode]=manifest.source_signature
			var arrivals:={}
			var keys:={}
			var outcomes:={}
			var repeat_count:={}
			var bolts:=[0,0]
			var errors:=[]
			var entered:=func(w,actor):
				var key:="%d/%s"%[w,actor.spawn.id]
				if arrivals.has(actor.serial) or keys.has(key):errors.append("duplicate entrant")
				var policy:=Cycle.completion(d._encounter.waves[w],actor.spawn,actor.required or not d.sector_recovery(actor.spawn.id).is_empty())
				arrivals[actor.serial]={"key":key,"wave":w,"model":actor.definition.model_key(),"policy":policy,"cyclic":actor.cyclic}
				keys[key]=actor.serial
			var killed:=func(serial):outcomes[serial]="kill"
			var departed:=func(w,id,_at):
				var serial:int=keys.get("%d/%s"%[w,id],-1)
				if not arrivals.has(serial):errors.append("exit without source")
				elif enabled and arrivals[serial].policy==Cycle.Completion.REPEAT:errors.append("independent route exit")
				outcomes[serial]="panel_expiry" if arrivals.get(serial,{}).get("policy")==Cycle.Completion.DEMONSTRATION_PANEL else "route_exit"
			var withdrew:=func(_w,_id,serial,_at):
				if not arrivals.has(serial) or arrivals[serial].policy!=Cycle.Completion.FORMATION_RETREAT:errors.append("non-formation withdrawal")
				outcomes[serial]="formation_withdrawal"
			var panel:=func(_w,_id,serial):outcomes[serial]="panel_destroyed"
			var repeated:=func(_w,_id,serial,cycle):
				if not arrivals.has(serial) or arrivals[serial].policy!=Cycle.Completion.REPEAT or int(repeat_count.get(serial,0))+1!=cycle:errors.append("bad repeat identity")
				repeat_count[serial]=cycle
			var bolt:=func(projectile):
				bolts[0]+=1
				if projectile.threat_source==null:bolts[1]+=1
			var settled_wave:=func(w):
				# The old control's formation cleanup was not instrumented.
				# The cyclic branch has precise dispositions for every arrival.
				if enabled:
					for serial in arrivals:
						if arrivals[serial].wave==w and not outcomes.has(serial):errors.append("cleared without disposition: "+str(serial))
			d.enemy_entered.connect(entered);d.enemy_defeated.connect(killed);d.authored_enemy_exited.connect(departed)
			d.authored_enemy_withdrew.connect(withdrew);d.authored_panel_removed.connect(panel);d.enemy_flight_repeated.connect(repeated);d.wave_cleared.connect(settled_wave)
			scene.hostile_bolt_committed.connect(bolt)
			# Vastly longer observation window than ordinary reference
			# route timings; any still live is an explicit unfinished outcome,
			# never a defeat or false clear. No CI job timeout is introduced.
			var contact_detail:Array[Dictionary]=[]
			var detail:=func(e):
				var actual:Dictionary=e.duplicate();actual.time=snappedf(scene.run.elapsed_time,.001);actual.wave=scene.encounter.waves[mini(d.wave_index,scene.encounter.waves.size()-1)].id
				contact_detail.append(actual)
			scene.run.core_damage_accepted.connect(detail)
			var crowd:=PressureObserver.new()
			reset_stall_risk()
			var row:=play_row(scene,true,rank,"careful",observation_seconds*60,false,false,false,true,&"",crowd.sample,&"",&"",&"",reaction_ticks)
			scene.run.core_damage_accepted.disconnect(detail)
			var boss_hp:Array=Array(scene._terminal.hp).duplicate() if scene._terminal!=null else []
			if not d.validation_errors.is_empty():errors.append_array(d.validation_errors)
			if bolts[1]>0:errors.append("missing hostile source")
			if enabled and row.clear:
				for serial in arrivals:
					if not outcomes.has(serial):errors.append("unclassified source "+str(serial))
			if row.clear and manifest.has("return_certificate") and not d.return_reserve_completed(manifest.return_certificate):errors.append("unsettled formation reserve")
			var plans:=d.class_plan_events()+d.support_plan_events()
			var bad:=plans.filter(func(e):return e.reason in [&"unconfirmed_commit",&"invalid_actor_or_clock",&"not_visible",&"source_fact_mismatch"])
			if not bad.is_empty():errors.append("plan source "+JSON.stringify(bad))
			var remaining:Array=[]
			for actor in d.live_enemies:
				remaining.append({"serial":actor.serial,"id":actor.spawn.id,"model":actor.definition.model_key(),"hp":actor.health,"max_hp":actor.definition.health,"position":actor.position,"visible":actor.visibility,"targetable":d.can_damage(actor),"route":actor.route.id,"points":Array(actor.route.points),"travel":actor.route.travel_seconds,"exits":actor.route.exits_on_completion,"cyclic":actor.cyclic,"cycle_index":actor.cycle_index,"cycle_seconds":actor.cycle_seconds,"returning":actor.returning(),"required":actor.required,"protectors":actor.spawn.protected_spawn_ids,"ambush":actor.ambush!=null,"next_attack":actor.next_attack_at,"core_open_until":actor.core_open_until,"age":scene.run.elapsed_time-actor.started_at})
			var current_wave:StringName=d._encounter.waves[d.wave_index].id if d.wave_index<d._encounter.waves.size() else &""
			var dispositions:={}
			for outcome in outcomes.values():dispositions[outcome]=int(dispositions.get(outcome,0))+1
			row.merge({"mode":mode,"cyclic":enabled,"pressure_revision":20,"source_signature":manifest.source_signature,"arrivals":arrivals.size(),"dispositions":dispositions,"unclassified":arrivals.size()-outcomes.size(),"repeat_count":repeat_count,"bolts":bolts[0],"errors":errors,"pilot":("native-reference-careful-delayed" if reaction_ticks>0 else "native-reference-careful")+("-boss-hold" if hold_boss_primary else ""),"boss_fire":boss_fire,"contact_detail":contact_detail,"boss_hp":boss_hp,"crowd":crowd.report(),"certified":not certificate.is_empty(),"remaining":remaining,"observation_limit_seconds":observation_seconds,"design_duration_limit_seconds":1200,"over_design_duration":row.seconds>1200.0,"last_wave":current_wave,"ship_position":scene._ship.position})
			if allow_stall_risk:row.merge({"stall_risk":stall_risk,"stall_risk_events":risk_events.duplicate(true)})
			if seed_batch>0:row.seed_batch=seed_batch
			over_limit+=int(row.over_design_duration)
			defeats+=int(not row.alive)
			unfinished+=int(row.alive and not row.clear)
			if option("--require-duration","0")=="1" and enabled and (row.over_design_duration or row.alive and not row.clear):
				errors.append("Design duration gate: clear by 1200 simulated seconds required for survivors")
			print("CYCLE SECTOR "+JSON.stringify(row))
			if not errors.is_empty():failures+=1
			d.enemy_entered.disconnect(entered);d.enemy_defeated.disconnect(killed);d.authored_enemy_exited.disconnect(departed);d.authored_enemy_withdrew.disconnect(withdrew);d.authored_panel_removed.disconnect(panel);d.enemy_flight_repeated.disconnect(repeated);d.wave_cleared.disconnect(settled_wave);scene.hostile_bolt_committed.disconnect(bolt)
			await close_sector(scene)
			count+=1
	check(lab.profile==lab_before and live.profile==live_before and not FileAccess.file_exists(lab.save_path),"No banking in full sector comparison")
	lab.free()
	check(count==(modes.size() if requested.is_empty() else 1)*(2 if selected=="both" else 1),"Complete full-sector requested cases")
	print("CYCLE PACING SUMMARY route=",route," count=",count," over_1200s=",over_limit," genuine_defeats=",defeats," alive_unfinished=",unfinished)
	print("CYCLE SECTOR SUMMARY route=",route," count=",count," failures=",failures)
	quit(int(failures>0))
