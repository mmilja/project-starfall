extends RefCounted
## S04 source compilation, not a runtime steering perturbation. All three
## choices and mirrored forms are actual finite routes derived from the
## existing dynamic Needle source. S08 owns reserve pricing and S09 owns
## live manifest admission. No existing campaign caller is changed.
const Route := preload("res://combat/strategy/evasive_route.gd")
const Catalog := preload("res://combat/encounters/encounter_catalog.gd")
const Dynamic := preload("res://combat/pressure/rc2_dynamic_library.gd")
const Seed := preload("res://combat/core_attempt_seed.gd")
const Enemy := preload("res://combat/encounters/enemy_definition.gd")
const Plan := preload("res://combat/strategy/class_action_plan.gd")
const Field := preload("res://combat/combat_field.gd")
const Pacing := preload("res://combat/pressure/hardening_pacing.gd")

const VERSION:=1
const LABELS:=[&"oscillate", &"reverse_late", &"retreat_reenter"]
const BASE:=[Vector2(540,-45),Vector2(540,230),Vector2(550,250),Vector2(620,880),Vector2(760,1010)]
# Identical entry/exit, duration, and real dive window. Each branch is
# deliberately authored, not per-frame noise. The first pair repositions
# in opposite directions, the third retreats upward before re-entry.
const PATHS:=[
	[Vector2(540,-45),Vector2(480,230),Vector2(565,250),Vector2(620,880),Vector2(760,1010)],
	[Vector2(540,-45),Vector2(600,230),Vector2(555,250),Vector2(620,880),Vector2(760,1010)],
	[Vector2(540,-45),Vector2(540,280),Vector2(570,250),Vector2(620,880),Vector2(760,1010)]
]

const ROOK_LABELS:=[&"rook_left_cut",&"rook_right_cut",&"rook_reverse"]
const ROOK_BASE:=[Vector2(184,-50),Vector2(184,250),Vector2(254,320),Vector2(254,320),Vector2(184,-50)]
const ROOK_PATHS:=[
	[Vector2(184,-50),Vector2(130,250),Vector2(220,320),Vector2(254,320),Vector2(184,-50)],
	[Vector2(184,-50),Vector2(238,250),Vector2(308,320),Vector2(230,320),Vector2(184,-50)],
	[Vector2(184,-50),Vector2(220,250),Vector2(170,320),Vector2(230,320),Vector2(184,-50)]
]

static func expert_seed(seed:Dictionary)->bool:
	return seed.get("director") in [Seed.EXPERT,Seed.EXPERT_BULLET_CAMPAIGN] and not Seed.reproduce(seed).is_empty()

static func _rook_matches(source:FlightRoute,right:bool)->bool:
	if source==null or source.points.size()!=ROOK_BASE.size() or not source.exits_on_completion or not is_finite(source.travel_seconds) or source.travel_seconds<=0.0:return false
	for i in ROOK_BASE.size():
		if not source.points[i].is_equal_approx(mirrored(ROOK_BASE[i],right)):return false
	return true

static func rook_options(source:FlightRoute)->Array[Route]:
	var result:Array[Route]=[]
	var right:=not _rook_matches(source,false)
	if not _rook_matches(source,right):return result
	var speed_bound:=peak_speed(source.points,source.travel_seconds)
	for i in ROOK_PATHS.size():
		var route:=Route.new()
		route.id=source.id;route.variant_id=ROOK_LABELS[i]
		route.travel_seconds=source.travel_seconds;route.exits_on_completion=true
		for point in ROOK_PATHS[i]:route.points.append(mirrored(point,right))
		if route.points[0]!=source.points[0] or route.points[-1]!=source.points[-1] or peak_speed(route.points,route.travel_seconds)>speed_bound+.001:return []
		for point in route.points:
			if not point.is_finite() or not Field.CLASSIC.grow(64.0).has_point(point):return []
		result.append(route)
	return result

static func mirrored(point:Vector2,right:bool)->Vector2:
	return Vector2(Field.CLASSIC.end.x-point.x,point.y) if right else point

static func _bad(reason:String)->Dictionary:return {"ok":false,"reason":reason}

static func _matches_base(source:FlightRoute,right:bool)->bool:
	if source==null or source.points.size()!=BASE.size() or not source.exits_on_completion or not is_finite(source.travel_seconds) or source.travel_seconds<=0.0:return false
	for i in BASE.size():
		if not source.points[i].is_equal_approx(mirrored(BASE[i],right)):return false
	return true

static func peak_speed(points:PackedVector2Array,seconds:float)->float:
	var longest:=0.0
	for i in range(1,points.size()):longest=maxf(longest,points[i].distance_to(points[i-1]))
	return longest*(points.size()-1)/seconds

static func options(source:FlightRoute)->Array[Route]:
	var result:Array[Route]=[]
	var right:=not _matches_base(source,false)
	if not _matches_base(source,right):return result
	var speed_bound:=peak_speed(source.points,source.travel_seconds)
	for i in PATHS.size():
		var route:=Route.new()
		route.id=source.id;route.variant_id=LABELS[i]
		route.travel_seconds=source.travel_seconds;route.exits_on_completion=true
		for point in PATHS[i]:route.points.append(mirrored(point,right))
		if route.points[0]!=source.points[0] or route.points[-1]!=source.points[-1] or peak_speed(route.points,route.travel_seconds)>speed_bound+0.001:
			result.clear();return result
		for point in route.points:
			if not point.is_finite() or not Field.CLASSIC.grow(64.0).has_point(point):
				result.clear();return result
		result.append(route)
	return result

