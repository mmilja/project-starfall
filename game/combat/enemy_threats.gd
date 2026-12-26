extends RefCounted

const Arena = preload("res://prototype/arena.gd")
const Vanguard = preload("res://prototype/vanguard.gd")
const WaveDirector = preload("res://combat/wave_director.gd")
const Enemy = preload("res://combat/encounters/enemy_definition.gd")
const RunState = preload("res://combat/run_state.gd")
const Intent := preload("res://combat/intent_presentation.gd")

const Demo:=preload("res://combat/strategy/equipment_demo_patterns.gd")

const Dreadnought:=preload("res://combat/strategy/dreadnought_pattern.gd")
const Ghostwing:=preload("res://combat/strategy/ghostwing_pattern.gd")
const Picket:=preload("res://combat/strategy/picket_pattern.gd")
const DirectCadence:=preload("res://combat/strategy/direct_cadence.gd")
const Cadence:=preload("res://combat/strategy/rook_cadence.gd")
const ROOK_INTERVAL := Cadence.BASE_INTERVAL
const ROOK_WARNING := Cadence.WARNING
const ROOK_LANE_HALF_WIDTH := 14.0
const ROOK_COLOR := Color("ff926b")
const NEEDLE_WARNING := 0.85
const NEEDLE_COLOR := Color("ef99fa")
const HEAVY_RADIUS := 13.0
const HEAVY_COLOR := Color("ef99fa")
const BASTION_WARNING := 0.95

signal lane_fired(at: Vector2)
signal picket_fired(at: Vector2, direction:Vector2)
signal ghostwing_fired(at:Vector2)
signal dreadnought_fired(at:Vector2,direction:Vector2)
signal demonstration_fired(at:Vector2,module:StringName,index:int)
signal broadside_fired(at: Vector2, half_spread: float)
signal heavy_fired(at: Vector2)
signal dive_contact
const ThreatSource := preload("res://combat/threat_source.gd")
var emitting_source: ThreatSource

signal dive_contact_source(serial: int, fraction: float)


func _fire_from(enemy: WaveDirector.LiveEnemy, at: Vector2, time: float, output: Signal, half_spread := 0.0) -> void:
	var effect: StringName = &"broadside" if output.get_name()==&"broadside_fired" else (&"heavy_lane" if output.get_name()==&"heavy_fired" else &"volley")
	if enemy.class_plan_selected and (enemy.class_plan==null or not enemy.class_plan.permits_muzzle(effect)):
		return
	emitting_source = ThreatSource.new(ThreatSource.Kind.ENEMY_MUZZLE, enemy.spawn.id, enemy.serial, at, time)
	if output.get_name() == &"broadside_fired":
		output.emit(at, half_spread)
	else:
		output.emit(at)
	if enemy.class_plan_selected and enemy.class_plan!=null:
		enemy.class_plan.confirm(enemy.class_plan.current_action().id,emitting_source)
	emitting_source = null


