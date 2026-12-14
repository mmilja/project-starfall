extends RefCounted

## Private matched-duration density comparison only. Reprice actual source
## actors/overlaps/curves; reject higher nominal density if geometry fails.
const Base:=preload("res://combat/pressure/armada_trial_library.gd")
const Source:=Base.Source
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Reference:=preload("res://combat/pressure/authored_reference.gd")
const Price:=preload("res://combat/pressure/quarter_pricing.gd")
const Legality:=preload("res://combat/pressure/static_legality.gd")
const Geo:=preload("res://combat/pressure/expert_orbital_library.gd")
const Field:=preload("res://combat/combat_field.gd")
const CurveResource:=preload("res://combat/encounters/curve_event.gd")
const VERSION:=1
const ID:=&"bullet_armada_pressure_internal_v1"
const TARGETS:=[1,2,4,6,10]


static func _add_rooks(encounter:CombatEncounter,wave:WaveDefinition,prefix:String,count:int,right:bool,relay:bool)->void:
	for i in count:
		var x:=126.0 if i%2==0 else 594.0
		var route:=Geo._route(StringName(prefix+"_path_"+str(i)),PackedVector2Array([Vector2(x,500)]),2.65 if relay else 3.1,right)
		encounter.routes.append(route)
		var at:=0.35*float(i%2)
		var attack:=0.7+0.5*float(i%2) if relay else 1.15+0.5*float(i%2)
		var actor:=Geo._spawn(StringName(prefix+"_"+str(i)),&"rook",route.id,at,attack)
		wave.spawns.append(actor)


static func _curve_at(warning:float,mirrored:bool)->Resource:
	var curve:=CurveResource.new();curve.warning_at=warning;curve.lead=1.25;curve.mirrored=mirrored
	return curve


static func _authored(seed:String,nominal:int)->Dictionary:
	var base:=Base.compile(seed)
	if not Base.verify(base) or nominal not in TARGETS:return {"ok":false,"reason":"Invalid exact Armada or pressure target","nominal":nominal,"total_q":0,"target_q":0}
	var encounter:=base.encounter.duplicate(false) as CombatEncounter
	encounter.id=ID;encounter.routes=base.encounter.routes.duplicate();encounter.waves=base.encounter.waves.duplicate()
	if nominal>1:
		for i in [0,1,2]:
			var wave:=encounter.waves[i].duplicate(false) as WaveDefinition
			wave.spawns=encounter.waves[i].spawns.duplicate();wave.curves=encounter.waves[i].curves.duplicate()
			encounter.waves[i]=wave
			if i==0:_add_rooks(encounter,wave,"bh_picket",nominal,base.choice=="mirror",false)
			elif i==1:_add_rooks(encounter,wave,"bh_relay",nominal,false,true)
			else:
				wave.curves.append(_curve_at(0.75,true));wave.curves.append(_curve_at(3.5,false))
				wave.curves.sort_custom(func(a,b):return a.warning_at<b.warning_at)
	return {"ok":true,"base":base,"encounter":encounter}


static func _price(encounter:CombatEncounter,base:Dictionary)->Dictionary:
	var catalog:=Catalog.new(encounter,Field.CLASSIC)
	if not catalog.errors.is_empty():return {"ok":false,"reason":str(catalog.errors)}
	var receipts:Array[Dictionary]=[];var total:=0
	for i in encounter.waves.size():
		var wave:=encounter.waves[i]
		var cost:=0
		if wave.terminal_encounter==null:
			var facts:=Reference.wave_facts(wave,catalog);var priced:=Price.price(facts.rows,facts.links)
			if not priced.ok:return priced
			cost=priced.total
		var row:Dictionary=base.receipts[i].duplicate()
		row.start_q=total;row.end_q=total+cost;row.debit_q=cost
		row.make_read_only();receipts.append(row);total+=cost
	receipts.make_read_only()
	return {"ok":true,"receipts":receipts,"total_q":total}


