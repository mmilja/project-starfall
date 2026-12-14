extends RefCounted

## X12 exact C29 five-wave prefix including both independent Flyby
## curves; append actual support/curve and rail-to-curve pressure.
const Base:=preload("res://combat/pressure/horizon_trial_library.gd")
const Source:=Base.Source
const Geo:=preload("res://combat/pressure/expert_orbital_library.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Reference:=preload("res://combat/pressure/authored_reference.gd")
const Price:=preload("res://combat/pressure/quarter_pricing.gd")
const Legality:=preload("res://combat/pressure/static_legality.gd")
const Field:=preload("res://combat/combat_field.gd")
const CurveEvent:=preload("res://combat/encounters/curve_event.gd")
const BentCurve:=preload("res://combat/encounters/gravity_curve.gd")
const Rail:=preload("res://combat/encounters/rail_pulse.gd")
const Terminal:=preload("res://combat/expert_horizon_warden.tscn")
const ID:=&"x12_expert_horizon_manifest"
const TERMINAL_ID:=&"horizon_warden"
const SUPPORT:=&"expert_flank_curve_support"
const SHIFT:=&"expert_announced_band_shift"
const VERSION:=1
const PREFIX:=106


static func _held(id:StringName,point:Vector2,duration:float,right:bool)->FlightRoute:
	return Geo._route(id,PackedVector2Array([point]),duration,right)


static func _curve(at:float,lead:float,mirror:bool,emitter:=&"")->CurveEvent:
	var event:=CurveEvent.new();event.warning_at=at;event.lead=lead;event.mirrored=mirror;event.emitter=emitter
	return event


static func _proof(encounter:CombatEncounter,right:bool)->Dictionary:
	var catalog:=Catalog.new(encounter,Field.CLASSIC)
	var results:={}
	for wave in encounter.waves:
		if wave.id not in [SUPPORT,SHIFT]:continue
		var hazards:Array[Dictionary]=[];var meaningful:Array[Vector2i]=[];var duration:=0
		for spawn in wave.spawns:
			var route:FlightRoute=catalog.routes[spawn.route_id]
			var horizon:=spawn.at_seconds+route.travel_seconds+(0.0 if route.exits_on_completion else Reference.HOLD_REFERENCE_SECONDS)
			var finish:=ceili(horizon*60);duration=maxi(duration,finish)
			meaningful.append(Vector2i(roundi(spawn.at_seconds*60),finish))
			if spawn.enemy_id==&"rook":
				var fire:=spawn.at_seconds+spawn.attack_at_seconds;var serial:=0
				while fire<horizon:
					var at:=route.position_at(fire-spawn.at_seconds);var f:=roundi(fire*60);var end:=f+135
					hazards.append({"id":StringName("%s:%d"%[spawn.id,serial]),"kind":&"projectile","span":Vector2i(f,end),"band":Vector2(at.x-14,at.x+14),"cue":f-36,"independent":true,"closure":false})
					meaningful.append(Vector2i(f-36,end));duration=maxi(duration,end);fire+=2.4;serial+=1
		for i in wave.curves.size():
			var event:=wave.curves[i]
			var curve:=BentCurve.new(event.mirrored)
			var launch:=roundi((event.warning_at+event.lead)*60)
			var start:=99999;var end:=-1;var band:=Vector2(INF,-INF)
			for tick in range(1,91):
				var a:=curve.position_at(float(tick-1)/60.0);var b:=curve.position_at(float(tick)/60.0)
				# Physical capsule near fixed Classic ship lane. Conservative
				# extra margin is independent of the drawn warning path.
				if minf(a.y,b.y)>864.0+5.0+12.0 or maxf(a.y,b.y)<864.0-5.0-12.0:continue
				start=mini(start,launch+tick-1);end=maxi(end,launch+tick)
				band.x=minf(band.x,minf(a.x,b.x)-5.0);band.y=maxf(band.y,maxf(a.x,b.x)+5.0)
			if end<=start:return {"ok":false,"reason":"Missing actual curve capsule envelope"}
			var cue:=roundi(event.warning_at*60)
			hazards.append({"id":StringName("%s:curve:%d"%[wave.id,i]),"kind":&"curve","span":Vector2i(start,end),"band":band,"cue":cue,"independent":true,"closure":false})
			meaningful.append(Vector2i(cue,launch+90));duration=maxi(duration,launch+90)
		for rail in wave.rails:
			var f:=roundi(rail.active_at()*60);var e:=roundi(rail.ends_at()*60)
			hazards.append({"id":StringName("%s:rail"%wave.id),"kind":&"rail","span":Vector2i(f,e),"band":Vector2(rail.left,rail.right),"cue":roundi(rail.warning_at*60),"independent":true,"closure":true})
			meaningful.append(Vector2i(roundi(rail.warning_at*60),e));duration=maxi(duration,e)
		var witnesses:Array[Dictionary]=[]
		for initial in [72.0,648.0]:
			var points:Array[Vector2]=[Vector2(0,initial),Vector2(15,initial)]
			if wave.id==SUPPORT:
				points.append(Vector2(65,360));points.append(Vector2(duration,360))
			else:
				var first:=504.0 if right else 216.0
				var second:=216.0 if right else 504.0
				points.append(Vector2(85,first));points.append(Vector2(160,first));points.append(Vector2(215,second));points.append(Vector2(duration,second))
			witnesses.append({"ingress":&"left" if initial==72.0 else &"right","start_band":Vector2(initial,initial),"end_band":Vector2(points.back().y,points.back().y),"points":points})
		var checked:=Legality.validate({"duration":duration,"envelopes_complete":true,"introduces":[],"carriers":0,"groups":0,"meaningful":meaningful,"hazards":hazards,"witnesses":witnesses,"ingress":[&"left",&"right"]},Vector2(72,648),400.0,12.0)
		if not checked.ok:return checked
		results[wave.id]={"duration":duration,"hazards":hazards,"witnesses":witnesses}
	return {"ok":true,"packets":results}


static func compile(seed:String)->Dictionary:
	var base:=Base.compile(seed)
	if not Base.verify(base) or base.total_q!=PREFIX or base.receipts[2].start_q!=39 or base.receipts[4].start_q!=89:return {"ok":false,"reason":"Exact C29 prefix unavailable"}
	var right:=("starfall:x12:shift:v1:"+seed).sha256_text().left(1).hex_to_int()%2==1
	var encounter:=base.encounter.duplicate(false) as CombatEncounter
	encounter.id=ID;encounter.routes=base.encounter.routes.duplicate();encounter.waves=base.encounter.waves.duplicate();encounter.waves.pop_back()
	var lens_path:=_held(&"x12_support_lens_path",Vector2(216,220),6.4,right)
	var rook_path:=_held(&"x12_flank_rook_path",Vector2(555,340),5.0,right)
	var shift_path:=_held(&"x12_shift_lens_path",Vector2(365,340),4.8,right)
	encounter.routes.append_array([lens_path,rook_path,shift_path])
	var support:=WaveDefinition.new();support.id=SUPPORT;support.clear_id=&"resolved"
	var lens:=Geo._spawn(&"x12_support_lens",&"lens",lens_path.id,0.0,0.0)
	var rook:=Geo._spawn(&"x12_flank_rook",&"rook",rook_path.id,0.7,3.1)
	support.spawns=[lens,rook]
	support.curves=[_curve(1.55,1.3,right,lens.id),_curve(3.15,1.3,not right)]
	var shift:=WaveDefinition.new();shift.id=SHIFT;shift.clear_id=&"resolved"
	var center:=Geo._spawn(&"x12_shift_lens",&"lens",shift_path.id,0.4,0.0)
	shift.spawns=[center]
	var rail:=Rail.new();rail.left=0.0 if right else 400.0;rail.right=320.0 if right else 720.0;rail.warning_at=0.25;rail.warning_seconds=1.55;rail.active_seconds=0.8;rail.escape_x=504.0 if right else 216.0
	shift.rails=[rail];shift.curves=[_curve(2.20,1.25,not right)]
	var terminal:=WaveDefinition.new();terminal.id=TERMINAL_ID;terminal.clear_id=&"resolved";terminal.terminal_encounter=Terminal
	encounter.waves.append_array([support,shift,terminal])
	var catalog:=Catalog.new(encounter,Field.CLASSIC)
	if not catalog.errors.is_empty():return {"ok":false,"reason":str(catalog.errors)}
	var legal:=_proof(encounter,right)
	if not legal.ok:return legal
	var receipts:Array[Dictionary]=[]
	for row in base.receipts.slice(0,5):receipts.append(row)
	var total:=PREFIX
	for wave in [support,shift,terminal]:
		var cost:=0
		if wave.terminal_encounter==null:
			var facts:=Reference.wave_facts(wave,catalog);var priced:=Price.price(facts.rows,facts.links)
			if not priced.ok or priced.total<1:return {"ok":false,"reason":"Source price failed"}
			cost=priced.total
		var row:={"id":"expert_horizon/%02d/%s"%[receipts.size(),wave.id],"variant":String(wave.id),"wave":wave.id,"kind":"terminal" if wave.terminal_encounter!=null else "packet","start_q":total,"end_q":total+cost,"debit_q":cost,"tags":[]}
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
