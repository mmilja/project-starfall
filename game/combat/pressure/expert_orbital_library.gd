extends RefCounted

## X08 independently authored expansion. Exact Normal resources and
## X/Y prices remain unchanged; each new packet is priced from its actual
## source rows and separately checked for legal escape geometry.
const Normal := preload("res://combat/pressure/orbital_trial_library.gd")
const Source := Normal.Source
const Reference := preload("res://combat/pressure/authored_reference.gd")
const Binding := preload("res://combat/pressure/manifest_encounter.gd")
const Catalog := preload("res://combat/encounters/encounter_catalog.gd")
const Price := preload("res://combat/pressure/quarter_pricing.gd")
const Legality := preload("res://combat/pressure/static_legality.gd")
const Field := preload("res://combat/combat_field.gd")
const Rail := preload("res://combat/encounters/rail_pulse.gd")
const Terminal := preload("res://combat/expert_orbital_command.tscn")
const ID := &"x08_expert_orbital_manifest"
const TERMINAL_ID := &"dual_flank_command"
const VERSION := 1
const X := Normal.X
const Y := Normal.Y
const SUPPORT := &"expert_flank_support"
const CROSSING := &"expert_commit_escape"
const LAST_ORDINARY_WAVE := 10


static func _mirror(x:float,right:bool)->float:return 720.0-x if right else x


static func _route(id:StringName,points:PackedVector2Array,duration:float,right:bool)->FlightRoute:
	var route:=FlightRoute.new();route.id=id
	var actual:=PackedVector2Array()
	for point in points:actual.append(Vector2(_mirror(point.x,right),point.y))
	route.points=actual;route.travel_seconds=duration;route.exits_on_completion=true
	return route


static func _spawn(id:StringName,enemy:StringName,route:StringName,at:float,attack:float)->SpawnEvent:
	var spawn:=SpawnEvent.new();spawn.id=id;spawn.enemy_id=enemy;spawn.route_id=route;spawn.at_seconds=at;spawn.attack_at_seconds=attack
	return spawn


static func _authored(seed:String)->Dictionary:
	var base:=Normal.compile(seed)
	if not base.ok:return base
	var right:=("starfall:x08:flank:v1:"+seed).sha256_text().left(1).hex_to_int()%2==1
	var encounter:=base.encounter.duplicate(false) as CombatEncounter
	encounter.id=ID;encounter.routes=base.encounter.routes.duplicate();encounter.waves=base.encounter.waves.duplicate()
	encounter.waves.pop_back()
	var escort_route:=_route(&"x08_support_rook_path",PackedVector2Array([Vector2(245,-45),Vector2(245,350),Vector2(245,350),Vector2(245,350),Vector2(245,-45)]),7.2,right)
	var support_route:=_route(&"x08_relief_path",PackedVector2Array([Vector2(320,-45),Vector2(320,315),Vector2(320,315),Vector2(320,315),Vector2(320,-45)]),7.0,right)
	var later_route:=_route(&"x08_escape_rook_path",PackedVector2Array([Vector2(550,-45),Vector2(550,345),Vector2(550,345),Vector2(550,-45)]),5.0,right)
	encounter.routes.append_array([escort_route,support_route,later_route])
	var support:=WaveDefinition.new();support.id=SUPPORT;support.clear_id=&"scouts_resolved"
	var relay:=_spawn(&"x08_flank_relay",&"relay",support_route.id,0.1,0.0)
	relay.protected_spawn_ids=[&"x08_flank_rook"]
	relay.protection_starts_at_seconds=1.4;relay.protection_seconds=4.5
	var rook:=_spawn(&"x08_flank_rook",&"rook",escort_route.id,0.2,3.0)
	var sweep:=_spawn(&"x08_flank_sweep",&"wraith",&"right_sweep" if right else &"left_sweep",1.3,0.0)
	support.spawns=[relay,rook,sweep]
	var crossing:=WaveDefinition.new();crossing.id=CROSSING;crossing.clear_id=&"scouts_resolved"
	var rail:=Rail.new();rail.left=290.0 if right else 0.0;rail.right=720.0 if right else 430.0;rail.warning_at=0.25;rail.warning_seconds=1.60;rail.active_seconds=0.85;rail.escape_x=_mirror(600.0,right)
	crossing.rails=[rail]
	var opposite:=_spawn(&"x08_cross_sweep",&"wraith",&"left_sweep" if right else &"right_sweep",3.0,0.0)
	var rear:=_spawn(&"x08_cross_rook",&"rook",later_route.id,3.2,2.1)
	crossing.spawns=[opposite,rear]
	var terminal:=WaveDefinition.new();terminal.id=TERMINAL_ID;terminal.clear_id=&"scouts_resolved";terminal.terminal_encounter=Terminal
	encounter.waves.append_array([support,crossing,terminal])
	return {"ok":true,"encounter":encounter,"right":right,"normal_choice":base.choice}


