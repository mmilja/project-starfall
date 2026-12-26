extends RefCounted
## Pure route lifecycle policy and continuous return geometry. Runtime adoption
## is deliberately separate from this source contract (L42 remains the control).
const Field := preload("res://combat/combat_field.gd")
const MIN_RECOVERY_SECONDS := 0.75
const RETURN_SPEED := 420.0
const EDGE_MARGIN := 24.0

enum Completion { REPEAT, FORMATION_RETREAT, DEMONSTRATION_PANEL }

## A name/model is never sufficient to grant departure. There must be a
## concrete formation relationship in this actual wave.
static func completion(wave: WaveDefinition, spawn: SpawnEvent, required: bool) -> Completion:
	if required or not spawn.reward_id.is_empty():
		return Completion.REPEAT
	if not spawn.demo_rail_panel_for.is_empty():
		return Completion.DEMONSTRATION_PANEL
	for group in wave.groups:
		if group.coordinator == spawn.id or spawn.id in group.escorts:
			return Completion.FORMATION_RETREAT
	for release in wave.escort_releases:
		if spawn.id == release.owner_id or spawn.id == release.escort_id:
			return Completion.FORMATION_RETREAT
	for owner in wave.spawns:
		if spawn.id in owner.reinforcement_ids or (owner.id == spawn.id and not owner.reinforcement_ids.is_empty()):
			return Completion.FORMATION_RETREAT
	return Completion.REPEAT

## Original finite sources keep their precise travel time. A held path
## finishes its authored approach, then remains in its attack position for
## a complete visible action round before returning. Stationary continuous
## gunners/guards already persist; only finite stationary actions re-arm.
static func circuit_seconds(wave:WaveDefinition,spawn:SpawnEvent,enemy:EnemyDefinition,route:FlightRoute)->float:
	if route.exits_on_completion or (route.points.size()>1 and not Field.CLASSIC.has_point(route.points[-1])):return route.travel_seconds
	var held_action:=false
	var last:=0.0
	for rail in wave.rails:
		if rail.owned_by(spawn.controlled_attack_id):
			held_action=true;last=maxf(last,rail.ends_at()-spawn.at_seconds)
	for curve in wave.curves:
		if curve.emitter==spawn.id and curve.physical_origin or curve.owned_by(spawn.controlled_attack_id):
			held_action=true;last=maxf(last,curve.warning_at+curve.lead+1.5-spawn.at_seconds)
	for tether in wave.tethers:
		if tether.owner_id==spawn.id:
			held_action=true;last=maxf(last,tether.ends_at()-spawn.at_seconds)
	match enemy.behavior:
		EnemyDefinition.Behavior.RELAY,EnemyDefinition.Behavior.BULWARK:
			held_action=true;last=maxf(last,spawn.protection_starts_at_seconds+spawn.protection_seconds)
		EnemyDefinition.Behavior.MENDER:
			held_action=true;last=maxf(last,spawn.attack_at_seconds+.6)
		EnemyDefinition.Behavior.MINE_LAYER:
			held_action=true;last=maxf(last,spawn.second_mine_clock()+spawn.mine_fuse+spawn.mine_duration)
		EnemyDefinition.Behavior.PICKET,EnemyDefinition.Behavior.GHOSTWING,EnemyDefinition.Behavior.DREADNOUGHT,EnemyDefinition.Behavior.WELLWRIGHT:
			held_action=true;last=maxf(last,spawn.attack_at_seconds+6.0)
		EnemyDefinition.Behavior.BASTION:
			if spawn.expert_defense_cycles>0:
				held_action=true;last=maxf(last,spawn.attack_at_seconds+spawn.attack_interval_seconds*spawn.expert_defense_cycles+spawn.core_open_seconds)
	var moves:=Array(route.points).any(func(point):return not point.is_equal_approx(route.points[0]))
	if not moves and not held_action:return 0.0
	return maxf(route.travel_seconds+8.0,last+MIN_RECOVERY_SECONDS)

## A volatile actor must remain inside its already certified visible
## lethal-origin envelope. Retrace the exact path rather than cross new
## visible geometry; it is not a diving/path-attack role.
static func certified_return_path(route:FlightRoute)->PackedVector2Array:
	var result:=route.points.duplicate()
	result.reverse()
	return result

