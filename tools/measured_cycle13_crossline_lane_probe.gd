extends "l22_sector_entry_matrix.gd"
## Two-sector actual fixed-policy mode/primary matrix with paired source identities.
## Whole route and terminal physical receipts; no injected state.
const COHORTS:=[
	{"mode":"Normal","route":"orbital_defense","root":2201,"primary":"crossline_cannon","policy":"visible_clamped","lead":0.3},
	{"mode":"Normal","route":"orbital_defense","root":2201,"primary":"crossline_cannon","policy":"visible_feasible","lead":0.3},
	{"mode":"Bullet Hell","route":"orbital_defense","root":2201,"primary":"crossline_cannon","policy":"visible_clamped","lead":0.3},
	{"mode":"Bullet Hell","route":"orbital_defense","root":2201,"primary":"crossline_cannon","policy":"visible_feasible","lead":0.3},
	{"mode":"Bullet Hell ×2","route":"orbital_defense","root":2201,"primary":"crossline_cannon","policy":"visible_clamped","lead":0.3},
	{"mode":"Bullet Hell ×2","route":"orbital_defense","root":2201,"primary":"crossline_cannon","policy":"visible_feasible","lead":0.3},
	{"mode":"Normal","route":"dead_colony","root":2202,"primary":"crossline_cannon","policy":"visible_clamped","lead":0.3},
	{"mode":"Normal","route":"dead_colony","root":2202,"primary":"crossline_cannon","policy":"visible_feasible","lead":0.3},
	{"mode":"Bullet Hell","route":"dead_colony","root":2202,"primary":"crossline_cannon","policy":"visible_clamped","lead":0.3},
	{"mode":"Bullet Hell","route":"dead_colony","root":2202,"primary":"crossline_cannon","policy":"visible_feasible","lead":0.3},
	{"mode":"Bullet Hell ×2","route":"dead_colony","root":2202,"primary":"crossline_cannon","policy":"visible_clamped","lead":0.3},
	{"mode":"Bullet Hell ×2","route":"dead_colony","root":2202,"primary":"crossline_cannon","policy":"visible_feasible","lead":0.3},
]
var active_policy:="visible_clamped"
var forecast_lead:=0.3
var last_visible:={}
var visible_velocity:={}
var geometry_calls:=0
var clipped_choice:=0
var impossible_choices:=0
var corrected_choices:=0
var examples:Array[Dictionary]=[]
var actor_hits:={}
func observe_bodies(scene:Sortie)->void:
	var current:={};visible_velocity.clear()
	for a in scene._waves.live_enemies:
		if a.visibility<1.0 or a.position.y<0 or a.position.y>scene._ship.position.y:continue
		current[a.serial]=a.position
		var previous:Vector2=last_visible.get(a.serial,a.position)
		var offset:Vector2=a.position-previous
		if offset.length()<80.0:visible_velocity[a.serial]=offset/STEP
	last_visible=current

func visible_aim(scene:Sortie,enemy)->float:
	var muzzle:Vector2=(scene.global_transform.affine_inverse()*scene._muzzle.global_transform).origin
	var dy:=maxf(0.0,muzzle.y-enemy.position.y)
	var tier:=scene.run.primary_tier
	var angle:=6.0+3.0*clampi(tier,1,3) if tier<=3 else (17.0 if tier<=10 else 12.0)
	var eta:=.3+dy/(800.0*cos(deg_to_rad(angle)))
	var velocity:Vector2=visible_velocity.get(enemy.serial,Vector2.ZERO)
	var future:Vector2=enemy.position+velocity*eta
	future.x=clampf(future.x,0.0,720.0);future.y=clampf(future.y,0.0,muzzle.y)
	return branch_choice(scene,future,enemy.radius,enemy.serial)

