extends RefCounted

signal primary_enemy_damage(id: StringName)
signal adaptive_offer_removed(id: StringName, reason: StringName)
signal equipment_collected(id: StringName, display_name: String)
const Bulwark:=preload("res://combat/strategy/bulwark_pattern.gd")
const PickupArt := preload("res://combat/pickup_presentation.gd")
const FeedbackVisual := preload("res://combat/combat_feedback_visual.gd")

const Intent := preload("res://combat/intent_presentation.gd")
const Presentation := preload("res://combat/enemy_presentation.gd")
const ProjectileStream := preload("res://shared/projectile_stream.gd")

const RunState = preload("res://combat/run_state.gd")
const Vanguard = preload("res://prototype/vanguard.gd")
const Utility := preload("res://combat/utility_progression.gd")
const WaveDirector = preload("res://combat/wave_director.gd")
const Enemy = preload("res://combat/encounters/enemy_definition.gd")

const TARGET_COLOR := Color("a2b3c9")
const CARRIER_COLOR := Color("f6d489")
const RELAY_COLOR := Color("81c7ff")
const BASTION_ARMOR_COLOR := Color("b4bacc")
const BASTION_OPEN_COLOR := Color("b1fab6")
const PICKUP_SPEED := 200.0
const PICKUP_EDGE_DRIFT := 96.0
const Field := preload("res://combat/combat_field.gd")
const PICKUP_RADIUS := 14.0
const PICKUP_COLORS := [Color("97e9ba"), Color("8ee3ec"), Color("f6d489"), Color("edafff")]
const PICKUP_MARKS := ["W", "S", "M", "+"]


class FallingPickup:
	var kind: RunState.Pickup
	var position: Vector2
	var adaptive_id: StringName
	var expires_after_wave := -1
	var fall_speed := PICKUP_SPEED
	var reach_at_spawn := -1.0
	var birth_position: Vector2
	var birth_time := 0.0
	var provenance: StringName
	var origin_id: StringName
	var physical := false

	func _init(type: RunState.Pickup, origin: Vector2) -> void:
		kind = type
		position = origin
		birth_position=origin

class RecoveryCapsule:
	var id: StringName
	var display_name: String
	var birth_position: Vector2
	var position: Vector2
	var birth_time: float
	var proof: StringName

	func _init(key: StringName, label: String, at: Vector2, time: float, source: StringName)->void:
		id=key;display_name=label;position=at;birth_position=at;birth_time=time;proof=source

var _capsules: Array[RecoveryCapsule] = []
var capsule_trace: Array[Dictionary] = []
var owned_recovery: Array = []


var _run: RunState
var _director: WaveDirector
var _pickups: Array[FallingPickup] = []
var _visual_events: Array[Dictionary] = []
var utility_playfield := Rect2()
var suppress_authored_weapon_pickups := false
var physical_drop_origins := false
var utility_pickup_candidate: Utility


func _init(run: RunState, director: WaveDirector) -> void:
	_run = run
	_director = director
	_director.pickup_spawned.connect(_add_pickup)
	_director.recovery_capsule_spawned.connect(_spawn_capsule)
	_director.authored_enemy_defeated.connect(_defeat_visual)


const MARK_SECONDS := 2.0
const MARK_BONUS := 3
var marked_target: Object
var marked_part := -1
var mark_until := 0.0
var mark_duration := MARK_SECONDS


func clear_mark() -> void:
	marked_target = null
	marked_part = -1


func update_mark() -> void:
	if not is_instance_valid(marked_target) or _run.elapsed_time >= mark_until:
		clear_mark()
	elif marked_part < 0 and marked_target not in _director.live_enemies:
		clear_mark()
	elif marked_part >= 0 and marked_target.hp[marked_part] <= 0:
		clear_mark()


func resolve_contact(target: Object, part: int, damage: int, primary: bool, dart: bool, duration := MARK_SECONDS) -> void:
	if dart:
		marked_target = target
		marked_part = part
		mark_duration = clampf(duration, 1.6, 2.8)
		mark_until = _run.elapsed_time + mark_duration
		return
	if primary and target == marked_target and part == marked_part and _run.elapsed_time < mark_until:
		if part >= 0 or _director.can_damage(target):
			clear_mark()
			damage += MARK_BONUS
	if part >= 0:
		target.damage_part(part, damage)
	else:
		_director.damage(target, damage)
	update_mark()


