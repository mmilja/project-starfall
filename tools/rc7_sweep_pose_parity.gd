extends SceneTree
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Family:=preload("res://combat/strategy/evasive_family.gd")
const Evasive:=preload("res://combat/strategy/evasive_route.gd")
const Flight:=preload("res://combat/encounters/flight_route.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
const Sig:=preload("res://combat/pressure/hardening_pacing.gd")
class CountingRoute:
	extends "res://combat/encounters/flight_route.gd"
	var calls:=0
	func position_at(_seconds:float)->Vector2:
		calls+=1
		return Vector2(360,864 if calls%2==1 else 900)
var checks:=0
var failures:=0
var actual_needle:=0
var actual_wraith:=0
var actual_evasive:=0
func check(ok:bool,label:String)->bool:
	checks+=1
	if not ok:failures+=1;printerr("SWEEP PARITY FAIL ",label)
	return ok
func pair(s:SpawnEvent,r:FlightRoute,e:EnemyDefinition,label:String)->Dictionary:
	var original:Dictionary=Dynamic._sweep_reference(s,r,e)
	var candidate:Dictionary=Dynamic._sweep(s,r,e)
	check(original==candidate and var_to_bytes(original)==var_to_bytes(candidate),"Exact original/candidate dictionary and serialized bytes: "+label)
	return candidate
func packet(template:String,right:bool)->CombatEncounter:
	var enc:=CombatEncounter.new();enc.id=&"orbital_defense"
	var wave:=Dynamic.add_packet(enc,"sweep_focus",template,"base",right)
	if wave==null:return null
	enc.waves.append(wave);return enc
func actual_template(template:String,right:bool)->void:
	var enc:=packet(template,right)
	if not check(enc!=null,"Actual authored packet builder "+template):return
	var cat:=Catalog.new(enc)
	if not check(cat.errors.is_empty(),"Actual authored packet catalog "+template):return
	var initial:=Sig.signature(enc)
	var selected:SpawnEvent
	for actor:SpawnEvent in enc.waves[0].spawns:
		var def:EnemyDefinition=cat.enemies[actor.enemy_id]
		if def.behavior not in [EnemyDefinition.Behavior.NEEDLE,EnemyDefinition.Behavior.WRAITH]:continue
		selected=actor
		var r:FlightRoute=cat.routes[actor.route_id]
		var result:=pair(actor,r,def,"Actual "+template+" "+str(right))
		check(r.get_script()==Flight and not result.is_empty() and result.id==actor.id and result.span.y>result.span.x,"Actual authored physical contact envelope")
		if def.behavior==EnemyDefinition.Behavior.NEEDLE:actual_needle+=1
		else:actual_wraith+=1
	check(selected!=null,"Actual authored Needle/Wraith present")
	if template=="pincer_dive" and selected!=null:
		for index in Family.LABELS.size():
			var seed:Dictionary={}
			for n in range(4000,4064):
				var trial:=Seed.derive("%032x"%n,Seed.NORMAL)
				if Family.select_index(trial,enc.id,enc.waves[0].id,selected.id,roundi(selected.at_seconds*60.0))==index:seed=trial;break
			if not check(not seed.is_empty(),"Actual deterministic selected Evasive seed"):continue
			var c:=Family.compile(enc,enc.id,enc.waves[0].id,selected.id,seed)
			if not check(c.get("ok",false) and c.get("variant")==Family.LABELS[index] and c.get("evidence",[]).size()==3 and c.get("base_signature","")==initial,"All actual finite Evasive alternatives admitted, selected "+str(index)+" "+str(right)):continue
			var cc:=Catalog.new(c.encounter)
			var r:FlightRoute=cc.routes[selected.route_id]
			var actor:SpawnEvent=c.encounter.waves[0].spawns.filter(func(a):return a.id==selected.id)[0]
			var def:EnemyDefinition=cc.enemies[actor.enemy_id]
			var sig:=Sig.signature(c.encounter)
			var result:=pair(actor,r,def,"Actual selected Evasive "+str(Family.LABELS[index])+" "+str(right))
			check(r.get_script()==Evasive and not result.is_empty() and Sig.signature(c.encounter)==sig,"Actual compiled distinct Evasive route untouched")
			actual_evasive+=1
	check(Sig.signature(enc)==initial,"Actual original source never mutated")
func edge_controls()->void:
	var s:=SpawnEvent.new();s.id=&"boundary";s.at_seconds=1.0;s.attack_at_seconds=0.0;s.dive_seconds=.016
	var r:=FlightRoute.new();r.id=&"boundary_route";r.travel_seconds=1.0;r.exits_on_completion=true
	var e:=EnemyDefinition.new();e.behavior=EnemyDefinition.Behavior.NEEDLE;e.radius=12.0
	for points in [[Vector2(48,840),Vector2(47.875,840)],[Vector2(672,888),Vector2(672.125,888)],[Vector2(360,840),Vector2(360,839.875)],[Vector2(360,888),Vector2(360,888.125)]]:
		var p:Vector2=points[0]
		r.points=PackedVector2Array([p,p])
		var yes:=pair(s,r,e,"Inclusive boundary "+str(p))
		check(yes.get("span",Vector2i.ZERO)==Vector2i(60,61) and yes.get("band",Vector2.ZERO)==Vector2(p.x-12,p.x+12) and yes.get("cue",-1)==9,"One actual reference-sampled edge segment; exact span/band/cue")
		var outside:Vector2=points[1];r.points=PackedVector2Array([outside,outside])
		check(pair(s,r,e,"Same live route edited outside "+str(outside)).is_empty(),"No false contact outside inclusive edge; no stale route values")
		r.points=PackedVector2Array([p,p]);check(pair(s,r,e,"Restored same route "+str(p))==yes,"Live route restore is not cached result")
	r.points=PackedVector2Array([Vector2(360,800),Vector2(360,864),Vector2(500,930),Vector2(680,1000)])
	for duration in [.016,.05,1.3,1.337,5.6]:
		r.travel_seconds=duration
		for start in [0.0,.019,.85,1.317]:
			s.attack_at_seconds=start;s.dive_seconds=1.253;s.at_seconds=.417
			pair(s,r,e,"Fractional/clamped Needle "+str(duration)+"/"+str(start))
			e.behavior=EnemyDefinition.Behavior.WRAITH;pair(s,r,e,"Fractional Wraith "+str(duration)+"/"+str(start));e.behavior=EnemyDefinition.Behavior.NEEDLE
	s.attack_at_seconds=0.0;s.dive_seconds=0.0
	check(pair(s,r,e,"Empty Needle interval").is_empty(),"Zero sample interval stays empty")
	s.dive_seconds=-.1;check(pair(s,r,e,"Reversed Needle interval").is_empty(),"Negative sample interval stays empty")
	s.attack_at_seconds=.25;s.dive_seconds=.25;s.at_seconds=1.0
	r.points=PackedVector2Array([Vector2(360,864)])
	for duration in [1.0,0.0,-1.0]:
		r.travel_seconds=duration
		check(not pair(s,r,e,"One-point historical fallback duration "+str(duration)).is_empty(),"Reference safe one-point behavior preserved; not an admission")
	# Catalog rejection is unchanged; never interpolate nonfinite malformed sources.
	var invalid:=packet("pincer_dive",false)
	var bad_catalog:=Catalog.new(invalid)
	var slot:SpawnEvent=invalid.waves[0].spawns.filter(func(a):return a.id==&"sweep_focus_needle")[0]
	var bad_path:FlightRoute=bad_catalog.routes[slot.route_id]
	var original_points:=bad_path.points.duplicate()
	bad_path.points[1]=Vector2(INF,230)
	check(not Catalog.new(invalid).errors.is_empty(),"Nonfinite actual Needle route rejected by unchanged source catalog")
	bad_path.points=original_points;bad_path.travel_seconds=0.0
	check(not Catalog.new(invalid).errors.is_empty(),"Zero duration actual Needle route rejected by unchanged source catalog")
	var unknown:=CountingRoute.new();unknown.id=&"unknown";unknown.travel_seconds=1.0;unknown.points=PackedVector2Array([Vector2(360,864),Vector2(360,864)])
	var old:=Dynamic._sweep_reference(s,unknown,e);var old_calls:=unknown.calls;unknown.calls=0
	var next:=Dynamic._sweep(s,unknown,e)
	check(old_calls==30 and unknown.calls==old_calls and old==next and var_to_bytes(old)==var_to_bytes(next),"Unknown stateful route falls back to original double sampling calls")
func _initialize()->void:
	for right in [false,true]:
		actual_template("pincer_dive",right)
		actual_template("side_pressure",right)
	edge_controls()
	check(actual_needle==2 and actual_wraith==2 and actual_evasive==6,"Complete actual authored mirrored + selected Evasive branch census")
	print("RC7 SWEEP PARITY checks=",checks," failures=",failures," actual_needle=",actual_needle," actual_wraith=",actual_wraith," actual_evasive=",actual_evasive)
	quit(int(failures>0))