## Keep the authored outbound route exactly intact. A return leg goes around
## the outside of the combat field, passing above the field before re-entry.
## A ship already back at its entry or stationed in place needs only recovery.
static func return_path(route: FlightRoute, radius: float, field: Rect2 = Field.CLASSIC) -> PackedVector2Array:
	var result := PackedVector2Array()
	if route == null or route.points.is_empty():
		return result
	var finish := route.points[-1]
	var start := route.points[0]
	result.append(finish)
	if finish.is_equal_approx(start):
		return result
	var margin := maxf(radius, 1.0) + EDGE_MARGIN
	var top := field.position.y - margin
	var left := field.position.x - margin
	var right := field.end.x + margin
	var departure_side := left if finish.x < field.get_center().x else right
	if finish.y > top:
		_append(result, Vector2(departure_side, finish.y))
		_append(result, Vector2(departure_side, top))
	else:
		_append(result, Vector2(finish.x, top))
	if start.x < field.position.x or start.x >= field.end.x:
		var arrival_side := left if start.x < field.position.x else right
		_append(result, Vector2(arrival_side, top))
		_append(result, Vector2(arrival_side, start.y))
	else:
		_append(result, Vector2(start.x, top))
	_append(result, start)
	return result

static func _append(points: PackedVector2Array, point: Vector2) -> void:
	if not points[-1].is_equal_approx(point):
		points.append(point)

static func distance(points: PackedVector2Array) -> float:
	var total := 0.0
	for i in range(1, points.size()):
		total += points[i - 1].distance_to(points[i])
	return total

static func return_seconds(points: PackedVector2Array) -> float:
	# Round up to fixed simulation ticks; no sub-tick jump at restart.
	return ceilf(maxf(MIN_RECOVERY_SECONDS, distance(points) / RETURN_SPEED) * 60.0) / 60.0

static func return_position(points: PackedVector2Array, elapsed: float,duration:float=-1.0) -> Vector2:
	assert(not points.is_empty())
	var remaining := clampf(elapsed / maxf(return_seconds(points),duration), 0.0, 1.0) * distance(points)
	for i in range(1, points.size()):
		var span := points[i - 1].distance_to(points[i])
		if remaining <= span and span > 0.0:
			return points[i - 1].lerp(points[i], remaining / span)
		remaining -= span
	return points[-1]

## Low sweeps that never give an ordinary firing lane an intercept window
## must still return to the top, rather than endlessly repeat a closed
## offscreen bottom-edge loop. The original threatening outbound path and
## attack clock remain unchanged. The same damaged, non-attacking actor
## visibly crosses the upper recovery area before returning to its entry.
static func actor_return_path(route:FlightRoute,enemy:EnemyDefinition,field:Rect2=Field.CLASSIC)->PackedVector2Array:
	if route==null or route.points.is_empty():return PackedVector2Array()
	if enemy.behavior not in [EnemyDefinition.Behavior.NEEDLE,EnemyDefinition.Behavior.WRAITH]:
		return return_path(route,enemy.radius,field)
	var min_y:=INF
	for point in route.points:min_y=minf(min_y,point.y)
	var start:=route.points[0]
	var finish:=route.points[-1]
	# Lower side-entry attackers also need a genuine re-engagement
	# opportunity. A single high point near the outgoing edge does not
	# make a bottom sweep a reliably shootable attack cycle.
	var lower_entry:=start.y>=field.position.y+Field.SHIP_Y_OFFSET-180.0
	if not lower_entry and min_y<field.position.y+Field.SHIP_Y_OFFSET-80.0:
		return return_path(route,enemy.radius,field)
	var margin:=maxf(1.0,enemy.radius)+EDGE_MARGIN
	var top:=field.position.y-margin
	var left:=field.position.x-margin
	var right:=field.end.x+margin
	var departure:=left if finish.x<field.get_center().x else right
	var arrival:=left if start.x<field.get_center().x else right
	var inner_x:=field.position.x+108.0 if arrival==left else field.end.x-108.0
	var recovery_y:=field.position.y+180.0
	var result:=PackedVector2Array([finish])
	_append(result,Vector2(departure,finish.y))
	_append(result,Vector2(departure,top))
	_append(result,Vector2(inner_x,top))
	_append(result,Vector2(inner_x,recovery_y))
	# Keep the real hull visible long enough to cross the playfield and
	# land an ordinary shot; do not make a near-instant flyby recovery.
	_append(result,Vector2(inner_x,recovery_y+360.0))
	_append(result,Vector2(inner_x,recovery_y))
	_append(result,Vector2(inner_x,recovery_y+360.0))
	_append(result,Vector2(arrival,recovery_y+360.0))
	_append(result,Vector2(arrival,start.y))
	_append(result,start)
	return result