func _defeat_visual(_wave: int, source: StringName, at: Vector2) -> void:
	if not physical_drop_origins or not _run.is_alive():
		return
	# The real volatile cell is the important readable information after
	# its owner's death; never decorate or obscure that live hazard.
	for fuse in _director.volatile_fuses():
		if fuse.source == source and fuse.origin == at:
			return
	FeedbackVisual.add(_visual_events, at, _run.elapsed_time, Color("e6c6a1"), false, _director._field)


func _pickup_visual(kind: int, before: Dictionary, at: Vector2, bounds: Rect2) -> void:
	if not physical_drop_origins:
		return
	var actual_kind := kind
	if kind == RunState.Pickup.WEAPON and _run.primary_tier == int(before.primary):
		actual_kind = RunState.Pickup.SCORE
	if _run.pickup_values() == before:
		return # capped ammo consumed without any benefit
	FeedbackVisual.add(_visual_events, at, _run.elapsed_time, PICKUP_COLORS[actual_kind], true, bounds)


func reset() -> void:
	_pickups.clear()
	_visual_events.clear()
	_capsules.clear()
	capsule_trace.clear()
	clear_mark()


# Only used during one synchronous volley. Keep the director's original
# live list and order. Plate and Bulwark geometry always takes the full path.
var _primary_bounds := false

func begin_primary_bounds() -> void:
	for enemy in _director.live_enemies:
		if not enemy.plate_normal.is_zero_approx() or enemy.definition.behavior == Enemy.Behavior.BULWARK:
			enemy.primary_sweep = Rect2()
		else:
			# One extra playfield pixel guards endpoint rounding.
			enemy.primary_sweep = Rect2(enemy.previous_position, enemy.position - enemy.previous_position).abs().grow(enemy.radius + 1.0)
	_primary_bounds = true


func end_primary_bounds() -> void:
	_primary_bounds = false


func hit_profiled(shot: ProjectileStream.Shot, from: Vector2, to: Vector2, terminal = null) -> bool:
	return hit_target(from,to,shot.profile_payload,terminal,true,false,shot,MARK_SECONDS,shot.contact_t0,shot.contact_t1)


