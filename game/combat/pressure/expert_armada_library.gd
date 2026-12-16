extends RefCounted

## X13 exact C30 three-packet prefix and distinct late Expert encounters.
## Conditional Courier reserve is priced as all real source actors at
## their authored times, never discounted when the call is interrupted.
const Base:=preload("res://combat/pressure/armada_trial_library.gd")
const Source:=Base.Source
const CoreGuard:=preload("res://combat/encounters/core_guard.tres")
const CoreCourier:=preload("res://combat/encounters/core_courier.tres")
const Geo:=preload("res://combat/pressure/expert_orbital_library.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Reference:=preload("res://combat/pressure/authored_reference.gd")
const Price:=preload("res://combat/pressure/quarter_pricing.gd")
const Legality:=preload("res://combat/pressure/static_legality.gd")
const Field:=preload("res://combat/combat_field.gd")
const Rail:=preload("res://combat/encounters/rail_pulse.gd")
const Terminal:=preload("res://combat/expert_armada_admiral.tscn")
const ID:=&"x13_expert_armada_manifest"
const TERMINAL_ID:=&"armada_admiral"
const PRIORITY:=&"expert_priority_escort"
const PIVOT:=&"expert_alternating_pivot"
const VERSION:=1
const PREFIX:=93


static func _cue(id:StringName,right:bool)->AmbushEvent:
	var event:=AmbushEvent.new();event.spawn_id=id;event.set("side",1 if right else 0);event.reveal_start=0.5;event.reveal_end=1.5;event.first_attack=3.0
	return event


static func _rook_route(id:StringName,right:bool)->FlightRoute:
	return Geo._route(id,PackedVector2Array([Vector2(-35,350),Vector2(205,360),Vector2(205,360),Vector2(205,360),Vector2(205,360),Vector2(-35,350)]),6.0,right)


static func _proof(encounter:CombatEncounter,right:bool)->Dictionary:
	var catalog:=Catalog.new(encounter,Field.CLASSIC);var results:={}
	for wave in encounter.waves:
		if wave.id not in [PRIORITY,PIVOT]:continue
		var hazards:Array[Dictionary]=[];var meaningful:Array[Vector2i]=[];var duration:=0
		for spawn in wave.spawns:
			var route:FlightRoute=catalog.routes[spawn.route_id]
			var cue:AmbushEvent
			for event in wave.ambushes:
				if event.spawn_id==spawn.id:cue=event
			var reveal:=cue.reveal_start if cue else 0.0
			var horizon:=spawn.at_seconds+reveal+route.travel_seconds+(0.0 if route.exits_on_completion else Reference.HOLD_REFERENCE_SECONDS)
			var finish:=ceili(horizon*60);duration=maxi(duration,finish)
			meaningful.append(Vector2i(roundi(spawn.at_seconds*60),finish))
			if spawn.enemy_id not in [&"rook",&"bastion"]:continue
			var heavy:=spawn.enemy_id==&"bastion"
			var fire:=spawn.at_seconds+(cue.first_attack if cue else spawn.attack_at_seconds)
			var serial:=0
			while fire<horizon:
				var at:=route.position_at(fire-spawn.at_seconds-reveal)
				var f:=roundi(fire*60);var end:=f+(180 if heavy else 135)
				var width:=13.0 if heavy else 14.0
				hazards.append({"id":StringName("%s:%d"%[spawn.id,serial]),"kind":&"projectile","span":Vector2i(f,end),"band":Vector2(at.x-width,at.x+width),"cue":f-(57 if heavy else 36),"independent":true,"closure":false})
				meaningful.append(Vector2i(f-(57 if heavy else 36),end));duration=maxi(duration,end)
				fire+=spawn.attack_interval_seconds if heavy else 2.4;serial+=1
		for rail in wave.rails:
			var f:=roundi(rail.active_at()*60);var e:=roundi(rail.ends_at()*60)
			hazards.append({"id":StringName("%s:rail"%wave.id),"kind":&"rail","span":Vector2i(f,e),"band":Vector2(rail.left,rail.right),"cue":roundi(rail.warning_at*60),"independent":true,"closure":true})
			meaningful.append(Vector2i(roundi(rail.warning_at*60),e));duration=maxi(duration,e)
		var witnesses:Array[Dictionary]=[]
		for initial in [72.0,648.0]:
			var points:Array[Vector2]=[Vector2(0,initial),Vector2(15,initial),Vector2(65,360)]
			if wave.id==PIVOT:
				var escape:=120.0 if right else 600.0
				points.append(Vector2(145,360));points.append(Vector2(205,escape));points.append(Vector2(duration,escape))
			else:points.append(Vector2(duration,360))
			witnesses.append({"ingress":&"left" if initial==72.0 else &"right","start_band":Vector2(initial,initial),"end_band":Vector2(points.back().y,points.back().y),"points":points})
		var proof:=Legality.validate({"duration":duration,"envelopes_complete":true,"introduces":[],"carriers":1 if wave.id==PRIORITY else 0,"groups":0,"meaningful":meaningful,"hazards":hazards,"witnesses":witnesses,"ingress":[&"left",&"right"]},Vector2(72,648),400.0,12.0)
		if not proof.ok:return proof
		results[wave.id]={"duration":duration,"hazards":hazards,"witnesses":witnesses}
	return {"ok":true,"packets":results}


static func compile(seed:String)->Dictionary:
	var base:=Base.compile(seed)
	if not Base.verify(base) or base.total_q!=PREFIX or base.receipts[1].start_q!=19 or base.receipts[2].start_q!=62:return {"ok":false,"reason":"Exact C30 prefix unavailable"}
	var right:=("starfall:x13:priority:v1:"+seed).sha256_text().left(1).hex_to_int()%2==1
	var encounter:=base.encounter.duplicate(false) as CombatEncounter
	encounter.id=ID;encounter.routes=base.encounter.routes.duplicate();encounter.waves=base.encounter.waves.duplicate();encounter.clear_conditions=base.encounter.clear_conditions.duplicate();encounter.enemies=base.encounter.enemies.duplicate();encounter.waves.pop_back()
	encounter.enemies.append_array([CoreGuard,CoreCourier])
	var guard_path:=Geo._route(&"x13_guard_path",PackedVector2Array([Vector2(360,485)]),0.0,right);guard_path.exits_on_completion=false
	var courier_path:=Geo._route(&"x13_courier_path",PackedVector2Array([Vector2(510,590),Vector2(493,600),Vector2(760,320)]),5.2,right)
	var first_route:=_rook_route(&"x13_call_first_path",right)
	var second_route:=_rook_route(&"x13_call_second_path",not right)
	var near_path:=Geo._route(&"x13_pivot_first_path",PackedVector2Array([Vector2(225,350)]),5.8,right)
	var far_path:=Geo._route(&"x13_pivot_second_path",PackedVector2Array([Vector2(495,350)]),5.5,right)
	encounter.routes.append_array([guard_path,courier_path,first_route,second_route,near_path,far_path])
	var clear:=WaveClear.new();clear.id=&"x13_guard_cargo_clear";clear.required_carriers=[&"x13_guard_cargo"];encounter.clear_conditions.append(clear)
	var priority:=WaveDefinition.new();priority.id=PRIORITY;priority.clear_id=clear.id
	var guard:=Geo._spawn(&"x13_guard_cargo",&"guard",guard_path.id,0.0,0.0)
	guard.plate_normals=PackedVector2Array([Vector2(-0.65,0.76),Vector2(0.65,0.76)])
	if right:
		for i in guard.plate_normals.size():guard.plate_normals[i].x=-guard.plate_normals[i].x
	guard.plate_recovery_seconds=0.9
	var courier:=Geo._spawn(&"x13_priority_courier",&"courier",courier_path.id,0.5,3.0)
	var first:=Geo._spawn(&"x13_reinforcement_first",&"rook",first_route.id,4.1,3.0)
	var second:=Geo._spawn(&"x13_reinforcement_second",&"rook",second_route.id,4.6,3.0)
	courier.reinforcement_ids=[first.id,second.id]
	priority.spawns=[guard,courier,first,second];priority.ambushes=[_cue(first.id,right),_cue(second.id,not right)]
	var pivot:=WaveDefinition.new();pivot.id=PIVOT;pivot.clear_id=&"clear"
	var near:=Geo._spawn(&"x13_pivot_first",&"bastion",near_path.id,0.0,1.75)
	near.attack_interval_seconds=3.7;near.core_open_seconds=1.05
	var far:=Geo._spawn(&"x13_pivot_second",&"bastion",far_path.id,2.4,2.8)
	far.attack_interval_seconds=3.7;far.core_open_seconds=1.05
	pivot.spawns=[near,far]
	var rail:=Rail.new();rail.left=390.0 if right else 0.0;rail.right=720.0 if right else 330.0;rail.warning_at=2.4;rail.warning_seconds=1.6;rail.active_seconds=0.75;rail.escape_x=120.0 if right else 600.0
	pivot.rails=[rail]
	var terminal:=WaveDefinition.new();terminal.id=TERMINAL_ID;terminal.clear_id=&"clear";terminal.terminal_encounter=Terminal
	encounter.waves.append_array([priority,pivot,terminal])
	var catalog:=Catalog.new(encounter,Field.CLASSIC)
	if not catalog.errors.is_empty():return {"ok":false,"reason":str(catalog.errors)}
	var legal:=_proof(encounter,right)
	if not legal.ok:return legal
	var receipts:Array[Dictionary]=[]
	for row in base.receipts.slice(0,3):receipts.append(row)
	var total:=PREFIX
	for wave in [priority,pivot,terminal]:
		var cost:=0
		if wave.terminal_encounter==null:
			var facts:=Reference.wave_facts(wave,catalog);var priced:=Price.price(facts.rows,facts.links)
			if not priced.ok or priced.total<1:return {"ok":false,"reason":"Source reserve price failed"}
			cost=priced.total
		var row:={"id":"expert_armada/%02d/%s"%[receipts.size(),wave.id],"variant":String(wave.id),"wave":wave.id,"kind":"terminal" if wave.terminal_encounter!=null else "packet","start_q":total,"end_q":total+cost,"debit_q":cost,"tags":[]}
		row.tags.make_read_only();row.make_read_only();receipts.append(row);total+=cost
	receipts.make_read_only()
	var manifest:={"ok":true,"version":VERSION,"seed":seed,"choice":"right_first" if right else "left_first","base":base,"encounter":encounter,"receipts":receipts,"total_q":total,"legality":legal,"resource_signature":JSON.stringify(Base.Facts._resource_facts(encounter),"",true).sha256_text()}
	manifest.make_read_only();return manifest


static func verify(candidate:Dictionary)->bool:
	if candidate.get("total_q") is not int or candidate.get("choice") is not String or candidate.get("legality") is not Dictionary or candidate.get("resource_signature") is not String or candidate.get("base") is not Dictionary:return false
	if not candidate.is_read_only() or not candidate.get("ok",false) or candidate.get("version")!=VERSION or candidate.get("seed") is not String or candidate.get("encounter") is not CombatEncounter or candidate.get("receipts") is not Array or not candidate.receipts.is_read_only() or not Base.verify(candidate.get("base",{})):return false
	for row in candidate.receipts:
		if row is not Dictionary or not row.is_read_only():return false
	var expected:=compile(candidate.seed)
	return expected.ok and candidate.total_q==expected.total_q and candidate.choice==expected.choice and candidate.receipts==expected.receipts and candidate.base.receipts==expected.base.receipts and candidate.legality==expected.legality and candidate.resource_signature==expected.resource_signature and JSON.stringify(Base.Facts._resource_facts(candidate.encounter),"",true).sha256_text()==candidate.resource_signature
