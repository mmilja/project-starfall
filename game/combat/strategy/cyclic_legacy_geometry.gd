extends RefCounted
## Conservative contact envelopes for actual historical authored, ungrouped
## sources. These predate the generated finite-packet geometry gate. Keep
## the exact already-admitted legacy source and require a NEW complete
## periodic proof, rather than replace any dynamic packet's original gate.
const Enemy:=preload("res://combat/encounters/enemy_definition.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Field:=preload("res://combat/combat_field.gd")
const Threat:=preload("res://combat/enemy_threats.gd")
const Rook:=preload("res://combat/strategy/rook_cadence.gd")
const Direct:=preload("res://combat/strategy/direct_cadence.gd")
const RangeTool:=preload("res://combat/weapon_range.gd")
const Cycle:=preload("res://combat/strategy/cyclic_flight.gd")

static func _bad(reason:String)->Dictionary:return {"ok":false,"reason":reason}

static func _clocks(a:SpawnEvent,r:FlightRoute,def:EnemyDefinition,lifetime:float,required:bool)->Array[float]:
	var clocks:Array[float]=[]
	var continuous:=not r.exits_on_completion or required
	var behavior:=def.behavior
	var fire:=a.attack_at_seconds
	var interval:=Threat.ROOK_INTERVAL*a.firing_interval_scale
	if behavior==Enemy.Behavior.ROOK:
		if (a.firing_rate_multiplier==2 or a.firing_interval_scale<1.0) and not continuous:
			clocks=Rook.visible_clocks(fire,r,a.rook_cadence_multiplier,a.firing_rate_multiplier,0.0,a.firing_interval_scale)
			return clocks
		if (a.firing_rate_multiplier==2 or a.firing_interval_scale<1.0) and continuous:
			interval/=float(a.firing_rate_multiplier*a.rook_cadence_multiplier)
		elif a.rook_cadence_multiplier>1:
			return Rook.clocks(fire,r.travel_seconds,a.rook_cadence_multiplier,a.firing_interval_scale)
	else:
		if a.firing_rate_multiplier==2 and not continuous:return Direct.clocks(a,r,behavior,2)
		interval=a.attack_interval_seconds/float(a.firing_rate_multiplier)
	if interval<=0.0 or fire<0.0:return []
	while fire<lifetime-.000001:
		if behavior==Enemy.Behavior.BASTION and a.firing_rate_multiplier==1 and a.expert_defense_cycles>0 and clocks.size()>=a.expert_defense_cycles:break
		clocks.append(fire)
		fire+=interval
	return clocks

static func _sweep(a:SpawnEvent,r:FlightRoute,def:EnemyDefinition,lifetime:float)->Dictionary:
	var wraith:=def.behavior==Enemy.Behavior.WRAITH
	var first:=0 if wraith else floori(a.attack_at_seconds*60.0)
	var last:=ceili(lifetime*60.0) if wraith else ceili(minf(lifetime,a.attack_at_seconds+a.dive_seconds)*60.0)
	var start:=999999
	var end:=-1
	var band:=Vector2(INF,-INF)
	for tick in range(first,last):
		var p:=r.position_at(tick/60.0)
		var q:=r.position_at(minf(lifetime,(tick+1)/60.0))
		if minf(p.y,q.y)>Field.SHIP_Y_OFFSET+def.radius+12.0 or maxf(p.y,q.y)<Field.SHIP_Y_OFFSET-def.radius-12.0:continue
		if maxf(p.x,q.x)<72.0-def.radius-12.0 or minf(p.x,q.x)>648.0+def.radius+12.0:continue
		start=mini(start,roundi(a.at_seconds*60.0)+tick)
		end=maxi(end,roundi(a.at_seconds*60.0)+tick+1)
		band.x=minf(band.x,minf(p.x,q.x)-def.radius);band.y=maxf(band.y,maxf(p.x,q.x)+def.radius)
	if end<0:return {}
	var cue:=roundi(a.at_seconds*60.0) if wraith else roundi((a.at_seconds+a.attack_at_seconds-Threat.NEEDLE_WARNING)*60.0)
	return {"id":a.id,"channel":a.id,"kind":&"dive","span":Vector2i(start,end),"band":band,"cue":cue,"independent":true,"closure":false,"owner":a.id}

static func build(w:WaveDefinition,catalog:Catalog)->Dictionary:
	if not w.groups.is_empty() or not w.escort_releases.is_empty() or not w.ambushes.is_empty() or not w.curves.is_empty() or not w.tethers.is_empty():
		return _bad("Historical group/curve/tether/ambush needs exact separate coverage")
	var clear:WaveClear=catalog.clears[w.clear_id]
	var hazards:Array=[]
	for a in w.spawns:
		var r:FlightRoute=catalog.routes[a.route_id]
		var def:EnemyDefinition=catalog.enemies[a.enemy_id]
		if a.jammed_intent or not a.demonstration_module.is_empty() or not a.controlled_attack_id.is_empty() or not a.reinforcement_ids.is_empty() or not a.demo_rail_panel_for.is_empty():
			return _bad("Historical hidden or compound attack needs exact separate coverage")
		var cycle:=Cycle.circuit_seconds(w,a,def,r)
		match def.behavior:
			Enemy.Behavior.TARGET,Enemy.Behavior.RELAY:
				continue # No direct contacting attack from these exact behaviors.
			Enemy.Behavior.NEEDLE,Enemy.Behavior.WRAITH:
				if cycle<=0.0:return _bad("Stationary contact source needs exact separate coverage")
				var envelope:=_sweep(a,r,def,cycle)
				if not envelope.is_empty():
					if def.behavior==Enemy.Behavior.NEEDLE and r.position_at(a.attack_at_seconds-Threat.NEEDLE_WARNING).y<0.0:
						return _bad("Historical Needle warning hidden "+str(a.id))
					if def.behavior==Enemy.Behavior.WRAITH and (r.points.size()<2 or r.points[0]!=r.points[1]):
						return _bad("Historical Wraith lacks visible entry lead")
					hazards.append(envelope)
			Enemy.Behavior.ROOK,Enemy.Behavior.BASTION:
				if cycle<=0.0:return _bad("Continuous stationary cannon needs independent phase clock")
				var clocks:=_clocks(a,r,def,cycle,a.id in clear.required_carriers)
				if clocks.is_empty():return _bad("Missing actual historical cannon clock")
				var lead:=Threat.ROOK_WARNING if def.behavior==Enemy.Behavior.ROOK else Threat.BASTION_WARNING
				var width:=Threat.ROOK_LANE_HALF_WIDTH if def.behavior==Enemy.Behavior.ROOK else Threat.HEAVY_RADIUS
				var speed:=440.0 if def.behavior==Enemy.Behavior.ROOK else 480.0
				for i in clocks.size():
					var fire:=clocks[i]
					if fire>=cycle-.000001:continue
					var muzzle:=r.position_at(fire)+Vector2(0,def.radius)
					if r.position_at(fire).y<0.0:continue # actual runtime does not fire
					var cue:=roundi((a.at_seconds+fire-lead)*60.0)
					var f:=roundi((a.at_seconds+fire)*60.0)
					if cue<roundi(a.at_seconds*60.0) or not Field.CLASSIC.has_point(r.position_at(fire-lead)):
						return _bad("Historical cannon lacks full visible tell "+str(a.id))
					var low:=INF;var high:=-INF
					for tick in range(cue,f+1):
						var pos:=r.position_at(tick/60.0-a.at_seconds)
						low=minf(low,pos.x);high=maxf(high,pos.x)
					var end:=f+ceili(maxf(0.0,960.0+RangeTool.PICKUP_RADIUS-muzzle.y)/speed*60.0)+1
					var id:=StringName("%s:legacy%d"%[a.id,i])
					hazards.append({"id":id,"channel":a.id if a.firing_rate_multiplier==2 else id,"kind":&"projectile","span":Vector2i(f,end),"band":Vector2(low-width,high+width),"cue":cue,"independent":true,"closure":false,"owner":a.id})
			_:return _bad("Unsupported actual historical role "+str(def.model_key()))
	for i in w.rails.size():
		var rail:=w.rails[i]
		if not rail.attack_id.is_empty():return _bad("Historical controlled rail needs exact separate coverage")
		var id:=StringName("rail:%d"%i)
		var f:=roundi(rail.active_at()*60.0);var e:=roundi(rail.ends_at()*60.0);var cue:=roundi(rail.warning_at*60.0)
		if rail.escape_x>=rail.left-20.0 and rail.escape_x<=rail.right+20.0:return _bad("Historical rail escape physically blocked")
		hazards.append({"id":id,"channel":id,"kind":&"rail","span":Vector2i(f,e),"band":Vector2(rail.left,rail.right),"cue":cue,"independent":true,"closure":true,"owner":&""})
	# Historical originals were already admitted by the authored reference
	# and catalog, not by the dynamic three-channel validator. Do not
	# rewrite their original initial source. The NEW recurring certificate
	# starts at the owner-approved five-channel allowance, and must prove
	# both ingress paths and at most one strong closure from tick zero.
	# Every generated dynamic packet still uses its original stricter gate.
	var peak:=0
	var last:=0
	for h in hazards:last=maxi(last,h.span.y)
	for tick in last:
		var channels:={}
		var strong:=0
		for h in hazards:
			if h.span.x<=tick and tick<h.span.y:
				channels[h.channel]=true;strong+=int(h.closure)
		peak=maxi(peak,channels.size())
		if channels.size()>5 or strong>1:return _bad("Historical first-circuit overlap above five-channel allowance at %d"%tick)
	return {"ok":true,"hazards":hazards,"initial_peak":peak}