func hit_target(from: Vector2, to: Vector2, damage: int, terminal = null, primary := false, dart := false,
		shot: ProjectileStream.Shot = null, duration := MARK_SECONDS, t0 := 0.0, t1 := 1.0) -> bool:
	# A split movement step sees only the target motion during its own slice.
	# The original whole-frame path retains its exact endpoints.
	var sliced:=t0!=0.0 or t1!=1.0
	var boss: Vector2 = terminal.first_moving_contact(from, to,t0,t1) if terminal != null else Vector2(-1, INF)
	var first := boss.y
	var target: WaveDirector.LiveEnemy
	var use_bounds := _primary_bounds and primary and not sliced and not dart and terminal == null
	var sweep := Rect2(from, to - from).abs() if use_bounds else Rect2()
	for enemy in _director.live_enemies:
		if enemy.visibility < 1.0 or (dart and not _director.can_damage(enemy)) or (shot != null and enemy.serial in shot.pierced_serials):
			continue
		if use_bounds and enemy.primary_sweep.size.x > 0.0 and not sweep.intersects(enemy.primary_sweep, true):
			continue
		var start := from - (enemy.previous_position.lerp(enemy.position,t0) if sliced else enemy.previous_position)
		var end := to - (enemy.previous_position.lerp(enemy.position,t1) if sliced else enemy.position)
		var body := 0.0 if start.length_squared() <= enemy.radius ** 2 else Geometry2D.segment_intersects_circle(start, end, Vector2.ZERO, enemy.radius)
		var plate := INF
		if not enemy.plate_normal.is_zero_approx():
			var center := enemy.plate_normal * (enemy.radius + 6)
			var edge := enemy.plate_normal.orthogonal() * (enemy.radius + 4)
			var point = Geometry2D.segment_intersects_segment(start, end, center - edge, center + edge)
			if point != null:
				plate = start.distance_to(point) / start.distance_to(end)
		elif not dart and enemy.definition.behavior==Enemy.Behavior.BULWARK and _director.bulwark_ally(enemy)!=null:
			var endpoints:=Bulwark.relative_endpoints(enemy.radius)
			var point=Geometry2D.segment_intersects_segment(start,end,endpoints[0],endpoints[1])
			if point!=null and start.distance_to(end)>0.000001:plate=start.distance_to(point)/start.distance_to(end)
		if body >= 0 and body < first and body <= plate:
			first = body
			target = enemy
		if not dart and plate < first:
			first = plate
			target = null
	var first_mine: WaveDirector.Mine
	for mine in _director.mines:
		var fraction := mine.contact_fraction(from, to)
		if not dart and fraction >= 0 and fraction < first:
			first_mine = mine
			first = fraction
	# A resolution can mutate the wave or trigger recursive pierce. Fall
	# back to exact tests for the remainder of that volley before resolving.
	if first < INF:
		_primary_bounds = false
	if first_mine != null:
		_director.remove_defused_mine(first_mine)
	elif boss.x >= 0 and first == boss.y:
		resolve_contact(terminal, int(boss.x), damage, primary, dart, duration)
	elif target != null:
		# Only a small, exposed, non-carrier ordinary game enemy can
		# consume a single pierce. Armor, boss parts, mines and required
		# carriers remain stopping contacts.
		var pierce := shot != null and shot.profile_pierces > 0 and not target.required and target.radius <= 15.0 and target.plate_normal.is_zero_approx() and target.definition.behavior in [Enemy.Behavior.TARGET,Enemy.Behavior.NEEDLE] and _director.can_damage(target)
		var health_before: int = target.health
		resolve_contact(target, -1, damage, primary, dart, duration)
		if primary and target.health < health_before:
			primary_enemy_damage.emit(target.spawn.id)
		if pierce:
			shot.profile_pierces -= 1
			shot.pierced_serials.append(target.serial)
			# Re-query the same swept segment excluding the accepted
			# target, so a second nearby contact is still resolved.
			return hit_target(from,to,damage,terminal,primary,dart,shot,duration,t0,t1)
	return first < INF


func advance_pickups(delta: float, bounds: Rect2, ship_from: Vector2, ship_to: Vector2) -> void:
	var stock_radius := Vanguard.CONTACT_RADIUS + PICKUP_RADIUS
	for index in range(_pickups.size() - 1, -1, -1):
		var pickup := _pickups[index]
		var next_position := pickup.position + Vector2.DOWN * (pickup.fall_speed * delta)
		if pickup.physical:
			# Born at the exact location even when a lethal hit clips
			# an edge entrant. Drift gradually into the reachable strip.
			var reachable:=clampf(pickup.position.x,bounds.position.x+Field.EDGE_INSET,bounds.end.x-Field.EDGE_INSET)
			next_position.x=move_toward(pickup.position.x,reachable,PICKUP_EDGE_DRIFT*delta)
		var closest := Geometry2D.get_closest_point_to_segment(Vector2.ZERO,
				pickup.position - ship_from, next_position - ship_to)
		var bonus := _pickup_bonus(pickup) if bounds.has_point(pickup.position) else 0.0
		var collect_radius := stock_radius + bonus
		var collected := false
		if closest.length_squared() <= collect_radius * collect_radius:
			var before := _run.pickup_values() if physical_drop_origins else {}
			collected = _run.collect_pickup(pickup.kind)
			if collected:
				_pickup_visual(pickup.kind, before, pickup.position, bounds)
		if collected or (next_position.y>bounds.end.y if pickup.physical else not bounds.has_point(next_position)):
			_pickups.remove_at(index)
			if not pickup.adaptive_id.is_empty():
				adaptive_offer_removed.emit(pickup.adaptive_id, &"collected" if collected else &"missed")
		else:
			pickup.position = next_position
	_advance_capsules(delta,bounds,ship_from,ship_to)


