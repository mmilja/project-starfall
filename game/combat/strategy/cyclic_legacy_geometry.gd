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
const GravityCurve:=preload("res://combat/encounters/gravity_curve.gd")

static func _bad(reason:String)->Dictionary:return {"ok":false,"reason":reason}

static func _clocks(a:SpawnEvent,r:FlightRoute,def:EnemyDefinition,lifetime:float,required:bool,ambush:AmbushEvent=null)->Array[float]:
	var clocks:Array[float]=[]
	var continuous:=not r.exits_on_completion or required
	var behavior:=def.behavior
	var fire:=a.attack_at_seconds if ambush==null else ambush.first_attack
	var reveal:=0.0 if ambush==null else ambush.reveal_start
	var interval:=Threat.ROOK_INTERVAL*a.firing_interval_scale
	if behavior==Enemy.Behavior.ROOK:
		if (a.firing_rate_multiplier==2 or a.firing_interval_scale<1.0) and not continuous:
			clocks=Rook.visible_clocks(fire,r,a.rook_cadence_multiplier,a.firing_rate_multiplier,reveal,a.firing_interval_scale)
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

static func _sweep(a:SpawnEvent,r:FlightRoute,def:EnemyDefinition,lifetime:float,ambush:AmbushEvent=null)->Dictionary:
	var wraith:=def.behavior==Enemy.Behavior.WRAITH
	var reveal:=0.0 if ambush==null else ambush.reveal_start
	var first_attack:=a.attack_at_seconds if ambush==null else ambush.first_attack-reveal
	var first:=0 if wraith else floori(first_attack*60.0)
	if ambush!=null:first=maxi(first,floori((maxf(ambush.first_attack,ambush.reveal_end)-reveal)*60.0))
	var last:=ceili(lifetime*60.0) if wraith else ceili(minf(lifetime,first_attack+a.dive_seconds)*60.0)
	var start:=999999
	var end:=-1
	var band:=Vector2(INF,-INF)
	for tick in range(first,last):
		var p:=r.position_at(tick/60.0)
		var q:=r.position_at(minf(lifetime,(tick+1)/60.0))
		if minf(p.y,q.y)>Field.SHIP_Y_OFFSET+def.radius+12.0 or maxf(p.y,q.y)<Field.SHIP_Y_OFFSET-def.radius-12.0:continue
		if maxf(p.x,q.x)<72.0-def.radius-12.0 or minf(p.x,q.x)>648.0+def.radius+12.0:continue
		start=mini(start,roundi((a.at_seconds+reveal)*60.0)+tick)
		end=maxi(end,roundi((a.at_seconds+reveal)*60.0)+tick+1)
		band.x=minf(band.x,minf(p.x,q.x)-def.radius);band.y=maxf(band.y,maxf(p.x,q.x)+def.radius)
	if end<0:return {}
	var cue:=roundi(a.at_seconds*60.0) if wraith or ambush!=null else roundi((a.at_seconds+a.attack_at_seconds-Threat.NEEDLE_WARNING)*60.0)
	return {"id":a.id,"channel":a.id,"kind":&"dive","span":Vector2i(start,end),"band":band,"cue":cue,"independent":true,"closure":false,"owner":a.id}

# A steady original cannon continues without a new actor/circuit. Reserve
# its actual visible lane and worst possible simultaneous live volleys
# forever from its first valid commit. This is stronger than its finite
# phase and never creates an extra shot or a survival unlock.
static func _steady(a:SpawnEvent,r:FlightRoute,def:EnemyDefinition,first:float,period:float,lead:float,width:float,speed:float,tag:String,grouped:bool)->Dictionary:
	if period<=0.0 or first<lead or not Field.CLASSIC.has_point(r.points[-1]):return _bad("Invalid continuous visible source")
	var muzzle:=r.points[-1]+Vector2(0,def.radius)
	var tail:=maxf(0.0,960.0+RangeTool.PICKUP_RADIUS-muzzle.y)/speed+1.0/60.0
	var count:=1 if grouped else maxi(1,floori(tail/period)+1)
	var f:=floori(first*60.0);var c:=floori((first-lead)*60.0)
	var end:=f+ceili(tail*60.0)+1
	var rows:Array=[]
	for i in count:
		var id:=StringName("%s:stationary%d"%[tag,i])
		rows.append({"id":id,"channel":StringName(tag) if grouped else id,"kind":&"projectile","span":Vector2i(f,end),"band":Vector2(muzzle.x-width,muzzle.x+width),"cue":c,"independent":true,"closure":false,"owner":&"","persistent_reserve":true})
	return {"ok":true,"hazards":rows}

