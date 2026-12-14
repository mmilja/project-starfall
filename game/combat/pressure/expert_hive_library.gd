extends RefCounted

## X11 exact C28 five-packet prefix; source-priced withdrawal and
## staggered brood packets with independent required combat carrier.
const Base:=preload("res://combat/pressure/hive_trial_library.gd")
const Source:=Base.Source
const Geo:=preload("res://combat/pressure/expert_orbital_library.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Reference:=preload("res://combat/pressure/authored_reference.gd")
const Price:=preload("res://combat/pressure/quarter_pricing.gd")
const Legality:=preload("res://combat/pressure/static_legality.gd")
const Field:=preload("res://combat/combat_field.gd")
const Terminal:=preload("res://combat/expert_hive_sovereign.tscn")
const ID:=&"x11_expert_hive_manifest"
const TERMINAL_ID:=&"hive_sovereign"
const WITHDRAW:=&"expert_coordinator_withdrawal"
const STAGGER:=&"expert_staggered_brood"
const VERSION:=1
const PREFIX:=235


static func _fixed(id:StringName,at:Vector2,right:bool)->FlightRoute:
	var path:=Geo._route(id,PackedVector2Array([at]),0.0,right)
	path.exits_on_completion=false
	return path


static func _held(id:StringName,points:PackedVector2Array,duration:float,right:bool)->FlightRoute:
	var path:=Geo._route(id,points,duration,right)
	path.exits_on_completion=false
	return path


static func _add_bolt(hazards:Array[Dictionary],meaningful:Array[Vector2i],id:StringName,fire:float,cue:float,x:float,width:float)->int:
	var f:=roundi(fire*60);var end:=f+135
	hazards.append({"id":id,"kind":&"projectile","span":Vector2i(f,end),"band":Vector2(x-width,x+width),"cue":roundi(cue*60),"independent":true,"closure":false})
	meaningful.append(Vector2i(roundi(cue*60),end))
	return end


static func _proof(encounter:CombatEncounter)->Dictionary:
	var catalog:=Catalog.new(encounter,Field.CLASSIC)
	var results:={}
	for wave in encounter.waves:
		if wave.id not in [WITHDRAW,STAGGER]:continue
		var hazards:Array[Dictionary]=[];var meaningful:Array[Vector2i]=[];var duration:=0;var actors:={}
		for spawn in wave.spawns:
			actors[spawn.id]=spawn
			var route:FlightRoute=catalog.routes[spawn.route_id]
			var horizon:=spawn.at_seconds+route.travel_seconds+(0.0 if route.exits_on_completion else Reference.HOLD_REFERENCE_SECONDS)
			var finish:=ceili(horizon*60)
			duration=maxi(duration,finish)
			meaningful.append(Vector2i(roundi(spawn.at_seconds*60),finish))
			if spawn.enemy_id==&"rook":
				var fire:=spawn.at_seconds+spawn.attack_at_seconds;var serial:=0
				while fire<horizon:
					var at:=route.position_at(fire-spawn.at_seconds)
					duration=maxi(duration,_add_bolt(hazards,meaningful,StringName("%s:%d"%[spawn.id,serial]),fire,fire-0.6,at.x,14.0))
					fire+=2.4;serial+=1
			elif spawn.enemy_id==&"needle":
				var enemy:EnemyDefinition=catalog.enemies[spawn.enemy_id]
				var start:=99999;var end:=-1;var band:=Vector2(INF,-INF)
				for tick in range(1,ceili(route.travel_seconds*60)+1):
					var seconds:=float(tick)/60.0
					if seconds<spawn.attack_at_seconds or seconds>spawn.attack_at_seconds+spawn.dive_seconds:continue
					var a:=route.position_at(seconds-1.0/60.0);var b:=route.position_at(seconds)
					if minf(a.y,b.y)>864.0+enemy.radius+12.0 or maxf(a.y,b.y)<864.0-enemy.radius-12.0:continue
					var offset:=roundi(spawn.at_seconds*60)
					start=mini(start,offset+tick-1);end=maxi(end,offset+tick)
					band.x=minf(band.x,minf(a.x,b.x)-enemy.radius);band.y=maxf(band.y,maxf(a.x,b.x)+enemy.radius)
				if end<=start:return {"ok":false,"reason":"Missing actual Needle swept player envelope"}
				hazards.append({"id":spawn.id,"kind":&"dive","span":Vector2i(start,end),"band":band,"cue":roundi((spawn.at_seconds+spawn.attack_at_seconds-0.85)*60),"independent":true,"closure":false})
		for group in wave.groups:
			var coordinator:SpawnEvent=actors[group.coordinator]
			var coord_route:FlightRoute=catalog.routes[coordinator.route_id]
			var horizon:=coordinator.at_seconds+coord_route.travel_seconds+Reference.HOLD_REFERENCE_SECONDS
			var cue:=group.first_cue;var serial:=0
			while cue+group.lead<horizon:
				for id in group.escorts:
					var escort:SpawnEvent=actors[id];var route:FlightRoute=catalog.routes[escort.route_id]
					var fire:=cue+group.lead
					if fire<horizon:
						var origin:=route.position_at(fire-escort.at_seconds)
						duration=maxi(duration,_add_bolt(hazards,meaningful,StringName("%s:%d"%[id,serial]),fire,cue,origin.x,5.0))
					cue+=group.lead;serial+=1
				cue+=group.rest
		var witnesses:Array[Dictionary]=[]
		for initial in [72.0,648.0]:
			var points:Array[Vector2]=[Vector2(0,initial),Vector2(15,initial),Vector2(65,360),Vector2(duration,360)]
			witnesses.append({"ingress":&"left" if initial==72.0 else &"right","start_band":Vector2(initial,initial),"end_band":Vector2(360,360),"points":points})
		var checked:=Legality.validate({"duration":duration,"envelopes_complete":true,"introduces":[],"carriers":1 if wave.id==WITHDRAW else 0,"groups":1,"meaningful":meaningful,"hazards":hazards,"witnesses":witnesses,"ingress":[&"left",&"right"]},Vector2(72,648),400.0,12.0)
		if not checked.ok:return checked
		results[wave.id]={"duration":duration,"hazards":hazards,"witnesses":witnesses}
	return {"ok":true,"packets":results}


static func compile(seed:String)->Dictionary:
	var base:=Base.compile(seed)
	if not Base.verify(base) or base.total_q!=PREFIX or base.receipts[2].start_q!=89 or base.receipts[4].start_q!=170:return {"ok":false,"reason":"Exact C28 prefix unavailable"}
	var right:=("starfall:x11:brood:v1:"+seed).sha256_text().left(1).hex_to_int()%2==1
	var encounter:=base.encounter.duplicate(false) as CombatEncounter
	encounter.id=ID;encounter.routes=base.encounter.routes.duplicate();encounter.waves=base.encounter.waves.duplicate();encounter.clear_conditions=base.encounter.clear_conditions.duplicate();encounter.waves.pop_back()
	var signal_path:=_held(&"x11_signal_path",PackedVector2Array([Vector2(425,-90),Vector2(425,-90),Vector2(425,425),Vector2(425,425)]),3.0,right)
	var e1:=_fixed(&"x11_left_path",Vector2(180,505),right)
	var e2:=_fixed(&"x11_right_path",Vector2(540,510),right)
	var carrier_path:=_held(&"x11_required_path",PackedVector2Array([Vector2(295,-90),Vector2(295,-90),Vector2(295,400),Vector2(295,400)]),3.8,right)
	var stagger_signal:=_held(&"x11_stagger_signal_path",PackedVector2Array([Vector2(465,-90),Vector2(465,-90),Vector2(465,435),Vector2(465,435)]),3.0,right)
	var first_path:=_held(&"x11_stagger_first_path",PackedVector2Array([Vector2(40,330),Vector2(210,490),Vector2(210,490)]),1.0,right)
	var second_path:=_held(&"x11_stagger_second_path",PackedVector2Array([Vector2(680,330),Vector2(510,490),Vector2(510,490)]),1.0,right)
	var dive:=Geo._route(&"x11_low_brood_path",PackedVector2Array([Vector2(130,530),Vector2(130,530),Vector2(150,850),Vector2(150,850),Vector2(130,-45)]),4.8,right)
	encounter.routes.append_array([signal_path,e1,e2,carrier_path,stagger_signal,first_path,second_path,dive])
	var clear:=WaveClear.new();clear.id=&"x11_required_brood_clear";clear.required_carriers=[&"x11_required_brood"]
	encounter.clear_conditions.append(clear)
	var withdraw:=WaveDefinition.new();withdraw.id=WITHDRAW;withdraw.clear_id=clear.id
	var signal_actor:=Geo._spawn(&"x11_withdraw_signal",&"signal",signal_path.id,0.0,0.0)
	var left:=Geo._spawn(&"x11_withdraw_left",&"escort",e1.id,0.0,0.0)
	var right_escort:=Geo._spawn(&"x11_withdraw_right",&"escort",e2.id,0.0,0.0)
	var carrier:=Geo._spawn(&"x11_required_brood",&"rook",carrier_path.id,0.0,3.0)
	var order:=ConductorGroup.new();order.coordinator=signal_actor.id;order.escorts=[left.id,right_escort.id]
	order.first_cue=1.3;order.lead=1.1;order.rest=2.4;order.withdraw_on_coordinator_loss=[left.id,right_escort.id]
	withdraw.spawns=[signal_actor,left,right_escort,carrier];withdraw.groups=[order]
	var stagger:=WaveDefinition.new();stagger.id=STAGGER;stagger.clear_id=&"clear"
	var sig2:=Geo._spawn(&"x11_stagger_signal",&"signal",stagger_signal.id,0.0,0.0)
	var first:=Geo._spawn(&"x11_stagger_first",&"escort",first_path.id,0.0,0.0)
	var second:=Geo._spawn(&"x11_stagger_second",&"escort",second_path.id,1.0,0.0)
	var needle:=Geo._spawn(&"x11_stagger_dive",&"needle",dive.id,2.2,1.4);needle.dive_seconds=3.1
	var order2:=ConductorGroup.new();order2.coordinator=sig2.id;order2.escorts=[first.id,second.id]
	order2.first_cue=1.35;order2.lead=1.1;order2.rest=2.5;order2.withdraw_on_coordinator_loss=[first.id,second.id]
	stagger.spawns=[sig2,first,second,needle];stagger.groups=[order2]
	var terminal:=WaveDefinition.new();terminal.id=TERMINAL_ID;terminal.clear_id=&"clear";terminal.terminal_encounter=Terminal
	encounter.waves.append_array([withdraw,stagger,terminal])
	var catalog:=Catalog.new(encounter,Field.CLASSIC)
	if not catalog.errors.is_empty():return {"ok":false,"reason":str(catalog.errors)}
	var legal:=_proof(encounter)
	if not legal.ok:return legal
	var receipts:Array[Dictionary]=[]
	for row in base.receipts.slice(0,5):receipts.append(row)
	var total:=PREFIX
	for wave in [withdraw,stagger,terminal]:
		var cost:=0
		if wave.terminal_encounter==null:
			var facts:=Reference.wave_facts(wave,catalog);var priced:=Price.price(facts.rows,facts.links)
			if not priced.ok or priced.total<1:return {"ok":false,"reason":"Source price failed"}
			cost=priced.total
		var row:={"id":"expert_hive/%02d/%s"%[receipts.size(),wave.id],"variant":String(wave.id),"wave":wave.id,"kind":"terminal" if wave.terminal_encounter!=null else "packet","start_q":total,"end_q":total+cost,"debit_q":cost,"tags":[]}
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