func _spawn_capsule(id: StringName,label: String,at: Vector2,proof: StringName)->void:
	if not physical_drop_origins or not _run.is_alive():return
	if id in owned_recovery or _run.pending_unlocks.has(id) or _capsules.any(func(c):return c.id==id):
		capsule_trace.append({"id":id,"outcome":"already_owned_or_pending","position":at,"proof":proof})
		return
	_capsules.append(RecoveryCapsule.new(id,label,at,_run.elapsed_time,proof))
	capsule_trace.append({"id":id,"outcome":"spawned","position":at,"proof":proof})


func _advance_capsules(delta: float,bounds: Rect2,ship_from: Vector2,ship_to: Vector2)->void:
	if not _run.is_alive():
		expire_capsules(&"fatal")
		return
	for index in range(_capsules.size()-1,-1,-1):
		var capsule:=_capsules[index]
		var next:=capsule.position+Vector2.DOWN*PICKUP_SPEED*delta
		var reachable:=clampf(capsule.position.x,bounds.position.x+Field.EDGE_INSET,bounds.end.x-Field.EDGE_INSET)
		next.x=move_toward(capsule.position.x,reachable,PICKUP_EDGE_DRIFT*delta)
		var closest:=Geometry2D.get_closest_point_to_segment(Vector2.ZERO,capsule.position-ship_from,next-ship_to)
		if closest.length_squared()<=(Vanguard.CONTACT_RADIUS+PICKUP_RADIUS)**2:
			var already_pending := _run.pending_unlocks.has(capsule.id)
			_run.record_recovery(capsule.id,capsule.display_name)
			if not already_pending and _run.pending_unlocks.has(capsule.id):
				FeedbackVisual.add(_visual_events, capsule.position, _run.elapsed_time, PickupArt.gear_ink(capsule.id,false), true, bounds)
			capsule_trace.append({"id":capsule.id,"outcome":"collected","position":capsule.position})
			_capsules.remove_at(index)
			equipment_collected.emit(capsule.id,capsule.display_name)
		elif next.y>bounds.end.y:
			capsule_trace.append({"id":capsule.id,"outcome":"missed","position":capsule.position})
			_capsules.remove_at(index)
		else:capsule.position=next


func expire_capsules(reason: StringName)->void:
	for item in _capsules:capsule_trace.append({"id":item.id,"outcome":String(reason),"position":item.position})
	_capsules.clear()


func _add_pickup(kind: RunState.Pickup, position: Vector2) -> void:
	if not suppress_authored_weapon_pickups or kind != RunState.Pickup.WEAPON:
		var pickup:=_pickup_at(kind,position)
		if physical_drop_origins and not _director.pickup_origin_context.is_empty():
			pickup.provenance=_director.pickup_origin_context.proof
			pickup.origin_id=_director.pickup_origin_context.source
		_pickups.append(pickup)


## Snapshot travel at physical creation, never in the C04 reward evaluator.
func _pickup_at(kind: RunState.Pickup, at: Vector2) -> FallingPickup:
	var pickup := FallingPickup.new(kind, at)
	pickup.physical=physical_drop_origins
	pickup.birth_time=_run.elapsed_time
	if utility_pickup_candidate != null:
		pickup.fall_speed = utility_pickup_candidate.fall_speed(kind, PICKUP_SPEED)
		if utility_pickup_candidate.freeze_missile_reach(kind):
			pickup.reach_at_spawn = utility_pickup_candidate.reach_bonus(kind)
	return pickup


func _pickup_bonus(pickup: FallingPickup) -> float:
	if utility_pickup_candidate == null:
		return 0.0
	if pickup.reach_at_spawn >= 0.0:
		return pickup.reach_at_spawn if utility_playfield.has_point(pickup.position) else 0.0
	return utility_pickup_candidate.reach_bonus(pickup.kind)


func has_adaptive_offer() -> bool:
	return _pickups.any(func(item: FallingPickup) -> bool: return not item.adaptive_id.is_empty())