func branch_choice(scene:Sortie,center:Vector2,radius:float,serial:int)->float:
	var tier:=scene.run.primary_tier
	var muzzle:Vector2=(scene.global_transform.affine_inverse()*scene._muzzle.global_transform).origin
	var dy:=maxf(0.0,muzzle.y-center.y)
	var angle:=6.0+3.0*clampi(tier,1,3) if tier<=3 else (17.0 if tier<=10 else 12.0)
	var lateral:=6.0+dy*tan(deg_to_rad(angle))
	var raw:Array[float]=[center.x-lateral,center.x+lateral]
	var left:=clampf(raw[0],LEFT,RIGHT);var right:=clampf(raw[1],LEFT,RIGHT)
	var before:=left if absf(left-scene._ship.position.x)<=absf(right-scene._ship.position.x) else right
	var prior:=0 if before==left else 1
	var miss:=absf(raw[prior]-before)
	var other:=1-prior
	var alternative:=clampf(raw[other],LEFT,RIGHT)
	var viable_other:=absf(raw[other]-alternative)<=radius
	var viable_self:=miss<=radius
	geometry_calls+=1
	clipped_choice+=int(miss>.001)
	impossible_choices+=int(not viable_self)
	var selected:=before
	if active_policy=="visible_feasible" and not viable_self and viable_other:
		selected=alternative;corrected_choices+=1
	if not viable_self and viable_other and examples.size()<8:
		examples.append({"step":scene.run._core_step,"serial":serial,"tier":tier,"center":point(center),"muzzle_y":muzzle.y,"ship_x":scene._ship.position.x,"angle":angle,"radius":radius,"raw":raw,"reference":before,"alternative":alternative,"chosen":selected})
	return selected

