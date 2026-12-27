extends "c30r_armada_qualification_smoke.gd"
const Lab:=preload("res://rc/test_lab.gd")
const Scope:=preload("res://rc/private_scope.gd")
const MAX_TICKS:=9600 # 160s diagnostic ceiling; never changes the game
const RANKS:=[1,3,5,8,10]
var prefer_moved_recovery:=false
var safe_rail_pickup_focus:=false
var protected_priority_focus:=false
var exclusive_priority_focus:=false
# Opt-in second reference policy for L13. All earlier callers retain the
# original exact direct-aim behavior; this is never a gameplay mutation.
var roster_geometry_aim:=false
# Explicit full-route qualification policy; old fixtures retain exact behavior.
var hold_boss_primary:=false

func primary_travel(scene:Sortie,dy:float)->float:
	if roster_geometry_aim and scene._cannon.module_id=="threadbeam":return 0.0
	return maxf(0.0,dy)/(480.0 if scene._cannon.module_id=="plasma_spreader" else 800.0)

func primary_target_x(scene:Sortie,center:Vector2)->float:
	if not roster_geometry_aim:return center.x
	var tier:=scene.run.primary_tier
	var muzzle:Vector2=(scene.global_transform.affine_inverse()*scene._muzzle.global_transform).origin
	var dy:=maxf(0.0,muzzle.y-center.y)
	var lateral:=0.0
	match scene._cannon.module_id:
		"crossline_cannon":
			# Aim one alternating branch, not both sides on each tick.
			# Choose a common authored lane, without predicting exact
			# internal cooldown, next attack or enemy RNG.
			var angle:=6.0+3.0*clampi(tier,1,3) if tier<=3 else (17.0 if tier<=10 else 12.0)
			lateral=6.0+dy*tan(deg_to_rad(angle))
		"flare_cannon":
			# Neutral held fork: use representative authored odd/near
			# geometry, not an exact reentry/cadence optimisation.
			var split:=224.0 if tier<=3 else (208.0 if tier<=5 else (192.0 if tier<10 else (176.0 if tier==10 else 160.0)))
			var angle:=15.0 if tier<=4 else (17.0 if tier<10 else 12.0)
			lateral=maxf(0.0,dy-split)*tan(deg_to_rad(angle))
		_:return center.x
	var left:=clampf(center.x-lateral,LEFT,RIGHT)
	var right:=clampf(center.x+lateral,LEFT,RIGHT)
	return left if absf(left-scene._ship.position.x)<=absf(right-scene._ship.position.x) else right


func seeded_shapes(route:String)->Dictionary:
	match route:
		Fit.ROUTE:return roots()
		Fit.COLONY:return colony_roots()
		Fit.CRIMSON:return crimson_roots()
		Fit.HIVE:return hive_roots()
		Fit.HORIZON:return horizon_roots()
		_:return armada_roots()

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
				var travel:=primary_travel(scene,ship.position.y-enemy.position.y)
				var age:=scene.run.elapsed_time-enemy.started_at+travel
				if enemy.ambush!=null:age-=enemy.ambush.reveal_start
				var future:=waves.cyclic_position_at(enemy,scene.run.elapsed_time+travel) if enemy.cyclic else enemy.route.position_at(age)
				var aim_x:=primary_target_x(scene,future)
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
					target=(610.0 if careful else 575.0) if enemy.route.points[0].x<360 else (110.0 if careful else 145.0);break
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

func verify()->void:
	root.size=Vector2i(720,960)
	check(Scope.editor_requested(),"Private source scope")
	var live:=root.get_node("LocalProfile")
	var untouched:Dictionary=live.profile.duplicate(true)
	var lab:=Lab.fresh()
	if lab==null:quit(1);return
	var before:Dictionary=lab.profile.duplicate(true)
	var rows:=0
	var fast_high:=0
	var fast_under:=0
	for route in Session.CHAIN:
		var shapes:=seeded_shapes(route)
		var keys:=shapes.keys();keys.sort()
		for rank in RANKS:
			for mouse in [false,true]:
				var draft:=Fit.current_draft(lab)
				var scene:=Lab.mount(lab,"Normal",route,rank,draft) as Sortie
				var key=keys[0 if RANKS.find(rank)%2==0 else keys.size()-1]
				scene._normal_campaign._diagnostic_seed=Seed.derive(shapes[key],Seed.NORMAL)
				root.add_child(scene);scene.set_physics_process(false);scene._ship.set_physics_process(false)
				var row:=play_row(scene,mouse,rank,"fast")
				if rank>=8 and row.clear:
					fast_high+=1;fast_under+=int(row.seconds<120.0)
				rows+=1
				scene.queue_free();await process_frame
		for style in ["selected","delayed"]:
			var draft:=Fit.current_draft(lab)
			if style=="selected":draft.gear.primary="plasma_spreader"
			var scene:=Lab.mount(lab,"Normal",route,8,draft) as Sortie
			scene._normal_campaign._diagnostic_seed=Seed.derive(shapes[keys.back()],Seed.NORMAL)
			root.add_child(scene);scene.set_physics_process(false);scene._ship.set_physics_process(false)
			play_row(scene,true,8,style);rows+=1
			scene.queue_free();await process_frame
	check(lab.profile==before and live.profile==untouched and rows==72 and fast_high>0,"72 actual baseline cases, zero banking")
	print("R16 actual Core baseline rows=%d high_clears=%d under_120=%d failures=%d"%[rows,fast_high,fast_under,failures])
	lab.free();quit(int(failures>0))