func advance(enemies: Array[WaveDirector.LiveEnemy], time: float, ship_from: Vector2, ship_to: Vector2) -> void:
	for enemy in enemies:
		if enemy.returning():continue
		var contact_start := 0.0
		if enemy.ambush != null:
			var previous_time := enemy.last_threat_at
			if time <= previous_time:
				continue
			enemy.last_threat_at = time
			var eligible_at := enemy.started_at + enemy.ambush.first_attack
			if enemy.visibility < 1.0 or time <= enemy.first_visible_at or time < eligible_at:
				continue
			contact_start = clampf(inverse_lerp(previous_time, time, eligible_at), 0.0, 1.0)
		if not enemy.spawn.demonstration_module.is_empty():
			var module:=enemy.spawn.demonstration_module
			if enemy.demonstration_index<Demo.count(module) and time+RunState.TIME_EPSILON>=enemy.next_attack_at and enemy.position.y>=0.0 and enemy.visibility>=1.0:
				var at:=enemy.position+Vector2(0,enemy.radius)
				if module==Demo.WARDEN:enemy.core_open_until=time+enemy.spawn.core_open_seconds
				emitting_source=ThreatSource.new(ThreatSource.Kind.ENEMY_MUZZLE,enemy.spawn.id,enemy.serial,at,time)
				demonstration_fired.emit(at,module,enemy.demonstration_index)
				emitting_source=null
				enemy.demonstration_index+=1
				enemy.next_attack_at+=Demo.interval(module)
			continue
		match enemy.definition.behavior:
			Enemy.Behavior.BROADSIDE:
				if not is_finite(enemy.next_attack_at):continue
				var lane := enemy.spawn.broadside_lanes[DirectCadence.pattern_index(enemy.lane_index,2) if enemy.spawn.firing_rate_multiplier==2 else enemy.lane_index]
				if not enemy.lane_locked and time + RunState.TIME_EPSILON >= enemy.next_attack_at - ROOK_WARNING:
					enemy.lane_locked = true
					enemy.lane_origin = enemy.position + Vector2(lane.x, enemy.radius)
				if enemy.lane_locked and time + RunState.TIME_EPSILON >= enemy.next_attack_at:
					_fire_from(enemy, enemy.lane_origin, time, broadside_fired, lane.y * 0.5 - 5.0)
					enemy.lane_locked = false
					if enemy.spawn.firing_rate_multiplier==2:_next_direct(enemy)
					else:
						if enemy.spawn.firing_interval_scale<1.0:
							enemy.lane_index+=1
							enemy.next_attack_at=enemy.next_attack_at+ROOK_INTERVAL*enemy.spawn.firing_interval_scale if enemy.lane_index<enemy.spawn.broadside_lanes.size() else INF
						else:
							enemy.lane_index = (enemy.lane_index + 1) % enemy.spawn.broadside_lanes.size()
							enemy.next_attack_at += ROOK_INTERVAL
			Enemy.Behavior.DREADNOUGHT:
				if enemy.withdrawing() or enemy.visibility<1.0 or enemy.position.y<0.0:continue
				if not enemy.lane_locked and time+RunState.TIME_EPSILON>=enemy.next_attack_at-Dreadnought.WARNING:
					enemy.lane_origin=enemy.position
					enemy.lane_locked=true
				if enemy.lane_locked and time+RunState.TIME_EPSILON>=enemy.next_attack_at:
					if enemy.position.distance_to(enemy.lane_origin)<=.01:
						for ray in Dreadnought.rays(enemy.lane_origin,enemy.radius,DirectCadence.pattern_index(enemy.lane_index,enemy.spawn.firing_rate_multiplier)):
							emitting_source=ThreatSource.new(ThreatSource.Kind.ENEMY_MUZZLE,enemy.spawn.id,enemy.serial,ray.origin,time)
							dreadnought_fired.emit(ray.origin,ray.direction)
							emitting_source=null
					enemy.lane_locked=false
					if enemy.spawn.firing_rate_multiplier==2:_next_direct(enemy)
					else:
						enemy.lane_index+=1
						enemy.next_attack_at=enemy.next_attack_at+Dreadnought.INTERVAL*enemy.spawn.firing_interval_scale if enemy.lane_index<Dreadnought.COUNT else INF
			Enemy.Behavior.GHOSTWING:
				if enemy.withdrawing() or enemy.visibility<1.0 or enemy.position.y<0.0:continue
				if not enemy.lane_locked and time+RunState.TIME_EPSILON>=enemy.next_attack_at-Ghostwing.WARNING:
					enemy.lane_origin=enemy.position+Vector2(0,enemy.radius)
					enemy.lane_locked=true
				if enemy.lane_locked and time+RunState.TIME_EPSILON>=enemy.next_attack_at:
					var muzzle:=enemy.position+Vector2(0,enemy.radius)
					if muzzle.distance_to(enemy.lane_origin)<=.01:
						emitting_source=ThreatSource.new(ThreatSource.Kind.ENEMY_MUZZLE,enemy.spawn.id,enemy.serial,muzzle,time)
						ghostwing_fired.emit(muzzle)
						emitting_source=null
					enemy.lane_locked=false
					if enemy.spawn.firing_rate_multiplier==2:_next_direct(enemy)
					else:enemy.next_attack_at=INF
			Enemy.Behavior.PICKET:
				if enemy.withdrawing() or enemy.visibility<1.0 or enemy.position.y<0.0:continue
				if not enemy.lane_locked and time+RunState.TIME_EPSILON>=enemy.next_attack_at-Picket.WARNING:
					enemy.lane_origin=enemy.position+Vector2(0,enemy.radius)
					enemy.picket_direction=Picket.direction(enemy.lane_origin,ship_to,enemy.definition.picket_aim_slope)
					enemy.lane_locked=true
				if enemy.lane_locked and time+RunState.TIME_EPSILON>=enemy.next_attack_at:
					# Admission holds the real body still through the tell and fire.
					var muzzle:=enemy.position+Vector2(0,enemy.radius)
					if muzzle.distance_to(enemy.lane_origin)<=.01:
						emitting_source=ThreatSource.new(ThreatSource.Kind.ENEMY_MUZZLE,enemy.spawn.id,enemy.serial,muzzle,time)
						picket_fired.emit(muzzle,enemy.picket_direction)
						emitting_source=null
					enemy.lane_locked=false
					if enemy.spawn.firing_rate_multiplier==2:_next_direct(enemy)
					else:enemy.next_attack_at=INF
			Enemy.Behavior.ROOK:
				if time + RunState.TIME_EPSILON >= enemy.next_attack_at:
					if (enemy.spawn.firing_rate_multiplier==2 or enemy.spawn.firing_interval_scale<1.0) and (not enemy.route.exits_on_completion or enemy.required):
						enemy.next_attack_at+=ROOK_INTERVAL*enemy.spawn.firing_interval_scale/float(enemy.spawn.firing_rate_multiplier*enemy.spawn.rook_cadence_multiplier)
					elif enemy.spawn.firing_rate_multiplier==2 or enemy.spawn.firing_interval_scale<1.0:
						var rate_clocks:=Cadence.visible_clocks(enemy.ambush.first_attack if enemy.ambush!=null else enemy.spawn.attack_at_seconds,enemy.route,enemy.spawn.rook_cadence_multiplier,enemy.spawn.firing_rate_multiplier,enemy.ambush.reveal_start if enemy.ambush!=null else 0.0,enemy.spawn.firing_interval_scale)
						if enemy.command_resume_at>=0.0 or enemy.command_first_at>=0.0:
							if enemy.command_resume_at>=0.0:enemy.next_attack_at=enemy.command_resume_at;enemy.command_resume_at=-1.0
							else:enemy.next_attack_at+=ROOK_INTERVAL*enemy.spawn.firing_interval_scale/float(enemy.spawn.firing_rate_multiplier*enemy.spawn.rook_cadence_multiplier)
							if rate_clocks.is_empty() or enemy.next_attack_at>enemy.started_at+float(rate_clocks.back())+.000001:enemy.next_attack_at=INF
						else:
							enemy.rook_cadence_index+=1
							enemy.next_attack_at=enemy.started_at+rate_clocks[enemy.rook_cadence_index] if enemy.rook_cadence_index<rate_clocks.size() else INF
					elif enemy.spawn.rook_cadence_multiplier>1:
						var clocks:=Cadence.clocks(enemy.spawn.attack_at_seconds,enemy.route.travel_seconds,enemy.spawn.rook_cadence_multiplier,enemy.spawn.firing_interval_scale)
						enemy.rook_cadence_index+=1
						enemy.next_attack_at=enemy.started_at+clocks[enemy.rook_cadence_index] if enemy.rook_cadence_index<clocks.size() else INF
					elif enemy.command_resume_at>=0.0:
						enemy.next_attack_at=enemy.command_resume_at
						enemy.command_resume_at=-1.0
					else:enemy.next_attack_at += ROOK_INTERVAL*enemy.spawn.firing_interval_scale
					if enemy.position.y >= 0.0:
						_fire_from(enemy, enemy.position + Vector2(0, enemy.radius), time, lane_fired)
			Enemy.Behavior.NEEDLE, Enemy.Behavior.WRAITH:
				var sweeping := enemy.definition.behavior == Enemy.Behavior.WRAITH
				var diving := time >= enemy.next_attack_at and time <= enemy.next_attack_at + enemy.spawn.dive_seconds
				var permitted: bool = not enemy.class_plan_selected or (enemy.class_plan!=null and enemy.class_plan.permits_motion(&"sweep" if sweeping else &"dive"))
				if permitted and not enemy.dive_contact and (sweeping or diving):
					var radius := Vanguard.CONTACT_RADIUS + enemy.radius
					var end := enemy.position - ship_to
					var start := (enemy.previous_position - ship_from).lerp(end, contact_start)
					var closest := Geometry2D.get_closest_point_to_segment(Vector2.ZERO, start, end)
					if closest.length_squared() <= radius * radius:
						enemy.dive_contact = true
						dive_contact.emit()
						dive_contact_source.emit(enemy.serial, _dive_fraction(start, end, radius, contact_start))
			Enemy.Behavior.BASTION:
				if enemy.spawn.firing_rate_multiplier==1 and enemy.spawn.expert_defense_cycles>0 and enemy.expert_defense_commits>=enemy.spawn.expert_defense_cycles:continue
				if time + RunState.TIME_EPSILON >= enemy.next_attack_at:
					if enemy.spawn.firing_rate_multiplier==2 and (not enemy.route.exits_on_completion or enemy.required):enemy.next_attack_at+=enemy.spawn.attack_interval_seconds*.5
					elif enemy.spawn.firing_rate_multiplier==2:_next_direct(enemy)
					else:enemy.next_attack_at += enemy.spawn.attack_interval_seconds
					if enemy.position.y >= 0.0:
						enemy.core_open_until = time + enemy.spawn.core_open_seconds/float(enemy.spawn.firing_rate_multiplier)
						if enemy.spawn.expert_defense_cycles>0:
							enemy.expert_defense_commits+=1
							if enemy.spawn.firing_rate_multiplier==1 and enemy.expert_defense_commits>=enemy.spawn.expert_defense_cycles:enemy.next_attack_at=INF
						_fire_from(enemy, enemy.position + Vector2(0, enemy.radius), time, heavy_fired)