func add_adaptive_offer(id: StringName, position: Vector2, wave: int, proof := &"", source_actor := &"") -> void:
	assert(not id.is_empty() and not has_adaptive_offer(), "One adaptive offer at a time")
	var pickup := _pickup_at(RunState.Pickup.WEAPON, position)
	pickup.adaptive_id = id
	pickup.origin_id=id if source_actor.is_empty() else source_actor
	pickup.provenance=proof
	pickup.expires_after_wave = wave
	_pickups.append(pickup)


func expire_adaptive_offer(id: StringName, reason: StringName) -> void:
	for index in range(_pickups.size()-1,-1,-1):
		if not id.is_empty() and _pickups[index].adaptive_id==id:
			_pickups.remove_at(index)
			adaptive_offer_removed.emit(id,reason)
			return


func expire_adaptive_offers(cleared_wave: int, reason: StringName) -> void:
	for index in range(_pickups.size() - 1, -1, -1):
		var pickup := _pickups[index]
		if not pickup.adaptive_id.is_empty() and (pickup.expires_after_wave <= cleared_wave or (pickup.physical and reason==&"fatal")):
			if pickup.physical and reason==&"wave_clear":continue
			_pickups.remove_at(index)
			adaptive_offer_removed.emit(pickup.adaptive_id, reason)