static func _held_group(w:WaveDefinition,catalog:Catalog,group:WaveDefinition.Group,clear:WaveClear)->Dictionary:
	var slots:={}
	for a in w.spawns:slots[a.id]=a
	var leader:SpawnEvent=slots.get(group.coordinator)
	if leader==null or group.escorts.is_empty() or group.lead<0.25 or group.rest<0.0:return _bad("Invalid historical formation")
	if Cycle.completion(w,leader,leader.id in clear.required_carriers)!=Cycle.Completion.FORMATION_RETREAT:return _bad("Recurring required formation leader needs separate proof")
	var lr:FlightRoute=catalog.routes[leader.route_id]
	var period:float=(float(group.escorts.size())*group.lead+group.rest)/float(group.firing_rate_multiplier)
	if period<=0.0:return _bad("Invalid historical formation period")
	var hazards:Array=[]
	for index in group.escorts.size():
		var a:SpawnEvent=slots.get(group.escorts[index])
		if a==null or Cycle.completion(w,a,a.id in clear.required_carriers)!=Cycle.Completion.FORMATION_RETREAT:return _bad("Recurring required formation escort needs separate proof")
		var r:FlightRoute=catalog.routes[a.route_id]
		var def:EnemyDefinition=catalog.enemies[a.enemy_id]
		var leader_end:=leader.at_seconds+lr.travel_seconds if lr.exits_on_completion else INF
		var escort_end:=a.at_seconds+r.travel_seconds if r.exits_on_completion else INF
		var end_at:=minf(leader_end,escort_end)
		if group.finite_exit_withdrawal:end_at=minf(end_at,minf(leader.at_seconds+lr.travel_seconds,a.at_seconds+r.travel_seconds))
		var settle:=maxf(leader.at_seconds+lr.travel_seconds,a.at_seconds+r.travel_seconds)
		var fire:=group.first_cue+float(index+1)*group.lead
		var finite_clocks:Array[float]=[]
		if group.firing_rate_multiplier==2 and group.finite_exit_withdrawal:
			finite_clocks=group.clocks(index,end_at,2)
		elif is_finite(end_at):
			while fire<end_at-.000001:finite_clocks.append(fire);fire+=period
		else:
			while fire<settle+group.lead-.000001:finite_clocks.append(fire);fire+=period
		for i in finite_clocks.size():
			var commit:=finite_clocks[i];var cue:=commit-group.lead
			if cue<maxf(a.at_seconds,leader.at_seconds) or commit>=end_at:continue
			var from:=r.position_at(cue-a.at_seconds);var at:=r.position_at(commit-a.at_seconds)
			if not Field.CLASSIC.has_point(from) or not Field.CLASSIC.has_point(at):return _bad("Historical formation warning/emitter hidden")
			var low:=INF;var high:=-INF
			var f:=roundi(commit*60.0);var c:=roundi(cue*60.0)
			for tick in range(c,f+1):
				var point:=r.position_at(tick/60.0-a.at_seconds);low=minf(low,point.x);high=maxf(high,point.x)
			var muzzle:=at+Vector2(0,def.radius)
			var e:=f+ceili(maxf(0.0,960.0+RangeTool.PICKUP_RADIUS-muzzle.y)/440.0*60.0)+1
			var id:=StringName("%s:legacygroup%d"%[a.id,i])
			hazards.append({"id":id,"channel":a.id if group.firing_rate_multiplier==2 else id,"kind":&"projectile","span":Vector2i(f,e),"band":Vector2(low-5.0,high+5.0),"cue":c,"independent":true,"closure":false,"owner":&""})
		if not is_finite(end_at):
			# One exact actor identity remains the source. Never replay a
			# group by spawning new members or granting a stage unlock.
			var steady:=_steady(a,r,def,fire,period,group.lead,5.0,440.0,String(a.id),group.firing_rate_multiplier==2)
			if not steady.ok:return steady
			hazards.append_array(steady.hazards)
	return {"ok":true,"hazards":hazards}