func _next_direct(enemy:WaveDirector.LiveEnemy)->void:
	var clocks:=DirectCadence.clocks(enemy.spawn,enemy.route,enemy.definition.behavior,2)
	enemy.lane_index+=1
	enemy.next_attack_at=enemy.started_at+clocks[enemy.lane_index] if enemy.lane_index<clocks.size() else INF


func draw(canvas: Node2D, enemies: Array[WaveDirector.LiveEnemy], time: float, field_bottom: float, field_left := 0.0, field_right := float(Arena.FIELD_SIZE.x), visual: Dictionary = {}) -> void:
	var high: bool = visual.get("High contrast", false)
	var extra := 2.0 if visual.get("Warning outlines", false) else 0.0
	var needle := Color.WHITE if high else NEEDLE_COLOR
	var rook := Color.WHITE if high else ROOK_COLOR
	for enemy in enemies:
		if enemy.returning():continue
		if enemy.visibility>=1.0 and not enemy.withdrawing() and enemy.route.has_method("local_turn_tell"):
			var tell:Dictionary=enemy.route.local_turn_tell(time-enemy.started_at)
			if not tell.is_empty() and tell.anchor.is_equal_approx(enemy.position) and enemy.position.y>=0.0:
				Intent.evasive_turn(canvas,enemy.position,enemy.radius,tell.direction,visual)
		if enemy.definition.behavior == Enemy.Behavior.WRAITH:
			if sweep_warning_active(enemy):
				var from_left := enemy.route.points[0].x < (field_left + field_right) * 0.5
				if enemy.ambush != null:
					from_left = enemy.ambush.side == AmbushEvent.Side.LEFT
				var direction := Vector2.RIGHT if from_left else Vector2.LEFT
				var edge := Vector2(field_left if from_left else field_right, enemy.position.y)
				# Keep the real warning side and lane, but mark it with motion
				# streaks rather than a large UI arrow on top of the scenery.
				var ink := Color(needle, 1.0 if high or extra > 0.0 else .86)
				canvas.draw_line(edge, edge + direction * 34.0, ink, 3.0 + extra, true)
				for dy in [-7.0, 7.0]:
					var start := edge + Vector2(0, dy)
					canvas.draw_line(start, start + direction * 19.0, ink, 2.0 + extra, true)
			continue
		var until_attack := enemy.next_attack_at - time
		if until_attack <= 0.0:
			continue
		if not enemy.spawn.demonstration_module.is_empty():
			if until_attack<=Demo.warning(enemy.spawn.demonstration_module) and enemy.position.y>=0.0:
				var muzzle:=enemy.position+Vector2(0,enemy.radius)
				if enemy.spawn.demonstration_module==Demo.RACK and enemy.demonstration_index==0:
					for angle in [-Demo.RACK_HALF_ANGLE,Demo.RACK_HALF_ANGLE]:
						var ray:=Vector2.DOWN.rotated(angle)
						canvas.draw_line(muzzle,muzzle+ray*((field_bottom-muzzle.y)/ray.y),Color(rook,.45),2.0+extra,true)
				if enemy.spawn.demonstration_module==Demo.INTERCEPT and enemy.demonstration_index<Demo.count(Demo.INTERCEPT):
					canvas.draw_arc(muzzle,Demo.INTERCEPT_RANGE,PI/4,3*PI/4,32,Color(rook,.5),2.0+extra,true)
				if enemy.spawn.demonstration_module==Demo.RELAY and enemy.demonstration_index==0:
					var pod:=muzzle+Vector2.DOWN*Demo.POD_ANCHOR
					canvas.draw_line(muzzle,pod,Color(rook,.55),2.0+extra,true)
					for ray in Demo.pod_rays():
						canvas.draw_line(pod,pod+ray*((field_bottom-pod.y)/ray.y),Color(rook,.4),2.0+extra,true)
				if enemy.spawn.demonstration_module==Demo.ANCHOR and enemy.demonstration_index==0:
					canvas.draw_line(muzzle+Vector2(-76,510),muzzle+Vector2(76,510),Color(rook,.55),2.0+extra,true)
				if enemy.spawn.demonstration_module==Demo.SWEEP and enemy.demonstration_index==0:
					var path:=Demo.disc_route(muzzle)
					canvas.draw_polyline(path,Color(rook,.55),2.0+extra,true)
				if enemy.spawn.demonstration_module==Demo.THREADBEAM and enemy.demonstration_index==0:
					canvas.draw_line(muzzle,Vector2(muzzle.x,field_bottom),Color(rook,.55),2.0+extra,true)
				for ray in Demo.shots(enemy.spawn.demonstration_module,enemy.demonstration_index):
					var start:Vector2=muzzle+ray.offset
					var velocity:Vector2=ray.velocity
					if ray.has("split"):
						var split_at:=start+velocity.normalized()*float(ray.split)
						canvas.draw_line(start,split_at,Color(rook,.55),2.0+extra,true)
						for child in Demo.split_velocities(velocity):
							var end:=split_at+child*((field_bottom-split_at.y)/child.y)
							canvas.draw_line(split_at,end,Color(rook,.55),2.0+extra,true)
					else:
						var end:=start+velocity*((field_bottom-start.y)/velocity.y)
						canvas.draw_line(start,end,Color(rook,.55),2.0+extra,true)
			continue
		match enemy.definition.behavior:
			Enemy.Behavior.DREADNOUGHT:
				if enemy.lane_locked and until_attack<=Dreadnought.WARNING and enemy.visibility>=1.0:
					for ray in Dreadnought.rays(enemy.lane_origin,enemy.radius,DirectCadence.pattern_index(enemy.lane_index,enemy.spawn.firing_rate_multiplier)):
						canvas.draw_circle(ray.origin,3.0+extra,rook)
						canvas.draw_line(ray.origin+ray.direction*4,ray.origin+ray.direction*22,rook,2.0+extra,true)
			Enemy.Behavior.GHOSTWING:
				if enemy.lane_locked and until_attack<=Ghostwing.WARNING and enemy.visibility>=1.0:
					# Three compact directional marks at the physical endpoint.
					for ray in Ghostwing.directions():
						canvas.draw_line(enemy.lane_origin+ray*4,enemy.lane_origin+ray*20,rook,2.0+extra,true)
			Enemy.Behavior.PICKET:
				if enemy.lane_locked and until_attack<=Picket.WARNING and enemy.visibility>=1.0:
					# Local fitted muzzle flash and short directional cue; no lane UI.
					var ink:=rook
					var muzzle:=enemy.lane_origin
					canvas.draw_circle(muzzle,3.0+extra,ink)
					canvas.draw_line(muzzle,muzzle+enemy.picket_direction*23.0,ink,2.0+extra,true)
			Enemy.Behavior.ROOK:
				if until_attack <= ROOK_WARNING and enemy.position.y >= 0.0:
					var start := enemy.position + Vector2(-ROOK_LANE_HALF_WIDTH, enemy.radius)
					var lane := Rect2(start, Vector2(2.0 * ROOK_LANE_HALF_WIDTH, field_bottom - start.y))
					if not visual.get("Core threat sources", false) and not Intent.hides(enemy.definition.behavior, WaveDirector.intent_jammed(enemy, enemies), &"rook_lane"):
						canvas.draw_rect(lane, Color(rook, 0.14))
						canvas.draw_rect(lane.grow(-1.0), rook, false, 2.0 + extra)
					if enemy.visibility >= 1.0:
						Intent.rook_barrels(canvas, enemy.position, enemy.radius, visual)
			Enemy.Behavior.NEEDLE:
				if until_attack <= NEEDLE_WARNING:
					_draw_dive_warning(canvas, enemy, visual)
			Enemy.Behavior.BASTION:
				if until_attack <= BASTION_WARNING and enemy.position.y >= 0.0:
					draw_heavy_warning(canvas, enemy.position + Vector2(0, enemy.radius), field_bottom, visual)