func draw(canvas: Node2D, visual: Dictionary = {}) -> void:
	if visual.get("Core threat sources", false) and _run.is_alive():
		FeedbackVisual.draw(canvas, _visual_events, _run.elapsed_time, visual)
		Presentation.draw_arrivals(canvas, _director, visual)
	for enemy in _director.live_enemies:
		if enemy.visibility < 1.0:
			continue
		var relay := _director.protecting_relay(enemy)
		if relay != null:
			var link_ink:=Color.WHITE if visual.get("High contrast",false) else RELAY_COLOR
			if visual.get("Core threat sources",false):
				link_ink.a=0.65 if visual.get("High contrast",false) else 0.35
			canvas.draw_line(relay.position, enemy.position, link_ink, 1.0 if visual.get("Core threat sources",false) else 2.0, true)
			var ring := maxf(enemy.radius, enemy.definition.sprite_size * 0.5)
			canvas.draw_circle(enemy.position, ring, Color.WHITE if visual.get("High contrast",false) else RELAY_COLOR, false, 2.0, true)
	for enemy in _director.live_enemies:
		if enemy.visibility > 0.0:
			_draw_enemy(canvas, enemy, visual)
			var core_support: bool = visual.get("Core threat sources", false) and enemy.visibility>=1.0
			var returning := enemy.return_source_serial>=0 and enemy.visibility>=1.0
			var convoy_arrival := enemy.convoy_source_serial>=0 and _director._time-enemy.started_at<0.6
			if returning or convoy_arrival:
				if core_support: Presentation.draw_support_fitting(canvas,enemy,&"return",visual)
				else: Intent.reinforcement_lights(canvas,enemy.position,enemy.radius,visual)
			if enemy.commander_tell and enemy.visibility>=1.0:
				if core_support: Presentation.draw_support_fitting(canvas,enemy,&"command",visual)
				else: Intent.command_lights(canvas,enemy.position,enemy.radius,visual)
			if enemy.volatile_selected and enemy.visibility>=1.0:
				var ink:=Color.WHITE if visual.get("High contrast",false) else Color("fff0d6")
				canvas.draw_texture_rect(Intent.volatile_cell_texture(),Rect2(enemy.position+Vector2(-16,-9),Vector2(32,24)),false,ink)
			if core_support and _director.field_shield_active(enemy):
				Presentation.draw_support_fitting(canvas,enemy,&"protected",visual)
				var ink:=Color.WHITE if visual.get("High contrast",false) else Color("addfff")
				var edge:=maxf(enemy.radius,enemy.definition.sprite_size*.5)+5.0
				canvas.draw_arc(enemy.position,edge,0,TAU,32,ink,3,true)
				if _director._time-enemy.field_shield_hit_at<.18 and not FeedbackVisual.reduced(visual):
					# Localized glints on the actual barrier, not a second
					# full bright ring or wider apparent collision radius.
					for angle in [PI*.25, PI*.75]:
						var glint := Color.WHITE if visual.get("High contrast",false) else Color("def8ff")
						canvas.draw_arc(enemy.position,edge,angle-.12,angle+.12,5,glint,3,true)
						# The white High Contrast ring already has white
						# strokes; an isolated 4px spark is a genuine shape
						# change, not a second wider apparent barrier.
						var normal := Vector2.from_angle(angle)
						canvas.draw_line(enemy.position+normal*edge,enemy.position+normal*(edge+4.0),glint,2.0,true)
				# A protected hull is self-explanatory through its continuous
				# barrier and actual impact response, not a countdown label.
			if enemy.withdrawing():
				var direction := enemy.withdraw_from.direction_to(enemy.withdraw_to)
				var tip := enemy.position + direction * (enemy.radius + 22)
				var base := tip - direction * 13
				var ink := Color.WHITE if visual.get("High contrast", false) else Color("8ee3ec")
				canvas.draw_polyline(PackedVector2Array([base + direction.orthogonal() * 7, tip, base - direction.orthogonal() * 7]), ink, 3.0, true)
				continue
			if WaveDirector.active_jammer(enemy, _director.live_enemies):
				Intent.marker(canvas, enemy.position, maxf(enemy.radius, enemy.definition.sprite_size * 0.5), visual)
				if not visual.get("Core threat sources",false):
					var mark_ink := Color.WHITE if visual.get("High contrast", false) else Color("ffcf81")
					canvas.draw_string(ThemeDB.fallback_font, enemy.position+Vector2(-70,-34), "JAMMER", HORIZONTAL_ALIGNMENT_CENTER, 140, 15, mark_ink)
			if WaveDirector.intent_jammed(enemy, _director.live_enemies) and enemy.visibility >= 1.0:
				Intent.marker(canvas, enemy.position, maxf(enemy.radius, enemy.definition.sprite_size * 0.5), visual)
			if enemy.definition.behavior==Enemy.Behavior.BULWARK and _director.bulwark_ally(enemy)!=null:
				var points:=Bulwark.relative_endpoints(enemy.radius)
				var ink:=Color.WHITE if visual.get("High contrast",false) else Color("9ce4f6")
				var a:=enemy.position+points[0];var b:=enemy.position+points[1]
				canvas.draw_line(a,b,Color("172b35"),6,true)
				canvas.draw_line(a,b,ink,3,true)
			if enemy.definition.behavior == Enemy.Behavior.SCREEN_GUARD:
				var normal := enemy.plate_normal
				if normal == Vector2.ZERO:
					canvas.draw_arc(enemy.position, enemy.radius + 6, 0, TAU, 24, BASTION_OPEN_COLOR, 2)
				else:
					var center := enemy.position + normal * (enemy.radius + 6)
					var edge := normal.orthogonal() * (enemy.radius + 4)
					canvas.draw_line(center - edge, center + edge, BASTION_ARMOR_COLOR, 4)
					var opening := Vector2(-normal.x, normal.y).angle()
					canvas.draw_arc(enemy.position, enemy.radius + 6, opening - 0.35, opening + 0.35, 10, BASTION_OPEN_COLOR, 3)
			if _director.pending_pairs.has(enemy.spawn.id):
				var beacon := enemy.route.position_at(enemy.next_attack_at-enemy.started_at)
				if not visual.get("Core threat sources",false):
					canvas.draw_arc(beacon, 14, 0, TAU, 24, CARRIER_COLOR, 3)
					if not Intent.hides(enemy.definition.behavior, WaveDirector.intent_jammed(enemy, _director.live_enemies), &"courier_connector"):
						canvas.draw_dashed_line(enemy.position, beacon, CARRIER_COLOR, 2)
				if enemy.visibility >= 1.0:
					Intent.signal_charge(canvas, enemy.position, enemy.radius, visual)
	# An informational cue remains for the bounded withdrawal window even
	# when the last blocking enemy clears. It is not a ship or target.
	if not visual.get("Core threat sources",false):
		for notice in _director.withdrawal_notices:
			var pos: Vector2 = notice.position
			var ink := Color.WHITE if visual.get("High contrast", false) else Color("8ee3ec")
			canvas.draw_rect(Rect2(pos + Vector2(-86, -49), Vector2(172, 25)), Color("17242f"))
			canvas.draw_string(ThemeDB.fallback_font, pos + Vector2(-86, -31), "%d disengaging" % notice.count, HORIZONTAL_ALIGNMENT_CENTER, 172, 16, ink)
	for sequence in _director.sequences:
		var escort := _director.cued_escort(sequence)
		if escort != null:
			# The gunner's actual muzzle is the future bolt origin, not a path-arrow tip.
			var muzzle := escort.position + Vector2.DOWN * escort.radius
			var coordinator := _director._member(sequence.group.coordinator, _run.elapsed_time)
			var ink := Color.WHITE if visual.get("High contrast", false) else Color("ffcf81")
			if coordinator != null:
				if visual.get("Core threat sources",false):
					var signal_ink:=ink
					signal_ink.a=0.7 if visual.get("High contrast",false) else 0.4
					canvas.draw_line(coordinator.position,muzzle,signal_ink,1.0,true)
				else:canvas.draw_dashed_line(coordinator.position, muzzle, ink, 2.0, 7.0, true)
			canvas.draw_circle(muzzle, 4.0, ink, true, -1.0, true)
	if is_instance_valid(marked_target) and (marked_part >= 0 or marked_target in _director.live_enemies):
		var point: Vector2 = marked_target.target_center(marked_part) if marked_part >= 0 else marked_target.position
		canvas.draw_polyline(PackedVector2Array([point + Vector2(-8, -16), point + Vector2(0, -8), point + Vector2(8, -16)]), Color.WHITE if visual.get("High contrast",false) else Color("8ee3ec"), 3, true)
	for pickup in _pickups:
		var color: Color = PICKUP_COLORS[pickup.kind]
		if pickup.physical and not pickup.provenance.is_empty() and _run.elapsed_time-pickup.birth_time<0.7:
			var ink:=Color.WHITE if visual.get("High contrast",false) else color
			if visual.get("Core threat sources", false):
				PickupArt.birth(canvas, pickup.birth_position, _run.elapsed_time-pickup.birth_time, ink, visual.get("Reduced flash", false) or visual.get("Gameplay Effects", "Standard")=="Low")
			else:canvas.draw_arc(pickup.birth_position,20.0,0,TAU,24,ink,1.5,true)
			if pickup.provenance!=&"kill":
				var label:="SUPPLY CACHE" if pickup.provenance==&"timed" else ("EXIT CACHE" if pickup.provenance==&"exit" else "WAVE CACHE")
				canvas.draw_string(ThemeDB.fallback_font,pickup.birth_position+Vector2(-55,-24),label,HORIZONTAL_ALIGNMENT_CENTER,110,13,ink)
		if visual.get("Core threat sources",false):
			PickupArt.icon(canvas,pickup.position,pickup.kind,color,visual.get("High contrast",false))
		else:
			canvas.draw_circle(pickup.position, PICKUP_RADIUS, Color("223141"), true, -1.0, true)
			canvas.draw_circle(pickup.position, PICKUP_RADIUS, color, false, 2.0, true)
		if utility_pickup_candidate != null:
			var bonus := _pickup_bonus(pickup)
			if bonus > 0.0:
				canvas.draw_arc(pickup.position, PICKUP_RADIUS + bonus, 0.0, TAU, 28,
					Color.WHITE if visual.get("High contrast", false) else Color(color, 0.5), 1.0, true)

		if not visual.get("Core threat sources",false):
			canvas.draw_string(ThemeDB.fallback_font, pickup.position + Vector2(-12, 6),
					PICKUP_MARKS[pickup.kind], HORIZONTAL_ALIGNMENT_CENTER, 24, 17, color)
	for capsule in _capsules:
		var ink:=PickupArt.gear_ink(capsule.id,visual.get("High contrast",false))
		PickupArt.capsule(canvas,capsule.position,ink,_run.elapsed_time-capsule.birth_time,FeedbackVisual.reduced(visual),capsule.id)
		canvas.draw_string(ThemeDB.fallback_font,capsule.position+Vector2(-80,-21),PickupArt.recovery_caption(capsule.id,capsule.display_name,visual.get("Core threat sources",false)),HORIZONTAL_ALIGNMENT_CENTER,160,14,ink)


