extends RefCounted
## S03: finite plans for existing source-defined arcade movement and attacks.
## No new attack cadence or route motion: incompatible sources are refused.
const Plan := preload("res://combat/strategy/class_action_plan.gd")
const Enemy := preload("res://combat/encounters/enemy_definition.gd")
const DirectCadence:=preload("res://combat/strategy/direct_cadence.gd")
const Threats := preload("res://combat/enemy_threats.gd")
const Director := preload("res://combat/wave_director.gd")
const Field := preload("res://combat/combat_field.gd")
const Sortie := preload("res://combat/sortie.gd")
const RangeTool := preload("res://combat/weapon_range.gd")

const EFFECT := {
	Enemy.Behavior.TARGET:&"patrol", Enemy.Behavior.NEEDLE:&"dive",
	Enemy.Behavior.ROOK:&"volley", Enemy.Behavior.BASTION:&"heavy_lane",
	Enemy.Behavior.BROADSIDE:&"broadside", Enemy.Behavior.WRAITH:&"sweep"
}

static func _action(id: StringName, effect: StringName, tell: StringName, ticks: Array, tail: int) -> Dictionary:
	return {"id":id,"effect":effect,"tell":tell,"ticks":ticks,"recipients":[],"tail_ticks":tail}

# Conservative existing swept player-line rectangle. Before/after a
# planned Wraith movement window, the original contact rule must be
# incapable of reaching any legal Classic ship position.
static func _can_reach_ship_line(a:Vector2,b:Vector2,radius:float)->bool:
	var y:=Field.CLASSIC.position.y+Field.SHIP_Y_OFFSET
	return maxf(a.y,b.y)+radius>=y and minf(a.y,b.y)-radius<=y and maxf(a.x,b.x)+radius>=Field.EDGE_INSET and minf(a.x,b.x)-radius<=Field.CLASSIC.end.x-Field.EDGE_INSET

static func compile(event: SpawnEvent, enemy: EnemyDefinition, route: FlightRoute) -> Plan:
	# S03 only finite, independent, nonambush source variants. Held carriers,
	# support and authored branch pricing are handled in later cards.
	if event == null or enemy == null or route == null or not EFFECT.has(enemy.behavior) or not route.exits_on_completion or route.points.size() < 2:
		return null
	var end := roundi(route.travel_seconds*60.0)
	if end < 8 or end > Plan.MAX_TICKS: return null
	var effect: StringName = EFFECT[enemy.behavior]
	var result := Plan.new()
	result.id = &"existing_role_v1"
	result.behavior = enemy.behavior
	var actions: Array[Dictionary] = []
	if effect in [&"volley",&"heavy_lane",&"broadside"]:
		var warning := roundi((Threats.BASTION_WARNING if effect == &"heavy_lane" else Threats.ROOK_WARNING)*60.0)
		var interval:float = event.attack_interval_seconds if effect == &"heavy_lane" else Threats.ROOK_INTERVAL*event.firing_interval_scale
		if event.firing_rate_multiplier==2:interval/=float(2*event.rook_cadence_multiplier if effect==&"volley" else 2)
		if interval*60.0 <= warning+6: return null
		var due_seconds := event.attack_at_seconds
		var clocks:Array[float]=[]
		var clock_index:=0
		if event.firing_rate_multiplier==2 or (event.firing_interval_scale<1.0 and effect in [&"broadside",&"volley"]):
			clocks=DirectCadence.clocks(event,route,enemy.behavior,event.firing_rate_multiplier)
			if clocks.is_empty():return null
			due_seconds=clocks[0]
		var due := floori(due_seconds*60.0+0.00001)
		var start := 0
		# The existing actor may have several scheduled shots during its
		# finite route. The source clock and previous warning are unchanged.
		# If any admitted visible shot cannot be represented, reject the slot.
		while due < end:
			var visible := route.position_at(due/60.0).y >= 0.0
			if visible != (route.position_at((due+1)/60.0).y >= 0.0):return null
			if visible:
				if due-start <= warning+2 or route.position_at((due-warning)/60.0).y < 0.0 or actions.size() >= Plan.MAX_ACTIONS: return null
				var lengths := [1,1,due-start-warning-2,warning,2,1,1]
				var speed := Sortie.HEAVY_SPEED if effect == &"heavy_lane" else Sortie.BOLT_SPEED
				var tail := ceili((Field.CLASSIC.size.y+2.0*RangeTool.PICKUP_RADIUS)/speed*60.0)+1
				actions.append(_action(StringName("shot_%d"%actions.size()),effect,&"existing_muzzle",lengths,tail))
				start = due+4
			if not clocks.is_empty():
				clock_index+=1
				if clock_index>=clocks.size():break
				due_seconds=clocks[clock_index]
			else:due_seconds+=interval
			due = floori(due_seconds*60.0+0.00001)
		if actions.is_empty() or start > end: return null
		# Last recovery continues to finite source exit. Actor movement and
		# existing projectile lifetime remain under their current owners.
		actions[-1].ticks[5] += end-start
	else:
		var commit_tick := 0
		var warning := 1
		var active_ticks := 1
		match effect:
			&"dive":
				commit_tick = floori(event.attack_at_seconds*60.0+0.00001)
				warning = roundi(Threats.NEEDLE_WARNING*60.0)
				active_ticks = maxi(1,ceili(event.dive_seconds*60.0)+2)
			&"sweep":
				# Existing Wraith cue is its finite hold at the side. Only
				# admit actual routes with that authored visible staging beat.
				var segments := route.points.size()-1
				var held := 0
				while held < segments and route.points[held+1] == route.points[0]: held+=1
				commit_tick = floori(float(held)*end/segments)+1
				warning = mini(36,commit_tick-3)
				active_ticks = end-commit_tick-2
				if warning < 15: return null
				# Before the existing sweep starts the offscreen source is
				# physically beyond every legal player collision position.
				if route.points[0].x > Field.CLASSIC.position.x-46.0 and route.points[0].x < Field.CLASSIC.end.x+46.0: return null
				var radius:=enemy.radius+12.0
				for tick in range(1,end):
					if tick>=commit_tick and tick<commit_tick+active_ticks:continue
					if _can_reach_ship_line(route.position_at((tick-1)/60.0),route.position_at(tick/60.0),radius):return null
			&"patrol":
				# Use first existing real movement after a short finite
				# entry/orient beat. No invented firing or damage.
				commit_tick = 4
				while commit_tick < end-3 and route.position_at(commit_tick/60.0).is_equal_approx(route.position_at((commit_tick-1)/60.0)):commit_tick += 1
		# An authored dive can remain active until the actual finite route
		# exit. Its last possible contact is still owned by existing motion;
		# retain the entire window, then let the real source exit cancel the
		# bookkeeping recovery/exit phases rather than shortening the dive.
		var planned_end:=end
		if effect==&"dive":
			active_ticks=mini(active_ticks,end-commit_tick+1)
			planned_end=maxi(end,commit_tick+active_ticks+2)
		if commit_tick-warning-2 < 1 or active_ticks < 1 or commit_tick+active_ticks+2>planned_end: return null
		var lengths := [1,1,commit_tick-warning-2,warning,active_ticks,planned_end-commit_tick-active_ticks-1,1]
		actions.append(_action(&"motion",effect,&"existing_route",lengths,0))
	result.branches = [{"id":&"authored","actions":actions}]
	return result
