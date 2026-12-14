extends RefCounted

## X09 exact C26 combined prefix, independent extra conveyor and forge
## packets, new terminal. No changes to the Normal source or gate costs.
const Base:=preload("res://combat/pressure/dead_colony_trial_library.gd")
const Source:=Base.Binding.COLONY
const Geometry:=preload("res://combat/pressure/expert_orbital_library.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Reference:=preload("res://combat/pressure/authored_reference.gd")
const Price:=preload("res://combat/pressure/quarter_pricing.gd")
const Legality:=preload("res://combat/pressure/static_legality.gd")
const Field:=preload("res://combat/combat_field.gd")
const Rail:=preload("res://combat/encounters/rail_pulse.gd")
const Terminal:=preload("res://combat/expert_foundry_overseer.tscn")
const ID:=&"x09_expert_colony_manifest"
const TERMINAL_ID:=&"foundry_overseer"
const CONVEYOR:=&"expert_conveyor_priority"
const FORGE:=&"expert_forge_crossing"
const VERSION:=1
const X:=98
const Y:=156
const PREFIX:=266


static func _mirror(x:float,right:bool)->float:return 720.0-x if right else x


static func _proof(encounter:CombatEncounter,right:bool)->Dictionary:
	var catalog:=Catalog.new(encounter,Field.CLASSIC)
	var results:={}
	for wave in encounter.waves:
		if wave.id not in [CONVEYOR,FORGE]:continue
		var hazards:Array[Dictionary]=[]
		var meaningful:Array[Vector2i]=[]
		var duration:=0
		for spawn in wave.spawns:
			var route:FlightRoute=catalog.routes[spawn.route_id]
			var horizon:=spawn.at_seconds+route.travel_seconds+(0.0 if route.exits_on_completion else Reference.HOLD_REFERENCE_SECONDS)
			var finish:=ceili(horizon*60)
			duration=maxi(duration,finish+135)
			meaningful.append(Vector2i(roundi(spawn.at_seconds*60),finish))
			if spawn.enemy_id==&"wraith":
				var sweep:=Geometry._sweep_envelope(spawn,catalog)
				if sweep.is_empty():return {"ok":false,"reason":"Missing source Wraith envelope"}
				hazards.append(sweep)
			elif spawn.enemy_id==&"rook":
				var x:=route.points[0].x
				var fire:=spawn.at_seconds+spawn.attack_at_seconds
				var serial:=0
				while fire<horizon:
					var f:=roundi(fire*60);var end:=f+135
					hazards.append({"id":StringName("%s:%d"%[spawn.id,serial]),"kind":&"projectile","span":Vector2i(f,end),"band":Vector2(x-14,x+14),"cue":f-36,"independent":true,"closure":false})
					meaningful.append(Vector2i(f-36,end));duration=maxi(duration,end)
					fire+=2.4;serial+=1
		for rail in wave.rails:
			var f:=roundi(rail.active_at()*60);var e:=roundi(rail.ends_at()*60)
			hazards.append({"id":StringName("%s:rail"%wave.id),"kind":&"rail","span":Vector2i(f,e),"band":Vector2(rail.left,rail.right),"cue":roundi(rail.warning_at*60),"independent":true,"closure":true})
			meaningful.append(Vector2i(roundi(rail.warning_at*60),e));duration=maxi(duration,e)
		var witnesses:Array[Dictionary]=[]
		for initial in [72.0,648.0]:
			var goal:=_mirror(600.0,right) if wave.id==CONVEYOR else _mirror(120.0,right)
			var points:Array[Vector2]=[Vector2(0,initial),Vector2(15,initial),Vector2(110,goal)]
			if wave.id==FORGE:
				points.append(Vector2(160,goal));points.append(Vector2(242,_mirror(600.0,right)))
				points.append(Vector2(325,points.back().y));points.append(Vector2(415,goal))
			points.append(Vector2(duration,points.back().y))
			witnesses.append({"ingress":&"left" if initial==72.0 else &"right","start_band":Vector2(initial,initial),"end_band":Vector2(points.back().y,points.back().y),"points":points})
		var proof:=Legality.validate({"duration":duration,"envelopes_complete":true,"introduces":[],"carriers":1 if wave.id==CONVEYOR else 0,"groups":1 if wave.id==CONVEYOR else 0,"meaningful":meaningful,"hazards":hazards,"witnesses":witnesses,"ingress":[&"left",&"right"]},Vector2(72,648),400.0,12.0)
		if not proof.ok:return proof
		results[wave.id]={"duration":duration,"hazards":hazards,"witnesses":witnesses}
	return {"ok":true,"packets":results}


static func compile(seed:String)->Dictionary:
	var base:=Base.compile_live(seed,"combined")
	if not Base.verify_live(base) or base.total_q!=PREFIX or base.receipts[2].start_q!=X or base.receipts[4].start_q!=Y:return {"ok":false,"reason":"Exact C26 combined prefix unavailable"}
	var right:=("starfall:x09:forge:v1:"+seed).sha256_text().left(1).hex_to_int()%2==1
	var encounter:=base.encounter.duplicate(false) as CombatEncounter
	encounter.id=ID;encounter.routes=base.encounter.routes.duplicate();encounter.waves=base.encounter.waves.duplicate();encounter.clear_conditions=base.encounter.clear_conditions.duplicate()
	encounter.waves.pop_back()
	var cargo_path:=Geometry._route(&"x09_cargo_hold",PackedVector2Array([Vector2(490,-45),Vector2(490,340)]),2.0,right)
	cargo_path.exits_on_completion=false
	var support_path:=Geometry._route(&"x09_cargo_support",PackedVector2Array([Vector2(310,-45),Vector2(310,320),Vector2(310,320),Vector2(310,-45)]),6.0,right)
	encounter.routes.append_array([cargo_path,support_path])
	var clear:=WaveClear.new();clear.id=&"x09_cargo_resolved";clear.required_carriers=[&"x09_forge_carrier"]
	var open_clear:=WaveClear.new();open_clear.id=&"x09_forge_resolved"
	encounter.clear_conditions.append_array([clear,open_clear])
	var conveyor:=WaveDefinition.new();conveyor.id=CONVEYOR;conveyor.clear_id=clear.id
	var carrier:=Geometry._spawn(&"x09_forge_carrier",&"rook",cargo_path.id,0.2,3.0)
	var relay:=Geometry._spawn(&"x09_forge_support",&"relay",support_path.id,0.1,0.0)
	relay.protected_spawn_ids=[carrier.id];relay.protection_starts_at_seconds=0.9;relay.protection_seconds=4.2
	conveyor.spawns=[carrier,relay]
	var belt:=Rail.new();belt.left=500.0 if right else 0.0;belt.right=720.0 if right else 220.0;belt.warning_at=0.6;belt.warning_seconds=1.65;belt.active_seconds=0.8;belt.escape_x=_mirror(600.0,right)
	conveyor.rails=[belt]
	var forge:=WaveDefinition.new();forge.id=FORGE;forge.clear_id=open_clear.id
	var rail:=Rail.new();rail.left=0.0 if right else 300.0;rail.right=420.0 if right else 720.0;rail.warning_at=0.25;rail.warning_seconds=1.60;rail.active_seconds=0.80;rail.escape_x=_mirror(120.0,right)
	forge.rails=[rail]
	var first:=Geometry._spawn(&"x09_forge_sweep_near",&"wraith",&"right_sweep" if right else &"left_sweep",3.0,0.0)
	var second:=Geometry._spawn(&"x09_forge_sweep_far",&"wraith",&"left_sweep" if right else &"right_sweep",6.4,0.0)
	forge.spawns=[first,second]
	var terminal:=WaveDefinition.new();terminal.id=TERMINAL_ID;terminal.clear_id=open_clear.id;terminal.terminal_encounter=Terminal
	encounter.waves.append_array([conveyor,forge,terminal])
	var catalog:=Catalog.new(encounter,Field.CLASSIC)
	if not catalog.errors.is_empty():return {"ok":false,"reason":str(catalog.errors)}
	var legal:=_proof(encounter,right)
	if not legal.ok:return legal
	var receipts:Array[Dictionary]=[]
	for row in base.receipts.slice(0,6):receipts.append(row)
	var total:=PREFIX
	for wave in [conveyor,forge,terminal]:
		var cost:=0
		if wave.terminal_encounter==null:
			var facts:=Reference.wave_facts(wave,catalog)
			var priced:=Price.price(facts.rows,facts.links)
			if not priced.ok or priced.total<1:return {"ok":false,"reason":"Source price failed"}
			cost=priced.total
		var row:={"id":"expert_colony/%02d/%s"%[receipts.size(),wave.id],"variant":String(wave.id),"wave":wave.id,"kind":"terminal" if wave.terminal_encounter!=null else "packet","start_q":total,"end_q":total+cost,"debit_q":cost,"tags":[]}
		row.tags.make_read_only();row.make_read_only()
		receipts.append(row);total+=cost
	receipts.make_read_only()
	var manifest:={"ok":true,"version":VERSION,"seed":seed,"choice":"right_first" if right else "left_first","base":base,"encounter":encounter,"receipts":receipts,"total_q":total,"legality":legal,"resource_signature":JSON.stringify(Base._resource_facts(encounter),"",true).sha256_text()}
	manifest.make_read_only()
	return manifest


static func verify(candidate:Dictionary)->bool:
	if candidate.get("base") is Dictionary and candidate.base.has("pacing_version"):return false
	if candidate.get("total_q") is not int or candidate.get("choice") is not String or candidate.get("legality") is not Dictionary or candidate.get("resource_signature") is not String or candidate.get("base") is not Dictionary:return false
	if not candidate.is_read_only() or not candidate.get("ok",false) or candidate.get("version")!=VERSION or candidate.get("seed") is not String or candidate.get("encounter") is not CombatEncounter or candidate.get("receipts") is not Array or not candidate.receipts.is_read_only() or not Base.verify_live(candidate.get("base",{})):return false
	for row in candidate.receipts:
		if row is not Dictionary or not row.is_read_only():return false
	var expected:=compile(candidate.seed)
	return expected.ok and candidate.total_q==expected.total_q and candidate.choice==expected.choice and candidate.receipts==expected.receipts and candidate.base.receipts==expected.base.receipts and candidate.legality==expected.legality and candidate.resource_signature==expected.resource_signature and JSON.stringify(Base._resource_facts(candidate.encounter),"",true).sha256_text()==candidate.resource_signature