func point(p:Vector2)->Array:return [p.x,p.y]
func verify()->void:
	root.size=Vector2i(720,960)
	node_added.connect(func(node:Node):if node is AudioStreamPlayer:node.stream=null)
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Effects"),true)
	var arg:=option("--cohort","")
	if not Scope.editor_requested() or not ReactionBuffer.new(18).check_contract() or not arg.is_valid_int() or int(arg)<0 or int(arg)>=COHORTS.size():quit(1);return
	var c:Dictionary=COHORTS[int(arg)];active_policy=c.policy;forecast_lead=c.lead
	var expert:bool=c.mode in ["Expert","Expert Bullet Hell"]
	var rank:int=(Carry.EXPERT_BASE if expert else Carry.NORMAL_BASE)[NormalSession.CHAIN.find(c.route)]
	var seed:=ELab.attempt_seed(c.mode,c.root)
	var lab:=Lab.fresh();lab.set_meta("starfall_rc3_lab_strategy",true)
	var before:Dictionary=lab.profile.duplicate(true);var live:=root.get_node("LocalProfile");var live_before:Dictionary=live.profile.duplicate(true)
	var fit:={"primary":c.primary,"secondary":"missile_burst","utility":"standard_shield","secondary_path":"Stock","utility_path":"Stock"}
	var scene:=Lab.mount_current(lab,c.mode,c.route,rank,use_fit(lab,fit)) as Sortie
	if scene==null:quit(1);return
	scene._lab_pressure_revision=20
	if scene._normal_campaign!=null:scene._normal_campaign._diagnostic_seed=seed
	else:scene._expert_foundation._diagnostic_seed=seed
	root.add_child(scene);await quiet(scene)
	var d:=scene._waves;var manifest:=scene.private_strategy_manifest()
	if not manifest.get("ok",false) or manifest.seed!=seed or manifest.base.get("pressure_revision",0)!=20 or scene.run.primary_tier!=rank or not scene.is_private_lab() or not d.validation_errors.is_empty():quit(1);return
	var cert:=d.certify_cyclic_lab_route(lab)
	if not cert.ok:printerr("Natural terminal certificate unavailable");quit(1);return
	var certified:Array=cert.certified.keys();certified.sort()
	var initial:Dictionary=scene.run.pickup_values();var all_contacts:Array[Dictionary]=[];var all_pickups:Array[Dictionary]=[]
	var all_bolts:Array[Dictionary]=[];var volley_counts:=[0,0];var held_counts:=[0,0];var phase_counts:=[0,0]
	var on_volley:=func():volley_counts[0]+=1;volley_counts[1]+=int(scene._terminal!=null)
	scene._cannon.fired.connect(on_volley)
	d.authored_enemy_hit.connect(func(wave:int,id:StringName,_serial:int):var key:="%d:%s"%[wave,id];actor_hits[key]=int(actor_hits.get(key,0))+1)
	var entry:={};var damage:Array[Dictionary]=[];var launches:Array[Dictionary]=[];var curves:Array[Dictionary]=[];var contacts:Array[Dictionary]=[];var pickups:Array[Dictionary]=[];var traces:Array[Dictionary]=[];var transitions:Array[Dictionary]=[];var observed:={};var last_hp:=[];var last_open:=[];var recovery_count:=[0]
	var phase_ticks:={};var phase_keys:Array[String]=[];var rails:={};var boss_node:Array[Node]=[];var exposure_ticks:={};var recorded_errors:Array[String]=[]
	var on_part:=func(part:int,destroyed:bool):
		var boss:=scene._terminal
		damage.append({"step":scene.run._core_step,"part":part,"before":last_hp[part],"after":boss.hp[part],"destroyed":destroyed,"center":point(scene.to_local(boss.to_global(boss.target_center(part)))),"rank":scene.run.primary_tier,"exposed_after":boss.exposed(part)})
		last_hp[part]=boss.hp[part]
	var on_curve:=func(v):
		var source=v.threat_source
		if source==null:recorded_errors.append("Missing actual curve source");return
		curves.append({"step":scene.run._core_step,"source":String(source.authored_id),"kind":int(source.kind),"serial":source.instance_serial,"at":source.committed_at,"anchor":point(source.launch_anchor),"origin":point(v.position_at(0.0)),"valid":source.is_valid()})
	var on_bolt:=func(b):
		var source=b.threat_source
		all_bolts.append({"step":scene.run._core_step,"serial":b.serial,"source":String(source.authored_id) if source!=null else "","source_kind":int(source.kind) if source!=null else -1,"source_valid":source!=null and source.is_valid()})
		if scene._terminal==null:return
		launches.append({"step":scene.run._core_step,"serial":b.serial,"curve":b.curve!=null,"source":String(source.authored_id) if source!=null else "","source_kind":int(source.kind) if source!=null else -1,"source_valid":source!=null and source.is_valid(),"position":point(b.position),"anchor":point(source.launch_anchor) if source!=null else [],"at":source.committed_at if source!=null else -1.0})
	var on_hit:=func(e):
		all_contacts.append(e.duplicate())
		if scene._terminal!=null:contacts.append(e.duplicate())
	var on_pickup:=func(kind:int,b:Dictionary,a:Dictionary):
		var event:={"step":scene.run._core_step,"kind":kind,"before":b.duplicate(),"after":a.duplicate()}
		all_pickups.append(event)
		if scene._terminal!=null:pickups.append(event)
	scene.hostile_bolt_committed.connect(on_bolt);scene.run.core_damage_accepted.connect(on_hit);scene.run.pickup_applied.connect(on_pickup)
	var sample:=func(s:Sortie,tick:int):
		var boss:=s._terminal
		if tick>=0:
			if boss==null:observe_bodies(s)
			var index:=int(boss!=null);phase_counts[index]+=1;held_counts[index]+=int(s._cannon.fire_held())
		if boss==null:return
		if entry.is_empty():
			entry.merge({"scene":boss.scene_file_path,"step":s.run._core_step,"time":s.run.elapsed_time,"rank":s.run.primary_tier,"hp":boss.hp.duplicate(),"cap":s.run.primary_tier_cap,"expected_centi":s._manifest_recovery.terminal_expected_rank_centi(),"recovery":s._terminal_recovery!=null,"loot_seed":str(seed.loot),"resources":s.run.pickup_values(),"salvage_ids":boss.salvage_ids(),"firing_rate":boss.firing_rate_multiplier,"firing_interval_scale":boss.firing_interval_scale})
			last_hp.assign(boss.hp)
			boss_node.append(boss);boss.actual_part_damage.connect(on_part);boss.curve_launched.connect(on_curve)
			for key in ["phase","beat","cycle"]:
				if boss.get_property_list().any(func(p):return p.name==key):phase_keys.append(key)
		var opened:=[]
		for i in boss.hp.size():
			if boss.exposed(i):opened.append(i)
		if opened!=last_open or transitions.is_empty():transitions.append({"step":s.run._core_step,"open":opened.duplicate()});last_open.assign(opened)
		if tick>=0:
			var parts:=[]
			for key in phase_keys:parts.append("%s=%s"%[key,str(boss.get(key))])
			var phase:=",".join(parts) if not parts.is_empty() else "unlabelled"
			phase_ticks[phase]=int(phase_ticks.get(phase,0))+1
			for i in opened:exposure_ticks[i]=int(exposure_ticks.get(i,0))+1
			var rail:=boss.active_pressure_rail()
			if rail!=null:
				var key:="%d"%boss.pressure_rail_serial()
				if not rails.has(key):rails[key]={"serial":boss.pressure_rail_serial(),"left":rail.left,"right":rail.right,"ticks":0,"overlap_ticks":0}
				rails[key].ticks+=1;rails[key].overlap_ticks+=int(minf(s._previous_ship_position.x,s._ship.position.x)-12.0<=rail.right and maxf(s._previous_ship_position.x,s._ship.position.x)+12.0>=rail.left)
		if s._terminal_recovery!=null:
			var trace:=s._terminal_recovery.trace
			while recovery_count[0]<trace.size():
				var r:Dictionary=trace[recovery_count[0]].duplicate();r.step=s.run._core_step;r.rank=s.run.primary_tier
				if r.has("source_position"):r.source_position=point(r.source_position)
				traces.append(r);recovery_count[0]+=1
		for pickup in s._range._pickups:
			if pickup.provenance!=&"terminal_part_destroyed":continue
			var key:=String(pickup.origin_id)
			if not observed.has(key):observed[key]={"source":key,"birth":point(pickup.birth_position),"first_step":s.run._core_step,"physical":pickup.physical,"kind":pickup.kind,"birth_time":pickup.birth_time,"last_step":s.run._core_step}
			else:observed[key].last_step=s.run._core_step
	roster_geometry_aim=true;hold_boss_primary=true
	var row:=play_row(scene,true,rank,"n04_priority",1200*60,false,false,false,true,&"",sample,&"", &"", &"",18)
	sample.call(scene,-1)
	var terminal:=scene._terminal;var ending:={}
	if terminal!=null:ending={"hp":terminal.hp.duplicate(),"outcome":int(terminal.outcome),"survivors":Array(terminal.survivors),"offered_salvage":Array(terminal._offered_salvage),"confirmed_id":String(terminal.confirmed_id),"recovery_remaining":scene._range.has_adaptive_offer(),"rank":scene.run.primary_tier,"resources":scene.run.pickup_values(),"pending":scene.run.pending_unlocks.keys()}
	var status:="clear" if row.clear else ("censored" if row.alive else "defeat")
	check(not scene._victory_saved and lab.profile==before and live.profile==live_before and not FileAccess.file_exists(lab.save_path),"Nonbanking natural boss evidence")
	check(recorded_errors.is_empty() and d.validation_errors.is_empty(),"Actual physical source observations")
	row.merge({"cohort":int(arg),"policy":active_policy,"mode":c.mode,"root":c.root,"fit":fit,"source_signature":manifest.source_signature,"pressure_revision":20,"certificate_hash":JSON.stringify(cert).sha256_text(),"certified":certified,"stage":status,"forecast_lead":forecast_lead,"geometry_calls":geometry_calls,"clipped_choice":clipped_choice,"impossible_choices":impossible_choices,"corrected_choices":corrected_choices,"geometry_examples":examples,"actor_hits":actor_hits,"body_avoidance_changes":0,"body_example":{},"derived_seed":{"root":String(seed.root),"director":String(seed.director),"enemy":str(seed.enemy),"loot":str(seed.loot)},"primary_volley_counts":volley_counts,"fire_held_ticks":held_counts,"sample_ticks":phase_counts,"all_bolts":all_bolts,"budget_events":d.budget.events(),"initial":initial,"final":scene.run.pickup_values(),"all_contacts":all_contacts,"all_pickups":all_pickups,"entry":entry,"ending":ending,"part_damage":damage,"boss_launches":launches,"boss_curves":curves,"boss_contacts":contacts,"boss_pickups":pickups,"recovery_trace":traces,"physical_recovery":observed.values(),"exposure_changes":transitions,"phase_ticks":phase_ticks,"exposure_ticks":exposure_ticks,"pressure_rails":rails.values(),"recovery_requests":{},"gate_events":d.equipment_demo_events(),"failures":failures},true)
	if terminal!=null:terminal.actual_part_damage.disconnect(on_part);terminal.curve_launched.disconnect(on_curve)
	scene._cannon.fired.disconnect(on_volley);scene.hostile_bolt_committed.disconnect(on_bolt);scene.run.core_damage_accepted.disconnect(on_hit);scene.run.pickup_applied.disconnect(on_pickup)
	print("LANE_ROW "+JSON.stringify(row));await close_scene(scene);lab.free()
	print("LANE_COMPLETE cohort=%s rows=1 failures=%d"%[arg,failures]);quit(int(failures>0))