static func _lane(hazards:Array[Dictionary],meaningful:Array[Vector2i],id:StringName,at:Vector2,fire:float,lead:float,speed:float,width:float)->int:
	var start:=roundi(fire*60)
	var end:=start+ceili(maxf(0.1,970.0-at.y)/speed*60.0)+2
	var cue:=start-roundi(lead*60)
	hazards.append({"id":id,"kind":&"projectile","span":Vector2i(start,end),"band":Vector2(at.x-width,at.x+width),"cue":cue,"independent":true,"closure":false})
	meaningful.append(Vector2i(cue,end))
	return end


static func _proof(encounter:CombatEncounter)->Dictionary:
	var catalog:=Catalog.new(encounter,Field.CLASSIC)
	var packets:={};var max_inflight:=0;var emission_reserve:=0
	for i in 3:
		var wave:=encounter.waves[i]
		var hazards:Array[Dictionary]=[];var meaningful:Array[Vector2i]=[];var duration:=0;var source_bound:=0;var emissions:=0
		for spawn in wave.spawns:
			var actor:EnemyDefinition=catalog.enemies[spawn.enemy_id]
			var route:FlightRoute=catalog.routes[spawn.route_id]
			var cue:AmbushEvent
			for c in wave.ambushes:
				if c.spawn_id==spawn.id:cue=c
			var reveal:=cue.reveal_start if cue else 0.0
			var horizon:=spawn.at_seconds+reveal+route.travel_seconds+(0.0 if route.exits_on_completion else Reference.HOLD_REFERENCE_SECONDS)
			var end:=ceili(horizon*60)
			if end>roundi(spawn.at_seconds*60):meaningful.append(Vector2i(roundi(spawn.at_seconds*60),end));duration=maxi(duration,end)
			if actor.behavior not in [EnemyDefinition.Behavior.ROOK,EnemyDefinition.Behavior.BASTION]:continue
			var heavy:=actor.behavior==EnemyDefinition.Behavior.BASTION
			var fire:=spawn.at_seconds+(cue.first_attack if cue else spawn.attack_at_seconds)
			var interval:=spawn.attack_interval_seconds if heavy else 2.4
			source_bound+=2 if heavy else 4 # at most two periodic volleys in flight per source
			var serial:=0
			while fire<horizon:
				var at:=route.position_at(fire-spawn.at_seconds-reveal)
				if at.y>=0.0:
					duration=maxi(duration,_lane(hazards,meaningful,StringName("%s:%d"%[spawn.id,serial]),at,fire,0.95 if heavy else 0.6,480.0 if heavy else 440.0,13.0 if heavy else 14.0))
					emissions+=1 if heavy else 2
				fire+=interval;serial+=1
		for group in wave.groups:
			# Source's held reference span; actual runtime may end sooner
			# by killing coordinator, never despawn launched projectiles.
			source_bound+=2
			var fire:float=group.first_cue+group.lead;var serial:=0
			while fire<Reference.HOLD_REFERENCE_SECONDS:
				var id=group.escorts[serial%group.escorts.size()]
				var actor_spawn:SpawnEvent
				for s in wave.spawns:
					if s.id==id:actor_spawn=s
				if actor_spawn==null:return {"ok":false,"reason":"Missing actual linked pressure source"}
				var route:FlightRoute=catalog.routes[actor_spawn.route_id]
				var at:=route.position_at(fire-actor_spawn.at_seconds)
				duration=maxi(duration,_lane(hazards,meaningful,StringName("group:%d"%serial),at,fire,group.lead,440.0,5.0))
				emissions+=1;serial+=1
				fire+=group.lead+(group.rest if serial%group.escorts.size()==0 else 0.0)
		for j in wave.rails.size():
			var rail:=wave.rails[j]
			var start:=roundi(rail.active_at()*60);var finish:=roundi(rail.ends_at()*60)
			hazards.append({"id":StringName("rail:%d"%j),"kind":&"rail","span":Vector2i(start,finish),"band":Vector2(rail.left,rail.right),"cue":roundi(rail.warning_at*60),"independent":true,"closure":true})
			meaningful.append(Vector2i(roundi(rail.warning_at*60),finish));duration=maxi(duration,finish)
		var prior_warning_end:=0.0
		for j in wave.curves.size():
			var c:=wave.curves[j]
			if c.warning_at<prior_warning_end:return {"ok":false,"reason":"Overlapping single cue source"}
			prior_warning_end=c.warning_at+c.lead
			var start:=roundi((c.warning_at+c.lead)*60);var finish:=start+90
			hazards.append({"id":StringName("curve:%d"%j),"kind":&"curve","span":Vector2i(start,finish),"band":Vector2(211,509),"cue":roundi(c.warning_at*60),"independent":true,"closure":false})
			meaningful.append(Vector2i(roundi(c.warning_at*60),finish));duration=maxi(duration,finish)
			source_bound+=1;emissions+=1
		var witnesses:Array[Dictionary]=[]
		for initial in [72.0,648.0]:
			var points:Array[Vector2]=[Vector2(0,initial),Vector2(15,initial)]
			if i==0:points.append(Vector2(65,360))
			if i==2:points.append(Vector2(105,648))
			points.append(Vector2(duration,648.0 if i==2 else (360.0 if i==0 else initial)))
			witnesses.append({"ingress":&"left" if initial==72.0 else &"right","start_band":Vector2(initial,initial),"end_band":Vector2(points.back().y,points.back().y),"points":points})
		var result:=Legality.validate({"duration":duration,"envelopes_complete":true,"introduces":[],"carriers":0,"groups":wave.groups.size(),"meaningful":meaningful,"hazards":hazards,"witnesses":witnesses,"ingress":[&"left",&"right"]},Vector2(72,648),400.0,12.0)
		if not result.ok:return {"ok":false,"reason":String(wave.id)+": "+result.reason,"inflight_upper":max_inflight}
		packets[wave.id]={"duration":duration,"hazards":hazards,"witnesses":witnesses,"emission_reserve":emissions,"inflight_upper":source_bound}
		max_inflight=maxi(max_inflight,source_bound);emission_reserve+=emissions
	return {"ok":true,"packets":packets,"inflight_upper":max_inflight,"emission_reserve":emission_reserve}