func draw_heavy_warning(canvas: Node2D, origin: Vector2, field_bottom: float, visual: Dictionary = {}) -> void:
	var heavy := Color.WHITE if visual.get("High contrast", false) else HEAVY_COLOR
	var extra := 2.0 if visual.get("Warning outlines", false) else 0.0
	for x in [origin.x - HEAVY_RADIUS, origin.x + HEAVY_RADIUS]:
		canvas.draw_dashed_line(Vector2(x, origin.y), Vector2(x, field_bottom), heavy, 2.0 + extra, 9.0, true, true)
	if visual.get("Core threat sources", false):
		# Distinct hazard notch without a full solid block or text overlay.
		canvas.draw_polyline(PackedVector2Array([origin+Vector2(-9,27),origin+Vector2(0,36),origin+Vector2(9,27)]),heavy,2.0+extra,true)
	else:
		canvas.draw_string(ThemeDB.fallback_font, origin + Vector2(-85, 55), "Unblockable",
				HORIZONTAL_ALIGNMENT_CENTER, 170, 20, heavy)


func _draw_dive_warning(canvas: Node2D, enemy: WaveDirector.LiveEnemy, visual: Dictionary = {}) -> void:
	var needle := Color.WHITE if visual.get("High contrast", false) else NEEDLE_COLOR
	var extra := 2.0 if visual.get("Warning outlines", false) else 0.0
	const SEGMENTS := 12
	var attack_start := enemy.spawn.attack_at_seconds
	if enemy.ambush != null:
		attack_start = enemy.ambush.first_attack - enemy.ambush.reveal_start
	var previous := enemy.route.position_at(attack_start)
	for index in range(1, SEGMENTS + 1):
		var route_time := attack_start + enemy.spawn.dive_seconds * index / SEGMENTS
		var next := enemy.route.position_at(route_time)
		if previous != next:
			# All twelve original attack samples still render. Use a fine
			# solid edge with a local backing for contrast, not debug dashes.
			var strong: bool = visual.get("High contrast",false) or extra > 0.0
			var ink := Color(needle,1.0 if strong else .82)
			canvas.draw_line(previous,next,Color("22172a"),3.25 + extra,true)
			canvas.draw_line(previous,next,ink,1.75 + extra,true)
		previous = next


func sweep_warning_active(enemy: WaveDirector.LiveEnemy) -> bool:
	return enemy.position == enemy.route.points[0]


# Entry in the swept relative segment, expressed in the whole physics step.
func _dive_fraction(from: Vector2, to: Vector2, radius: float, clipped_start: float) -> float:
	var local := 0.0 if from.length_squared() <= radius * radius else Geometry2D.segment_intersects_circle(from, to, Vector2.ZERO, radius)
	return lerpf(clipped_start, 1.0, local) if local >= 0.0 else -1.0
