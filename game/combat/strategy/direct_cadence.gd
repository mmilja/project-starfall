extends RefCounted
## Physical direct-attack schedules for the optional doubled arcade mode.
## Recurring sources keep their stock commitment clocks plus interleaved
## half-period clocks. The single-shot stations get a second complete tell.
const Enemy:=preload("res://combat/encounters/enemy_definition.gd")
const Rook:=preload("res://combat/strategy/rook_cadence.gd")
const Picket:=preload("res://combat/strategy/picket_pattern.gd")
const Ghost:=preload("res://combat/strategy/ghostwing_pattern.gd")
const Dread:=preload("res://combat/strategy/dreadnought_pattern.gd")
const TYPES:=[Enemy.Behavior.ROOK,Enemy.Behavior.PICKET,Enemy.Behavior.GHOSTWING,Enemy.Behavior.DREADNOUGHT,Enemy.Behavior.BROADSIDE,Enemy.Behavior.BASTION]

static func clocks(event:SpawnEvent,route:FlightRoute,behavior:int,rate:int)->Array[float]:
	var result:Array[float]=[]
	if event==null or route==null or rate not in [1,2]:return result
	var first:=event.attack_at_seconds
	match behavior:
		Enemy.Behavior.ROOK:return Rook.visible_clocks(first,route,event.rook_cadence_multiplier,rate,0.0,event.firing_interval_scale)
		Enemy.Behavior.PICKET,Enemy.Behavior.GHOSTWING:
			result.append(first)
			if rate==2:result.append(first+1.0*event.firing_interval_scale)
		Enemy.Behavior.DREADNOUGHT,Enemy.Behavior.BROADSIDE:
			var count:=Dread.COUNT if behavior==Enemy.Behavior.DREADNOUGHT else 2
			var period:=(Dread.INTERVAL if behavior==Enemy.Behavior.DREADNOUGHT else Rook.BASE_INTERVAL)*event.firing_interval_scale
			for i in range((count-1)*rate+1):result.append(first+i*period/rate)
		Enemy.Behavior.BASTION:
			var period:=event.attack_interval_seconds
			if period<=0:return result
			var last:=route.travel_seconds-.000002
			var count:=floori((last-first)/period)+1
			if event.expert_defense_cycles>0:count=mini(count,event.expert_defense_cycles)
			if count<=0:return result
			var steps:=(count-1)*rate+1
			if count==1 and rate==2 and first+period/rate<last:steps=2
			for i in steps:result.append(first+i*period/rate)
	return result

static func pattern_index(index:int,rate:int)->int:
	return floori(float(index)/float(rate))

static func warning(behavior:int)->float:
	match behavior:
		Enemy.Behavior.PICKET:return Picket.WARNING
		Enemy.Behavior.GHOSTWING:return Ghost.WARNING
		Enemy.Behavior.DREADNOUGHT:return Dread.WARNING
		Enemy.Behavior.BASTION:return .95
	return Rook.WARNING

static func valid(event:SpawnEvent,route:FlightRoute,behavior:int,field:Rect2,radius:float)->bool:
	var stock:=clocks(event,route,behavior,1)
	var faster:=clocks(event,route,behavior,2)
	if stock.is_empty() or faster.size()<=stock.size():return false
	var lead:=warning(behavior)
	var previous:=-INF
	for fire in faster:
		if fire-lead<previous+.000001 or fire>=route.travel_seconds-.000001:return false
		var at:=route.position_at(fire)
		if not field.has_point(route.position_at(fire-lead)) or not field.has_point(at+Vector2(0,radius)):return false
		if behavior in [Enemy.Behavior.PICKET,Enemy.Behavior.GHOSTWING,Enemy.Behavior.DREADNOUGHT,Enemy.Behavior.BROADSIDE]:
			for tick in range(floori((fire-lead)*60),ceili(fire*60)+1):
				if route.position_at(float(tick)/60).distance_to(at)>.01:return false
		previous=fire
	return true
