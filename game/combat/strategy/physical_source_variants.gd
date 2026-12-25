extends RefCounted
## S09b finite actual convoy and interactable independent curve sources.
## Explicit candidate source compiler; no existing campaign caller changed.
const Demo:=preload("res://combat/strategy/equipment_demo_patterns.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Compiler:=preload("res://combat/strategy/strategy_packet_compiler.gd")
const Pacing:=preload("res://combat/pressure/hardening_pacing.gd")
const Field:=preload("res://combat/combat_field.gd")
const GravityPath:=preload("res://combat/encounters/gravity_curve.gd")
const Enemy:=preload("res://combat/encounters/enemy_definition.gd")
const RangeTool:=preload("res://combat/weapon_range.gd")
const Horizon:=preload("res://combat/encounters/event_horizon.tres")

static func _bad(reason:String)->Dictionary:return {"ok":false,"reason":reason}

static func _packet(source:CombatEncounter,id:StringName)->Dictionary:
	if source==null:return {}
	var copy:=source.duplicate(false) as CombatEncounter
	copy.waves=source.waves.duplicate()
	copy.enemies=source.enemies.duplicate()
	copy.routes=source.routes.duplicate()
	for i in copy.waves.size():
		if copy.waves[i].id!=id:continue
		var wave:=copy.waves[i].duplicate(false) as WaveDefinition
		wave.spawns=copy.waves[i].spawns.duplicate()
		wave.curves=copy.waves[i].curves.duplicate()
		copy.waves[i]=wave
		return {"encounter":copy,"wave":wave}
	return {}

static func _actor(w:WaveDefinition,id:StringName)->SpawnEvent:
	for a in w.spawns:
		if a.id==id:return a
	return null

static func _clone_actor(w:WaveDefinition,actor:SpawnEvent)->SpawnEvent:
	var copy:=actor.duplicate() as SpawnEvent
	w.spawns[w.spawns.find(actor)]=copy
	return copy

static func _replace_route(enc:CombatEncounter,actor:SpawnEvent,route:FlightRoute)->bool:
	# A variant owns one actual route; never modify another actor's path.
	if enc.routes.any(func(r):return r.id==route.id):return false
	enc.routes.append(route)
	actor.route_id=route.id
	return true

static func _finish(source:CombatEncounter,enc:CombatEncounter,w:WaveDefinition,available:int,detail:Dictionary,strategy:Dictionary={})->Dictionary:
	var catalog:=Catalog.new(enc)
	if not catalog.errors.is_empty():return _bad("Actual source variant rejected: "+str(catalog.errors))
	var options:=strategy.duplicate();options["tail_margin"]=RangeTool.PICKUP_RADIUS
	var geometry:=Dynamic.legality(w,catalog,options)
	if not geometry.ok:return _bad("Unsafe actual source variant: "+geometry.reason)
	var price:=Compiler._price(w,catalog,geometry.geometry,{},0,{})
	if not price.ok or price.total>available:return _bad("Unpaid source/children/shield")
	return {"ok":true,"encounter":enc,"wave":w.id,"debit_q":price.total,"source_signature":Pacing.signature(source),"signature":Pacing.signature(enc),"proof":geometry.geometry,"detail":detail}

static func convoy(source:CombatEncounter,wave_id:StringName,owner_id:StringName,available:int)->Dictionary:
	var original:=Catalog.new(source)
	if not original.errors.is_empty():return _bad("Invalid base source")
	var packet:=_packet(source,wave_id)
	if packet.is_empty():return _bad("Unknown packet")
	var w:WaveDefinition=packet.wave
	var enc:CombatEncounter=packet.encounter
	var base:=_actor(w,owner_id)
	if base==null or original.enemies[base.enemy_id].behavior!=Enemy.Behavior.REINFORCEMENT_COURIER or base.reinforcement_ids.size()!=2 or not base.reward_id.is_empty() or base.attack_at_seconds<2.0:return _bad("No existing finite named carrier")
	var clear:WaveClear=original.clears[w.clear_id]
	if base.id in clear.required_carriers:return _bad("No required carrier substitution")
	var actor:=_clone_actor(w,base)
	var origin_route:FlightRoute=original.routes[base.route_id]
	var point:=origin_route.position_at(base.attack_at_seconds)
	# Held actual carrier bay. Preserve original call time and finite
	# entry/exit. One original role, two existing reserved children.
	var interval:=origin_route.travel_seconds/4.0
	if not Field.CLASSIC.has_point(point) or base.attack_at_seconds<interval or base.attack_at_seconds+.1>=interval*3.0:return _bad("No finite bay commitment window")
	var route:=FlightRoute.new();route.id=StringName(String(actor.id)+"_convoy_path")
	route.points=PackedVector2Array([origin_route.points[0],point,point,point,origin_route.points[-1]])
	route.travel_seconds=origin_route.travel_seconds;route.exits_on_completion=true
	if not _replace_route(enc,actor,route):return _bad("Duplicate convoy path")
	actor.convoy_deployment=true
	actor.field_shield_seconds=actor.attack_at_seconds-1.0
	var due:=actor.at_seconds+actor.attack_at_seconds
	for i in actor.reinforcement_ids.size():
		var old:=_actor(w,actor.reinforcement_ids[i])
		if old==null or old.id in clear.required_carriers or not old.reward_id.is_empty():return _bad("Invalid actual child")
		var child:=_clone_actor(w,old)
		var old_route:FlightRoute=original.routes[old.route_id]
		var child_route:=old_route.duplicate() as FlightRoute
		child_route.id=StringName(String(child.id)+"_bay_path")
		child_route.points=old_route.points.duplicate();child_route.points[0]=point
		if not _replace_route(enc,child,child_route):return _bad("Duplicate deployment path")
		child.at_seconds=due+(.05*float(i+1))
	return _finish(source,enc,w,available,{"kind":&"convoy","owner":owner_id,"children":actor.reinforcement_ids.duplicate(),"bay":point,"call":due})

# Separate model of an existing finite paid Courier source. The stronger
# transport carries two physical bays and a finite vulnerable window; no
# ordinary Courier or preexisting convoy source is silently changed.
static func brood_carrier(source:CombatEncounter,wave_id:StringName,owner_id:StringName,available:int,health:int=8)->Dictionary:
	if health<1 or health>200:return _bad("Invalid fixed Brood Carrier health")
	var prepared:=convoy(source,wave_id,owner_id,4096)
	if not prepared.ok:return prepared
	var packet:=_packet(prepared.encounter,wave_id)
	if packet.is_empty():return _bad("Missing paid convoy source")
	var enc:CombatEncounter=packet.encounter
	var wave:WaveDefinition=packet.wave
	var original:=Catalog.new(prepared.encounter)
	var owner:=_actor(wave,owner_id)
	if owner==null:return _bad("Missing actual Brood Carrier owner")
	owner=_clone_actor(wave,owner)
	var definition:=original.enemies[owner.enemy_id].duplicate(false) as EnemyDefinition
	definition.id=StringName(String(owner_id)+"_brood_carrier_model")
	if enc.enemies.any(func(e):return e.id==definition.id):return _bad("Duplicate Brood Carrier model source")
	definition.model_id=&"brood_carrier";definition.health=health;definition.radius=28.0;definition.sprite_size=80.0
	enc.enemies.append(definition);owner.enemy_id=definition.id
	var pattern:=preload("res://combat/strategy/brood_carrier_pattern.gd")
	var center:Vector2=prepared.detail.bay
	var origins:Array[Vector2]=[]
	for i in owner.reinforcement_ids.size():
		var child:=_actor(wave,owner.reinforcement_ids[i])
		if child==null:return _bad("Missing paid Brood escort")
		child=_clone_actor(wave,child)
		var path:=original.routes[child.route_id].duplicate(false) as FlightRoute
		path.id=StringName(String(child.id)+"_brood_bay_path")
		path.points=path.points.duplicate();path.points[0]=pattern.bay(center,definition.radius,i)
		origins.append(path.points[0])
		if not _replace_route(enc,child,path):return _bad("Duplicate physical bay path")
	return _finish(source,enc,wave,available,{"kind":&"brood_carrier","owner":owner_id,"children":owner.reinforcement_ids.duplicate(),"bay":center,"origins":origins,"call":prepared.detail.call})

static func interactable_curve(source:CombatEncounter,wave_id:StringName,event_index:int,available:int)->Dictionary:
	return interactable_curves(source,wave_id,[event_index],available)

# A packet with two stationary emitters cannot be validated halfway.
# Convert the explicit independent source set atomically, then price the
# actual combined route. No temporary invalid source is returned.
static func interactable_curves(source:CombatEncounter,wave_id:StringName,indices:Array,available:int)->Dictionary:
	var original:=Catalog.new(source)
	if not original.errors.is_empty():return _bad("Invalid base source")
	var packet:=_packet(source,wave_id)
	if packet.is_empty() or indices.is_empty():return _bad("Unknown packet or empty source set")
	var w:WaveDefinition=packet.wave
	var enc:CombatEncounter=packet.encounter
	var details:Array[Dictionary]=[]
	var seen:={}
	for index in indices:
		if index is not int or seen.has(index):return _bad("Duplicate or invalid source schedule")
		seen[index]=true
		var converted:=_convert_curve(original,enc,w,index)
		if not converted.ok:return converted
		details.append(converted.detail)
	var result:=_finish(source,enc,w,available,details[0])
	if result.ok:result["sources"]=details
	return result

static func _convert_curve(original:Catalog,enc:CombatEncounter,w:WaveDefinition,event_index:int)->Dictionary:
	if event_index<0 or event_index>=w.curves.size():return _bad("Unknown physical source schedule")
	var event:=w.curves[event_index]
	if event.physical_origin or not event.attack_id.is_empty() or not event.additional_mirrors.is_empty() or event.warning_at<.5 or event.lead<.6:return _bad("No independent visible ingress/commit window")
	var base:=_actor(w,event.emitter)
	var owner:SpawnEvent
	if base!=null:
		if original.enemies[base.enemy_id].behavior!=Enemy.Behavior.TARGET or not base.reward_id.is_empty() or base.id in (original.clears[w.clear_id] as WaveClear).required_carriers or w.curves.filter(func(e):return e.emitter==base.id).size()!=1:return _bad("Existing source not independently convertible")
		owner=_clone_actor(w,base)
	else:
		if not event.emitter.is_empty():return _bad("Missing named source")
		owner=SpawnEvent.new();owner.id=StringName(String(w.id)+"_gravity_owner_"+str(event_index))
		if _actor(w,owner.id)!=null:return _bad("Duplicate emitter")
		var actual:EnemyDefinition
		for e in Horizon.enemies:
			if e.id==&"lens":actual=e;break
		if actual==null:return _bad("Missing original lens art")
		var definition:=actual.duplicate(false) as EnemyDefinition
		definition.model_id=actual.model_key()
		definition.id=StringName(String(owner.id)+"_chassis")
		enc.enemies.append(definition);owner.enemy_id=definition.id;w.spawns.append(owner)
	var physical:=GravityPath.new(event.mirrored).position_at(0.0)
	var span:=minf(event.warning_at,maxf(.6,event.lead))
	owner.at_seconds=event.warning_at-span
	owner.field_shield_seconds=span+event.lead*.4
	var route:=FlightRoute.new();route.id=StringName(String(owner.id)+"_physical_path")
	route.points.append(Vector2(physical.x,-55))
	for i in range(ceili(event.lead/span)+2):route.points.append(physical)
	route.points.append(Vector2(physical.x,-55))
	route.travel_seconds=span*(route.points.size()-1);route.exits_on_completion=true
	if not _replace_route(enc,owner,route):return _bad("Duplicate actual emitter path")
	var converted:=event.duplicate() as WaveDefinition.CurveEvent
	converted.emitter=owner.id;converted.physical_origin=true
	w.curves[event_index]=converted
	return {"ok":true,"detail":{"kind":&"curve","owner":owner.id,"index":event_index,"origin":physical,"warning":event.warning_at,"lead":event.lead}}


## Explicit protected, finite source for later demonstration/recovery
## composition. The original source is unchanged; no recovery yet.
# Materialize the exact source-owned signature. This is not a certificate:
# callers must prove and price the entire compound packet before admission.
static func equipment_demo_source(source:CombatEncounter,wave_id:StringName,owner_id:StringName,module:StringName)->Dictionary:
	var original:=Catalog.new(source)
	if not original.errors.is_empty() or Demo.count(module)==0:return _bad("Invalid base or unavailable signature")
	var packet:=_packet(source,wave_id)
	if packet.is_empty():return _bad("Unknown packet")
	var w:WaveDefinition=packet.wave
	var enc:CombatEncounter=packet.encounter
	var base:=_actor(w,owner_id)
	if base==null or not Demo.supports_role(module,original.enemies[base.enemy_id].behavior) or not base.reward_id.is_empty() or base.attack_at_seconds<1.5:return _bad("No actual finite compatible source")
	var path:FlightRoute=original.routes[base.route_id]
	if not path.exits_on_completion:return _bad("No finite source")
	var point:=path.position_at(base.attack_at_seconds)
	if module in [Demo.ANCHOR,Demo.SWEEP]:
		point.y=Field.SHIP_Y_OFFSET-Demo.SECONDARY_DISTANCE-original.enemies[base.enemy_id].radius
	var actor:=_clone_actor(w,base)
	var final:=Demo.final_commit(module,base.attack_at_seconds)
	# Exact fixed bay through both commitments, using uniform route
	# segments and a finite exit. Adjust the whole schedule explicitly;
	# all extra occupancy, rays and tail are then repriced.
	var segment:=base.attack_at_seconds-Demo.warning(module)-.05
	var holds:=ceili((final+.5)/segment)
	var points:=PackedVector2Array([path.points[0]])
	for i in range(holds):points.append(point)
	points.append(path.points[-1])
	var route:=FlightRoute.new();route.id=StringName(String(actor.id)+"_demo_path")
	route.points=points;route.travel_seconds=segment*(points.size()-1);route.exits_on_completion=true
	if not _replace_route(enc,actor,route):return _bad("Duplicate demo route")
	actor.demonstration_module=module;actor.field_shield_seconds=final+.1
	var paid:Array[StringName]=[]
	if module==Demo.RAIL:
		var panel_id:=String(owner_id)+"_rail_panel"
		var pos:=point+Vector2(0,original.enemies[base.enemy_id].radius+Demo.RAIL_PANEL_DISTANCE)
		var panel_points:=PackedVector2Array([Vector2(pos.x,-55)])
		for i in range(holds):panel_points.append(pos)
		panel_points.append(Vector2(pos.x,-55))
		var panel:=Dynamic._actor(enc,w,panel_id,&"escort","light",panel_points,route.travel_seconds,actor.at_seconds,0.0,false)
		if panel==null:return _bad("Actual small rail panel source unavailable")
		var panel_route:FlightRoute=enc.routes[-1];panel_route.travel_seconds=route.travel_seconds
		var panel_def:EnemyDefinition=enc.enemies[-1]
		if panel_def.radius>15.0:return _bad("Rail panel not a small hull")
		panel.demo_rail_panel_for=owner_id
		panel.field_shield_seconds=final+.1
		paid.append(panel.id)
	return {"ok":true,"encounter":enc,"wave":w,"point":point,"paid":paid}

static func equipment_demo(source:CombatEncounter,wave_id:StringName,owner_id:StringName,module:StringName,available:int)->Dictionary:
	var prepared:=equipment_demo_source(source,wave_id,owner_id,module)
	if not prepared.ok:return prepared
	var enc:CombatEncounter=prepared.encounter
	var w:WaveDefinition=prepared.wave
	var point:Vector2=prepared.point
	var paid:Array[StringName]=prepared.paid
	for safe in [648.0 if point.x<360 else 72.0,360.0]:
		var candidate:=_finish(source,enc,w,available,{"kind":&"equipment_demo","owner":owner_id,"module":module,"commitments":Demo.count(module)},{"safe_x":safe,"paid_passive":paid})
		if candidate.ok:return candidate
	return _bad("No paid legal actual demonstration")


# Candidate-only Expert defensive window. Select one already finite actual
# armored actor; all projectile clocks, protection, and price share source.
static func expert_defense(source:CombatEncounter,wave_id:StringName,owner_id:StringName,cycles:int,available:int)->Dictionary:
	if source==null or cycles not in [2,3]:return _bad("Invalid finite Expert cycle count")
	var original:=Catalog.new(source)
	if not original.errors.is_empty():return _bad("Invalid base source")
	var packet:=_packet(source,wave_id)
	if packet.is_empty():return _bad("Unknown packet")
	var w:WaveDefinition=packet.wave
	var enc:CombatEncounter=packet.encounter
	var base:=_actor(w,owner_id)
	if base==null or original.enemies[base.enemy_id].behavior!=Enemy.Behavior.BASTION or base.expert_defense_cycles!=0 or not base.reward_id.is_empty() or not base.demonstration_module.is_empty() or base.field_shield_seconds!=0:return _bad("No eligible armored actor")
	var clear:WaveClear=original.clears[w.clear_id]
	if base.id in clear.required_carriers or w.ambushes.any(func(a):return a.spawn_id==base.id) or w.groups.any(func(g):return g.coordinator==base.id or base.id in g.escorts):return _bad("Conflicting armored source")
	var path:FlightRoute=original.routes[base.route_id]
	if not path.exits_on_completion:return _bad("Finite route required")
	var actor:=_clone_actor(w,base)
	actor.expert_defense_cycles=cycles
	# Keep authored cadence and position, but shorten the stock attack opening
	# to the bounded tactical candidate. No HP, damage or path buff.
	actor.core_open_seconds=minf(base.core_open_seconds,1.2)
	return _finish(source,enc,w,available,{"kind":&"expert_defense","owner":owner_id,"cycles":cycles,"opening":actor.core_open_seconds},{"volatile_roles":[owner_id]})


# Mode-local finite comparison. Normal/Expert may request only stock
# control. Extra clocks belong to the independently seeded Bullet modes.
static func rook_cadence(source:CombatEncounter,wave_id:StringName,owner_id:StringName,seed:Dictionary,multiplier:int,available:int)->Dictionary:
	var seeds:=preload("res://combat/core_attempt_seed.gd")
	var cadence:=preload("res://combat/strategy/rook_cadence.gd")
	if source==null or multiplier not in [1,2,3] or seeds.reproduce(seed).is_empty() or (multiplier>1 and seed.director not in [seeds.BULLET_CAMPAIGN,seeds.EXPERT_BULLET_CAMPAIGN]):return _bad("Unadmitted finite mode cadence")
	var original:=Catalog.new(source)
	if not original.errors.is_empty():return _bad("Invalid source")
	var packet:=_packet(source,wave_id)
	if packet.is_empty():return _bad("Unknown packet")
	var w:WaveDefinition=packet.wave
	var enc:CombatEncounter=packet.encounter
	var base:=_actor(w,owner_id)
	if base==null or original.enemies[base.enemy_id].behavior!=Enemy.Behavior.ROOK or base.rook_cadence_multiplier!=1 or not base.reward_id.is_empty() or not base.demonstration_module.is_empty() or base.field_shield_seconds!=0:return _bad("No eligible Rook source")
	var route:FlightRoute=original.routes[base.route_id]
	var clear:WaveClear=original.clears[w.clear_id]
	if not route.exits_on_completion or base.id in clear.required_carriers or w.ambushes.any(func(a):return a.spawn_id==base.id) or w.groups.any(func(g):return g.coordinator==base.id or base.id in g.escorts):return _bad("Conflicting Rook source")
	var clocks:=cadence.clocks(base.attack_at_seconds,route.travel_seconds,multiplier)
	if clocks.is_empty():return _bad("Missing finite clock window")
	var actor:=_clone_actor(w,base)
	actor.rook_cadence_multiplier=multiplier
	var stock:=_finish(source,source,source.waves.filter(func(x):return x.id==wave_id)[0],4096,{})
	var result:=_finish(source,enc,w,available,{"kind":&"rook_cadence","owner":owner_id,"multiplier":multiplier,"clocks":clocks})
	if not stock.ok or not result.ok:return _bad("Unpaid or illegal finite cadence: "+str(result.get("reason","stock source")))
	if result.proof.duration!=stock.proof.duration:return _bad("Cadence changed matched packet duration")
	return result