func play_row(scene:Sortie,mouse:bool,rank:int,style:String,ceiling_ticks:=MAX_TICKS,stop_on_physical:=false,stop_on_fleet:=false,stop_on_terminal:=false,require_no_bank:=true,stop_at_wave: StringName=&"", observer: Callable=Callable(),salvage_target:StringName=&"",priority_wave:StringName=&"",priority_actor:StringName=&"",reaction_ticks:=0)->Dictionary:
	var waves:=scene._waves
	var ship:=scene._ship
	var action:=scene.control_action(&"primary_fire")
	var gates:={}
	var damage_times:={}
	var kill_delays:Array[float]=[]
	var accepted:=[0,0]
	var contact_waves:={}
	var hit:=func(wave:int,id:StringName,_serial:int):
		var key:="%d:%s"%[wave,id]
		if not damage_times.has(key):damage_times[key]=scene.run.elapsed_time
	var killed:=func(wave:int,id:StringName,_pos:Vector2):
		var key:="%d:%s"%[wave,id]
		if damage_times.has(key):kill_delays.append(scene.run.elapsed_time-damage_times[key])
	var contact:=func(row:Dictionary):
		accepted[0]+=1
		accepted[1]+=int(row.absorbed)
		var wave_id:=String(scene.encounter.waves[mini(waves.wave_index,scene.encounter.waves.size()-1)].id)
		contact_waves[wave_id]=int(contact_waves.get(wave_id,0))+1
	waves.authored_enemy_hit.connect(hit);waves.authored_enemy_defeated.connect(killed);scene.run.core_damage_accepted.connect(contact)
	var preboss:=0.0
	var opening_ticks:=0
	var occupied:=0
	var longest_quiet:=0
	var quiet:=0
	var quiet_wave:=""
	var peak:=0
	var peak_tier:=rank
	var peak_bolts:=0
	var seen_boss:=false
	var rail_witness:={}
	var priority_seen:=false
	var reaction=preload("l40_reaction_buffer.gd").new(reaction_ticks) if reaction_ticks>0 else null
	for tick in ceiling_ticks:
		if not scene.run.is_alive() or (scene._terminal!=null and scene._terminal.outcome!=Terminal.Outcome.FIGHTING):break
		if stop_on_physical and scene.encounter.waves[waves.wave_index].curves.any(func(c):return c.physical_origin):break
		if stop_on_fleet and not waves.pending_pairs.is_empty():break
		if stop_on_terminal and scene._terminal!=null:break
		if not stop_at_wave.is_empty() and scene.encounter.waves[waves.wave_index].id==stop_at_wave:break
		if not gates.has(str(waves.wave_index)):gates[str(waves.wave_index)]=snappedf(scene.run.elapsed_time,.001)
		if observer.is_valid():observer.call(scene,tick)
		var target:=360.0
		var fire:=true
		var boss:=scene._terminal
		if boss==null:
			var cost:=INF
			var threats:=int(not scene._bolts.is_empty())+int(waves.warning_curve!=null)+int(waves.current_rail()!=null)+int(not waves.mines.is_empty())
			for enemy in waves.live_enemies:
				if enemy.position.y>=0 and enemy.position.y<=ship.position.y and enemy.visibility>=1.0:threats+=1
				if not waves.can_damage(enemy):continue
				if enemy.position.y<0 or enemy.position.y>ship.position.y:continue
				var aim_x:=visible_aim(scene,enemy)
				var distance:=absf(ship.position.x-aim_x)-(720.0 if enemy.required else 0.0)
				if style=="n04_priority":
					var packet:=scene.encounter.waves[waves.wave_index]
					var coordinator:bool=packet.groups.any(func(g):return g.coordinator==enemy.spawn.id)
					if coordinator or enemy.definition.behavior in [EnemyDefinition.Behavior.RELAY,EnemyDefinition.Behavior.MENDER,EnemyDefinition.Behavior.RAIL_TENDER,EnemyDefinition.Behavior.DRIFT_PYLON]:distance-=360.0
				if distance<cost:cost=distance;target=aim_x
			peak=maxi(peak,threats)
			peak_bolts=maxi(peak_bolts,scene._bolts.size())
			if threats>0:occupied+=1;quiet=0
			else:
				quiet+=1
				if quiet>longest_quiet:
					longest_quiet=quiet
					quiet_wave=String(scene.encounter.waves[waves.wave_index].id)
			for pickup in scene._range._pickups:
				if pickup.position.y>ship.position.y-200 and pickup.position.y<ship.position.y+26:
					target=pickup.position.x;break
			for capsule in scene._range._capsules:
				if capsule.position.y>ship.position.y-210 and capsule.position.y<ship.position.y+26:
					target=capsule.position.x;break
			for enemy in waves.live_enemies:
				# Actual new cross-lane route stays dangerous through the
				# later physical sweep, not just its first three seconds.
				var careful:=style in ["careful","n04_priority"] or String(enemy.spawn.id).begins_with("r20_") or String(enemy.spawn.id).begins_with("r22_") or String(enemy.spawn.id).begins_with("r23_") or (style!="reckless" and String(enemy.spawn.id).begins_with("r30_bullet_"))
				if enemy.definition.behavior==EnemyDefinition.Behavior.WRAITH and scene.run.elapsed_time-enemy.started_at<(4.4 if careful else 3.0) and enemy.position.y>690:
					target=(610.0 if careful else 575.0) if enemy.position.x<360 else (110.0 if careful else 145.0);break
			var rail:=waves.current_rail()
			if rail!=null:target=rail.escape_x
		else:
			if not seen_boss:preboss=scene.run.elapsed_time;seen_boss=true
			var part:=0
			if boss.exposed(0):opening_ticks+=1
			if (style=="selected" and not boss.exposed(0)) or style=="n04_priority":
				for p in range(1,boss.hp.size()):
					if boss.exposed(p):part=p;break
			target=boss.target_center(part).x
			fire=boss.exposed(part)
			if boss is Warden:
				if boss.hp[Warden.Part.PLASMA]>0 and boss.beat in [Warden.Beat.PLASMA_WARNING,Warden.Beat.SWEEP]:
					target=640;fire=false
				elif boss.hp[Warden.Part.MISSILE]>0 and boss.beat in [Warden.Beat.MISSILE_WARNING,Warden.Beat.VOLLEY] and absf(target-boss.missile_lane)<70:
					target=clampf(boss.missile_lane+(110.0 if boss.missile_lane<360 else -110.0),LEFT,RIGHT);fire=false
			elif boss is Frigate and not scene.private_rc2_manifest().is_empty():
				var lead:=maxf(0.0,ship.position.y-boss.target_center(part).y)/(480.0 if scene._cannon.module_id=="plasma_spreader" else 800.0)
				var future:Vector2=Frigate.BEACONS[boss.exit_index].lerp(Frigate.CENTER,clampf((boss.elapsed+lead)/boss.duration,0,1))
				target=future.x+(56.0 if part==1 else -8.0)
				fire=boss.phase==Frigate.Phase.OPEN and boss.elapsed+lead<boss.duration
			elif boss is Regent and salvage_target==&"relay_pod" and boss.rc2_redesign:
				# Salvage-specific real pilot: align on the stationary destination,
				# not the currently moving core. Fire only while there is time
				# for an actual pulse to arrive in the intact-organ opening.
				target=Regent.CENTERS[Regent.Part.CORE].x+boss.rc2_destination
				var lead:=maxf(0.0,ship.position.y-boss.target_center(part).y)/800.0
				fire=boss.exposed(part) and absf(boss.rc2_offset-boss.rc2_destination)<0.1 and boss.elapsed+lead+0.07<boss._intact_organ_core_window
			elif boss is Sentinel and boss.hp[Sentinel.Part.CONTROLLER]>0 and boss.phase in [Sentinel.Phase.WARNING,Sentinel.Phase.PULSE]:
				if absf(target-boss.target_center(0).x)<60:target=boss.target_center(0).x+110;fire=false
			if fire and roster_geometry_aim:target=primary_target_x(scene,Vector2(target,boss.target_center(part).y))
			if absf(ship.position.x-target)>20.0:fire=false
		if prefer_moved_recovery and boss==null and (waves.current_rail()==null or safe_rail_pickup_focus):
			# A separate recovery-focused pilot seeks the marked cargo early.
			# Still takes real damage and obeys active rail/curve warnings.
			for capsule in scene._range._capsules:
				if capsule.id in [&"crossline_cannon",&"sweep_disc",&"anchor_shot",&"threadbeam",&"interceptor_pod",&"quick_charge_cell",&"vector_lens",&"signal_dart"]:
					var rail:=waves.current_rail()
					if rail!=null and not ((capsule.position.x < rail.left-24.0 and rail.escape_x < rail.left) or (capsule.position.x > rail.right+24.0 and rail.escape_x > rail.right)):continue
					target=capsule.position.x
					break
		if boss==null and not priority_actor.is_empty() and scene.encounter.waves[waves.wave_index].id==priority_wave:
			var present:=waves.live_enemies.any(func(e):return e.spawn.id==priority_actor)
			if exclusive_priority_focus and (present or not priority_seen):fire=false
			if present:priority_seen=true
			for enemy in waves.live_enemies:
				if enemy.spawn.id!=priority_actor or (not waves.can_damage(enemy) and not (protected_priority_focus and waves.field_shield_active(enemy))) or enemy.position.y<0:continue
				var travel:=primary_travel(scene,ship.position.y-enemy.position.y)
				target=enemy.route.position_at(scene.run.elapsed_time-enemy.started_at+travel).x
				fire=true
				break
		target=curve_safe_target(scene,target)
		if style=="n04_center":target=360.0;fire=true
		if style=="stationary" and boss==null and scene.encounter.waves[waves.wave_index].id in [&"r18_entry_sweep",&"r20_final_cross"]:
			# Deliberate diagnostic: keep firing straight down center
			# through the actual visible side-crossing attack.
			target=360.0;fire=true
		if style=="delayed" and tick%120>=80:fire=false
		# The continuous-fire policy still applies the identical FIFO to commands.
		if hold_boss_primary and boss!=null:fire=true
		# Optional delayed full-route reference. This policy has no
		# secondary decision, unlike the matched entry matrix; do not
		# invent one when adding latency. Every real movement and primary
		# command uses the same fixed-step FIFO as L41/L42.
		if reaction!=null:
			var command:Dictionary=reaction.step(tick,target,fire,false)
			if command.is_empty():target=ship.position.x;fire=false
			else:target=float(command.target);fire=bool(command.fire)
		if fire:Input.action_press(action)
		else:Input.action_release(action)
		var ship_before:=ship.position
		steer(scene,target,mouse)
		scene._physics_process(STEP)
		var active_rail:=waves.current_rail()
		if active_rail!=null and waves.rail_active(active_rail):
			var wave:=scene.encounter.waves[waves.wave_index]
			var key:="%s:%d"%[wave.id,wave.rails.find(active_rail)]
			if not rail_witness.has(key):rail_witness[key]={"ticks":0,"inside":0,"escape_x":active_rail.escape_x}
			rail_witness[key].ticks+=1
			var inside:=maxf(ship_before.x,ship.position.x)+12.0>=active_rail.left and minf(ship_before.x,ship.position.x)-12.0<=active_rail.right
			rail_witness[key].inside+=int(inside)
		peak_tier=maxi(peak_tier,scene.run.primary_tier)
	for key in [action,&"steer_left",&"steer_right"]:Input.action_release(key)
	waves.authored_enemy_hit.disconnect(hit);waves.authored_enemy_defeated.disconnect(killed);scene.run.core_damage_accepted.disconnect(contact)
	var terminal:=scene._terminal
	var clear:=terminal!=null and terminal.outcome in [Terminal.Outcome.OFFER,Terminal.Outcome.VICTORY] and waves.budget.ended
	if clear and terminal.outcome==Terminal.Outcome.OFFER:
		var eligible:Array[int]=terminal._offered_salvage if terminal.has_demo_salvage_gate() else terminal.survivors
		var preferred:=eligible.filter(func(part):return terminal.salvage_ids().get(part)==salvage_target)
		terminal.confirm_salvage(preferred[0] if not preferred.is_empty() else eligible[0])
	var recovery=scene._adaptive_pickup if scene._adaptive_pickup!=null else scene._manifest_recovery
	kill_delays.sort()
	var row:={"route":scene.sector_id,"rank":rank,"mouse":mouse,"style":style,"primary":scene._cannon.module_id,"seed":scene.qualification_attempt().seed.root,"source_q":waves.budget._total_q,"settled_q":waves.budget.resolved_q,"clear":clear,"alive":scene.run.is_alive(),"timeout":scene.run.is_alive() and not clear,
		"seconds":snappedf(scene.run.elapsed_time,.001),"preboss":snappedf(preboss,.001),"boss_seconds":snappedf(scene.run.elapsed_time-preboss,.001) if seen_boss else -1.0,"quiet":snappedf(longest_quiet*STEP,.001),"quiet_wave":quiet_wave,"occupied":snappedf(occupied*STEP,.001),"open_seconds":snappedf(opening_ticks*STEP,.001),"peak_threats":peak,"peak_bolts":peak_bolts,
		"hits":accepted[0],"contact_waves":contact_waves,"rail_witness":rail_witness,"shields_spent":accepted[1],"end_tier":scene.run.primary_tier,"peak_tier":peak_tier,"kill_count":kill_delays.size(),"median_kill_after_first_damage":snappedf(kill_delays[kill_delays.size()/2],.001) if not kill_delays.is_empty() else -1.0,
		"offers":recovery.trace.filter(func(r):return r.get("outcome")==Drop.Outcome.OFFERED).size(),"collected":recovery.trace.filter(func(r):return r.get("removed")==&"collected").size(),"capsules":scene._range.capsule_trace.filter(func(r):return r.get("outcome")=="collected").size(),"gates":gates}
	check(waves.validation_errors.is_empty() and (not clear or row.source_q==row.settled_q) and (not require_no_bank or not scene._victory_saved),"Actual route ledger and expected banking scope")
	if reaction!=null:
		var audit:Dictionary=reaction.evidence()
		row.reaction=audit
		if audit.violations!=0 or audit.applied!=maxi(0,audit.submitted-reaction_ticks) or audit.pending!=mini(audit.submitted,reaction_ticks) or (audit.applied>0 and (audit.first_applied_tick!=reaction_ticks or audit.min_delay!=reaction_ticks or audit.max_delay!=reaction_ticks)):
			check(false,"Invalid delayed full-sector command timing")
	print("R16 row ",JSON.stringify(row))
	return row