static func _reference(encounter:CombatEncounter)->Dictionary:
	var catalog:=Catalog.new(encounter,Field.CLASSIC)
	if not catalog.errors.is_empty():return {"ok":false,"reason":str(catalog.errors)}
	var reference:=Reference.expected_reference(&"orbital_defense").duplicate(true)
	reference.terminal=TERMINAL_ID
	var total:=0
	var waves:Dictionary={}
	for wave in encounter.waves:
		if wave.terminal_encounter!=null:break
		if wave.id==reference.x_id and total!=X or wave.id==reference.y_id and total!=Y:return {"ok":false,"reason":"Normal gates changed"}
		var facts:=Reference.wave_facts(wave,catalog)
		var priced:=Price.price(facts.rows,facts.links)
		if not priced.ok:return priced
		if reference.waves.has(wave.id) and priced!=reference.waves[wave.id]:return {"ok":false,"reason":"Normal fixed packet changed"}
		waves[wave.id]=priced;total+=priced.total
	reference.waves=waves;reference.total=total
	return reference


## Source-derived Wraith contact envelope from its exact path across the
## horizontal player line. Rook lane is constant x; reserve its finite
## repeated attack window and bolt travel/exit. Static proof is only a
## conservative ingress/egress witness, not a balance certificate.
static func _sweep_envelope(spawn:SpawnEvent,catalog:Catalog)->Dictionary:
	var route:FlightRoute=catalog.routes[spawn.route_id]
	var enemy:EnemyDefinition=catalog.enemies[spawn.enemy_id]
	var start:=99999
	var finish:=-1
	var band:=Vector2(INF,-INF)
	for tick in range(1,ceili(route.travel_seconds*60.0)+1):
		var a:=route.position_at(float(tick-1)/60.0)
		var b:=route.position_at(float(tick)/60.0)
		if minf(a.y,b.y)<=864.0+enemy.radius+12.0 and maxf(a.y,b.y)>=864.0-enemy.radius-12.0:
			# Outside-field segments need not reserve in-field channels
			# until the actual actor can approach a reachable ship.
			if maxf(a.x,b.x)<72.0-enemy.radius-12.0 or minf(a.x,b.x)>648.0+enemy.radius+12.0:continue
			start=mini(start,roundi(spawn.at_seconds*60)+tick-1)
			finish=maxi(finish,roundi(spawn.at_seconds*60)+tick)
			band.x=minf(band.x,minf(a.x,b.x)-enemy.radius);band.y=maxf(band.y,maxf(a.x,b.x)+enemy.radius)
	if finish<0:return {}
	return {"id":spawn.id,"kind":&"dive","span":Vector2i(start,finish),"band":band,"cue":roundi(spawn.at_seconds*60),"independent":true,"closure":false}