static func select_index(seed:Dictionary,route:StringName,wave:StringName,actor:StringName,entry_tick:int)->int:
	if Seed.reproduce(seed).is_empty() or not Plan.valid_id(route) or not Plan.valid_id(wave) or not Plan.valid_id(actor) or entry_tick<0 or entry_tick>Plan.MAX_TICKS:return -1
	var identity:=JSON.stringify(["starfall","evasive-entry",VERSION,seed.root,String(seed.director),String(route),String(wave),String(actor),entry_tick])
	return identity.sha256_text().left(15).hex_to_int()%LABELS.size()

# Every alternative is materialized into the actual encounter and passes
# the existing geometry/legality checker before the single deterministic
# entry selection is returned. Never mutate the originating resource.
static func compile(source:CombatEncounter,route_id:StringName,wave_id:StringName,actor_id:StringName,seed:Dictionary)->Dictionary:
	if source==null or source.id!=route_id:return _bad("Missing or mismatched source")
	var base_catalog:=Catalog.new(source)
	if not base_catalog.errors.is_empty():return _bad("Invalid source catalog")
	var waves:=source.waves.filter(func(w):return w.id==wave_id)
	if waves.size()!=1:return _bad("Unknown wave")
	var wave:WaveDefinition=waves[0]
	var actors:=wave.spawns.filter(func(s):return s.id==actor_id)
	if actors.size()!=1:return _bad("Unknown source actor")
	var actor:SpawnEvent=actors[0]
	var clear:WaveClear=base_catalog.clears[wave.clear_id]
	var enemy:EnemyDefinition=base_catalog.enemies[actor.enemy_id]
	if (enemy.behavior!=Enemy.Behavior.NEEDLE and (enemy.behavior!=Enemy.Behavior.ROOK or not expert_seed(seed))) or actor.id in clear.required_carriers or not actor.reward_id.is_empty() or (enemy.behavior==Enemy.Behavior.ROOK and (not actor.demonstration_module.is_empty() or actor.field_shield_seconds>0.0)) or actor.jammed_intent or wave.ambushes.any(func(a):return a.spawn_id==actor.id) or wave.groups.any(func(g):return g.coordinator==actor.id or actor.id in g.escorts):return _bad("Unsupported actor authority")
	# Route ID must belong to this exact slot, not another authored actor.
	var users:=0
	for w in source.waves:
		for s in w.spawns:
			if s.route_id==actor.route_id:users+=1
	if users!=1:return _bad("Shared route refused")
	var original:FlightRoute=base_catalog.routes[actor.route_id]
	var candidates:=rook_options(original) if enemy.behavior==Enemy.Behavior.ROOK else options(original)
	if candidates.size()!=LABELS.size():return _bad("Source outside admitted finite route family")
	var base_proof:=Dynamic.legality(wave,base_catalog)
	var base_price:=Dynamic.new_price(wave,base_catalog)
	if not base_proof.ok or not base_price.ok:return _bad("Base packet not certified")
	var choice:=select_index(seed,route_id,wave_id,actor_id,roundi(actor.at_seconds*60.0))
	if choice<0:return _bad("Invalid entry seed")
	var evidence:Array[Dictionary]=[]
	var selected:CombatEncounter
	for i in candidates.size():
		var candidate:=source.duplicate(false) as CombatEncounter
		var routes:Array[FlightRoute]=source.routes.duplicate()
		var index:=routes.find(original)
		if index<0:return _bad("Missing exact route")
		routes[index]=candidates[i];candidate.routes=routes
		var catalog:=Catalog.new(candidate)
		if not catalog.errors.is_empty():return _bad("Invalid candidate geometry")
		var proof:=Dynamic.legality(wave,catalog)
		var price:=Dynamic.new_price(wave,catalog)
		if not proof.ok:return _bad("Illegal branch "+String(candidates[i].variant_id)+": "+String(proof.get("reason","")))
		if not price.ok or price.total!=base_price.total:return _bad("Changed source debit requires S08 reserve")
		if proof.geometry.duration!=base_proof.geometry.duration:return _bad("Changed finite packet time")
		evidence.append({"id":candidates[i].variant_id,"peak_speed":peak_speed(candidates[i].points,candidates[i].travel_seconds),"q":price.total,"geometry":proof.geometry,"signature":Pacing.signature(candidates[i])})
		if i==choice:selected=candidate
	return {"ok":true,"encounter":selected,"actor":actor_id,"wave":wave_id,"variant":candidates[choice].variant_id,"entry_tick":roundi(actor.at_seconds*60.0),"q":base_price.total,"evidence":evidence,"base_signature":Pacing.signature(source),"signature":Pacing.signature(selected)}

# Candidate resources remain editable Godot data. A later source admission
# must recompile all branches and verify the actual materialized source,
# not trust a stale cached proof or a caller-provided signature.
static func verify(candidate:Dictionary,source:CombatEncounter,route_id:StringName,wave_id:StringName,actor_id:StringName,seed:Dictionary)->bool:
	if not candidate.get("ok",false) or not candidate.get("encounter") is CombatEncounter:return false
	var expected:=compile(source,route_id,wave_id,actor_id,seed)
	if not expected.ok or candidate.size()!=expected.size():return false
	for key in expected:
		if key!="encounter" and candidate.get(key)!=expected[key]:return false
	return Pacing.signature(candidate.encounter)==expected.signature