func _draw_enemy(canvas: Node2D, enemy: WaveDirector.LiveEnemy, visual: Dictionary = {}) -> void:
	var recovery := _director.sector_recovery(enemy.spawn.id)
	var marked := enemy.required or not recovery.is_empty()
	var color := CARRIER_COLOR if marked else TARGET_COLOR
	var edge := enemy.radius
	var bar_offset := 0.0
	var core_art: bool = visual.get("Core threat sources", false) and enemy.visibility>=1.0
	var role_texture := Presentation.role_hull(enemy.definition) if core_art else null
	var texture: Texture2D = role_texture if role_texture!=null else enemy.definition.sprite
	if texture != null:
		var size := Vector2.ONE * Presentation.hull_draw_size(enemy.definition,role_texture)
		var heading := enemy.position - enemy.previous_position
		var angle := 0.0
		if enemy.definition.behavior in [Enemy.Behavior.NEEDLE, Enemy.Behavior.WRAITH] and not heading.is_zero_approx():
			angle = Vector2.DOWN.angle_to(heading)
		canvas.draw_set_transform(enemy.position, angle)
		canvas.draw_texture_rect(texture, Rect2(-size * 0.5, size), false)
		if role_texture==null and enemy.definition.behavior == Enemy.Behavior.NEEDLE:
			# Paired wing marks follow the attack heading, including through a dive.
			for side in [-1, 1]:
				var root := Vector2(side * size.x * 0.12, size.y * 0.09)
				canvas.draw_line(root, root + Vector2(side * size.x * 0.13, -size.y * 0.12), Color("#ffa474"), 2, true)
		if core_art:
			Presentation.draw_fitting(canvas, enemy, size.x, visual, role_texture==null)
		canvas.draw_set_transform(Vector2.ZERO)
		edge = size.y * 0.5
		bar_offset = edge + 4.0
	else:
		if visual.get("Core threat sources", false) and enemy.visibility >= 1.0:
			canvas.draw_set_transform(enemy.position)
			Presentation.draw_fitting(canvas, enemy, enemy.radius*2.0, visual)
			canvas.draw_set_transform(Vector2.ZERO)
		else:
			canvas.draw_circle(enemy.position, enemy.radius, color, false, 2.0, true)
	if marked or enemy.health < enemy.max_health or enemy.definition.sprite == null:
		var fraction := float(enemy.health) / enemy.max_health
		var left := enemy.position + Vector2(-enemy.radius * 0.5, bar_offset)
		canvas.draw_line(left, left + Vector2(enemy.radius * fraction, 0.0), color, 3.0, true)
	if marked:
		canvas.draw_string(ThemeDB.fallback_font, enemy.position + Vector2(-100, -edge - 6),
				"Carrier" if recovery.is_empty() else PickupArt.recovery_caption(recovery.id,recovery.label,visual.get("Core threat sources",false)), HORIZONTAL_ALIGNMENT_CENTER, 200, 16, color)
	if enemy.definition.behavior == Enemy.Behavior.BASTION:
		_draw_bastion_armor(canvas, enemy, edge)


func _draw_bastion_armor(canvas: Node2D, enemy: WaveDirector.LiveEnemy, edge: float) -> void:
	var open := _director.core_is_open(enemy)
	var color := BASTION_OPEN_COLOR if open else BASTION_ARMOR_COLOR
	var status := "Core open" if open else "Armored"
	canvas.draw_string(ThemeDB.fallback_font, enemy.position + Vector2(-70, -edge - 6),
			status, HORIZONTAL_ALIGNMENT_CENTER, 140, 19, color)
	if open:
		canvas.draw_circle(enemy.position, enemy.radius, color, false, 2.0, true)
	else:
		canvas.draw_arc(enemy.position, edge, deg_to_rad(20), deg_to_rad(160), 24, color, 3.0, true)