static func build(w:WaveDefinition,catalog:Catalog)->Dictionary:
	if not w.escort_releases.is_empty()   or not w.tethers.is_empty():
		return _bad("Historical group/curve/tether/ambush needs exact separate coverage")
	var clear:WaveClear=catalog.clears[w.clear_id]
	var hazards:Array=[]
	for a in w.spawns:
		var r:FlightRoute=catalog.routes[a.route_id]
		var def:EnemyDefinition=catalog.enemies[a.enemy_id]
		if not a.demonstration_module.is_empty() or not a.controlled_attack_id.is_empty() or not a.reinforcement_ids.is_empty() or not a.demo_rail_panel_for.is_empty():
			return _bad("Historical hidden or compound attack needs exact separate coverage")
		var ambush:AmbushEvent
		for event in w.ambushes:
			if event.spawn_id==a.id:ambush=event;break
		if ambush!=null and (ambush.reveal_start<0.0 or ambush.reveal_end<ambush.reveal_start or ambush.first_attack-ambush.reveal_end<0.25):
			return _bad("Historical ambush lacks full reveal")
		if a.jammed_intent:
			# Actual authored jammer must have an explicit, physical relay
			# and the side-entry ambush marker. No invisible generic source.
			var jammer:SpawnEvent
			for member in w.spawns:
				if member.id==a.jammer_source_id:jammer=member;break
			if ambush==null or jammer==null or catalog.enemies[jammer.enemy_id].behavior!=Enemy.Behavior.RELAY or def.behavior!=Enemy.Behavior.ROOK:
				return _bad("Unowned historical jammed intent")
		var reveal:=0.0 if ambush==null else ambush.reveal_start
		var cycle:=Cycle.circuit_seconds(w,a,def,r)
		match def.behavior:
			Enemy.Behavior.TARGET,Enemy.Behavior.RELAY:
				continue # No direct contacting attack from these exact behaviors.
			Enemy.Behavior.NEEDLE,Enemy.Behavior.WRAITH:
				if cycle<=0.0:return _bad("Stationary contact source needs exact separate coverage")
				var envelope:=_sweep(a,r,def,cycle,ambush)
				if not envelope.is_empty():
					if def.behavior==Enemy.Behavior.NEEDLE and ambush==null and r.position_at(a.attack_at_seconds-Threat.NEEDLE_WARNING).y<0.0:
						return _bad("Historical Needle warning hidden "+str(a.id))
					if def.behavior==Enemy.Behavior.WRAITH and (r.points.size()<2 or r.points[0]!=r.points[1]):
						return _bad("Historical Wraith lacks visible entry lead")
					hazards.append(envelope)
			Enemy.Behavior.ROOK,Enemy.Behavior.BASTION:
				var lead:=Threat.ROOK_WARNING if def.behavior==Enemy.Behavior.ROOK else Threat.BASTION_WARNING
				var width:=Threat.ROOK_LANE_HALF_WIDTH if def.behavior==Enemy.Behavior.ROOK else Threat.HEAVY_RADIUS
				var speed:=440.0 if def.behavior==Enemy.Behavior.ROOK else 480.0
				if cycle<=0.0:
					if ambush!=null or r.exits_on_completion or Array(r.points).any(func(point):return not point.is_equal_approx(r.points[0])) or a.rook_cadence_multiplier>1 and a.firing_interval_scale==1.0 and a.firing_rate_multiplier==1:
						return _bad("Continuous stationary cannon has unsupported original clock")
					var interval:float=Threat.ROOK_INTERVAL*a.firing_interval_scale/float(a.firing_rate_multiplier*a.rook_cadence_multiplier) if def.behavior==Enemy.Behavior.ROOK else a.attack_interval_seconds/float(a.firing_rate_multiplier)
					var steady:=_steady(a,r,def,a.at_seconds+a.attack_at_seconds,interval,lead,width,speed,String(a.id),a.firing_rate_multiplier==2)
					if not steady.ok:return steady
					hazards.append_array(steady.hazards)
					continue
				var clocks:=_clocks(a,r,def,cycle+reveal,a.id in clear.required_carriers,ambush)
				if clocks.is_empty():return _bad("Missing actual historical cannon clock")
				for i in clocks.size():
					var fire:=clocks[i]
					if fire>=cycle+reveal-.000001:continue
					var muzzle:=r.position_at(fire-reveal)+Vector2(0,def.radius)
					if r.position_at(fire-reveal).y<0.0:continue # actual runtime does not fire
					var cue:=roundi((a.at_seconds+fire-lead)*60.0)
					var f:=roundi((a.at_seconds+fire)*60.0)
					if cue<roundi(a.at_seconds*60.0) or not Field.CLASSIC.has_point(r.position_at(fire-lead-reveal)):
						return _bad("Historical cannon lacks full visible tell "+str(a.id))
					var low:=INF;var high:=-INF
					for tick in range(cue,f+1):
						var pos:=r.position_at(tick/60.0-a.at_seconds-reveal)
						low=minf(low,pos.x);high=maxf(high,pos.x)
					if a.jammed_intent and (Field.SHIP_Y_OFFSET-20.0-muzzle.y)/speed<0.25:
						return _bad("Jammed source projectile lacks visible travel reaction")
					var end:=f+ceili(maxf(0.0,960.0+RangeTool.PICKUP_RADIUS-muzzle.y)/speed*60.0)+1
					var id:=StringName("%s:legacy%d"%[a.id,i])
					hazards.append({"id":id,"channel":a.id if a.firing_rate_multiplier==2 else id,"kind":&"projectile","span":Vector2i(f,end),"band":Vector2(low-width,high+width),"cue":cue,"independent":true,"closure":false,"owner":a.id})
			_:return _bad("Unsupported actual historical role "+str(def.model_key()))
	for group in w.groups:
		var result:=_held_group(w,catalog,group,clear)
		if not result.ok:return result
		hazards.append_array(result.hazards)
	# Historical sealed world projectors are real fixed physical sources,
	# possibly enabled by an actual living Lens. They are one-shot in the
	# current candidate; only already-physical actor events recur. Do not
	# add new attacks during this balance freeze.
	for index in w.curves.size():
		var event:WaveDefinition.CurveEvent=w.curves[index]
		if not event.attack_id.is_empty() or not event.additional_mirrors.is_empty() or event.lead<0.25:
			return _bad("Historical controller curve needs exact separate coverage")
		var curve:=GravityCurve.new(event.mirrored)
		var origin_owner:StringName=&""
		if not event.emitter.is_empty():
			var actor:SpawnEvent
			for member in w.spawns:
				if member.id==event.emitter:actor=member;break
			if actor==null:return _bad("Missing historical real curve trigger")
			var path:FlightRoute=catalog.routes[actor.route_id]
			if event.physical_origin:
				if w.ambushes.any(func(a):return a.spawn_id==actor.id):return _bad("Historical physical curve ambush unsupported")
				origin_owner=actor.id
				var at:=path.position_at(event.warning_at-actor.at_seconds)
				if event.warning_at<actor.at_seconds or not Field.CLASSIC.has_point(at):return _bad("Historical physical curve source hidden")
				for tick in range(floori(event.warning_at*60.0),ceili((event.warning_at+event.lead)*60.0)+1):
					if path.position_at(tick/60.0-actor.at_seconds).distance_to(at)>.01:return _bad("Historical physical curve source moved during warning")
				curve.origin=Vector2(720.0-at.x if event.mirrored else at.x,at.y)
		elif event.physical_origin:return _bad("Missing historical physical curve owner")
		var f:=roundi((event.warning_at+event.lead)*60.0)
		var cue:=roundi(event.warning_at*60.0)
		var start:=999999;var end:=-1;var band:=Vector2(INF,-INF)
		for tick in range(1,91):
			var a:=curve.position_at((tick-1)/60.0);var b:=curve.position_at(tick/60.0)
			if minf(a.y,b.y)>881.0 or maxf(a.y,b.y)<847.0:continue
			start=mini(start,f+tick-1);end=maxi(end,f+tick)
			band.x=minf(band.x,minf(a.x,b.x)-5.0);band.y=maxf(band.y,maxf(a.x,b.x)+5.0)
		if end<0:return _bad("Missing historical actual curve contact geometry")
		var id:=StringName("curve:%d"%index)
		hazards.append({"id":id,"channel":id,"kind":&"curve","span":Vector2i(start,end),"band":band,"cue":cue,"independent":true,"closure":false,"owner":origin_owner})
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