static func compile(seed:String,nominal:int)->Dictionary:
	var source:=_authored(seed,nominal)
	if not source.ok:return source
	var enc:CombatEncounter=source.encounter
	var priced:=_price(enc,source.base)
	if not priced.ok:return {"ok":false,"reason":priced.reason,"total_q":0,"target_q":nominal*93,"nominal":nominal,"legality":{}}
	var legal:=_proof(enc)
	var result:={"ok":legal.ok,"reason":legal.get("reason",""),"version":VERSION,"seed":seed,"nominal":nominal,"base":source.base,"encounter":enc,"receipts":priced.receipts,"total_q":priced.total_q,"target_q":nominal*93,"legality":legal,"resource_signature":JSON.stringify(Base.Facts._resource_facts(enc),"",true).sha256_text()}
	result.make_read_only();return result


static func verify(candidate:Dictionary)->bool:
	if candidate.get("total_q") is not int or candidate.get("legality") is not Dictionary or candidate.get("resource_signature") is not String:return false
	if not candidate.is_read_only() or not candidate.get("ok",false) or candidate.get("version")!=VERSION or candidate.get("seed") is not String or candidate.get("nominal") not in [1,2] or candidate.get("base") is not Dictionary or candidate.get("encounter") is not CombatEncounter or candidate.get("receipts") is not Array or not candidate.receipts.is_read_only() or not Base.verify(candidate.base):return false
	for row in candidate.receipts:
		if row is not Dictionary or not row.is_read_only():return false
	var expected:=compile(candidate.seed,candidate.nominal)
	return expected.ok and candidate.get("total_q")==expected.total_q and candidate.receipts==expected.receipts and candidate.get("legality")==expected.legality and candidate.get("resource_signature")==expected.resource_signature and JSON.stringify(Base.Facts._resource_facts(candidate.encounter),"",true).sha256_text()==candidate.resource_signature
