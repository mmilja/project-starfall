extends RefCounted
## Existing authored (non-dynamic) direct firing sources. Preserve all
## source IDs, rewards, entry positions and actual holding/exit rules.
## Held actors fire until killed; the existing eight-second reference is
## only the priced observation horizon, never a runtime attack cap.
const Enemy:=preload("res://combat/encounters/enemy_definition.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Reference:=preload("res://combat/pressure/authored_reference.gd")
const Cadence:=preload("res://combat/strategy/rook_cadence.gd")
const Field:=preload("res://combat/combat_field.gd")
const Legality:=preload("res://combat/pressure/static_legality.gd")
const Price:=preload("res://combat/pressure/quarter_pricing.gd")

static func supported(behavior:int)->bool:
	return behavior in [Enemy.Behavior.ROOK,Enemy.Behavior.BASTION]

static func clocks(actor:SpawnEvent,path:FlightRoute,behavior:int,mark:AmbushEvent,held:bool,rate:int)->Array[float]:
	var shift:=mark.reveal_start if mark!=null else 0.0
	var first:=mark.first_attack if mark!=null else actor.attack_at_seconds
	var period:=actor.attack_interval_seconds if behavior==Enemy.Behavior.BASTION else Cadence.BASE_INTERVAL*actor.firing_interval_scale
	var end_at:=path.travel_seconds+shift+(Reference.HOLD_REFERENCE_SECONDS if held else 0.0)
	var result:Array[float]=[]
	if period<=0.0 or rate not in [1,2]:return result
	if not held and behavior==Enemy.Behavior.ROOK:
		return Cadence.visible_clocks(first,path,actor.rook_cadence_multiplier,rate,shift,actor.firing_interval_scale)
	var fire:=first
	while fire<end_at-.000001:
		if path.position_at(fire-shift).y>=0:result.append(fire)
		fire+=period/rate
	return result

static func apply(enc:CombatEncounter,wave:WaveDefinition)->void:
	var catalog:=Catalog.new(enc)
	for i in wave.spawns.size():
		var actor:SpawnEvent=wave.spawns[i]
		var def:EnemyDefinition=catalog.enemies[actor.enemy_id]
		if not supported(def.behavior) or not actor.demonstration_module.is_empty():continue
		var copy:=actor.duplicate(false) as SpawnEvent
		copy.firing_rate_multiplier=2
		wave.spawns[i]=copy
	for i in wave.groups.size():
		var group:=wave.groups[i]
		var copy:=group.duplicate(false) as ConductorGroup
		copy.firing_rate_multiplier=2
		wave.groups[i]=copy
	# Original named Lens actors control visible remote world projectors.
	# Preserve that actual projector origin and the actor's cancellation.
	var extra:Array[WaveDefinition.CurveEvent]=[]
	for curve in wave.curves:
		if curve.physical_origin or curve.emitter.is_empty() or not curve.attack_id.is_empty():continue
		var copy:=curve.duplicate(false) as WaveDefinition.CurveEvent
		copy.warning_at=curve.warning_at+curve.lead;copy.cadence_repeat=true
		extra.append(copy)
	wave.curves.append_array(extra)
	if not extra.is_empty():wave.curves.sort_custom(func(a,b):return a.warning_at<b.warning_at)

## Direct-source subcertificate for the original waves. All actual direct
## bands are checked against the unchanged conservative witness validator.
## Other authored mechanics retain their own source contracts and must be
## reverified jointly before activation; this is not a full wave proof.
static func prove(wave:WaveDefinition,catalog:Catalog)->Dictionary:
	var rows:Array[Dictionary]=[]
	var hazards:Array[Dictionary]=[]
	var meaningful:Array[Vector2i]=[]
	var duration:=0;var premium:=0
	var clear:WaveClear=catalog.clears[wave.clear_id]
	for actor in wave.spawns:
		var def:EnemyDefinition=catalog.enemies[actor.enemy_id]
		var path:FlightRoute=catalog.routes[actor.route_id]
		var held:=not path.exits_on_completion or actor.id in clear.required_carriers
		var mark:AmbushEvent
		for candidate in wave.ambushes:
			if candidate.spawn_id==actor.id:mark=candidate;break
		var shift:=mark.reveal_start if mark!=null else 0.0
		var finish:=ceili((actor.at_seconds+path.travel_seconds+shift+(Reference.HOLD_REFERENCE_SECONDS if held else 0.0))*60.0)
		var begin:=roundi(actor.at_seconds*60)
		if finish>begin:meaningful.append(Vector2i(begin,finish));duration=maxi(duration,finish)
		if actor.firing_rate_multiplier!=2 or not supported(def.behavior):continue
		var stock:=clocks(actor,path,def.behavior,mark,held,1)
		var faster:=clocks(actor,path,def.behavior,mark,held,2)
		if stock.is_empty() or faster.is_empty():return {"ok":false,"reason":"No direct source opportunity "+String(actor.id)}
		var warning:=.95 if def.behavior==Enemy.Behavior.BASTION else Cadence.WARNING
		var speed:=480.0 if def.behavior==Enemy.Behavior.BASTION else 440.0
		var half:=13.0 if def.behavior==Enemy.Behavior.BASTION else 14.0
		for index in faster.size():
			var fire:=faster[index]
			var f:=roundi((actor.at_seconds+fire)*60.0)
			var c:=roundi((actor.at_seconds+fire-warning)*60.0)
			var muzzle:=path.position_at(fire-shift)+Vector2(0,def.radius)
			if not Field.CLASSIC.has_point(muzzle) or not Field.CLASSIC.has_point(path.position_at(fire-warning-shift)) or (mark!=null and fire-warning<mark.reveal_end):
				return {"ok":false,"reason":"Hidden original warning or muzzle "+String(actor.id)}
			var low:=INF;var high:=-INF
			for tick in range(c,f+1):
				var at:=path.position_at(float(tick)/60-actor.at_seconds-shift)
				low=minf(low,at.x);high=maxf(high,at.x)
			var e:=f+ceili(maxf(0.0,960-muzzle.y)/speed*60)+1
			hazards.append({"id":StringName("%s:original%d"%[actor.id,index]),"channel":actor.id,"kind":&"projectile","span":Vector2i(f,e),"band":Vector2(low-half,high+half),"cue":c,"independent":true,"closure":false})
			meaningful.append(Vector2i(c,e));duration=maxi(duration,e)
		var q:=ceili(float(Reference.QUARTERS[def.behavior])*maxi(0,faster.size()-stock.size())/maxi(1,stock.size()))
		premium+=q
		rows.append({"id":actor.id,"held":held,"stock":stock,"faster":faster,"premium_q":q,"finite_capped":faster.size()<=stock.size()})
	for group in wave.groups:
		if group.firing_rate_multiplier!=2:continue
		var members:={}
		for spawn in wave.spawns:members[spawn.id]=spawn
		var leader:SpawnEvent=members[group.coordinator]
		var leader_path:FlightRoute=catalog.routes[leader.route_id]
		for index in group.escorts.size():
			var actor:SpawnEvent=members[group.escorts[index]]
			var path:FlightRoute=catalog.routes[actor.route_id]
			var def:EnemyDefinition=catalog.enemies[actor.enemy_id]
			var end_at:=minf(leader.at_seconds+leader_path.travel_seconds,actor.at_seconds+path.travel_seconds)+Reference.HOLD_REFERENCE_SECONDS
			var stock:=group.held_clocks(index,end_at,1)
			var faster:=group.held_clocks(index,end_at,2)
			if stock.is_empty() or faster.size()<=stock.size():return {"ok":false,"reason":"No extra held escort clock "+String(actor.id)}
			for shot in faster.size():
				var fire:=faster[shot];var cue:=fire-group.lead
				var f:=roundi(fire*60);var c:=roundi(cue*60)
				var muzzle:=path.position_at(fire-actor.at_seconds)+Vector2(0,def.radius)
				if not Field.CLASSIC.has_point(muzzle) or not Field.CLASSIC.has_point(path.position_at(cue-actor.at_seconds)) or cue<leader.at_seconds:
					return {"ok":false,"reason":"Hidden original linked cue "+String(actor.id)}
				var low:=INF;var high:=-INF
				for tick in range(c,f+1):
					var pos:=path.position_at(float(tick)/60-actor.at_seconds)
					low=minf(low,pos.x);high=maxf(high,pos.x)
				var e:=f+ceili(maxf(0.0,960-muzzle.y)/440*60)+1
				hazards.append({"id":StringName("%s:held_group%d"%[actor.id,shot]),"channel":actor.id,"kind":&"projectile","span":Vector2i(f,e),"band":Vector2(low-5,high+5),"cue":c,"independent":true,"closure":false})
				meaningful.append(Vector2i(c,e));duration=maxi(duration,e)
			var q:=ceili(float(Reference.QUARTERS[Enemy.Behavior.ROOK])*.5*(faster.size()-stock.size()))
			premium+=q
			rows.append({"id":actor.id,"held":true,"linked":true,"leader":leader.id,"stock":stock,"faster":faster,"horizon":end_at,"premium_q":q,"finite_capped":false})
	var projection_rows:Array[Dictionary]=[]
	if wave.curves.any(func(e):return e.cadence_repeat):
		for index in wave.curves.size():
			var event:=wave.curves[index]
			var curve:=preload("res://combat/encounters/gravity_curve.gd").new(event.mirrored)
			var f:=roundi((event.warning_at+event.lead)*60);var c:=roundi(event.warning_at*60)
			if not event.emitter.is_empty():
				var source:SpawnEvent=wave.spawns.filter(func(a):return a.id==event.emitter)[0]
				var path:FlightRoute=catalog.routes[source.route_id]
				if c/60.0<source.at_seconds or (path.exits_on_completion and float(f)/60.0>=source.at_seconds+path.travel_seconds) or not Field.CLASSIC.has_point(path.position_at(event.warning_at-source.at_seconds)):
					return {"ok":false,"reason":"Hidden original remote Lens controller "+String(event.emitter)}
			var start:=99999;var finish:=-1;var band:=Vector2(INF,-INF)
			for tick in range(1,91):
				var a:=curve.position_at(float(tick-1)/60);var b:=curve.position_at(float(tick)/60)
				if minf(a.y,b.y)>881 or maxf(a.y,b.y)<847:continue
				start=mini(start,f+tick-1);finish=maxi(finish,f+tick)
				band.x=minf(band.x,minf(a.x,b.x)-5);band.y=maxf(band.y,maxf(a.x,b.x)+5)
			if finish<0:return {"ok":false,"reason":"Missing remote curve contact geometry"}
			var key:=StringName("original_curve:%d"%index)
			hazards.append({"id":key,"channel":event.emitter if not event.emitter.is_empty() else key,"kind":&"curve","span":Vector2i(start,finish),"band":band,"cue":c,"independent":true,"closure":false})
			meaningful.append(Vector2i(c,f+90));duration=maxi(duration,f+90)
			if event.cadence_repeat:
				premium+=6
				projection_rows.append({"emitter":event.emitter,"warning_at":event.warning_at,"fire":event.warning_at+event.lead,"muzzle":str(curve.position_at(0.0)),"premium_q":6})
	if rows.is_empty() and projection_rows.is_empty():return {"ok":true,"rows":[],"projection_rows":[],"premium_q":0}
	var fail:Dictionary={}
	var witnesses:Array[Dictionary]=[]
	var geometry:={"duration":duration,"envelopes_complete":true,"introduces":[],"carriers":0,"groups":0,"meaningful":meaningful,"hazards":hazards,"witnesses":[],"ingress":[]}
	# A stationary center gun need not force the two starting sides to
	# cross its lane. Each advertised ingress has its own verified egress.
	for ingress in [72.0,648.0]:
		var accepted:=false
		for lane:float in [ingress,360.0,288.0,432.0,216.0,504.0,144.0,576.0,110.0,610.0,72.0,648.0]:
			var points:Array[Vector2]=[Vector2(0,ingress),Vector2(15,ingress)]
			var move:=ceili(absf(lane-ingress)/400*60)
			if move>0:points.append(Vector2(15+move,lane))
			points.append(Vector2(duration,lane))
			var label:=&"left" if ingress==72 else &"right"
			var witness:={"ingress":label,"start_band":Vector2(ingress,ingress),"end_band":Vector2(lane,lane),"points":points}
			geometry.witnesses=[witness];geometry.ingress=[label]
			var check:=Legality.validate(geometry,Vector2(72,648),400.0,12.0)
			if check.ok:witnesses.append(witness);accepted=true;break
			fail=check
		if not accepted:return fail
	geometry.witnesses=witnesses;geometry.ingress=[&"left",&"right"]
	var check:=Legality.validate(geometry,Vector2(72,648),400.0,12.0)
	if check.ok:return {"ok":true,"rows":rows,"projection_rows":projection_rows,"premium_q":premium,"direct_geometry":geometry,"scope":"direct source subcertificate"}
	return check
