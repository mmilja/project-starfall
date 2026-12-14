extends RefCounted

## X10 actual C27 prefix retained, then named ambush/jammer and split
## approaches. Reprice source links and exact clocks, never a new global rule.
const Base:=preload("res://combat/pressure/crimson_trial_library.gd")
const Source:=Base.Source
const Geo:=preload("res://combat/pressure/expert_orbital_library.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Reference:=preload("res://combat/pressure/authored_reference.gd")
const Price:=preload("res://combat/pressure/quarter_pricing.gd")
const Legality:=preload("res://combat/pressure/static_legality.gd")
const Field:=preload("res://combat/combat_field.gd")
const Terminal:=preload("res://combat/expert_veil_marshal.tscn")
const ID:=&"x10_expert_crimson_manifest"
const TERMINAL_ID:=&"veil_marshal"
const JAM:=&"expert_jammed_reveal"
const SPLIT:=&"expert_split_approach"
const VERSION:=1
const PREFIX:=106


static func _cue(id:StringName,right:bool,first:=3.0)->AmbushEvent:
	var cue:=AmbushEvent.new();cue.spawn_id=id;cue.set("side",1 if right else 0)
	cue.reveal_start=0.5;cue.reveal_end=1.5;cue.first_attack=first
	return cue


static func _rook_route(id:StringName,right:bool)->FlightRoute:
	return Geo._route(id,PackedVector2Array([Vector2(-35,310),Vector2(220,330),Vector2(220,330),Vector2(220,330),Vector2(220,330),Vector2(-35,310)]),6.0,right)


static func _proof(encounter:CombatEncounter,right:bool)->Dictionary:
	var catalog:=Catalog.new(encounter,Field.CLASSIC)
	var results:={}
	for wave in encounter.waves:
		if wave.id not in [JAM,SPLIT]:continue
		var hazards:Array[Dictionary]=[]
		var meaningful:Array[Vector2i]=[]
		var duration:=0
		for spawn in wave.spawns:
			var route:FlightRoute=catalog.routes[spawn.route_id]
			var cue:AmbushEvent
			for event in wave.ambushes:
				if event.spawn_id==spawn.id:cue=event
			var reveal:=cue.reveal_start if cue else 0.0
			var finish:=ceili((spawn.at_seconds+reveal+route.travel_seconds)*60.0)
			duration=maxi(duration,finish)
			meaningful.append(Vector2i(roundi(spawn.at_seconds*60),finish))
			if spawn.enemy_id==&"rook":
				var fire:=cue.first_attack
				var serial:=0
				while fire<reveal+route.travel_seconds:
					var at:=route.position_at(fire-reveal)
					if at.y>=0.0:
						var f:=roundi((spawn.at_seconds+fire)*60)
						var e:=f+135
						hazards.append({"id":StringName("%s:%d"%[spawn.id,serial]),"kind":&"projectile","span":Vector2i(f,e),"band":Vector2(at.x-14,at.x+14),"cue":f-36,"independent":true,"closure":false})
						meaningful.append(Vector2i(f-36,e));duration=maxi(duration,e)
					fire+=2.4;serial+=1
			elif spawn.enemy_id==&"wraith":
				var enemy:EnemyDefinition=catalog.enemies[spawn.enemy_id]
				var start:=99999
				var end:=-1
				var band:=Vector2(INF,-INF)
				for tick in range(1,ceili(route.travel_seconds*60)+1):
					if float(tick)/60.0+reveal<cue.first_attack:continue
					var a:=route.position_at(float(tick-1)/60.0)
					var b:=route.position_at(float(tick)/60.0)
					if minf(a.y,b.y)>864.0+enemy.radius+12.0 or maxf(a.y,b.y)<864.0-enemy.radius-12.0:continue
					if maxf(a.x,b.x)<72.0-enemy.radius-12.0 or minf(a.x,b.x)>648.0+enemy.radius+12.0:continue
					var offset:=roundi((spawn.at_seconds+reveal)*60.0)
					start=mini(start,offset+tick-1);end=maxi(end,offset+tick)
					band.x=minf(band.x,minf(a.x,b.x)-enemy.radius);band.y=maxf(band.y,maxf(a.x,b.x)+enemy.radius)
				if end<=start:return {"ok":false,"reason":"No real low Wraith contact envelope"}
				hazards.append({"id":spawn.id,"kind":&"dive","span":Vector2i(start,end),"band":band,"cue":roundi(spawn.at_seconds*60),"independent":true,"closure":false})
		var witnesses:Array[Dictionary]=[]
		for initial in [72.0,648.0]:
			var points:Array[Vector2]=[Vector2(0,initial),Vector2(15,initial),Vector2(65,360),Vector2(duration,360)]
			witnesses.append({"ingress":&"left" if initial==72.0 else &"right","start_band":Vector2(initial,initial),"end_band":Vector2(360,360),"points":points})
		var proof:=Legality.validate({"duration":duration,"envelopes_complete":true,"introduces":[],"carriers":0,"groups":1 if wave.id==JAM else 0,"meaningful":meaningful,"hazards":hazards,"witnesses":witnesses,"ingress":[&"left",&"right"]},Vector2(72,648),400.0,12.0)
		if not proof.ok:return proof
		results[wave.id]={"duration":duration,"hazards":hazards,"witnesses":witnesses}
	return {"ok":true,"packets":results}


static func compile(seed:String)->Dictionary:
	var base:=Base.compile(seed)
	if not Base.verify(base) or base.total_q!=PREFIX or base.receipts[2].start_q!=51 or base.receipts[4].start_q!=90:return {"ok":false,"reason":"Exact C27 prefix unavailable"}
	var right:=("starfall:x10:reveal:v1:"+seed).sha256_text().left(1).hex_to_int()%2==1
	var encounter:=base.encounter.duplicate(false) as CombatEncounter
	encounter.id=ID;encounter.routes=base.encounter.routes.duplicate();encounter.waves=base.encounter.waves.duplicate();encounter.waves.pop_back()
	var jammer_path:=Geo._route(&"x10_jammer_path",PackedVector2Array([Vector2(-35,305),Vector2(120,305),Vector2(120,305),Vector2(120,305),Vector2(-35,305)]),7.0,right)
	var rook_path:=_rook_route(&"x10_jammed_rook_path",right)
	var first_path:=_rook_route(&"x10_split_first_path",right)
	var second_path:=_rook_route(&"x10_split_second_path",not right)
	var low_path:=Geo._route(&"x10_low_sweep_path",PackedVector2Array([Vector2(-35,850),Vector2(-35,850),Vector2(130,850),Vector2(225,850),Vector2(-35,850)]),5.0,not right)
	encounter.routes.append_array([jammer_path,rook_path,first_path,second_path,low_path])
	var jam:=WaveDefinition.new();jam.id=JAM;jam.clear_id=&"all_clear"
	var relay:=Geo._spawn(&"x10_jammer",&"relay",jammer_path.id,0.0,0.0)
	var rook:=Geo._spawn(&"x10_jammed_rook",&"rook",rook_path.id,0.6,3.0)
	relay.protected_spawn_ids=[rook.id];relay.protection_starts_at_seconds=1.2;relay.protection_seconds=4.9
	rook.jammed_intent=true;rook.jammer_source_id=relay.id
	jam.spawns=[relay,rook];jam.ambushes=[_cue(relay.id,right),_cue(rook.id,right)]
	var split:=WaveDefinition.new();split.id=SPLIT;split.clear_id=&"all_clear"
	var first:=Geo._spawn(&"x10_split_first",&"rook",first_path.id,0.0,3.0)
	var second:=Geo._spawn(&"x10_split_second",&"rook",second_path.id,2.65,3.0)
	var low:=Geo._spawn(&"x10_split_low",&"wraith",low_path.id,4.8,2.0)
	split.spawns=[first,second,low];split.ambushes=[_cue(first.id,right),_cue(second.id,not right),_cue(low.id,not right,2.0)]
	var terminal:=WaveDefinition.new();terminal.id=TERMINAL_ID;terminal.clear_id=&"all_clear";terminal.terminal_encounter=Terminal
	encounter.waves.append_array([jam,split,terminal])
	var catalog:=Catalog.new(encounter,Field.CLASSIC)
	if not catalog.errors.is_empty():return {"ok":false,"reason":str(catalog.errors)}
	var legal:=_proof(encounter,right)
	if not legal.ok:return legal
	var receipts:Array[Dictionary]=[]
	for row in base.receipts.slice(0,5):receipts.append(row)
	var total:=PREFIX
	for wave in [jam,split,terminal]:
		var cost:=0
		if wave.terminal_encounter==null:
			var facts:=Reference.wave_facts(wave,catalog);var priced:=Price.price(facts.rows,facts.links)
			if not priced.ok or priced.total<1:return {"ok":false,"reason":"Source price failed"}
			cost=priced.total
		var row:={"id":"expert_crimson/%02d/%s"%[receipts.size(),wave.id],"variant":String(wave.id),"wave":wave.id,"kind":"terminal" if wave.terminal_encounter!=null else "packet","start_q":total,"end_q":total+cost,"debit_q":cost,"tags":[]}
		row.tags.make_read_only();row.make_read_only();receipts.append(row);total+=cost
	receipts.make_read_only()
	var manifest:={"ok":true,"version":VERSION,"seed":seed,"choice":"right_first" if right else "left_first","base":base,"encounter":encounter,"receipts":receipts,"total_q":total,"legality":legal,"resource_signature":JSON.stringify(Base.Facts._resource_facts(encounter),"",true).sha256_text()}
	manifest.make_read_only()
	return manifest


static func verify(candidate:Dictionary)->bool:
	if candidate.get("base") is Dictionary and candidate.base.has("pacing_version"):return false
	if candidate.get("total_q") is not int or candidate.get("choice") is not String or candidate.get("legality") is not Dictionary or candidate.get("resource_signature") is not String or candidate.get("base") is not Dictionary:return false
	if not candidate.is_read_only() or not candidate.get("ok",false) or candidate.get("version")!=VERSION or candidate.get("seed") is not String or candidate.get("encounter") is not CombatEncounter or candidate.get("receipts") is not Array or not candidate.receipts.is_read_only() or not Base.verify(candidate.get("base",{})):return false
	for row in candidate.receipts:
		if row is not Dictionary or not row.is_read_only():return false
	var expected:=compile(candidate.seed)
	return expected.ok and candidate.total_q==expected.total_q and candidate.choice==expected.choice and candidate.receipts==expected.receipts and candidate.base.receipts==expected.base.receipts and candidate.legality==expected.legality and candidate.resource_signature==expected.resource_signature and JSON.stringify(Base.Facts._resource_facts(candidate.encounter),"",true).sha256_text()==candidate.resource_signature