static func _legality(encounter:CombatEncounter,right:bool)->Dictionary:
	var catalog:=Catalog.new(encounter,Field.CLASSIC)
	var rows:={}
	for wave in encounter.waves:
		if wave.id not in [SUPPORT,CROSSING]:continue
		var hazards:Array[Dictionary]=[]
		var meaningful:Array[Vector2i]=[]
		var duration:=0
		for spawn in wave.spawns:
			var route:FlightRoute=catalog.routes[spawn.route_id]
			var finish:=ceili((spawn.at_seconds+route.travel_seconds)*60.0)
			duration=maxi(duration,finish+120)
			meaningful.append(Vector2i(roundi(spawn.at_seconds*60),finish))
			if spawn.enemy_id==&"wraith":
				var sweep:=_sweep_envelope(spawn,catalog)
				if sweep.is_empty():return {"ok":false,"reason":"Missing actual Wraith envelope"}
				hazards.append(sweep)
			elif spawn.enemy_id==&"rook":
				var x:=route.points[0].x
				var fire:=spawn.at_seconds+spawn.attack_at_seconds
				var shot_index:=0
				while fire<spawn.at_seconds+route.travel_seconds:
					var f:=roundi(fire*60.0)
					var last:=f+135 # conservative flight from y0 through player line + margin
					hazards.append({"id":StringName("%s:%d"%[spawn.id,shot_index]),"kind":&"projectile","span":Vector2i(f,last),"band":Vector2(x-14,x+14),"cue":f-36,"independent":true,"closure":false})
					duration=maxi(duration,last);meaningful.append(Vector2i(f-36,last))
					fire+=2.4;shot_index+=1
		for rail in wave.rails:
			var f:=roundi(rail.active_at()*60);var e:=roundi(rail.ends_at()*60)
			hazards.append({"id":&"x08_commit_rail","kind":&"rail","span":Vector2i(f,e),"band":Vector2(rail.left,rail.right),"cue":roundi(rail.warning_at*60),"independent":true,"closure":true})
			meaningful.append(Vector2i(roundi(rail.warning_at*60),e))
		var witnesses:Array[Dictionary]=[]
		for initial in [72.0,648.0]:
			var first:=_mirror(600.0,right)
			var points:Array[Vector2]=[Vector2(0,initial),Vector2(15,initial),Vector2(110,first)]
			if wave.id==CROSSING:
				# Stay in announced safe gap until rail expires, then
				# cross before the opposite low Wraith reaches ship line.
				points.append(Vector2(163,first))
				points.append(Vector2(245,_mirror(120.0,right)))
			points.append(Vector2(duration,points.back().y))
			witnesses.append({"ingress":&"left" if initial==72.0 else &"right","start_band":Vector2(initial,initial),"end_band":Vector2(points.back().y,points.back().y),"points":points})
		var proof:=Legality.validate({"duration":duration,"envelopes_complete":true,"introduces":[],"carriers":0,"groups":1 if wave.id==SUPPORT else 0,"meaningful":meaningful,"hazards":hazards,"witnesses":witnesses,"ingress":[&"left",&"right"]},Vector2(72,648),400.0,12.0)
		if not proof.ok:return proof
		rows[wave.id]={"duration":duration,"hazards":hazards,"meaningful":meaningful,"witnesses":witnesses}
	return {"ok":true,"packets":rows}


static func compile(seed:String)->Dictionary:
	var authored:=_authored(seed)
	if not authored.ok:return authored
	var encounter:CombatEncounter=authored.encounter
	var reference:=_reference(encounter)
	if not reference.ok:return reference
	var legal:=_legality(encounter,authored.right)
	if not legal.ok:return legal
	var checked:=Binding.authored_control(encounter,reference)
	if not checked.ok:return checked
	var receipts:Array[Dictionary]=[]
	for i in checked.receipts.size():
		var row:Dictionary=checked.receipts[i].duplicate()
		if row.variant!=String(encounter.waves[i].id):return {"ok":false,"reason":"Canonical packet mismatch"}
		row.wave=encounter.waves[i].id;row.make_read_only();receipts.append(row)
	receipts.make_read_only()
	var result:={"ok":true,"version":VERSION,"seed":seed,"choice":"right_first" if authored.right else "left_first","normal_choice":authored.normal_choice,"encounter":encounter,"receipts":receipts,"total_q":reference.total,"legality":legal}
	result.make_read_only()
	return result


static func _same(a:Variant,b:Variant)->bool:
	if typeof(a)!=typeof(b):return false
	if a==b:return true
	if a is Resource and b is Resource:
		if a.get_script()!=b.get_script() or a.get_script()==null:return false
		for property in b.get_property_list():
			if (int(property.usage)&PROPERTY_USAGE_SCRIPT_VARIABLE)!=0 and not _same(a.get(property.name),b.get(property.name)):return false
		return true
	if a is Array and b is Array:
		if a.size()!=b.size():return false
		for i in a.size():
			if not _same(a[i],b[i]):return false
		return true
	return false


static func verify(candidate:Dictionary)->bool:
	if candidate.get("total_q") is not int or candidate.get("choice") is not String or candidate.get("normal_choice") is not String or candidate.get("legality") is not Dictionary:return false
	if not candidate.is_read_only() or not candidate.get("ok",false) or candidate.get("version")!=VERSION or candidate.get("seed") is not String or candidate.get("encounter") is not CombatEncounter or candidate.get("receipts") is not Array or not candidate.receipts.is_read_only():return false
	for row in candidate.receipts:
		if row is not Dictionary or not row.is_read_only():return false
	var expected:=compile(candidate.seed)
	return expected.ok and candidate.total_q==expected.total_q and candidate.choice==expected.choice and candidate.normal_choice==expected.normal_choice and candidate.receipts==expected.receipts and candidate.legality==expected.legality and _same(candidate.encounter,expected.encounter)
