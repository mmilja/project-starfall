extends "s19_strategy_rank_matrix_smoke.gd"
## Two independent observations: exact released source validation and actual
## current nonbanking Lab sorties. Never infer player reaction or visual
## readability from headless samples, and never fabricate a committed attack.
const Source:=preload("res://combat/threat_source.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Recipe:=preload("res://combat/strategy/campaign_strategy_recipe.gd")
const Density:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Field:=preload("res://combat/combat_field.gd")
const Static:=preload("res://combat/pressure/static_legality.gd")
const Demo:=preload("res://combat/strategy/equipment_demo_patterns.gd")
const Threats:=preload("res://combat/enemy_threats.gd")
const Picket:=preload("res://combat/strategy/picket_pattern.gd")
const Ghostwing:=preload("res://combat/strategy/ghostwing_pattern.gd")
const Dreadnought:=preload("res://combat/strategy/dreadnought_pattern.gd")
const Wellwright:=preload("res://combat/strategy/wellwright_pattern.gd")
const PacingSignature:=preload("res://combat/pressure/hardening_pacing.gd")
const L06_SEEDS:=[19001,45001]

func selected_arg(prefix:String)->int:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with(prefix):return int(arg.get_slice("=",1))
	return -1

# Conservative isolated-band warning check, same 400px/s, 12px ship and
# 8px quantization margin as Dynamic.legality. The entire tether sweep is
# blocked for its active interval, not just its instantaneous thin lane.
# From any x in the steering lane at the start of this one warning, distance
# to the nearest safe region is maximized at the middle of the blocked band
# (or far edge if only one exit). This does NOT prove other simultaneous
# hazards or a multi-wave trajectory. Report rather than reject a negative
# arbitrary-position margin; the production compiler proves its own witnesses.
func local_gap(left:float,right:float,escape:float,warning:float)->Dictionary:
	var xmin:=Field.EDGE_INSET;var xmax:=Field.CLASSIC.end.x-Field.EDGE_INSET
	var radius:=12.0+Static.CELL_PADDING
	# Require a 1px strict clearance beyond the conservative expanded band.
	var lo:=left-radius-1.0;var hi:=right+radius+1.0
	var left_open:=lo>=xmin;var right_open:=hi<=xmax
	var has_gap:=left_open or right_open
	var required:float=0.0
	if left_open and right_open:required=maxf(0.0,(hi-lo)*.5)
	elif left_open:required=maxf(0.0,xmax-lo)
	elif right_open:required=maxf(0.0,hi-xmin)
	else:required=-1.0
	var clearance:=maxf(left-escape,escape-right)-radius
	var reachable_s:float=required/Dynamic.MOTION_SPEED if has_gap else -1.0
	return {"gap":has_gap,"escape_clear":escape>=xmin and escape<=xmax and clearance>0.0,"escape_margin_px":clearance,"distance_px":required,"motion_s":reachable_s,"warning_s":warning,"spare_s":snappedf(warning-Static.REACTION_TICKS/60.0-reachable_s,.001) if has_gap else -999.0}

func source_at(wave:WaveDefinition,id:StringName)->SpawnEvent:
	for actor in wave.spawns:
		if actor.id==id:return actor
	return null

func at(catalog:Catalog,actor:SpawnEvent,t:float)->Vector2:
	if actor==null:return Vector2.INF
	var route:FlightRoute=catalog.routes.get(actor.route_id)
	return route.position_at(t-actor.at_seconds) if route!=null else Vector2.INF

func model_counts(wave:WaveDefinition,catalog:Catalog)->Dictionary:
	var models:={}
	for actor in wave.spawns:
		var def:EnemyDefinition=catalog.enemies[actor.enemy_id]
		var key:=def.model_key();models[key]=int(models.get(key,0))+1
	return models

func audit_source(manifest:Dictionary,mode:int,route:String,seed_id:int)->Dictionary:
	var out:={"route":route,"mode":ModeNames[mode],"seed":seed_id,"signature":manifest.source_signature,"source_signature":manifest.source_signature,"debit_q":manifest.total_q,"packets":[],"flags":[],"models":{},"demo_specs":[],"rails":0,"tethers":0,"curves":0,"min_gap_spare_s":999.0}
	var catalog:=Catalog.new(manifest.encounter,Field.CLASSIC)
	check(catalog.errors.is_empty(),"L06 actual catalog validation")
	var base:Dictionary=manifest.base.base if manifest.base.has("mode") else manifest.base
	for index in manifest.encounter.waves.size():
		var wave:WaveDefinition=manifest.encounter.waves[index]
		var receipt:Dictionary=manifest.receipts[index]
		var return_endpoint:=""
		for pair in manifest.get("return_rules",[]):
			if pair.from_wave==wave.id:return_endpoint="from"
			elif pair.to_wave==wave.id:return_endpoint="to"
		var info:={"id":wave.id,"index":index,"receipt_id":receipt.id,"variant":receipt.variant,"debit_q":receipt.debit_q,"start_q":receipt.start_q,"end_q":receipt.end_q,"receipt_kind":receipt.kind,"packet_signature":PacingSignature.signature(wave),"return_endpoint":return_endpoint,"rule":manifest.rules.get(wave.id,{}),"inherited":not base.added.has(wave.id),"terminal":wave.terminal_encounter!=null,"strategic_proof":manifest.proofs.has(wave.id),"actors":model_counts(wave,catalog),"actor_rows":[],"groups":[],"releases":[],"hazards":[]}
		for model in info.actors:out.models[model]=int(out.models.get(model,0))+int(info.actors[model])
		for actor in wave.spawns:
			var def:EnemyDefinition=catalog.enemies[actor.enemy_id]
			info.actor_rows.append({"id":actor.id,"model":def.model_key(),"behavior":EnemyDefinition.Behavior.keys()[def.behavior],"at":actor.at_seconds,"attack_at":actor.attack_at_seconds,"attack_interval":actor.attack_interval_seconds,"expert_defense_cycles":actor.expert_defense_cycles,"rook_cadence_multiplier":actor.rook_cadence_multiplier,"core_open_seconds":actor.core_open_seconds,"convoy_deployment":actor.convoy_deployment,"field_shield_seconds":actor.field_shield_seconds,"health":def.health,"route":actor.route_id,"demo":actor.demonstration_module,"protects":actor.protected_spawn_ids,"linked_attack":actor.controlled_attack_id,"call_ids":actor.reinforcement_ids,"escort":actor.escort_id})
		for group in wave.groups:info.groups.append({"coordinator":group.coordinator,"escorts":group.escorts,"first_cue":group.first_cue,"lead":group.lead,"rest":group.rest})
		for release in wave.escort_releases:info.releases.append({"owner":release.owner_id,"escort":release.escort_id,"warning_at":release.warning_at,"release_at":release.release_at})
		for i in wave.rails.size():
			var rail:=wave.rails[i]
			var owner_id:StringName=&""
			if not rail.attack_id.is_empty():
				var owners:=wave.spawns.filter(func(a):return a.controlled_attack_id==rail.attack_id)
				check(owners.size()==1,"L06 real owned rail "+String(wave.id))
				if owners.size()==1:owner_id=owners[0].id
			# Every active Core rail uses its physical WorldProjector at the
			# top of this exact column. Runtime sample checks that binding.
			var gap:=local_gap(rail.left,rail.right,rail.escape_x,rail.warning_seconds)
			check(gap.gap and gap.escape_clear,"L06 rail has authored clear hull lane "+String(wave.id)+str(i))
			out.rails+=1;out.min_gap_spare_s=minf(out.min_gap_spare_s,gap.spare_s)
			var record:={"kind":"rail","index":i,"owner":owner_id,"left":rail.left,"right":rail.right,"escape_x":rail.escape_x,"warning_at":rail.warning_at,"owner_charge_at":source_at(wave,owner_id).at_seconds+source_at(wave,owner_id).attack_at_seconds if not owner_id.is_empty() else null,"active_s":rail.active_seconds,"gap":gap}
			info.hazards.append(record)
			if gap.spare_s<0:out.flags.append({"wave":wave.id,"hazard":record,"reason":"arbitrary-position isolated warning margin negative; not proof of unavoidable hit"})
		for tether:TetherSweep in wave.tethers:
			var rect:=tether.warning_rect()
			var owner:=source_at(wave,tether.owner_id);var anchor:=source_at(wave,tether.anchor_id)
			check(owner!=null and anchor!=null and owner!=anchor,"L06 tether source pair")
			var gap:=local_gap(rect.position.x,rect.end.x,tether.escape_x,tether.warning_seconds)
			check(gap.gap and gap.escape_clear,"L06 tether has authored clear hull lane "+String(wave.id))
			out.tethers+=1;out.min_gap_spare_s=minf(out.min_gap_spare_s,gap.spare_s)
			var record:={"kind":"tether","id":tether.id,"owner":tether.owner_id,"anchor":tether.anchor_id,"owner_at":str(at(catalog,owner,tether.warning_at)),"anchor_at":str(at(catalog,anchor,tether.warning_at)),"left":rect.position.x,"right":rect.end.x,"escape_x":tether.escape_x,"warning_at":tether.warning_at,"active_s":tether.active_seconds,"gap":gap}
			info.hazards.append(record)
			if gap.spare_s<0:out.flags.append({"wave":wave.id,"hazard":record,"reason":"arbitrary-position isolated warning margin negative; not proof of unavoidable hit"})
		for i in wave.curves.size():
			var curve:=wave.curves[i]
			if curve.physical_origin or not curve.emitter.is_empty():check(source_at(wave,curve.emitter)!=null,"L06 actual curve source in wave "+String(wave.id))
			out.curves+=1
			info.hazards.append({"kind":"curve","index":i,"owner":curve.emitter,"physical_origin":curve.physical_origin,"warning_at":curve.warning_at,"warning_s":curve.lead})
		out.packets.append(info)
	for spec in manifest.get("demo_specs",[]):
		var found:=false
		for wave:WaveDefinition in manifest.encounter.waves:
			if wave.id!=spec.wave:continue
			var actor:=source_at(wave,spec.owner)
			found=actor!=null and actor.demonstration_module==spec.module
		check(found,"L06 equipment demo declared physical owner "+String(spec.module))
		out.demo_specs.append({"wave":spec.wave,"owner":spec.owner,"module":spec.module})
	if out.min_gap_spare_s==999.0:out.min_gap_spare_s=null
	return out

# Sample the actual drawing predicates, not a second trigger. This records
# when the existing draw code is eligible to show a local cue for direct
# fixed-clock muzzles. The actual engine is headless (no framebuffer tested).
func direct_warning(actor,time:float)->bool:
	var until:float=actor.next_attack_at-time
	if until<=0.0:return false
	if not actor.spawn.demonstration_module.is_empty():return until<=Demo.warning(actor.spawn.demonstration_module) and actor.position.y>=0.0 and actor.demonstration_index<Demo.count(actor.spawn.demonstration_module)
	match actor.definition.behavior:
		EnemyDefinition.Behavior.PICKET:return actor.lane_locked and until<=Picket.WARNING and actor.visibility>=1.0
		EnemyDefinition.Behavior.GHOSTWING:return actor.lane_locked and until<=Ghostwing.WARNING and actor.visibility>=1.0
		EnemyDefinition.Behavior.DREADNOUGHT:return actor.lane_locked and until<=Dreadnought.WARNING and actor.visibility>=1.0
		EnemyDefinition.Behavior.ROOK:return until<=Threats.ROOK_WARNING and actor.position.y>=0.0 and actor.visibility>=1.0
		EnemyDefinition.Behavior.BASTION:return until<=Threats.BASTION_WARNING and actor.position.y>=0.0
	return false

func is_direct(actor)->bool:
	return not actor.spawn.demonstration_module.is_empty() or actor.definition.behavior in [EnemyDefinition.Behavior.PICKET,EnemyDefinition.Behavior.GHOSTWING,EnemyDefinition.Behavior.DREADNOUGHT,EnemyDefinition.Behavior.ROOK,EnemyDefinition.Behavior.BASTION]

func audit_live(scene:Sortie,source:Dictionary,mouse:bool,rank:int)->Dictionary:
	var out:={"bolt_kinds":{},"models":{},"entered":{},"cue_samples":{},"direct_commits":0,"short_cues":[],"rails":{},"tethers":{},"mines":{},"curve_warnings":{},"demo_launches":{},"demo_events":[],"beam_commit_checks":0,"pod_commit_checks":0,"secondary_commit_checks":0,"intercept_commit_checks":0}
	var cue:={};var commits:={};var last_wave:=[-1];var living:={}
	var key_for:=func():return String(scene.encounter.waves[mini(scene._waves.wave_index,scene.encounter.waves.size()-1)].id)
	var register:=func(actor):
		var id:=str(actor.serial)
		if out.entered.has(id):return
		out.entered[id]={"actor":actor.spawn.id,"model":actor.definition.model_key(),"wave":key_for.call(),"demo":actor.spawn.demonstration_module,"direct":is_direct(actor),"visible":false,"commit_count":0,"exit":"not_observed"}
	var enter:=func(_w,actor):register.call(actor)
	var exit:=func(_w,actor_id,_pos):
		for id in out.entered:
			var row:Dictionary=out.entered[id]
			if row.actor==actor_id and row.wave==key_for.call() and row.exit=="not_observed":row.exit="exited"
	var kill:=func(_w,actor_id,_pos):
		for id in out.entered:
			var row:Dictionary=out.entered[id]
			if row.actor==actor_id and row.wave==key_for.call() and row.exit=="not_observed":row.exit="defeated"
	var remember_demo:=func(value:Source,label:String):
		if value==null:check(false,"L06 anonymous actual demo");return
		check(value.is_valid(),"L06 actual demo source exact")
		var k:=String(value.authored_id)
		out.demo_launches[k]=int(out.demo_launches.get(k,0))+1
		out[label]+=1
	var on_bolt:=func(b):
		var s:Source=b.threat_source
		check(s!=null and s.is_valid() and s.launch_anchor.is_equal_approx(b.position),"L06 actual physical launch identity and muzzle")
		if s==null:return
		var kind:String=Source.Kind.keys()[s.kind];out.bolt_kinds[kind]=int(out.bolt_kinds.get(kind,0))+1
		if s.kind==Source.Kind.ENEMY_MUZZLE:
			var actors:=scene._waves.live_enemies.filter(func(e):return e.serial==s.instance_serial and e.spawn.id==s.authored_id)
			check(actors.size()==1,"L06 actual live named owner "+String(s.authored_id))
			if actors.size()!=1:return
			var actor=actors[0];register.call(actor)
			var row:Dictionary=out.entered[str(actor.serial)]
			row.commit_count+=1
			row.visible=row.visible or (actor.visibility>=1.0 and Field.CLASSIC.has_point(actor.position))
			if not actor.spawn.demonstration_module.is_empty():
				var k:=String(actor.spawn.id);out.demo_launches[k]=int(out.demo_launches.get(k,0))+1
			# Linked escort volleys use the separately authored group cue.
			# Their actor next_attack_at is not the group clock.
			var grouped:bool=scene.encounter.waves[scene._waves.wave_index].groups.any(func(g):return actor.spawn.id in g.escorts)
			if is_direct(actor) and not grouped:
				var key:="%d/%.3f"%[actor.serial,s.committed_at]
				if not commits.has(key):
					commits[key]=true;out.direct_commits+=1
					var before:float=cue.get(actor.serial,-1.0)
					var lead:float=s.committed_at-before if before>=0 else -1.0
					if lead<.25:out.short_cues.append({"wave":key_for.call(),"actor":actor.spawn.id,"model":actor.definition.model_key(),"commit_at":snappedf(s.committed_at,.001),"sampled_lead_s":snappedf(lead,.001)})
					cue.erase(actor.serial)
		elif s.kind==Source.Kind.TERMINAL_HARDPOINT:check(scene._terminal!=null,"L06 actual terminal owner")
		elif s.kind==Source.Kind.WORLD_FIXTURE and scene._terminal==null:check(scene._waves.world_projectors.any(func(p):return p.id==s.authored_id and p.muzzle.is_equal_approx(s.launch_anchor)),"L06 fixed world launcher exact")
	var on_beam:=func(b):remember_demo.call(b.source,"beam_commit_checks")
	var on_pod:=func(p):remember_demo.call(p.source,"pod_commit_checks")
	var on_secondary:=func(v):remember_demo.call(v.source,"secondary_commit_checks")
	var on_intercept:=func(s,_i,_r):remember_demo.call(s,"intercept_commit_checks")
	var on_curve:=func(curve):
		check(curve.threat_source!=null and curve.threat_source.is_valid() and curve.preview()[0].is_equal_approx(curve.threat_source.launch_anchor),"L06 actual curve provenance and drawn path origin")
		if not curve.visual_source_owner.is_empty():check(scene._waves._member(curve.visual_source_owner,scene.run.elapsed_time)!=null,"L06 actual linked curve owner")
	var sample:=func(s:Sortie,_tick:int):
		var waves:=s._waves;var time:=s.run.elapsed_time
		if waves.wave_index>=s.encounter.waves.size():return
		if last_wave[0]!=waves.wave_index:last_wave[0]=waves.wave_index;living.clear()
		for actor in waves.live_enemies:
			register.call(actor)
			if actor.visibility>=1.0 and Field.CLASSIC.has_point(actor.position):out.entered[str(actor.serial)].visible=true
			if direct_warning(actor,time):
				if not cue.has(actor.serial):cue[actor.serial]=time
				var model:=String(actor.definition.model_key());out.cue_samples[model]=int(out.cue_samples.get(model,0))+1
			elif cue.has(actor.serial):cue.erase(actor.serial)
		var rail:=waves.current_rail()
		if rail!=null:
			var wave:WaveDefinition=s.encounter.waves[waves.wave_index]
			var index:=wave.rails.find(rail)
			var k:="%s/%d"%[wave.id,index]
			if not out.rails.has(k):out.rails[k]={"warning_ticks":0,"active_ticks":0,"projector":false}
			var p=waves.rail_projector(rail)
			var bound:bool=p!=null and not p.id.is_empty() and absf(p.muzzle.x-(rail.left+rail.right)*.5)<.01
			out.rails[k].projector=bound
			if not bound:check(false,"L06 active rail missing exact projector "+k)
			if waves.rail_active(rail):out.rails[k].active_ticks+=1
			else:out.rails[k].warning_ticks+=1
		for state in waves.belt.tethers:
			var e:TetherSweep=state.event;var age:=time-waves.belt.wave_started
			if age<e.warning_at or age>=e.ends_at() or (state.resolved and not state.committed):continue
			var k:="%s/%s"%[key_for.call(),e.id]
			if not out.tethers.has(k):out.tethers[k]={"warning_ticks":0,"active_ticks":0,"visible_pair_ticks":0}
			if state.committed:out.tethers[k].active_ticks+=1
			else:
				out.tethers[k].warning_ticks+=1
				var owner=waves.belt_member(e.owner_id);var mate=waves.belt_member(e.anchor_id)
				if owner!=null and mate!=null and owner.visibility>=1.0 and mate.visibility>=1.0 and Field.CLASSIC.has_point(owner.position) and Field.CLASSIC.has_point(mate.position):out.tethers[k].visible_pair_ticks+=1
		for mine in waves.mines:
			var src:Source=mine.threat_source
			check(src!=null and src.is_valid() and src.launch_anchor.is_equal_approx(mine.origin),"L06 live mine physical provenance")
			if src!=null:out.mines[String(src.authored_id)]=true
		if waves.warning_curve!=null:
			var k:="%s/%s"%[key_for.call(),str(waves.warning_curve.position_at(0.0))]
			out.curve_warnings[k]=int(out.curve_warnings.get(k,0))+1
	scene._waves.enemy_entered.connect(enter);scene._waves.authored_enemy_exited.connect(exit);scene._waves.authored_enemy_defeated.connect(kill)
	scene.hostile_bolt_committed.connect(on_bolt);scene._waves.curve_launched.connect(on_curve)
	scene.equipment_demonstration_beam_started.connect(on_beam);scene.equipment_demonstration_pod_started.connect(on_pod);scene.equipment_demonstration_secondary_started.connect(on_secondary);scene.equipment_demonstration_intercepted.connect(on_intercept)
	var row:=play_row(scene,mouse,rank,"careful",33000,false,false,false,true,&"",sample)
	scene._waves.enemy_entered.disconnect(enter);scene._waves.authored_enemy_exited.disconnect(exit);scene._waves.authored_enemy_defeated.disconnect(kill)
	scene.hostile_bolt_committed.disconnect(on_bolt);scene._waves.curve_launched.disconnect(on_curve)
	scene.equipment_demonstration_beam_started.disconnect(on_beam);scene.equipment_demonstration_pod_started.disconnect(on_pod);scene.equipment_demonstration_secondary_started.disconnect(on_secondary);scene.equipment_demonstration_intercepted.disconnect(on_intercept)
	out.demo_events=scene._waves.equipment_demo_events()
	for actor in out.entered.values():
		var model:=String(actor.model)
		if not out.models.has(model):out.models[model]={"entered":0,"visible":0,"direct_owners":0,"direct_owners_committed":0,"bolts":0}
		var data:Dictionary=out.models[model];data.entered+=1;data.visible+=int(actor.visible);data.direct_owners+=int(actor.direct);data.direct_owners_committed+=int(actor.direct and actor.commit_count>0);data.bolts+=actor.commit_count
	out.outcome={"clear":row.clear,"seconds":row.seconds,"hits":row.hits,"settled_q":row.settled_q}
	return out

func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	check(Scope.editor_requested(),"L06 private editor scope")
	var selected_mode:=selected_arg("--l06-mode=");var selected_route:=selected_arg("--l06-route=")
	var static_only:bool="--l06-static-only" in OS.get_cmdline_user_args()
	var seed_index:=selected_arg("--l06-seed=")
	check(selected_mode>=-1 and selected_mode<4 and selected_route>=-1 and selected_route<6 and seed_index>=-1 and seed_index<2,"L06 valid shard")
	if failures:quit(1);return
	var live:=root.get_node("LocalProfile");var untouched:Dictionary=live.profile.duplicate(true)
	var store:=CurrentLab.fresh();store.set_meta("starfall_rc3_lab_strategy",true);var before:Dictionary=store.profile.duplicate(true)
	var scanned:=0;var flights:=0
	for mode in 4:
		if selected_mode>=0 and selected_mode!=mode:continue
		for i in 6:
			if selected_route>=0 and selected_route!=i:continue
			var route:String=Session.CHAIN[i];var expert:=mode in [1,3]
			var stage_rank:int=(Carry.EXPERT_BASE if expert else Carry.NORMAL_BASE)[i]
			for j in 2:
				if seed_index>=0 and seed_index!=j:continue
				var seed_id:int=L06_SEEDS[j]+mode*100+i
				var seed:=Seed.derive("%032x"%seed_id,Domains[mode])
				var e_seed:="%016x"%seed.enemy
				var base:Dictionary=Density.compile(route,e_seed,expert,expert) if mode in [2,3] else Dynamic.compile(route,e_seed,"r38_expert" if expert else Dynamic.NormalRecipes[route])
				var source:=Recipe.compile(base,seed)
				check(source.get("ok",false) and Grammar.verify(source),"L06 production compiler/legality exact "+route+ModeNames[mode])
				if not source.get("ok",false):quit(1);return
				var scan:=audit_source(source,mode,route,seed_id);scanned+=1
				print("L06 source ",JSON.stringify(scan))
				# Actual no-save Lab entry for the first seed, or explicitly selected
				# second seed. Production and Lab sources must match exactly.
				if static_only or (seed_index<0 and j!=0):continue
				var scene:=CurrentLab.mount_current(store,ModeNames[mode],route,stage_rank,Fit.current_draft(store)) as Sortie
				if scene==null:check(false,"L06 actual Lab admission");quit(1);return
				if scene._normal_campaign!=null:scene._normal_campaign._diagnostic_seed=seed
				else:scene._expert_foundation._diagnostic_seed=seed
				root.add_child(scene);await quiet(scene)
				var actual:=scene.private_strategy_manifest()
				check(actual.get("ok",false) and Grammar.verify(actual) and actual.seed==seed and actual.source_signature==source.source_signature and actual.receipts==source.receipts,"L06 actual Lab exact production source/receipts")
				if not actual.get("ok",false):quit(1);return
				var result:=audit_live(scene,actual,(mode+i)%2==1,stage_rank)
				result.route=route;result.mode=ModeNames[mode];result.seed=seed_id;result.signature=actual.source_signature;result.rank=stage_rank
				print("L06 live ",JSON.stringify(result));flights+=1
				check(result.outcome.clear and result.outcome.settled_q==actual.total_q and not scene._victory_saved and scene._waves.validation_errors.is_empty(),"L06 real paid Lab clear and no banking")
				check(store.profile==before and live.profile==untouched and not FileAccess.file_exists(store.save_path),"L06 isolated no bank")
				await close_scene(scene)
	var groups:=(4 if selected_mode<0 else 1)*(6 if selected_route<0 else 1)
	check(scanned==groups*(2 if seed_index<0 else 1) and flights==(0 if static_only else groups),"L06 complete declared groups")
	print("L06 danger audit source=%d live=%d failures=%d"%[scanned,flights,failures]);store.free();await process_frame;await process_frame;quit(int(failures>0))
