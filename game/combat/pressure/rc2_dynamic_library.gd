extends RefCounted

## Finite, versioned, source-derived private RC2 packet composition. The
## ordinary/historical candidate libraries are not widened by this layer.
const VERSION:=1
const ID:=&"rc2_dynamic_normal_v1"
const Orbital:=preload("res://combat/pressure/orbital_trial_library.gd")
const Colony:=preload("res://combat/pressure/dead_colony_trial_library.gd")
const Crimson:=preload("res://combat/pressure/crimson_trial_library.gd")
const Hive:=preload("res://combat/pressure/hive_trial_library.gd")
const Horizon:=preload("res://combat/pressure/horizon_trial_library.gd")
const Armada:=preload("res://combat/pressure/armada_trial_library.gd")
const CoreGuard:=preload("res://combat/encounters/core_guard.tres")
const CoreCourier:=preload("res://combat/encounters/core_courier.tres")
const ExpertSources:={
	"orbital_defense":preload("res://combat/pressure/expert_orbital_library.gd"),
	"dead_colony":preload("res://combat/pressure/expert_colony_library.gd"),
	"crimson_nebula":preload("res://combat/pressure/expert_crimson_library.gd"),
	"the_hive":preload("res://combat/pressure/expert_hive_library.gd"),
	"event_horizon":preload("res://combat/pressure/expert_horizon_library.gd"),
	"final_armada":preload("res://combat/pressure/expert_armada_library.gd")}
const BulletSource:=preload("res://combat/pressure/bullet_hell_pressure_library.gd")
const NormalRecipes:={"orbital_defense":"r18_orbital","dead_colony":"r19_colony","crimson_nebula":"r20_crimson","the_hive":"r21_hive","event_horizon":"r22_horizon","final_armada":"r23_armada"}
const Reference:=preload("res://combat/pressure/authored_reference.gd")
const Price:=preload("res://combat/pressure/quarter_pricing.gd")
const Pacing:=preload("res://combat/pressure/hardening_pacing.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Legality:=preload("res://combat/pressure/static_legality.gd")
const Field:=preload("res://combat/combat_field.gd")
const Enemy:=preload("res://combat/encounters/enemy_definition.gd")
const Demo:=preload("res://combat/strategy/equipment_demo_patterns.gd")
const Wellwright:=preload("res://combat/strategy/wellwright_pattern.gd")
const Dreadnought:=preload("res://combat/strategy/dreadnought_pattern.gd")
const Ghostwing:=preload("res://combat/strategy/ghostwing_pattern.gd")
const Picket:=preload("res://combat/strategy/picket_pattern.gd")
const Shared:=preload("res://combat/pressure/shared_base_pressure.gd")
const Calibration:=preload("res://combat/pressure/base_increment.gd")
const DirectCadence:=preload("res://combat/strategy/direct_cadence.gd")
const Threat:=preload("res://combat/enemy_threats.gd")
const VARIANTS:=["base","light_shape","light_health","fast_path","light","heavy_shape","heavy_health","slow_path","heavy"]
const TEMPLATES:=["armada_dreadnought","armada_broadside","armada_bulwark","horizon_wellwright","horizon_pylon","horizon_grappler","brood_convoy","ghost_reentry","ghost_cross","colony_mender","colony_mine","colony_tender","colony_barge","picket_patrol","picket_sweep","patrol_pair","pincer_dive","relay_choice","relay_tight","side_pressure","gantry_rail","nebula_reentry","nebula_cross","hive_assembly","hive_cross","lens_escort","lens_cross","fleet_orders","fleet_screen","bullet_wings","bullet_curve"]
const ROLES:=[&"rook",&"needle",&"relay",&"wraith",&"signal",&"escort",&"lens",&"guard",&"courier"]
const MOTION_SPEED:=400.0
const COUNT_LAYOUTS:=preload("res://combat/pressure/count_pressure_layouts.gd")
const BUDGET_LAYOUTS:=preload("res://combat/pressure/budget_increment_layouts.gd")
const NEXT_BUDGET_LAYOUTS:=preload("res://combat/pressure/budget_increment_2_layouts.gd")
const THIRD_BUDGET_LAYOUTS:=preload("res://combat/pressure/budget_increment_3_layouts.gd")
const FOURTH_BUDGET_LAYOUTS:=preload("res://combat/pressure/budget_increment_4_layouts.gd")
const FIFTH_BUDGET_LAYOUTS:=preload("res://combat/pressure/budget_increment_5_layouts.gd")
const SIXTH_BUDGET_LAYOUTS:=preload("res://combat/pressure/budget_increment_6_layouts.gd")
const SEVENTH_BUDGET_LAYOUTS:=preload("res://combat/pressure/budget_increment_7_layouts.gd")
# Per-packet price and all geometry caps remain unchanged. Revision 8 is
# a bounded private sector experiment with more paid authored entries.
const COUNT_SECTOR_LIMIT:=6144
const BUDGET_SECTOR_LIMIT:=8192
# Zero is an explicitly uncapped sector ledger for the new nonbanking
# calibration revision. Historical signed profiles retain their old limits.
const UNCAPPED_SECTOR_LIMIT:=0
static func sector_q_limit(revision:int)->int:
	if revision in [19,20]:return UNCAPPED_SECTOR_LIMIT
	return BUDGET_SECTOR_LIMIT if revision in [12,13,14,15,16,17] else (COUNT_SECTOR_LIMIT if revision in [8,9,10,11] else Price.MAX_Q)

static func sector_q_fits(revision:int,total:int)->bool:
	var limit:=sector_q_limit(revision)
	return total>0 and (limit==UNCAPPED_SECTOR_LIMIT or total<=limit)

static func _bad(reason:String)->Dictionary:return {"ok":false,"reason":reason}

static func base_for(route:String,seed:String,recipe:="")->Dictionary:
	if recipe in ["r30_expert","r38_expert"]:
		if not ExpertSources.has(route):return _bad("Unknown Expert route")
		return ExpertSources[route].compile(seed)
	if recipe.begins_with("r30_bullet"):
		if route!="final_armada":return _bad("Unknown Bullet route")
		return BulletSource.compile(seed,2)
	match route:
		"orbital_defense":return Orbital.compile_paced(seed)
		"dead_colony":return Colony.compile_paced(seed)
		"crimson_nebula":return Crimson.compile_paced(seed)
		"the_hive":return Hive.compile(seed)
		"event_horizon":return Horizon.compile(seed)
		"final_armada":return Armada.compile(seed)
	return _bad("Unknown Normal route")

static func base_valid(route:String,value:Dictionary,recipe:="")->bool:
	if recipe in ["r30_expert","r38_expert"]:return ExpertSources.has(route) and ExpertSources[route].verify(value)
	if recipe.begins_with("r30_bullet"):return route=="final_armada" and value.get("nominal")==2 and BulletSource.verify(value)
	match route:
		"orbital_defense":return Orbital.verify(value)
		"dead_colony":return Colony.verify_live(value)
		"crimson_nebula":return Crimson.verify(value)
		"the_hive":return Hive.verify(value)
		"event_horizon":return Horizon.verify(value)
		"final_armada":return Armada.verify(value)
	return false

## One-knob candidates as well as composed light/heavy endpoints. Visual
## footprint and collision radius share the actual explicit resource scale.
static func variant_spec(variant:String)->Dictionary:
	if variant not in VARIANTS:return {}
	var shape:=0.8 if variant in ["light_shape","light"] else (1.15 if variant in ["heavy_shape","heavy"] else 1.0)
	var health:=-1 if variant in ["light_health","light"] else (1 if variant in ["heavy_health","heavy"] else 0)
	var travel:=0.8 if variant in ["fast_path","light"] else (1.2 if variant in ["slow_path","heavy"] else 1.0)
	return {"shape":shape,"health":health,"travel":travel}

static func _actor(enc:CombatEncounter,wave:WaveDefinition,prefix:String,role:StringName,variant:String,points:PackedVector2Array,duration:float,at:float,attack:float,right:bool,dive:=0.0)->SpawnEvent:
	var spec:=variant_spec(variant)
	if spec.is_empty() or role not in ROLES:return null
	var original:EnemyDefinition
	for definition in (Hive.Source.enemies if role in [&"signal",&"escort"] else (Horizon.Source.enemies if role==&"lens" else ([CoreGuard,CoreCourier] if role in [&"guard",&"courier"] else Orbital.Source.enemies))):
		if definition.id==role:original=definition;break
	if original==null:return null
	var def:=original.duplicate(false) as EnemyDefinition
	def.model_id=original.model_key()
	def.id=StringName(prefix+"_"+String(role)+"_"+variant)
	def.health=maxi(1,original.health+int(spec.health))
	def.radius=original.radius*float(spec.shape);def.sprite_size=original.sprite_size*float(spec.shape)
	enc.enemies.append(def)
	var route:=FlightRoute.new();route.id=StringName(prefix+"_path")
	for point in points:route.points.append(Vector2(720.0-point.x if right else point.x,point.y))
	route.travel_seconds=duration*float(spec.travel);route.exits_on_completion=true
	enc.routes.append(route)
	var actor:=SpawnEvent.new();actor.id=StringName(prefix);actor.enemy_id=def.id;actor.route_id=route.id
	actor.at_seconds=at;actor.attack_at_seconds=attack*float(spec.travel);actor.dive_seconds=dive*float(spec.travel)
	wave.spawns.append(actor)
	return actor

static func _rook(enc:CombatEncounter,wave:WaveDefinition,prefix:String,variant:String,at:float,right:bool,opposite:=false)->SpawnEvent:
	var points:=PackedVector2Array([Vector2(184,-50),Vector2(184,250),Vector2(254,320),Vector2(254,320),Vector2(184,-50)])
	if opposite:
		for i in points.size():points[i]=Vector2(720.0-points[i].x,points[i].y)
	return _actor(enc,wave,prefix,&"rook",variant,points,6.0,at,2.65,right)

# RC7 Orbital source-defined ordinary slot. The extra HP pays for the
# one-ray rather than two-ray role component; footprint and duration are
# taken from the same existing source variant, never from player rank.
static func _picket(enc:CombatEncounter,wave:WaveDefinition,prefix:String,variant:String,at:float,right:bool,opposite:=false)->SpawnEvent:
	var spec:=variant_spec(variant)
	if spec.is_empty():return null
	var definition:=EnemyDefinition.new()
	definition.id=StringName(prefix+"_picket_"+variant);definition.model_id=&"picket";definition.behavior=Enemy.Behavior.PICKET
	definition.health=7;definition.radius=18.0*float(spec.shape);definition.sprite_size=72.0*float(spec.shape)
	enc.enemies.append(definition)
	var x:=536.0 if opposite else 184.0
	var departure:=x-100.0 if opposite else x+100.0
	var points:=PackedVector2Array([Vector2(x,-50),Vector2(x,250),Vector2(x,250),Vector2(x,250),Vector2(departure,-50)])
	var route:=FlightRoute.new();route.id=StringName(prefix+"_path");route.travel_seconds=6.0*float(spec.travel);route.exits_on_completion=true
	for point in points:route.points.append(Vector2(720-point.x,point.y) if right else point)
	enc.routes.append(route)
	var actor:=SpawnEvent.new();actor.id=StringName(prefix);actor.enemy_id=definition.id;actor.route_id=route.id
	actor.at_seconds=at;actor.attack_at_seconds=float(roundi(2.65*float(spec.travel)*60))/60.0
	wave.spawns.append(actor)
	return actor

# Named finite Colony models. These use the existing physical support
# implementation and source clocks; no required carrier is replaced.
static func _industrial(enc:CombatEncounter,wave:WaveDefinition,prefix:String,model:StringName,behavior:int,health:int,radius:float,points:PackedVector2Array,duration:float,at:float,fire:float,right:bool)->SpawnEvent:
	var def:=EnemyDefinition.new();def.id=StringName(prefix+"_"+String(model));def.model_id=model;def.behavior=behavior;def.health=health;def.radius=radius;def.sprite_size=radius*3
	enc.enemies.append(def)
	var route:=FlightRoute.new();route.id=StringName(prefix+"_path");route.travel_seconds=duration;route.exits_on_completion=true
	for point in points:route.points.append(Vector2(720-point.x,point.y) if right else point)
	enc.routes.append(route)
	var actor:=SpawnEvent.new();actor.id=StringName(prefix);actor.enemy_id=def.id;actor.route_id=route.id;actor.at_seconds=at;actor.attack_at_seconds=fire
	wave.spawns.append(actor);return actor

static func _colony_barge(enc:CombatEncounter,wave:WaveDefinition,id:String,right:bool)->void:
	var points:=PackedVector2Array([Vector2(360,-55),Vector2(360,220),Vector2(360,220),Vector2(360,220),Vector2(360,220),Vector2(360,-55)])
	var owner:=_industrial(enc,wave,id+"_lead",&"barge",Enemy.Behavior.SALVAGE_BARGE,8,24.0,points,10.0,0.0,0.0,right)
	for i in [0,1]:
		var side:float=-1.0 if i==0 else 1.0
		var hold:=Vector2(360+180*side,310)
		var path:=PackedVector2Array([Vector2(360+22*side,220),hold,hold,hold,hold,Vector2(hold.x,-55)])
		var child:=_actor(enc,wave,id+("_flank" if i==0 else "_relief"),&"rook","base",path,6.0,3.05+i*2.0,2.8,right)
		var event:=WaveDefinition.EscortRelease.new();event.id=StringName(id+"_release%d"%i);event.owner_id=owner.id;event.escort_id=child.id;event.warning_at=2.0+i*2.0;event.release_at=2.8+i*2.0;wave.escort_releases.append(event)

# RC7 Crimson: a side-crossing silhouette enters from the opposite
# boundary and holds its genuine fan origin, never an invisible teleport.
static func _ghostwing(enc:CombatEncounter,wave:WaveDefinition,prefix:String,variant:String,at:float,right:bool)->SpawnEvent:
	var spec:=variant_spec(variant)
	if spec.is_empty():return null
	var points:=PackedVector2Array([Vector2(775,190),Vector2(165,235),Vector2(165,235),Vector2(165,235),Vector2(-55,210)])
	var actor:=_industrial(enc,wave,prefix,&"ghostwing",Enemy.Behavior.GHOSTWING,4+int(spec.health),18.0*float(spec.shape),points,6.0*float(spec.travel),at,float(roundi(3.0*float(spec.travel)*60))/60.0,right)
	var definition:EnemyDefinition=enc.enemies[-1];definition.sprite_size=72.0*float(spec.shape)
	return actor

# RC7 Hive simultaneous protected arrival: two actual fitted bays
# rather than another teleported group or Colony's staggered pod delivery.
static func _brood_convoy(enc:CombatEncounter,wave:WaveDefinition,id:String,variant:String,right:bool)->void:
	var spec:=variant_spec(variant)
	var points:=PackedVector2Array([Vector2(360,-55),Vector2(360,220),Vector2(360,220),Vector2(360,220),Vector2(360,-55)])
	var owner:=_industrial(enc,wave,id+"_carrier",&"brood_carrier",Enemy.Behavior.REINFORCEMENT_COURIER,8,28.0*float(spec.shape),points,8.0,0.0,3.4,false)
	owner.convoy_deployment=true;owner.field_shield_seconds=2.4
	var pattern:=preload("res://combat/strategy/brood_carrier_pattern.gd")
	var def:EnemyDefinition=enc.enemies[-1];def.sprite_size=80.0*float(spec.shape)
	for i in [0,1]:
		var origin:=pattern.bay(Vector2(360,220),def.radius,i)
		var side:float=-1.0 if i==0 else 1.0
		var hold:=Vector2(360+180*side,310)
		var exit:=Vector2(hold.x+(30.0 if right else -30.0),-55)
		var path:=PackedVector2Array([origin,hold,hold,hold,hold,exit])
		var child:=_actor(enc,wave,id+("_port" if i==0 else "_starboard"),&"rook","base",path,6.0,3.4+.05*(i+1),2.8,false)
		owner.reinforcement_ids.append(child.id)
	# Independent follow-up means an early carrier kill earns relief, not an empty packet.
	_rook(enc,wave,id+"_relief","base",1.2,right,true)

# RC7 Horizon packets: physical dual-lens pulse, a real Pylon/Lens
# interlock, and a visible Grappler/Scout endpoint pair. No anonymous
# source or fabricated projectile is used to achieve zone pressure.
static func _horizon(enc:CombatEncounter,wave:WaveDefinition,id:String,template:String,variant:String,right:bool)->void:
	var spec:=variant_spec(variant)
	if template=="horizon_wellwright":
		var points:=PackedVector2Array([Vector2(184,-55),Vector2(184,235),Vector2(184,235),Vector2(184,235),Vector2(84,-55)])
		_industrial(enc,wave,id+"_well",&"wellwright",Enemy.Behavior.WELLWRIGHT,8,34.0*maxf(1.0,float(spec.shape)),points,8.0,0.0,3.0,right)
		_rook(enc,wave,id+"_flank","base",1.4,right,true)
		_rook(enc,wave,id+"_relief","base",4.0,right)
	elif template=="horizon_pylon":
		var at:=Vector2(520,235)
		var primary:=PackedVector2Array([Vector2(at.x,-55),at,at,at,Vector2(at.x,-55)])
		var pylon:=_industrial(enc,wave,id+"_pylon",&"pylon",Enemy.Behavior.DRIFT_PYLON,6,24.0*float(spec.shape),primary,8.0,0.0,0.0,right)
		var origin:=Vector2(216,220)
		var secondary:=PackedVector2Array([Vector2(origin.x,-55),origin,origin,origin,Vector2(origin.x,-55)])
		var lens:=_industrial(enc,wave,id+"_lens",&"lens",Enemy.Behavior.TARGET,6,24.0,secondary,8.0,0.0,0.0,right)
		lens.field_shield_seconds=1.5
		pylon.controlled_attack_id=StringName(id+"_curve");pylon.escort_id=lens.id
		var event:=WaveDefinition.CurveEvent.new();event.attack_id=pylon.controlled_attack_id;event.emitter=lens.id;event.physical_origin=true;event.warning_at=2.5;event.lead=1.0;event.mirrored=right
		wave.curves=[event]
		_rook(enc,wave,id+"_relief","base",2.0,right,true)
	else:
		var at:=Vector2(180,230);var target:=Vector2(400,360)
		var primary:=PackedVector2Array([Vector2(at.x,-55),at,at,at,Vector2(at.x,-55)])
		var secondary:=PackedVector2Array([Vector2(target.x,-55),target,target,target,Vector2(target.x,-55)])
		var grappler:=_industrial(enc,wave,id+"_grappler",&"grappler",Enemy.Behavior.GRAPPLER,6,21.0*float(spec.shape),primary,8.0,0.0,0.0,right)
		var scout:=_industrial(enc,wave,id+"_scout",&"scout",Enemy.Behavior.TARGET,3,16.0,secondary,8.0,0.0,0.0,right)
		var event:=WaveDefinition.Tether.new();event.id=StringName(id+"_tether");event.owner_id=grappler.id;event.anchor_id=scout.id;event.warning_at=2.5;event.warning_seconds=1.2;event.active_seconds=.8
		event.from_x=720-at.x if right else at.x;event.to_x=720-target.x if right else target.x;event.top=740;event.bottom=916;event.width=18;event.escape_x=140 if right else 580
		wave.tethers=[event]
		_rook(enc,wave,id+"_relief","base",2.0,right,true)

# RC7 Armada: combine learned fitted sources, not another same-looking
# fleet packet. Every new lead has an actual finite commitment/exit.
static func _armada(enc:CombatEncounter,wave:WaveDefinition,id:String,template:String,variant:String,right:bool)->void:
	var spec:=variant_spec(variant)
	if template=="armada_dreadnought":
		var points:=PackedVector2Array([Vector2(570,-55),Vector2(570,235),Vector2(570,235),Vector2(570,235),Vector2(570,235),Vector2(570,235),Vector2(775,210)])
		_industrial(enc,wave,id+"_dread",&"dreadnought",Enemy.Behavior.DREADNOUGHT,10,36*float(spec.shape),points,10.5,0.0,3.0,right)
		_rook(enc,wave,id+"_flank","base",.5,right)
		_rook(enc,wave,id+"_relief","base",4.1,right,true)
	elif template=="armada_broadside":
		var at:=Vector2(520,235)
		var points:=PackedVector2Array([Vector2(at.x,-55),at,at,at,Vector2(775,210)])
		var ship:=_industrial(enc,wave,id+"_broadside",&"broadside",Enemy.Behavior.BROADSIDE,12,36*float(spec.shape),points,7.5,0.0,3.0,right)
		ship.broadside_lanes=PackedVector2Array([Vector2(16 if right else -16,24),Vector2(-16 if right else 16,24)])
		_rook(enc,wave,id+"_flank","base",1.3,right)
		_needle(enc,wave,id+"_needle","light",3.3,right)
	else:
		# The actual screen opens on the owner's right. Mirrored encounters
		# move the pair together, not a fictional inverted screen.
		var x:=498.0 if right else 180.0
		var point:=Vector2(x,300);var mate:=Vector2(x+42,270)
		var owner_path:=PackedVector2Array([Vector2(x,-55),point,point,point,Vector2(x-60,240),Vector2(x-60,-55)])
		var mate_path:=PackedVector2Array([Vector2(mate.x,-55),mate,mate,mate,Vector2(mate.x-62,220),Vector2(mate.x-62,-55)])
		var owner:=_industrial(enc,wave,id+"_bulwark",&"bulwark",Enemy.Behavior.BULWARK,8,22,owner_path,8.0,0.0,0.0,false)
		var ally:=_industrial(enc,wave,id+"_ally",&"rook",Enemy.Behavior.ROOK,8,14,mate_path,8.0,0.0,3.0,false)
		owner.protected_spawn_ids=[ally.id];owner.protection_starts_at_seconds=1.6;owner.protection_seconds=2.0
		_rook(enc,wave,id+"_relief","base",4.1,right,true)

static func _needle(enc:CombatEncounter,wave:WaveDefinition,prefix:String,variant:String,at:float,right:bool)->SpawnEvent:
	return _actor(enc,wave,prefix,&"needle",variant,PackedVector2Array([Vector2(540,-45),Vector2(540,230),Vector2(550,250),Vector2(620,880),Vector2(760,1010)]),5.6,at,2.8,right,2.8)

static func _wraith_cross(enc:CombatEncounter,wave:WaveDefinition,prefix:String,at:float,right:bool,variant:="base")->SpawnEvent:
	# A visible offscreen lead, followed by a real sweep through center
	# at the ship line and a retreat upward. The projectile cannot simply
	# erase the contact geometry from an unmoving center gun.
	return _actor(enc,wave,prefix,&"wraith",variant,PackedVector2Array([Vector2(-60,835),Vector2(-60,835),Vector2(270,864),Vector2(450,864),Vector2(780,610)]),5.2,at,0.0,right)

static func _ambush_rook(enc:CombatEncounter,wave:WaveDefinition,prefix:String,at:float,right:bool)->SpawnEvent:
	# Two identical entrance points keep the hull stationary through its
	# reveal clock; after full reveal the existing route advances from
	# that same position, without a visible position snap.
	var actor:=_actor(enc,wave,prefix,&"rook","base",PackedVector2Array([Vector2(64,238),Vector2(64,238),Vector2(218,285),Vector2(265,310),Vector2(-45,245)]),6.4,at,3.4,right)
	var mark:=AmbushEvent.new();mark.spawn_id=actor.id;mark.set("side",1 if right else 0)
	mark.reveal_start=.55;mark.reveal_end=1.25;mark.first_attack=3.4
	wave.ambushes.append(mark)
	return actor

static func _hive_group(enc:CombatEncounter,wave:WaveDefinition,id:String,variant:String,right:bool,cross:bool)->void:
	var leader:=_actor(enc,wave,id+"_leader",&"signal",variant,PackedVector2Array([Vector2(360,-45),Vector2(360,270),Vector2(360,330),Vector2(360,330),Vector2(360,-45)]),7.8,.9,0,right)
	var points:=PackedVector2Array([Vector2(-45,230),Vector2(180,300),Vector2(220,350),Vector2(220,350),Vector2(-45,230)])
	var left:=_actor(enc,wave,id+"_left",&"escort","base",points,7.2,0.0,0,right)
	var second:=_actor(enc,wave,id+"_right",&"escort","base",points,7.2,.3,0,not right)
	var group:=ConductorGroup.new()
	group.coordinator=leader.id;group.escorts=[left.id,second.id];group.withdraw_on_coordinator_loss=[left.id,second.id]
	group.first_cue=1.8;group.lead=.8;group.rest=4.8 if cross else 1.4;group.finite_exit_withdrawal=true
	wave.groups=[group]
	if cross:_wraith_cross(enc,wave,id+"_sweep",3.9,right)
	else:_rook(enc,wave,id+"_relief","base",4.4,right,true)

static func _lens_pair(enc:CombatEncounter,wave:WaveDefinition,id:String,variant:String,right:bool,cross:bool)->void:
	var points:=PackedVector2Array([Vector2(216,220),Vector2(216,220),Vector2(216,220),Vector2(260,345),Vector2(-55,245)])
	for i in [0,1]:
		var mirror:=right if i==0 else not right
		var at:=2.0*float(i)
		var actor:=_actor(enc,wave,id+"_lens"+str(i),&"lens",variant if i==0 else "base",points,6.4,at,0,mirror)
		actor.field_shield_seconds=1.35
		var event:=preload("res://combat/encounters/curve_event.gd").new();event.emitter=actor.id;event.physical_origin=true
		event.warning_at=.8 if i==0 else 3.0;event.lead=1.25;event.mirrored=mirror
		wave.curves.append(event)
	if cross:_wraith_cross(enc,wave,id+"_sweep",4.1,right)
	else:_rook(enc,wave,id+"_relief",variant,3.8,right,true)

# Original Armada has no Guard/Courier; import only their existing role
# definitions (not Remix's required reward or wave). New actors and routes
# are finite actual candidates with their conditional reserve paid upfront.
static func _fleet_orders(enc:CombatEncounter,wave:WaveDefinition,id:String,variant:String,right:bool,screen:bool)->void:
	var guard:=_actor(enc,wave,id+"_guard",&"guard",variant,PackedVector2Array([Vector2(300,-50),Vector2(300,535),Vector2(300,535),Vector2(355,510),Vector2(-55,360)]),8.0,0.0,0,right)
	guard.plate_normals=PackedVector2Array([Vector2(.65 if right else -.65,.76),Vector2(-.65 if right else .65,.76)])
	guard.plate_hold_seconds=1.5;guard.plate_recovery_seconds=.9
	var courier:=_actor(enc,wave,id+"_courier",&"courier","base",PackedVector2Array([Vector2(355,-45),Vector2(355,300),Vector2(300,300),Vector2(310,330),Vector2(760,240)]),6.8,.4,3.8,right)
	var port:=_rook(enc,wave,id+"_port","base",4.4,right)
	var starboard:=_rook(enc,wave,id+"_starboard","base",5.2,right,true)
	courier.reinforcement_ids=[port.id,starboard.id]
	if screen:_wraith_cross(enc,wave,id+"_relief",1.25,not right)
	else:_rook(enc,wave,id+"_relief","base",.55,right,true)

static func _bullet_wings(enc:CombatEncounter,wave:WaveDefinition,id:String,right:bool)->void:
	var left:=PackedVector2Array([Vector2(105,-40),Vector2(105,330),Vector2(105,330),Vector2(140,365),Vector2(-45,260)])
	var outer:=PackedVector2Array([Vector2(225,-40),Vector2(225,300),Vector2(225,300),Vector2(195,330),Vector2(-45,240)])
	_actor(enc,wave,id+"_left",&"rook","base",left,5.6,0.0,2.1,right)
	_actor(enc,wave,id+"_opposed",&"rook","base",left,5.6,.2,2.1,not right)
	_actor(enc,wave,id+"_inner",&"rook","base",outer,5.6,.5,2.4,right)

## New templates own only finite named, no-reward entrants. No copied
## carrier, no free budget, no minimum_survival_seconds, no hidden actor.
static func add_packet(enc:CombatEncounter,id:String,template:String,variant:String,right:bool)->WaveDefinition:
	if id.is_empty() or template not in TEMPLATES or variant not in VARIANTS:return null
	if enc.waves.any(func(w):return w.id==id):return null
	var wave:=WaveDefinition.new();wave.id=StringName(id)
	var clear:=WaveClear.new();clear.id=StringName(id+"_clear");enc.clear_conditions.append(clear);wave.clear_id=clear.id
	if template=="bullet_wings":
		_bullet_wings(enc,wave,id,right)
		return wave
	if template=="bullet_curve":
		_lens_pair(enc,wave,id,"base",right,true)
		return wave
	if template in ["fleet_orders","fleet_screen"]:
		_fleet_orders(enc,wave,id,variant,right,template=="fleet_screen")
		return wave
	if template in ["lens_escort","lens_cross"]:
		_lens_pair(enc,wave,id,variant,right,template=="lens_cross")
		return wave
	if template in ["hive_assembly","hive_cross"]:
		_hive_group(enc,wave,id,variant,right,template=="hive_cross")
		return wave
	if template in ["armada_dreadnought","armada_broadside","armada_bulwark"]:
		_armada(enc,wave,id,template,variant,right);return wave
	if template in ["horizon_wellwright","horizon_pylon","horizon_grappler"]:
		_horizon(enc,wave,id,template,variant,right);return wave
	if template=="brood_convoy":
		_brood_convoy(enc,wave,id,variant,right);return wave
	if template=="colony_barge":
		_colony_barge(enc,wave,id,right);return wave
	if template=="colony_tender":
		var points:=PackedVector2Array([Vector2(215,-55),Vector2(215,220),Vector2(215,220),Vector2(215,220),Vector2(215,220),Vector2(215,-55)])
		var owner:=_industrial(enc,wave,id+"_lead",&"rail",Enemy.Behavior.RAIL_TENDER,6,24,points,7.5,0.0,1.6,right)
		owner.controlled_attack_id=StringName(id+"_rail")
		var spec:=variant_spec(variant);var def:EnemyDefinition=enc.enemies[-1]
		def.health=6+int(spec.health);def.radius*=float(spec.shape);def.sprite_size*=float(spec.shape)
	elif template=="colony_mine":
		var points:=PackedVector2Array([Vector2(184,-55),Vector2(184,250),Vector2(184,250),Vector2(184,250),Vector2(184,-55)])
		var mine:=_industrial(enc,wave,id+"_lead",&"mine",Enemy.Behavior.MINE_LAYER,5,21,points,6.0,0.0,2.8,right)
		mine.mine_width=60;mine.mine_fuse=.8;mine.mine_duration=.5
		var spec:=variant_spec(variant);var def:EnemyDefinition=enc.enemies[-1]
		def.health=6+int(spec.health);def.radius*=float(spec.shape);def.sprite_size*=float(spec.shape)
	elif template=="colony_mender":
		var points:=PackedVector2Array([Vector2(536,-55),Vector2(536,260),Vector2(536,260),Vector2(536,260),Vector2(536,-55)])
		var mender:=_industrial(enc,wave,id+"_lead",&"mender",Enemy.Behavior.MENDER,5,20,points,8.0,0.0,5.8,right)
		mender.escort_id=StringName(id+"_relief");mender.repair_fraction=.2;mender.repair_range=120
	elif template in ["ghost_reentry","ghost_cross"]:
		if _ghostwing(enc,wave,id+"_lead",variant,0.0,right)==null:return null
	elif template=="picket_sweep":
		if _picket(enc,wave,id+"_lead",variant,0.0,right)==null:return null
	elif _rook(enc,wave,id+"_lead",variant,0.0,right)==null:return null
	match template:
		"picket_patrol":
			_picket(enc,wave,id+"_flank","base",1.3,right,true)
			_rook(enc,wave,id+"_relief","base",4.1,right)
		"patrol_pair":
			_rook(enc,wave,id+"_flank","base",1.3,right,true)
			_rook(enc,wave,id+"_relief","base",4.1,right)
		"colony_mine","colony_mender","pincer_dive":
			_needle(enc,wave,id+"_needle","light",1.15,right)
			_rook(enc,wave,id+"_relief","base",4.2,right,true)
		"colony_tender","picket_sweep","side_pressure","gantry_rail":
			_wraith_cross(enc,wave,id+"_sweep",1.3,right)
			_rook(enc,wave,id+"_relief","base",4.1,right,true)
			if template in ["gantry_rail","colony_tender"]:
				var rail:=preload("res://combat/encounters/rail_pulse.gd").new()
				rail.left=290.0 if right else 0.0;rail.right=720.0 if right else 430.0
				rail.warning_at=.8;rail.warning_seconds=1.5;rail.active_seconds=.65
				if template=="colony_tender":
					rail.attack_id=StringName(id+"_rail")
					rail.warning_at=2.4;rail.warning_seconds=.75;rail.active_seconds=.5
				rail.escape_x=110.0 if right else 610.0
				wave.rails=[rail]
		"ghost_reentry","nebula_reentry":
			_ambush_rook(enc,wave,id+"_ambush",2.0,not right)
			_needle(enc,wave,id+"_needle","light",3.3,right)
		"ghost_cross","nebula_cross":
			_ambush_rook(enc,wave,id+"_ambush",1.3,right)
			_wraith_cross(enc,wave,id+"_sweep",3.0,right,"fast_path")
		"relay_choice","relay_tight":
			var relay:=_actor(enc,wave,id+"_relay",&"relay","base",PackedVector2Array([Vector2(300,-45),Vector2(300,238),Vector2(300,238),Vector2(300,-45)]),4.8,0.75,0.0,right)
			relay.protected_spawn_ids=[StringName(id+"_lead")]
			relay.protection_starts_at_seconds=1.6;relay.protection_seconds=2.2
			_rook(enc,wave,id+"_relief","base",3.55 if template=="relay_tight" else 4.0,right,true)
	return wave

const SWEEP_FLIGHT_SCRIPT:=preload("res://combat/encounters/flight_route.gd")

static func _sweep(spawn:SpawnEvent,route:FlightRoute,enemy:EnemyDefinition)->Dictionary:
	var start:=99999;var finish:=-1;var band:=Vector2(INF,-INF)
	var is_wraith:=enemy.behavior==Enemy.Behavior.WRAITH
	var from_tick:=0 if is_wraith else floori(spawn.attack_at_seconds*60.0)
	var to_tick:=ceili(route.travel_seconds*60.0) if is_wraith else ceili((spawn.attack_at_seconds+spawn.dive_seconds)*60.0)
	# The exact authored route samples the same pose at adjacent tick boundaries.
	# Reuse only within this call; unknown script variants retain the reference.
	if route.get_script()!=SWEEP_FLIGHT_SCRIPT or route.points.size()<2 or not is_finite(route.travel_seconds) or route.travel_seconds<=0.0:return _sweep_reference(spawn,route,enemy)
	for point in route.points:
		if not point.is_finite():return _sweep_reference(spawn,route,enemy)
	if to_tick<=from_tick:return {}
	var previous:=route.position_at(float(from_tick)/60.0)
	for tick in range(from_tick,maxi(from_tick,to_tick)):
		var a:=previous;var b:=route.position_at(float(tick+1)/60.0)
		previous=b
		if minf(a.y,b.y)>864.0+enemy.radius+12.0 or maxf(a.y,b.y)<864.0-enemy.radius-12.0:continue
		if maxf(a.x,b.x)<72.0-enemy.radius-12.0 or minf(a.x,b.x)>648.0+enemy.radius+12.0:continue
		start=mini(start,roundi(spawn.at_seconds*60)+tick);finish=maxi(finish,roundi(spawn.at_seconds*60)+tick+1)
		band.x=minf(band.x,minf(a.x,b.x)-enemy.radius);band.y=maxf(band.y,maxf(a.x,b.x)+enemy.radius)
	if finish<0:return {}
	return {"id":spawn.id,"kind":&"dive","span":Vector2i(start,finish),"band":band,"cue":roundi(spawn.at_seconds*60) if is_wraith else roundi((spawn.at_seconds+spawn.attack_at_seconds-Threat.NEEDLE_WARNING)*60),"independent":true,"closure":false}

static func _sweep_reference(spawn:SpawnEvent,route:FlightRoute,enemy:EnemyDefinition)->Dictionary:
	var start:=99999;var finish:=-1;var band:=Vector2(INF,-INF)
	var is_wraith:=enemy.behavior==Enemy.Behavior.WRAITH
	var from_tick:=0 if is_wraith else floori(spawn.attack_at_seconds*60.0)
	var to_tick:=ceili(route.travel_seconds*60.0) if is_wraith else ceili((spawn.attack_at_seconds+spawn.dive_seconds)*60.0)
	for tick in range(from_tick,maxi(from_tick,to_tick)):
		var a:=route.position_at(float(tick)/60.0);var b:=route.position_at(float(tick+1)/60.0)
		if minf(a.y,b.y)>864.0+enemy.radius+12.0 or maxf(a.y,b.y)<864.0-enemy.radius-12.0:continue
		if maxf(a.x,b.x)<72.0-enemy.radius-12.0 or minf(a.x,b.x)>648.0+enemy.radius+12.0:continue
		start=mini(start,roundi(spawn.at_seconds*60)+tick);finish=maxi(finish,roundi(spawn.at_seconds*60)+tick+1)
		band.x=minf(band.x,minf(a.x,b.x)-enemy.radius);band.y=maxf(band.y,maxf(a.x,b.x)+enemy.radius)
	if finish<0:return {}
	return {"id":spawn.id,"kind":&"dive","span":Vector2i(start,finish),"band":band,"cue":roundi(spawn.at_seconds*60) if is_wraith else roundi((spawn.at_seconds+spawn.attack_at_seconds-Threat.NEEDLE_WARNING)*60),"independent":true,"closure":false}

## Conservative envelopes from the actual source path and attack clock.
## A Rook's moving barrel reserves its entire telegraph-width sweep, and
## real projectile travel through the field; no synthetic safe bands.
static func legality(wave:WaveDefinition,catalog:Catalog,strategy:Dictionary={})->Dictionary:
	if not clean_count_ingress(wave,catalog):return _bad("Additional physical sources overlap their hulls for a quarter second")
	var hazards:Array[Dictionary]=[];var meaningful:Array[Vector2i]=[];var duration:=0
	var group_count:=wave.groups.size()
	var safe_x:=360.0
	var wide_picket:=false
	var moving_picket:=false
	var ambushes:={}
	for a in wave.ambushes:ambushes[a.spawn_id]=a
	for spawn in wave.spawns:
		var route:FlightRoute=catalog.routes.get(spawn.route_id)
		var enemy:EnemyDefinition=catalog.enemies.get(spawn.enemy_id)
		if route==null or enemy==null or not route.exits_on_completion or (not spawn.reward_id.is_empty() and spawn.id not in strategy.get("physical_reward",[])) or spawn.jammed_intent:return _bad("Unpriced, hidden, infinite or reward-bearing dynamic entrant")
		if route.points.size()<2 or route.travel_seconds<=0.0:return _bad("No finite real route")
		var ambush:AmbushEvent=ambushes.get(spawn.id)
		var reveal_shift:=0.0 if ambush==null else ambush.reveal_start
		if ambush!=null:
			if enemy.behavior!=Enemy.Behavior.ROOK or ambush.first_attack-ambush.reveal_end<Threat.ROOK_WARNING or route.points[0]!=route.points[1]:return _bad("Actual marked actor requires full reaction and fixed entry pose")
		var start:=roundi(spawn.at_seconds*60);var finish:=ceili((spawn.at_seconds+route.travel_seconds+reveal_shift)*60)
		duration=maxi(duration,finish)
		meaningful.append(Vector2i(start,finish))
		if not spawn.demonstration_module.is_empty():
			if ambush!=null or strategy.get("rook_first",{}).has(spawn.id):return _bad("Demo has a fixed visible commitment")
			var module:=spawn.demonstration_module
			# A defensive cone removes player shots; it is not an invented damaging lane.
			if module==Demo.INTERCEPT:continue
			for i in Demo.count(module):
				var fire:=spawn.attack_at_seconds+i*Demo.interval(module)
				var f:=roundi((spawn.at_seconds+fire)*60.0)
				var cue:=roundi((spawn.at_seconds+fire-Demo.warning(module))*60.0)
				var muzzle:=route.position_at(fire)+Vector2(0,enemy.radius)
				var envelope:=Demo.envelope(module,i,muzzle,960.0+strategy.get("tail_margin",0.0))
				if envelope.is_empty():return _bad("Missing actual demo envelope")
				var e:=f+ceili(envelope.seconds*60)+1
				hazards.append({"id":StringName("%s:demo%d"%[spawn.id,i]),"kind":&"rail" if module in [Demo.THREADBEAM,Demo.ANCHOR] else &"projectile","span":Vector2i(f,e),"band":envelope.band,"cue":cue,"independent":true,"closure":module in [Demo.THREADBEAM,Demo.ANCHOR]})
				meaningful.append(Vector2i(cue,e));duration=maxi(duration,e)
			continue
		match enemy.behavior:
			Enemy.Behavior.BROADSIDE:
				if enemy.model_id!=&"broadside" or spawn.broadside_lanes.size()!=2 or spawn.attack_at_seconds<Threat.ROOK_WARNING+.5 or ambush!=null:return _bad("Broadside needs two visible fitted lane ports")
				var count:=0;var fire:=spawn.attack_at_seconds
				var rate:=spawn.firing_rate_multiplier
				var clocks:=DirectCadence.clocks(spawn,route,enemy.behavior,rate)
				while fire<route.travel_seconds-.000001:
					if count>=clocks.size():return _bad("Broadside has more than its finite volleys")
					var lane:=spawn.broadside_lanes[DirectCadence.pattern_index(count,rate)]
					if absf(lane.x)+lane.y*.5>enemy.radius:return _bad("Broadside warning or muzzle outside fitted hull")
					var at:=route.position_at(fire)
					var muzzle:=at+Vector2(lane.x,enemy.radius)
					if not Field.CLASSIC.has_point(muzzle-Vector2(lane.y*.5,0)) or not Field.CLASSIC.has_point(muzzle+Vector2(lane.y*.5,0)):return _bad("Broadside outside visible field")
					for tick in range(floori((fire-Threat.ROOK_WARNING)*60),ceili(fire*60)+1):
						if route.position_at(float(tick)/60).distance_to(at)>.01:return _bad("Broadside moves during committed warning")
					var f:=roundi((spawn.at_seconds+fire)*60.0);var cue:=roundi((spawn.at_seconds+fire-Threat.ROOK_WARNING)*60.0)
					var e:=f+ceili(maxf(0.0,960+strategy.get("tail_margin",0.0)-muzzle.y)/440.0*60)+1
					var hazard:={"id":StringName("%s:broadside%d"%[spawn.id,count]),"kind":&"projectile","span":Vector2i(f,e),"band":Vector2(muzzle.x-lane.y*.5,muzzle.x+lane.y*.5),"cue":cue,"independent":true,"closure":false}
					if rate==2:hazard.channel=spawn.id
					hazards.append(hazard)
					meaningful.append(Vector2i(cue,e));duration=maxi(duration,e)
					count+=1;fire=(clocks[count] if count<clocks.size() else INF) if rate==2 or spawn.firing_interval_scale<1.0 else fire+Threat.ROOK_INTERVAL
				if count!=clocks.size() or route.travel_seconds<clocks.back()+.5:return _bad("Broadside requires finite alternating visible commitments and recovery")
			Enemy.Behavior.DRIFT_PYLON:
				var owned:=wave.curves.filter(func(ev):return ev.owned_by(spawn.controlled_attack_id))
				if enemy.model_id!=&"pylon" or owned.size() not in [1,2]:return _bad("Pylon lacks exact owned curves")
				for event:WaveDefinition.CurveEvent in owned:
					if not event.physical_origin or not event.additional_mirrors.is_empty() or event.emitter!=spawn.escort_id or event.lead<.6:return _bad("Pylon must assist one physical visible Lens")
					var local_start:=event.warning_at-spawn.at_seconds
					var local_commit:=local_start+event.lead
					if local_start<.5 or local_commit>=route.travel_seconds:return _bad("Pylon cannot charge outside its lifetime")
					var at:=route.position_at(local_start)
					if not Field.CLASSIC.has_point(at):return _bad("Pylon hidden during charge")
					for tick in range(floori(local_start*60),ceili(local_commit*60)+1):
						if route.position_at(float(tick)/60).distance_to(at)>.01:return _bad("Pylon moves during physical charge")
			Enemy.Behavior.GRAPPLER:
				var owned:=wave.tethers.filter(func(t):return t.owner_id==spawn.id)
				if enemy.model_id!=&"grappler" or owned.size() not in [1,2]:return _bad("Grappler lacks exact finite tether")
			Enemy.Behavior.WELLWRIGHT:
				for index in Wellwright.count(spawn.firing_rate_multiplier):
					var fire:=Wellwright.clock(spawn.attack_at_seconds,index,spawn.firing_rate_multiplier,spawn.firing_interval_scale)
					var f:=roundi((spawn.at_seconds+fire)*60.0)
					var cue:=roundi((spawn.at_seconds+fire-Wellwright.WARNING)*60.0)
					var e:=ceili((spawn.at_seconds+fire+Wellwright.DURATION)*60.0)
					var lens:=Wellwright.lens(route.position_at(fire),enemy.radius,Wellwright.phase(index,spawn.firing_rate_multiplier))
					hazards.append({"id":StringName("%s:well%d"%[spawn.id,index]),"kind":&"rail","span":Vector2i(f,e),"band":Vector2(lens.x-Wellwright.WIDTH*.5,lens.x+Wellwright.WIDTH*.5),"cue":cue,"independent":true,"closure":true})
					meaningful.append(Vector2i(cue,e));duration=maxi(duration,e)
			Enemy.Behavior.DREADNOUGHT,Enemy.Behavior.GHOSTWING,Enemy.Behavior.PICKET:
				var rate:=spawn.firing_rate_multiplier
				var clocks:=DirectCadence.clocks(spawn,route,enemy.behavior,rate)
				for index in clocks.size():
					var fire:=clocks[index]
					var f:=roundi((spawn.at_seconds+fire)*60.0)
					var cue:=roundi((spawn.at_seconds+fire-DirectCadence.warning(enemy.behavior))*60.0)
					var muzzle:=route.position_at(fire)+Vector2(0,enemy.radius)
					var bottom:=960.0+float(strategy.get("tail_margin",0.0))
					var envelope:Dictionary
					var kind:String
					match enemy.behavior:
						Enemy.Behavior.DREADNOUGHT:
							envelope=Dreadnought.envelope(route.position_at(fire),enemy.radius,DirectCadence.pattern_index(index,rate),bottom)
							kind="dreadnought%d"%index
						Enemy.Behavior.GHOSTWING:
							envelope=Ghostwing.envelope(muzzle,bottom)
							kind="ghostwing" if rate==1 else "ghostwing%d"%index
						Enemy.Behavior.PICKET:
							envelope=Picket.envelope(muzzle,bottom,enemy.picket_aim_slope)
							wide_picket=wide_picket or enemy.picket_aim_slope>0.0
							moving_picket=moving_picket or enemy.picket_aim_slope>=.35
							kind="picket" if rate==1 else "picket%d"%index
					var e:=f+ceili(envelope.seconds*60)+1
					var hazard:={"id":StringName("%s:%s"%[spawn.id,kind]),"kind":&"projectile","span":Vector2i(f,e),"band":envelope.band,"cue":cue,"independent":true,"closure":false}
					if rate==2:hazard.channel=spawn.id
					hazards.append(hazard)
					meaningful.append(Vector2i(cue,e));duration=maxi(duration,e)
			Enemy.Behavior.ROOK:
				var fire:=spawn.attack_at_seconds if ambush==null else ambush.first_attack
				var first_override:float=strategy.get("rook_first",{}).get(spawn.id,-1.0)
				var original_next:=fire+Threat.ROOK_INTERVAL*spawn.firing_interval_scale
				var fast:=spawn.firing_rate_multiplier==2
				var interval:=Threat.ROOK_INTERVAL*spawn.firing_interval_scale/float(spawn.rook_cadence_multiplier*spawn.firing_rate_multiplier) if fast else Threat.ROOK_INTERVAL*spawn.firing_interval_scale
				var cadence:=preload("res://combat/strategy/rook_cadence.gd")
				var clocks:Array[float]=[]
				var rate_last:=INF
				if (fast or spawn.firing_interval_scale<1.0) and first_override>=0.0:
					var finite:=cadence.visible_clocks(fire,route,spawn.rook_cadence_multiplier,spawn.firing_rate_multiplier,reveal_shift,spawn.firing_interval_scale)
					if finite.is_empty():return _bad("No commanded doubled clocks")
					rate_last=finite.back()
				if (fast or spawn.firing_interval_scale<1.0) and first_override<0.0:
					clocks=cadence.visible_clocks(fire,route,spawn.rook_cadence_multiplier,spawn.firing_rate_multiplier,reveal_shift,spawn.firing_interval_scale)
					if clocks.is_empty():return _bad("Missing doubled finite Rook clocks")
					fire=clocks[0]
				elif spawn.rook_cadence_multiplier>1:
					if first_override>=0.0 or ambush!=null:return _bad("Conflicting finite Rook cadence")
					clocks=cadence.clocks(spawn.attack_at_seconds,route.travel_seconds,spawn.rook_cadence_multiplier,spawn.firing_interval_scale)
					if clocks.is_empty():return _bad("Missing finite cadence clocks")
				if first_override>=0.0:
					if ambush!=null or first_override>=original_next-Threat.ROOK_WARNING:return _bad("Invalid uncommitted first Rook clock")
					fire=first_override
					if fast:original_next=maxf(spawn.attack_at_seconds+interval,first_override+interval)
				var count:=0
				while fire<route.travel_seconds+reveal_shift-0.000001:
					var f:=roundi((spawn.at_seconds+fire)*60.0)
					var cue:=roundi((spawn.at_seconds+fire-Threat.ROOK_WARNING)*60.0)
					var muzzle:=route.position_at(fire-reveal_shift)+Vector2(0,enemy.radius)
					if route.position_at(fire-Threat.ROOK_WARNING-reveal_shift).y<0.0:return _bad("Hidden Rook warning")
					var low:=INF;var high:=-INF
					for i in range(cue,f+1):
						var pos:=route.position_at(float(i)/60-spawn.at_seconds-reveal_shift)
						low=minf(low,pos.x);high=maxf(high,pos.x)
					var e:=f+ceili(maxf(0.0,960+strategy.get("tail_margin",0.0)-muzzle.y)/440.0*60)+1
					var hazard:={"id":StringName("%s:%d"%[spawn.id,count]),"kind":&"projectile","span":Vector2i(f,e),"band":Vector2(low-14,high+14),"cue":cue,"independent":true,"closure":false}
					if fast:hazard.channel=spawn.id
					hazards.append(hazard)
					meaningful.append(Vector2i(cue,e));duration=maxi(duration,e)
					count+=1
					if ((fast or spawn.firing_interval_scale<1.0) and first_override<0.0) or spawn.rook_cadence_multiplier>1:fire=clocks[count] if count<clocks.size() else INF
					elif count==1 and first_override>=0.0:fire=original_next
					else:fire+=interval
					if fire>rate_last+.000001:fire=INF
				if count==0:return _bad("Rook never presents a real threat")
			Enemy.Behavior.NEEDLE:
				if route.position_at(spawn.attack_at_seconds-Threat.NEEDLE_WARNING).y<0.0:return _bad("Hidden Needle cue")
				var sweep:=_sweep(spawn,route,enemy)
				if sweep.is_empty():return _bad("Needle path never threatens player line")
				hazards.append(sweep)
			Enemy.Behavior.WRAITH:
				if route.points[0]!=route.points[1]:return _bad("Wraith needs visible side entry lead")
				var sweep:=_sweep(spawn,route,enemy)
				if sweep.is_empty():return _bad("Missing actual Wraith crossing")
				hazards.append(sweep)
				safe_x=610.0 if route.points[0].x<360 else 110.0
			Enemy.Behavior.MENDER:
				var target:SpawnEvent
				for candidate in wave.spawns:
					if candidate.id==spawn.escort_id:target=candidate;break
				if enemy.model_id!=&"mender" or target==null or spawn.repair_fraction<=0.0 or spawn.repair_fraction>.2 or spawn.attack_at_seconds<.85 or spawn.attack_at_seconds>=route.travel_seconds:return _bad("Invalid actual bounded Mender")
				var target_route:FlightRoute=catalog.routes[target.route_id]
				var commit:=spawn.at_seconds+spawn.attack_at_seconds
				var at:=route.position_at(spawn.attack_at_seconds)
				var mate:=target_route.position_at(commit-target.at_seconds)
				if target.at_seconds>commit or target.at_seconds+target_route.travel_seconds<=commit or not Field.CLASSIC.has_point(at) or not Field.CLASSIC.has_point(mate) or at.distance_to(mate)>spawn.repair_range:return _bad("Mender target outside physical range at commitment")
			Enemy.Behavior.MINE_LAYER:
				if spawn.id not in strategy.get("volatile_roles",[]) and enemy.model_id!=&"mine":return _bad("No verified role envelope")
				if enemy.model_id==&"mine" and (spawn.attack_at_seconds<.85 or spawn.mine_fuse<.6 or spawn.mine_duration>.75 or spawn.mine_width>84.0 or not Field.CLASSIC.has_point(route.position_at(spawn.attack_at_seconds)+Vector2(0,enemy.radius+22))):return _bad("Invalid finite source-visible Colony mine")
				for index in spawn.firing_rate_multiplier:
					var fire:=spawn.attack_at_seconds if index==0 else spawn.second_mine_clock()
					var cue:=roundi((spawn.at_seconds+fire-Threat.ROOK_WARNING)*60.0)
					var origin:=route.position_at(fire)+Vector2(0,enemy.radius+22)
					if fire>=route.travel_seconds or route.position_at(fire-Threat.ROOK_WARNING).y<0 or origin.y>864.0+12.0:return _bad("Hidden or nonthreatening finite mine")
					var f:=roundi((spawn.at_seconds+fire+spawn.mine_fuse)*60.0)
					var e:=ceili((spawn.at_seconds+fire+spawn.mine_fuse+spawn.mine_duration)*60.0)
					var id:=StringName("%s:mine"%spawn.id if index==0 else "%s:mine2"%spawn.id)
					hazards.append({"id":id,"kind":&"mine","span":Vector2i(f,e),"band":Vector2(origin.x-spawn.mine_width*.5,origin.x+spawn.mine_width*.5),"cue":cue,"independent":true,"closure":true})
					meaningful.append(Vector2i(cue,e));duration=maxi(duration,e)
			Enemy.Behavior.BASTION:
				if spawn.id not in strategy.get("volatile_roles",[]):return _bad("No verified role envelope")
				var fire:=spawn.attack_at_seconds
				var count:=0
				var rate:=spawn.firing_rate_multiplier
				var clocks:=DirectCadence.clocks(spawn,route,enemy.behavior,rate)
				while fire<route.travel_seconds-0.000001 and (rate==2 or spawn.expert_defense_cycles==0 or count<spawn.expert_defense_cycles):
					var f:=roundi((spawn.at_seconds+fire)*60.0)
					var cue:=roundi((spawn.at_seconds+fire-Threat.BASTION_WARNING)*60.0)
					var muzzle:=route.position_at(fire)+Vector2(0,enemy.radius)
					if route.position_at(fire-Threat.BASTION_WARNING).y<0 or cue<0:return _bad("Hidden heavy warning")
					var low:=INF;var high:=-INF
					for i in range(cue,f+1):
						var pos:=route.position_at(float(i)/60-spawn.at_seconds)
						low=minf(low,pos.x);high=maxf(high,pos.x)
					var e:=f+ceili(maxf(0.0,960+strategy.get("tail_margin",0.0)-muzzle.y)/480.0*60)+1
					var hazard:={"id":StringName("%s:heavy%d"%[spawn.id,count]),"kind":&"projectile","span":Vector2i(f,e),"band":Vector2(low-Threat.HEAVY_RADIUS,high+Threat.HEAVY_RADIUS),"cue":cue,"independent":true,"closure":false}
					if rate==2:hazard.channel=spawn.id
					hazards.append(hazard)
					meaningful.append(Vector2i(cue,e));duration=maxi(duration,e)
					count+=1;fire=(clocks[count] if count<clocks.size() else INF) if rate==2 else fire+spawn.attack_interval_seconds
				if count==0:return _bad("Heavy never presents a real threat")
			Enemy.Behavior.SCREEN_GUARD:
				if spawn.plate_normals.size()!=2 or spawn.plate_recovery_seconds<=0.0 or not wave.spawns.any(func(a):return not a.reinforcement_ids.is_empty()):return _bad("Unpriced independent Guard")
			Enemy.Behavior.REINFORCEMENT_COURIER:
				if spawn.reinforcement_ids.size()!=2:return _bad("Missing conditional reserve")
				var signal_at:=spawn.at_seconds+spawn.attack_at_seconds
				if route.position_at(spawn.attack_at_seconds-.6).y<0.0:return _bad("Hidden courier signal")
				for member_id in spawn.reinforcement_ids:
					var child:SpawnEvent
					for candidate in wave.spawns:
						if candidate.id==member_id:child=candidate;break
					if child==null or child.at_seconds<=signal_at or not child.reward_id.is_empty() or catalog.enemies[child.enemy_id].behavior!=Enemy.Behavior.ROOK:return _bad("Invalid reserved call actor")
			Enemy.Behavior.TARGET:
				if not wave.groups.any(func(g):return g.coordinator==spawn.id or spawn.id in g.escorts) and not wave.curves.any(func(ev):return ev.physical_origin and ev.emitter==spawn.id) and not wave.tethers.any(func(t):return t.anchor_id==spawn.id) and spawn.id not in strategy.get("paid_passive",[]) and spawn.demo_rail_panel_for.is_empty():return _bad("Passive unpriced free target")
			Enemy.Behavior.RAIL_TENDER:
				var owned:=wave.rails.filter(func(r):return r.owned_by(spawn.controlled_attack_id))
				if enemy.model_id!=&"rail" or owned.size() not in [1,2]:return _bad("Missing exact finite Tender rails")
				for rail:WaveDefinition.Rail in owned:
					var local_start:=spawn.attack_at_seconds if rail.cadence_parent_id.is_empty() else rail.warning_at-spawn.at_seconds-rail.cadence_charge_seconds
					var local_commit:=rail.warning_at-spawn.at_seconds
					var at:=route.position_at(local_start)
					if local_commit-local_start<.6 or local_commit>=route.travel_seconds or not Field.CLASSIC.has_point(at):return _bad("Hidden or too short Tender charge")
					for tick in range(floori(local_start*60),ceili(local_commit*60)+1):
						if route.position_at(float(tick)/60).distance_to(at)>.01:return _bad("Tender moves during physical charge")
			Enemy.Behavior.SALVAGE_BARGE:
				var releases:=wave.escort_releases.filter(func(r):return r.owner_id==spawn.id)
				if enemy.model_id!=&"barge" or releases.size()!=2:return _bad("Missing exact two paid finite Barge bays")
				for event:WaveDefinition.EscortRelease in releases:
					var children:=wave.spawns.filter(func(a):return a.id==event.escort_id)
					if children.size()!=1:return _bad("Missing Barge release child")
					var child:SpawnEvent=children[0]
					var child_def:EnemyDefinition=catalog.enemies[child.enemy_id]
					var child_path:FlightRoute=catalog.routes[child.route_id]
					var local:float=event.release_at-spawn.at_seconds
					var at:=route.position_at(local)
					if child_def.behavior!=Enemy.Behavior.ROOK or not child_path.exits_on_completion or child_path.points.size()<2 or not Field.CLASSIC.has_point(at) or local>=route.travel_seconds or event.release_at-event.warning_at<.6 or child.at_seconds-event.release_at>.6:return _bad("Invalid finite visible Barge release")
					var entry:=child_path.points[0]
					if entry.distance_to(at)>enemy.radius+24.0 or not Field.CLASSIC.has_point(entry):return _bad("Escort must leave actual bay")
					for tick in range(floori((event.warning_at-spawn.at_seconds)*60),ceili(local*60)+1):
						if route.position_at(float(tick)/60).distance_to(at)>.01:return _bad("Barge moves during bay commitment")
			Enemy.Behavior.BULWARK:
				group_count+=1
				if spawn.protected_spawn_ids.size()!=1:return _bad("Missing priced physical Bulwark ally")
			Enemy.Behavior.RELAY:
				group_count+=1
				if spawn.protected_spawn_ids.size()!=1:return _bad("Missing priced group target")
			_:return _bad("No verified role envelope")
	for index in wave.curves.size():
		var event:=wave.curves[index]
		if not event.physical_origin:return _bad("Unowned dynamic curve")
		var owner:SpawnEvent
		for spawn in wave.spawns:
			if spawn.id==event.emitter:owner=spawn;break
		if owner==null:return _bad("Missing real curve source")
		var route:FlightRoute=catalog.routes[owner.route_id]
		var at:=route.position_at(event.warning_at-owner.at_seconds)
		if event.lead<.6 or not Field.CLASSIC.has_point(at) or event.warning_at+event.lead>=owner.at_seconds+route.travel_seconds:return _bad("Invalid actual finite Lens commitment")
		for tick in range(floori((event.warning_at-owner.at_seconds)*60),ceili((event.warning_at+event.lead-owner.at_seconds)*60)+1):
			if route.position_at(float(tick)/60).distance_to(at)>.01:return _bad("Lens moves during physical warning")
		var curve:=preload("res://combat/encounters/gravity_curve.gd").new(event.mirrored)
		curve.origin=Vector2(720.0-at.x if event.mirrored else at.x,at.y)
		var f:=roundi((event.warning_at+event.lead)*60);var c:=roundi(event.warning_at*60)
		var start:=99999;var finish:=-1;var band:=Vector2(INF,-INF)
		for tick in range(1,91):
			var a:=curve.position_at(float(tick-1)/60);var b:=curve.position_at(float(tick)/60)
			if minf(a.y,b.y)>881 or maxf(a.y,b.y)<847:continue
			start=mini(start,f+tick-1);finish=maxi(finish,f+tick)
			band.x=minf(band.x,minf(a.x,b.x)-5);band.y=maxf(band.y,maxf(a.x,b.x)+5)
		if finish<0:return _bad("Missing actual curve contact geometry")
		var hazard:={"id":StringName("curve:%d"%index),"kind":&"curve","span":Vector2i(start,finish),"band":band,"cue":c,"independent":true,"closure":false}
		if wave.curves.any(func(other):return other.cadence_repeat and other.emitter==event.emitter):hazard.channel=owner.id
		hazards.append(hazard)
		meaningful.append(Vector2i(c,f+90));duration=maxi(duration,f+90)
	for group in wave.groups:
		var members:={}
		for spawn in wave.spawns:members[spawn.id]=spawn
		if not group.finite_exit_withdrawal or not members.has(group.coordinator):return _bad("Unverified finite conductor")
		var leader:SpawnEvent=members[group.coordinator]
		var leader_route:FlightRoute=catalog.routes[leader.route_id]
		var end_at:=leader.at_seconds+leader_route.travel_seconds
		if group.firing_rate_multiplier==2:
			for idx in group.escorts.size():
				var id:StringName=group.escorts[idx]
				var escort:SpawnEvent=members.get(id)
				if escort==null:return _bad("Missing conductor escort")
				var path:FlightRoute=catalog.routes[escort.route_id]
				var def:EnemyDefinition=catalog.enemies[escort.enemy_id]
				var clocks:=group.clocks(idx,minf(end_at,escort.at_seconds+path.travel_seconds),2)
				for index in clocks.size():
					var fire:=clocks[index]
					var cue:=fire-group.lead
					var f:=roundi(fire*60);var c:=roundi(cue*60)
					var muzzle:=path.position_at(fire-escort.at_seconds)+Vector2(0,def.radius)
					if path.position_at(cue-escort.at_seconds).y<0:return _bad("Conductor warning hidden")
					var low:=INF;var high:=-INF
					for i in range(c,f+1):
						var point:=path.position_at(float(i)/60-escort.at_seconds)
						low=minf(low,point.x);high=maxf(high,point.x)
					var e:=f+ceili(maxf(0.0,960+strategy.get("tail_margin",0.0)-muzzle.y)/440.0*60)+1
					hazards.append({"id":StringName("%s:group%d"%[id,index]),"channel":id,"kind":&"projectile","span":Vector2i(f,e),"band":Vector2(low-5,high+5),"cue":c,"independent":true,"closure":false})
					meaningful.append(Vector2i(c,e));duration=maxi(duration,e)
			continue
		var cue:=group.first_cue;var count:=0
		while cue<end_at:
			for id in group.escorts:
				var escort:SpawnEvent=members.get(id)
				if escort==null:return _bad("Missing conductor escort")
				var route:FlightRoute=catalog.routes[escort.route_id]
				var def:EnemyDefinition=catalog.enemies[escort.enemy_id]
				var fire:=cue+group.lead
				if fire<end_at and fire<escort.at_seconds+route.travel_seconds and cue>=escort.at_seconds:
					var f:=roundi(fire*60);var c:=roundi(cue*60)
					var muzzle:=route.position_at(fire-escort.at_seconds)+Vector2(0,def.radius)
					if route.position_at(cue-escort.at_seconds).y<0:return _bad("Conductor warning hidden")
					var low:=INF;var high:=-INF
					for i in range(c,f+1):
						var point:=route.position_at(float(i)/60-escort.at_seconds)
						low=minf(low,point.x);high=maxf(high,point.x)
					var e:=f+ceili(maxf(0.0,960+strategy.get("tail_margin",0.0)-muzzle.y)/440.0*60)+1
					hazards.append({"id":StringName("%s:group%d"%[id,count]),"kind":&"projectile","span":Vector2i(f,e),"band":Vector2(low-5,high+5),"cue":c,"independent":true,"closure":false})
					meaningful.append(Vector2i(c,e));duration=maxi(duration,e);count+=1
				cue+=group.lead
			cue+=group.rest
		if count<2:return _bad("Conductor lacks two real ordered opportunities")
	for tether in wave.tethers:
		var owner:SpawnEvent
		var anchor:SpawnEvent
		for spawn in wave.spawns:
			if spawn.id==tether.owner_id:owner=spawn
			if spawn.id==tether.anchor_id:anchor=spawn
		if owner==null or anchor==null or owner==anchor or tether.warning_seconds<.85 or tether.active_seconds>.9:return _bad("Invalid actual Grappler source pair")
		var owner_def:EnemyDefinition=catalog.enemies[owner.enemy_id];var anchor_def:EnemyDefinition=catalog.enemies[anchor.enemy_id]
		if owner_def.model_id!=&"grappler" or anchor_def.model_key()!=&"scout":return _bad("Grappler requires explicit chassis and distinct scout anchor")
		var op:FlightRoute=catalog.routes[owner.route_id];var ap:FlightRoute=catalog.routes[anchor.route_id]
		var at:=op.position_at(tether.warning_at-owner.at_seconds);var end:=ap.position_at(tether.warning_at-anchor.at_seconds)
		if not Field.CLASSIC.has_point(at) or not Field.CLASSIC.has_point(end) or absf(at.x-tether.from_x)>.01 or absf(end.x-tether.to_x)>.01 or maxf(at.y,end.y)>tether.top or tether.top>864.0 or tether.bottom<864.0:return _bad("Tether sweep not tied to actual visible endpoints")
		for tick in range(floori(tether.warning_at*60),ceili(tether.active_at()*60)+1):
			if op.position_at(float(tick)/60-owner.at_seconds).distance_to(at)>.01 or ap.position_at(float(tick)/60-anchor.at_seconds).distance_to(end)>.01:return _bad("Tether source moves before commitment")
		var f:=roundi(tether.active_at()*60);var e:=ceili(tether.ends_at()*60);var cue:=roundi(tether.warning_at*60)
		var rect:=tether.warning_rect()
		hazards.append({"id":StringName("tether:%s"%tether.id),"kind":&"tether","span":Vector2i(f,e),"band":Vector2(rect.position.x,rect.end.x),"cue":cue,"independent":true,"closure":true})
		meaningful.append(Vector2i(cue,e));duration=maxi(duration,e);safe_x=tether.escape_x
	for i in wave.rails.size():
		var rail:=wave.rails[i]
		var f:=roundi(rail.active_at()*60);var e:=roundi(rail.ends_at()*60);var cue:=roundi(rail.warning_at*60)
		hazards.append({"id":StringName("rail:%d"%i),"kind":&"rail","span":Vector2i(f,e),"band":Vector2(rail.left,rail.right),"cue":cue,"independent":true,"closure":true})
		meaningful.append(Vector2i(cue,e));duration=maxi(duration,e)
		if rail.escape_x>=rail.left-20.0 and rail.escape_x<=rail.right+20.0:return _bad("Rail safe gap is physically blocked")
		safe_x=rail.escape_x
	for extra in strategy.get("extra_hazards",[]):
		hazards.append(extra);duration=maxi(duration,extra.span.y)
		meaningful.append(Vector2i(extra.cue,extra.span.y))
	for tail in strategy.get("extra_tails",[]):
		meaningful.append(tail);duration=maxi(duration,tail.y)
	if strategy.has("safe_x"):safe_x=strategy.safe_x
	# A wider real aimed source can cross the previously hardcoded center.
	# Only unconstrained packets may choose another reachable safe lane.
	# The exact same ingress, reaction, speed, hazard and closure checks
	# must pass for BOTH sides. This is not a reduction in proof coverage.
	var safe_candidates:Array[float]=[safe_x]
	if wide_picket and safe_x==360.0 and wave.rails.is_empty() and wave.tethers.is_empty() and not strategy.has("safe_x"):
		safe_candidates.append_array([288.0,432.0,216.0,504.0,144.0,576.0,110.0,610.0])
	var last_failure:Dictionary={}
	for selected_x:float in safe_candidates:
		var witnesses:Array[Dictionary]=[]
		for ingress in [72.0,648.0]:
			var move_ticks:=ceili(absf(selected_x-ingress)/MOTION_SPEED*60.0)
			var points:Array[Vector2]=[Vector2(0,ingress),Vector2(15,ingress)]
			if move_ticks>0:points.append(Vector2(15+move_ticks,selected_x))
			points.append(Vector2(duration,selected_x))
			witnesses.append({"ingress":&"left" if ingress==72 else &"right","start_band":Vector2(ingress,ingress),"end_band":Vector2(selected_x,selected_x),"points":points})
		var data:={"duration":duration,"envelopes_complete":true,"introduces":[&"strategic_role"] if strategy.get("early",false) else [],"carriers":0,"groups":group_count,"meaningful":meaningful,"hazards":hazards,"witnesses":witnesses,"ingress":[&"left",&"right"]}
		var check:=Legality.validate(data,Vector2(72,648),MOTION_SPEED,12)
		if check.ok:return {"ok":true,"geometry":data}
		last_failure=check
	# A wider aimed commitment may require a genuine timed flank change.
	# Search ONLY if the static proof failed on its corridor, not pressure
	# caps, reaction, or source geometry. Validate the entire new witness.
	if moving_picket and String(last_failure.get("reason","")).begins_with("Unreachable safe corridor"):
		var witnesses:Array[Dictionary]=[]
		for ingress in [72.0,648.0]:
			var witness:=Legality.find_witness(hazards,duration,Vector2(72,648),MOTION_SPEED,12,ingress,safe_x,wave.rails.size()>0 or wave.tethers.size()>0 or strategy.has("safe_x"))
			if witness.is_empty():return last_failure
			witnesses.append(witness)
		var data:={ "duration":duration,"envelopes_complete":true,"introduces":[&"strategic_role"] if strategy.get("early",false) else [],"carriers":0,"groups":group_count,"meaningful":meaningful,"hazards":hazards,"witnesses":witnesses,"ingress":[&"left",&"right"] }
		var check:=Legality.validate(data,Vector2(72,648),MOTION_SPEED,12)
		if check.ok:return {"ok":true,"geometry":data}
	return last_failure


static func source_price_facts(wave:WaveDefinition,catalog:Catalog)->Dictionary:
	var facts:=Reference.wave_facts(wave,catalog)
	var rows_by_id:Dictionary={}
	for row in facts.rows:
		if not rows_by_id.has(row.id):rows_by_id[row.id]=[]
		rows_by_id[row.id].append(row)
	for actor in wave.spawns:
		var def:EnemyDefinition=catalog.enemies[actor.enemy_id]
		if def.behavior==Enemy.Behavior.BROADSIDE and def.model_id==&"broadside":
			var route:FlightRoute=catalog.routes[actor.route_id]
			var last:=actor.attack_at_seconds+Threat.ROOK_INTERVAL*actor.firing_interval_scale
			var end:=last+maxf(0.0,960.0-route.position_at(last).y-def.radius)/440.0
			for row in rows_by_id.get(actor.id,[]):
				row.q+=Reference.QUARTERS[Enemy.Behavior.ROOK]
				row.spans=[Reference.seconds(actor.at_seconds,actor.at_seconds+maxf(route.travel_seconds,end))]
			continue
		if def.behavior==Enemy.Behavior.DREADNOUGHT:
			var route:FlightRoute=catalog.routes[actor.route_id]
			var last:=actor.attack_at_seconds+(Dreadnought.COUNT-1)*Dreadnought.INTERVAL*actor.firing_interval_scale
			var end:=last+float(Dreadnought.envelope(route.position_at(last),def.radius,Dreadnought.COUNT-1,960.0).seconds)
			for row in rows_by_id.get(actor.id,[]):row.spans=[Reference.seconds(actor.at_seconds,actor.at_seconds+maxf(route.travel_seconds,end))]
			continue
		if def.behavior not in [Enemy.Behavior.PICKET,Enemy.Behavior.GHOSTWING]:continue
		var path:FlightRoute=catalog.routes[actor.route_id]
		var last:=DirectCadence.clocks(actor,path,def.behavior,actor.firing_rate_multiplier).back() as float
		var muzzle:=path.position_at(last)+Vector2(0,def.radius)
		var tail:float=(Picket.envelope(muzzle,960.0,def.picket_aim_slope) if def.behavior==Enemy.Behavior.PICKET else Ghostwing.envelope(muzzle,960.0)).seconds
		for row in rows_by_id.get(actor.id,[]):
			row.spans=[Reference.seconds(actor.at_seconds,actor.at_seconds+maxf(path.travel_seconds,last+tail))]
			if def.behavior==Enemy.Behavior.PICKET and def.picket_aim_slope>0.0:
				var old_band:Vector2=Picket.envelope(muzzle,960.0).band
				var new_band:Vector2=Picket.envelope(muzzle,960.0,def.picket_aim_slope).band
				row.q+=ceili(float(Reference.QUARTERS[Enemy.Behavior.PICKET])*maxf(0.0,(new_band.y-new_band.x)/(old_band.y-old_band.x)-1.0))
	# Production controller and transport links reserve actual physical effects
	# (including a released pod's ingress and complete later actor lifetime).
	for actor in wave.spawns:
		var def:EnemyDefinition=catalog.enemies[actor.enemy_id]
		if def.model_id==&"mender":facts.links.append({"a":actor.id,"b":actor.escort_id,"kind":&"repair"})
		if def.model_id==&"pylon":
			for i in wave.curves.size():
				if wave.curves[i].owned_by(actor.controlled_attack_id):facts.links.append({"a":actor.id,"b":StringName("curve:%d"%i),"kind":&"owned_attack"})
		if def.model_id==&"grappler":
			for tether in wave.tethers:
				if tether.owner_id==actor.id:facts.links.append({"a":tether.anchor_id,"b":StringName("tether:%s"%tether.id),"kind":&"owned_attack"})
		if def.model_id==&"rail":
			for i in wave.rails.size():
				if wave.rails[i].owned_by(actor.controlled_attack_id):facts.links.append({"a":actor.id,"b":StringName("rail:%d"%i),"kind":&"owned_attack"})
		if def.model_id==&"barge":
			for event in wave.escort_releases:
				if event.owner_id!=actor.id:continue
				var child:SpawnEvent=wave.spawns.filter(func(a):return a.id==event.escort_id)[0]
				var path:FlightRoute=catalog.routes[child.route_id]
				for row in rows_by_id.get(child.id,[]):row.spans=[Reference.seconds(event.release_at,child.at_seconds+path.travel_seconds)]
				facts.links.append({"a":actor.id,"b":child.id,"kind":&"firing_order"})
		if def.model_id==&"mine":
			var path:FlightRoute=catalog.routes[actor.route_id]
			for row in rows_by_id.get(actor.id,[]):row.spans=[Reference.seconds(actor.at_seconds,actor.at_seconds+maxf(path.travel_seconds,actor.attack_at_seconds+actor.mine_fuse+actor.mine_duration))]
	for mark in wave.ambushes:
		for row in rows_by_id.get(mark.spawn_id,[]):
			for actor in wave.spawns:
				if actor.id!=mark.spawn_id:continue
				var route:FlightRoute=catalog.routes[actor.route_id]
				row.spans=[Reference.seconds(actor.at_seconds,actor.at_seconds+route.travel_seconds+mark.reveal_start)]
	# Time-limited self-shield premium derived from the existing protective
	# Relay role weight, proportional to its actual finite shield fraction.
	for actor in wave.spawns:
		var shield_time:float=actor.field_shield_seconds
		if actor.expert_defense_cycles>0:shield_time=actor.attack_at_seconds+(actor.expert_defense_cycles-1)*(actor.attack_interval_seconds-actor.core_open_seconds)
		if shield_time<=0:continue
		var route:FlightRoute=catalog.routes[actor.route_id]
		for row in rows_by_id.get(actor.id,[]):row.q+=ceili(float(Reference.QUARTERS[Enemy.Behavior.RELAY])*shield_time/route.travel_seconds)
	# Extra actual volleys charge the existing source row proportionally
	# to the stock authored volley count. No duplicate child actor/channel.
	for actor in wave.spawns:
		if actor.rook_cadence_multiplier<=1:continue
		var cadence:=preload("res://combat/strategy/rook_cadence.gd")
		var route:FlightRoute=catalog.routes[actor.route_id]
		var normal_count:=cadence.clocks(actor.attack_at_seconds,route.travel_seconds,1,actor.firing_interval_scale).size()
		var actual_count:=cadence.clocks(actor.attack_at_seconds,route.travel_seconds,actor.rook_cadence_multiplier,actor.firing_interval_scale).size()
		if normal_count<=0:continue
		var premium:=ceili(float(Reference.QUARTERS[Enemy.Behavior.ROOK])*float(actual_count-normal_count)/normal_count)
		for row in rows_by_id.get(actor.id,[]):row.q+=premium
	for actor in wave.spawns:
		if actor.firing_rate_multiplier!=2:continue
		var route:FlightRoute=catalog.routes[actor.route_id]
		var behavior:int=catalog.enemies[actor.enemy_id].behavior
		var normal_count:=DirectCadence.clocks(actor,route,behavior,1).size()
		var double_count:=DirectCadence.clocks(actor,route,behavior,2).size()
		for mark in wave.ambushes:
			if actor.id!=mark.spawn_id:continue
			var rate_clock:=preload("res://combat/strategy/rook_cadence.gd")
			normal_count=rate_clock.visible_clocks(mark.first_attack,route,actor.rook_cadence_multiplier,1,mark.reveal_start,actor.firing_interval_scale).size()
			double_count=rate_clock.visible_clocks(mark.first_attack,route,actor.rook_cadence_multiplier,2,mark.reveal_start,actor.firing_interval_scale).size()
		var premium:=ceili(float(Reference.QUARTERS[behavior])*maxi(0,double_count-normal_count)/maxi(1,normal_count))
		if behavior==Enemy.Behavior.MINE_LAYER:premium=Reference.QUARTERS[behavior]
		for row in rows_by_id.get(actor.id,[]):row.q+=premium
	for group in wave.groups:
		if group.firing_rate_multiplier!=2:continue
		var members:={}
		for spawn in wave.spawns:members[spawn.id]=spawn
		var leader:SpawnEvent=members[group.coordinator]
		var leader_path:FlightRoute=catalog.routes[leader.route_id]
		for index in group.escorts.size():
			var actor:SpawnEvent=members[group.escorts[index]]
			var path:FlightRoute=catalog.routes[actor.route_id]
			var end_at:=minf(leader.at_seconds+leader_path.travel_seconds,actor.at_seconds+path.travel_seconds)
			var stock:=group.clocks(index,end_at,1).size()
			var faster:=group.clocks(index,end_at,2).size()
			var premium:=ceili(float(Reference.QUARTERS[Enemy.Behavior.ROOK])*.5*maxi(0,faster-stock))
			for row in rows_by_id.get(actor.id,[]):row.q+=premium
	# One channel per owner, not per ray. Charge additional ray-time
	# relative to the stock Rook pair at its existing speed. Never discount
	# a distinct angled signature or its actual protected occupancy.
	for actor in wave.spawns:
		if actor.demonstration_module.is_empty():continue
		var module:=actor.demonstration_module
		var ray_time:=0.0
		for i in Demo.count(module):
			for shot in Demo.shots(module,i):
				ray_time+=Demo.SPEED/shot.velocity.y
				if shot.has("split"):
					for child in Demo.split_velocities(shot.velocity):ray_time+=Demo.SPEED/child.y
		var premium:=ceili(float(Reference.QUARTERS[Enemy.Behavior.ROOK])*maxf(0.0,ray_time/2.0-1.0))
		if module==Demo.THREADBEAM:premium+=ceili(5.0+4.0*Demo.BEAM_HALF_WIDTH/Field.CLASSIC.size.x+Demo.BEAM_DURATION)
		if module==Demo.ANCHOR:premium+=ceili(5.0+2.0*152.0/Field.CLASSIC.size.x+2.1)
		if module==Demo.RAIL:premium+=ceili(float(Reference.QUARTERS[Enemy.Behavior.ROOK])*.5)
		if module==Demo.INTERCEPT:premium+=Reference.QUARTERS[Enemy.Behavior.RELAY]
		if module==Demo.RACK:premium+=ceili(float(Reference.QUARTERS[Enemy.Behavior.ROOK])*.5)
		if module==Demo.RELAY:premium+=ceili(float(Reference.QUARTERS[Enemy.Behavior.ROOK])*3.0/2.0+float(Reference.QUARTERS[Enemy.Behavior.RELAY])*Demo.POD_DELAY/Threat.ROOK_INTERVAL)
		if module==Demo.SWEEP:premium+=ceili(float(Reference.QUARTERS[Enemy.Behavior.ROOK])*Demo.disc_length()/Demo.DISC_SPEED/Threat.ROOK_INTERVAL)
		for row in rows_by_id.get(actor.id,[]):row.q+=premium
	# TARGET role itself owns no contact channel. A real linked escort fires
	# one bolt versus a Rook's pair; reserve ceil(3q/2) for that actual
	# firing role on its existing actor row, without a duplicate channel.
	for group in wave.groups:
		for row in facts.rows:
			if row.id in group.escorts:row.q+=ceili(float(Reference.QUARTERS[Enemy.Behavior.ROOK])*.5)
	for actor in wave.spawns:
		for reserve in actor.reinforcement_ids:
			facts.links.append({"a":actor.id,"b":reserve,"kind":&"firing_order"})
	return facts

static func new_price(wave:WaveDefinition,catalog:Catalog)->Dictionary:
	var facts:=source_price_facts(wave,catalog)
	return Price.price(facts.rows,facts.links)

## Source-defined recipe registry. R17's explicit test expansion is not the
## full sector redesign; later cards add separate finite sector recipes.
static func recipe_for(route:String,recipe:String,historical:=false)->Array[Dictionary]:
	if recipe in ["r30_expert","r38_expert"]:
		if not NormalRecipes.has(route):return []
		# Existing exact Expert base owns the two added waves/new boss.
		# Insert the redesigned Normal packet recipe before identical source
		# boundaries, without changing Expert's original roles or recovery IDs.
		return recipe_for(route,NormalRecipes[route],historical or recipe=="r30_expert")
	if recipe in ["r30_bullet_45","r30_bullet_90","r30_bullet_full"]:
		if route!="final_armada":return []
		var result:Array[Dictionary]=[]
		var n:=2 if recipe=="r30_bullet_45" else (3 if recipe=="r30_bullet_90" else 10)
		var pattern:=["bullet_wings","bullet_curve","fleet_screen","hive_cross","bullet_wings","gantry_rail","fleet_orders","bullet_curve","bullet_wings","fleet_screen"]
		for boundary in [1,2,3]:
			for i in (n-1 if recipe=="r30_bullet_45" and boundary==3 else n):
				result.append({"before":boundary,"id":"r30_bullet_%d_%d"%[boundary,i+1],"template":pattern[(i+boundary-1)%pattern.size()],"variant":"base"})
		return result
	if route=="orbital_defense" and recipe.begins_with("r17_probe:"):
		var variant:=recipe.trim_prefix("r17_probe:")
		if variant in VARIANTS:
			return [{"before":1,"id":"r17_patrol","template":"patrol_pair","variant":variant},{"before":3,"id":"r17_dive","template":"pincer_dive","variant":variant},{"before":9,"id":"r17_relay","template":"relay_choice","variant":variant}]
	if route=="orbital_defense" and recipe=="r17_seeded":
		var pool:=["base","light_shape","light_health","heavy_shape"]
		return [{"before":1,"id":"r17_patrol","template":"patrol_pair","variants":pool},{"before":3,"id":"r17_dive","template":"pincer_dive","variants":pool},{"before":9,"id":"r17_relay","template":"relay_choice","variants":pool}]
	if route=="orbital_defense" and recipe=="r18_orbital":
		var standard:=["base","light_shape","light_health","heavy_shape"]
		var quick:=["fast_path","light"]
		return [
			{"before":1,"id":"r18_entry_patrol","template":"picket_patrol" if not historical else "patrol_pair","variants":standard},
			{"before":1,"id":"r18_entry_sweep","template":"picket_sweep" if not historical else "side_pressure","variants":quick},
			{"before":3,"id":"r18_dive_screen","template":"pincer_dive","variants":standard},
			{"before":4,"id":"r18_relay_patrol","template":"relay_tight","variants":standard},
			{"before":5,"id":"r18_crossfire","template":"pincer_dive","variants":quick},
			{"before":5,"id":"r18_escort_sweep","template":"side_pressure","variants":standard},
			{"before":7,"id":"r18_protected_flank","template":"relay_tight","variant":"heavy"},
			{"before":8,"id":"r18_patrol_relief","template":"patrol_pair","variant":"heavy"},
			{"before":9,"id":"r18_last_sweep","template":"side_pressure","variant":"heavy"}
		]
	if route=="dead_colony" and recipe=="r19_colony":
		var standard:=["base","light_shape","light_health","heavy_shape"]
		var quick:=["fast_path","light"]
		return [
			{"before":1,"id":"r19_approach_rail","template":"gantry_rail","variants":standard},
			{"before":1,"id":"r19_approach_patrol","template":"patrol_pair","variants":quick},
			{"before":2,"id":"r19_salvage_rail","template":"gantry_rail","variants":standard},
			{"before":2,"id":"r19_salvage_dive","template":"colony_mine" if not historical else "pincer_dive","variants":standard},
			{"before":2,"id":"r19_salvage_link","template":"relay_tight","variants":standard},
			{"before":3,"id":"r19_conveyor_rail","template":"gantry_rail","variants":quick},
			{"before":3,"id":"r19_conveyor_flank","template":"side_pressure","variants":standard},
			{"before":4,"id":"r19_loading_rail","template":"gantry_rail","variant":"heavy"},
			{"before":5,"id":"r19_gantry_rail","template":"colony_tender" if not historical else "gantry_rail","variants":standard},
			{"before":5,"id":"r19_gantry_dive","template":"colony_mender" if not historical else "pincer_dive","variant":"heavy"},
			{"before":6,"id":"r19_furnace_rail","template":"gantry_rail","variant":"heavy"},
			{"before":6,"id":"r19_furnace_flank","template":"colony_barge" if not historical else "side_pressure","variant":"heavy"}
		]
	if route=="crimson_nebula" and recipe in ["r20_crimson_2x","r20_crimson_3x","r20_crimson"]:
		var standard:=["base","light_shape","light_health","heavy_shape"]
		var quick:=["fast_path","light"]
		# Distinct source roles in each stratum, with actual authored mark
		# and crosswind mix. No gate-free bonus budget or survival timer.
		var patterns:=[
			["nebula_reentry","pincer_dive","nebula_cross","patrol_pair"],
			["nebula_cross","nebula_reentry","relay_tight","pincer_dive"],
			["nebula_reentry","side_pressure","pincer_dive","nebula_cross"],
			["nebula_cross","relay_tight","nebula_reentry","side_pressure"],
			["nebula_reentry","nebula_cross","patrol_pair","relay_tight"]
		]
		var limits:=[2,1,2,1,2] if recipe=="r20_crimson_2x" else ([3,3,3,3,3] if recipe=="r20_crimson_3x" else [4,4,4,4,4])
		var result:Array[Dictionary]=[]
		for i in patterns.size():
			for j in limits[i]:
				if recipe=="r20_crimson" and i==4 and j==2:continue
				var template:String=patterns[i][j]
				if recipe=="r20_crimson" and not historical:
					if (i==0 and j==0) or (i==3 and j==2):template="ghost_reentry"
					elif i==1 and j==0:template="ghost_cross"
				var item:={"before":i+1,"id":"r20_%d_%d"%[i+1,j+1],"template":template}
				if (i>=3 and j==3) or (recipe=="r20_crimson" and i==3 and j==1):item.variant="heavy"
				else:item.variants=quick if j==1 else standard
				result.append(item)
		if recipe=="r20_crimson":result.append({"before":5,"id":"r20_final_cross","template":"nebula_cross","variant":"heavy"})
		return result
	if route=="the_hive" and recipe=="r21_hive":
		var standard:=["base","light_shape","heavy_shape"]
		var patterns:=[
			["hive_assembly","hive_cross","pincer_dive","hive_assembly"],
			["hive_cross","relay_tight","hive_assembly","hive_cross"],
			["hive_assembly","hive_cross","side_pressure","hive_assembly"],
			["hive_cross","hive_assembly","relay_tight","hive_cross","hive_assembly"],
			["hive_assembly","hive_cross","patrol_pair","hive_assembly","hive_cross"]
		]
		var result:Array[Dictionary]=[]
		for i in patterns.size():
			for j in patterns[i].size():
				var template:String=patterns[i][j]
				if not historical and ((i==0 and j==1) or (i==3 and j==1) or (i==4 and j==3)):template="brood_convoy"
				var item:={"before":i+1,"id":"r21_%d_%d"%[i+1,j+1],"template":template}
				if i>=3 and j==4:item.variant="heavy"
				else:item.variants=standard
				result.append(item)
		return result
	if route=="event_horizon" and recipe=="r22_horizon":
		var standard:=["base","light_shape","heavy_shape"]
		var patterns:=[
			["lens_escort","lens_cross","pincer_dive","lens_escort","side_pressure"],
			["lens_cross","lens_escort","gantry_rail","lens_cross","lens_escort"],
			["lens_escort","lens_cross","pincer_dive","lens_escort","lens_cross"],
			["lens_cross","lens_escort","gantry_rail","lens_cross","lens_escort"],
			["lens_escort","lens_cross","side_pressure","lens_escort","lens_cross"]
		]
		var result:Array[Dictionary]=[]
		for i in patterns.size():
			for j in patterns[i].size():
				var template:String=patterns[i][j]
				if not historical and ((i==0 and j==3) or (i==3 and j==1)):template="horizon_wellwright"
				elif not historical and ((i==1 and j==0) or (i==4 and j==1)):template="horizon_pylon"
				elif not historical and ((i==1 and j==3) or (i==3 and j==3)):template="horizon_grappler"
				var item:={"before":i+1,"id":"r22_%d_%d"%[i+1,j+1],"template":template}
				if i>=3 and j==4:item.variant="heavy"
				else:item.variants=standard
				result.append(item)
		return result
	if route=="final_armada" and recipe=="r23_armada":
		var standard:=["base","light_shape","heavy_shape"]
		var patterns:=[
			["fleet_orders","relay_choice","fleet_screen","hive_assembly","fleet_orders","side_pressure","fleet_screen"],
			["fleet_screen","fleet_orders","relay_tight","fleet_screen","gantry_rail","fleet_orders","hive_cross","fleet_orders"],
			["fleet_orders","fleet_screen","relay_choice","fleet_orders","hive_cross","fleet_screen","fleet_orders","fleet_screen"]
		]
		var result:Array[Dictionary]=[]
		for i in patterns.size():
			for j in patterns[i].size():
				var template:String=patterns[i][j]
				if not historical and ((i==0 and j==2) or (i==1 and j==3)):template="armada_bulwark"
				elif not historical and ((i==0 and j==6) or (i==2 and j==1)):template="armada_broadside"
				elif not historical and ((i==1 and j==0) or (i==2 and j==3) or (i==2 and j==7)):template="armada_dreadnought"
				var item:={"before":i+1,"id":"r23_%d_%d"%[i+1,j+1],"template":template}
				if template=="armada_bulwark":item.variant="base"
				else:item.variants=standard
				result.append(item)
		return result
	return []

## Revision 3: complementary aimed source in the common packet, rather
## than blindly stacking a third independent lane on the dense profile.
## Source-probed ordinary slots only; preserve exact actor identity and
## all authored links. No changes to protected or strategy-owned roles.
const MIXED_PRESSURE_SLOTS:={
	&"r19_salvage_rail":&"r19_salvage_rail_relief",&"r20_1_3":&"r20_1_3_lead",
	&"r21_5_4":&"r21_5_4_relief",&"r22_4_2":&"r22_4_2_relief",&"r22_4_4":&"r22_4_4_relief",&"r22_5_2":&"r22_5_2_relief",
	&"r23_1_7":&"r23_1_7_flank",&"r23_2_4":&"r23_2_4_relief",&"r23_3_8":&"r23_3_8_relief"}

# Candidate 7: independent relief roles in actual linked formations.
# Leave commander pair relief, equipment demos and Expert transformation
# slots alone. A regular source substitution is inherited by BOTH modes.
const COMPLEMENTARY_PRESSURE_SLOTS:={
	&"r21_2_2":[&"r21_2_2_relief",&"picket",true],
	&"r22_1_1":[&"r22_1_1_relief",&"picket",true],
	&"r22_3_1":[&"r22_3_1_relief",&"ghostwing",false],
	&"r23_1_4":[&"r23_1_4_relief",&"picket",false],
	&"r23_3_1":[&"r23_3_1_relief",&"ghostwing",false]}

static func _apply_mixed_pressure(enc:CombatEncounter,w:WaveDefinition,route:String,revision:int,right:bool,baseline:Dictionary)->Dictionary:
	if not baseline.ok or revision<3:return baseline
	var option:Array=COMPLEMENTARY_PRESSURE_SLOTS.get(w.id,[]) if revision>=7 else []
	if option.is_empty() and not MIXED_PRESSURE_SLOTS.has(w.id):return baseline
	var id:StringName=MIXED_PRESSURE_SLOTS[w.id] if option.is_empty() else option[0]
	var role:StringName=&"picket" if option.is_empty() else option[1]
	var opposite:bool=false if option.is_empty() else option[2]
	var entries:=w.spawns.filter(func(a):return a.id==id)
	if entries.size()!=1:return _bad("Missing exact mixed-role source")
	var cat:=Catalog.construction_indexes(enc);var a:SpawnEvent=entries[0];var e:EnemyDefinition=cat.enemies[a.enemy_id];var path:FlightRoute=cat.routes[a.route_id]
	if e.model_key()!=&"rook" or not a.reward_id.is_empty() or not a.demonstration_module.is_empty() or not a.controlled_attack_id.is_empty() or not a.escort_id.is_empty() or a.field_shield_seconds>0 or a.protection_seconds>0 or a.starting_damage!=0 or a.id in cat.clears[w.clear_id].required_carriers:return _bad("Mixed-role slot changed")
	for member in enc.waves:
		if member==w:continue
		if member.spawns.any(func(other):return other.enemy_id==a.enemy_id or other.route_id==a.route_id):return _bad("Nonlocal mixed-role resource")
	if w.spawns.any(func(other):return other!=a and (other.enemy_id==a.enemy_id or other.route_id==a.route_id or a.id in other.protected_spawn_ids or other.escort_id==a.id or a.id in other.reinforcement_ids)):return _bad("Mixed-role attached to existing source")
	if w.groups.any(func(g):return g.coordinator==a.id or a.id in g.escorts):return _bad("Mixed-role attached to a group plan")
	if w.ambushes.any(func(g):return g.spawn_id==a.id) or w.escort_releases.any(func(g):return g.owner_id==a.id or g.escort_id==a.id):return _bad("Mixed-role attached to a physical arrival")
	var actor_index:int=w.spawns.find(a)
	w.spawns.erase(a);enc.enemies.erase(e);enc.routes.erase(path)
	var actor:=_picket(enc,w,String(id),"base",a.at_seconds,right,opposite) if role==&"picket" else _ghostwing(enc,w,String(id),"base",a.at_seconds,right)
	if actor==null:return _bad("Unable to materialize actual Picket source")
	w.spawns.erase(actor);w.spawns.insert(actor_index,actor)
	var hull:EnemyDefinition=enc.enemies.back();hull.health+=Shared.exposure_increment(role,route,revision)
	baseline.mixed={"actor":id,"from":&"rook","to":role}
	return baseline

static func _add_count_actor(enc:CombatEncounter,w:WaveDefinition,id:String,right:bool,route:String,layout:Array)->bool:
	var role:String=layout[0];var x:float=layout[1];var at:float=layout[2];var fire:float=layout[3];var travel:float=layout[4]
	var a:SpawnEvent
	if role=="needle":
		a=_needle(enc,w,id,"light",at,right if x<360 else not right)
	elif role=="picket":
		var points:=PackedVector2Array([Vector2(x,-50),Vector2(x,250),Vector2(x,250),Vector2(x,250),Vector2(x,-50)])
		a=_industrial(enc,w,id,&"picket",Enemy.Behavior.PICKET,7,18.0,points,travel,at,fire,right)
		enc.enemies.back().picket_aim_slope=.20
	elif role=="rook":
		var points:=PackedVector2Array([Vector2(x,-45),Vector2(x,300),Vector2(x,300),Vector2(x,300),Vector2(x,-45)])
		a=_actor(enc,w,id,&"rook","base",points,travel,at,fire,right)
	else:return false
	if a==null or String(a.id)!=id:return false
	if role in ["picket","rook"]:enc.enemies.back().health+=Shared.exposure_increment(StringName(role),route,8)
	return true

# Preserve the original point samples and ordered pair/tick traversal. A
# per-call pose cache avoids recalculating the same route at the same tick
# for each pair; no result/approval is cached across independent checks.
static func clean_count_ingress(w:WaveDefinition,cat:Catalog)->bool:
	var prefix:=String(w.id)+"_count_"
	if not w.spawns.any(func(a):return a!=null and String(a.id).begins_with(prefix)):return _clean_count_ingress_reference(w,cat)
	if w.spawns.size()>128:return _clean_count_ingress_reference(w,cat)
	var raw:Array=[]
	var revealed:Array=[]
	var radii:Array[float]=[]
	for a:SpawnEvent in w.spawns:
		if a==null or not cat.routes.has(a.route_id) or not cat.enemies.has(a.enemy_id):return _clean_count_ingress_reference(w,cat)
		var path:FlightRoute=cat.routes[a.route_id]
		var def:EnemyDefinition=cat.enemies[a.enemy_id]
		if path==null or def==null or path.points.is_empty() or not is_finite(path.travel_seconds) or path.travel_seconds<=0.0 or path.travel_seconds>120.0 or not is_finite(a.at_seconds) or not is_finite(def.radius):return _clean_count_ingress_reference(w,cat)
		for point in path.points:
			if not point.is_finite():return _clean_count_ingress_reference(w,cat)
		var b_enter:=a.at_seconds
		for marked in w.ambushes:
			if marked==null:return _clean_count_ingress_reference(w,cat)
			if marked.spawn_id==a.id:b_enter+=marked.reveal_start
		if not is_finite(b_enter) or absf(a.at_seconds)>360.0 or absf(b_enter)>360.0:return _clean_count_ingress_reference(w,cat)
		var b_rows:=_ingress_pose_samples(path,b_enter)
		radii.append(def.radius)
		revealed.append(b_rows)
		if String(a.id).begins_with(prefix):
			raw.append(b_rows if b_enter==a.at_seconds else _ingress_pose_samples(path,a.at_seconds))
		else:raw.append({})
	for ai in w.spawns.size():
		if raw[ai].is_empty():continue
		var a:SpawnEvent=w.spawns[ai]
		var ap:Dictionary=raw[ai]
		for bi in w.spawns.size():
			if a==w.spawns[bi]:continue
			var bp:Dictionary=revealed[bi]
			var begin:int=maxi(ap.first,bp.first)
			var end:int=mini(ap.last,bp.last)
			var overlap:=0
			var ar:float=radii[ai]+radii[bi]
			if end-begin<15 or not ap.has_visible or not bp.has_visible:continue
			# Bounds contain the exact sampled visible poses. A conservative
			# extra pixel avoids skipping a radius-boundary pair on floating
			# point roundoff; all near pairs retain the previous exact loop.
			if maxf(ap.min_x-bp.max_x,bp.min_x-ap.max_x)>ar+1.0 or maxf(ap.min_y-bp.max_y,bp.min_y-ap.max_y)>ar+1.0:continue
			var b_enter:float=w.spawns[bi].at_seconds
			for marked in w.ambushes:
				if marked.spawn_id==w.spawns[bi].id:b_enter+=marked.reveal_start
			var distances:=_ingress_pair_distances(cat.routes[a.route_id],a.at_seconds,cat.routes[w.spawns[bi].route_id],b_enter,begin,end)
			for distance in distances:
				if distance<ar:
					overlap+=1
					if overlap>=15:return false
				else:overlap=0
	return true

# Pure sample cache: canonical exact binary inputs contain the actual path
# coordinates, duration and start, never a resource identity or approval.
const MAX_INGRESS_SAMPLE_CACHE:=256
const MAX_CACHED_INGRESS_TICKS:=1024
static var _ingress_sample_cache:Dictionary={}
# Distances are pure numeric samples, not a legality result or overlap count.
# Visibility uses INF, which never passes the original strict radius check.
# Keys derive from live path values, never callers' mutable sample arrays.
const MAX_PAIR_DISTANCE_CACHE:=512
static var _ingress_distance_cache:Dictionary={}
static func _ingress_pair_distances(a:FlightRoute,a_start:float,b:FlightRoute,b_start:float,begin:int,end:int)->PackedFloat64Array:
	var eligible:=end-begin<=MAX_CACHED_INGRESS_TICKS and a.points.size()<=32 and b.points.size()<=32
	var key:=var_to_bytes([a.points,a.travel_seconds,a_start,b.points,b.travel_seconds,b_start,begin,end]).hex_encode() if eligible else ""
	if eligible and _ingress_distance_cache.has(key):return _ingress_distance_cache[key].duplicate()
	var ap:=_ingress_pose_samples(a,a_start);var bp:=_ingress_pose_samples(b,b_start)
	var a_positions:PackedVector2Array=ap.positions;var b_positions:PackedVector2Array=bp.positions
	var a_visible:PackedByteArray=ap.visible;var b_visible:PackedByteArray=bp.visible
	var values:=PackedFloat64Array();values.resize(maxi(0,end-begin));values.fill(INF)
	for tick in range(begin,end):
		var ia:int=tick-ap.first;var ib:int=tick-bp.first
		if a_visible[ia]!=0 and b_visible[ib]!=0:values[tick-begin]=a_positions[ia].distance_to(b_positions[ib])
	if eligible:
		if _ingress_distance_cache.size()>=MAX_PAIR_DISTANCE_CACHE:_ingress_distance_cache.erase(_ingress_distance_cache.keys()[0])
		_ingress_distance_cache[key]=values.duplicate()
	return values
static func _copy_ingress_samples(source:Dictionary)->Dictionary:
	var copy:=source.duplicate(false)
	copy.positions=source.positions.duplicate()
	copy.visible=source.visible.duplicate()
	return copy

static func _ingress_pose_samples(path:FlightRoute,start:float)->Dictionary:
	var count:=maxi(0,floori((start+path.travel_seconds)*60)-ceili(start*60))
	if count>MAX_CACHED_INGRESS_TICKS or path.points.size()>32:return _ingress_pose_samples_uncached(path,start)
	var key:=var_to_bytes([path.points,path.travel_seconds,start]).hex_encode()
	if _ingress_sample_cache.has(key):return _copy_ingress_samples(_ingress_sample_cache[key])
	var result:=_ingress_pose_samples_uncached(path,start)
	if _ingress_sample_cache.size()>=MAX_INGRESS_SAMPLE_CACHE:_ingress_sample_cache.erase(_ingress_sample_cache.keys()[0])
	_ingress_sample_cache[key]=_copy_ingress_samples(result)
	return result

static func _ingress_pose_samples_uncached(path:FlightRoute,start:float)->Dictionary:
	var first:=ceili(start*60);var last:=floori((start+path.travel_seconds)*60)
	var count:=maxi(0,last-first)
	var positions:=PackedVector2Array();positions.resize(count)
	var visible:=PackedByteArray();visible.resize(count)
	var min_x:=INF;var max_x:=-INF;var min_y:=INF;var max_y:=-INF
	var has_visible:=false
	for tick in range(first,last):
		var pose:=path.position_at(float(tick)/60-start)
		positions[tick-first]=pose
		visible[tick-first]=int(Field.CLASSIC.has_point(pose))
		if visible[tick-first]!=0:
			has_visible=true
			min_x=minf(min_x,pose.x);max_x=maxf(max_x,pose.x)
			min_y=minf(min_y,pose.y);max_y=maxf(max_y,pose.y)
	return {"first":first,"last":last,"positions":positions,"visible":visible,"has_visible":has_visible,"min_x":min_x,"max_x":max_x,"min_y":min_y,"max_y":max_y}

# Exact prior implementation serves as malformed/unbounded input fallback
# and a separately callable reference for equivalence tests.
static func _clean_count_ingress_reference(w:WaveDefinition,cat:Catalog)->bool:
	for a:SpawnEvent in w.spawns:
		if not String(a.id).begins_with(String(w.id)+"_count_"):continue
		var ap:FlightRoute=cat.routes[a.route_id];var ae:EnemyDefinition=cat.enemies[a.enemy_id]
		for b:SpawnEvent in w.spawns:
			if a==b:continue
			var bp:FlightRoute=cat.routes[b.route_id];var be:EnemyDefinition=cat.enemies[b.enemy_id]
			var b_enter:=b.at_seconds
			for marked in w.ambushes:
				if marked.spawn_id==b.id:b_enter+=marked.reveal_start
			var begin:=maxf(a.at_seconds,b_enter);var end:=minf(a.at_seconds+ap.travel_seconds,b_enter+bp.travel_seconds)
			var overlap:=0
			for i in range(ceili(begin*60),floori(end*60)):
				var pa:=ap.position_at(float(i)/60-a.at_seconds);var pb:=bp.position_at(float(i)/60-b_enter)
				if Field.CLASSIC.has_point(pa) and Field.CLASSIC.has_point(pb) and pa.distance_to(pb)<ae.radius+be.radius:
					overlap+=1
					if overlap>=15:return false
				else:overlap=0
	return true

static func apply_pressure_revision(enc:CombatEncounter,w:WaveDefinition,route:String,revision:int,right:bool)->Dictionary:
	var baseline:=_apply_pressure_revision_base(enc,w,route,revision,right)
	if not baseline.ok or revision<8:return baseline
	var layouts:Array=COUNT_LAYOUTS.LAYOUTS.get(w.id,[]).duplicate(true)
	if revision>=12:layouts.append_array(BUDGET_LAYOUTS.LAYOUTS.get(w.id,[]))
	if revision>=14:layouts.append_array(NEXT_BUDGET_LAYOUTS.LAYOUTS.get(w.id,[]))
	if revision>=15:layouts.append_array(THIRD_BUDGET_LAYOUTS.LAYOUTS.get(w.id,[]))
	if revision>=16:layouts.append_array(FOURTH_BUDGET_LAYOUTS.LAYOUTS.get(w.id,[]))
	if revision>=17:layouts.append_array(FIFTH_BUDGET_LAYOUTS.LAYOUTS.get(w.id,[]))
	if revision>=19:layouts.append_array(SIXTH_BUDGET_LAYOUTS.LAYOUTS.get(w.id,[]))
	if revision>=20:layouts.append_array(SEVENTH_BUDGET_LAYOUTS.LAYOUTS.get(w.id,[]))
	for i in layouts.size():
		if not _add_count_actor(enc,w,"%s_count_%d"%[w.id,i],right,route,layouts[i]):return _bad("Missing extra physical source")
	baseline.extra_count=layouts.size()
	if revision>=9:Calibration.apply_packet(enc,w,revision)
	return baseline

static func _apply_pressure_revision_base(enc:CombatEncounter,w:WaveDefinition,route:String,revision:int,right:bool)->Dictionary:
	var baseline:=_apply_mixed_pressure(enc,w,route,revision,right,Shared.apply_packet(enc,w,route,mini(revision,2)))
	if not baseline.ok or revision<4:return baseline
	# The shared Lens route holds its real station through both full cues,
	# without extending flight duration, changing start/end or stock fire.
	if revision>=5:
		for event in w.curves:
			if not event.physical_origin or not event.attack_id.is_empty():continue
			var owner:SpawnEvent
			for actor in w.spawns:
				if actor.id==event.emitter:owner=actor;break
			if owner==null:return _bad("Missing autonomous physical Lens")
			for i in enc.routes.size():
				var path:FlightRoute=enc.routes[i]
				if path.id!=owner.route_id:continue
				if path.points.size()!=5 or path.points[0]!=path.points[1] or path.points[1]!=path.points[2]:return _bad("Unexpected Lens hold source")
				var moved:=path.duplicate(false) as FlightRoute
				moved.points=path.points.duplicate();moved.points.insert(3,path.points[2])
				enc.routes[i]=moved
				break
	# The protected equipment teaching formation must keep its exact
	# demonstrated source geometry in EVERY derived mode, not just Normal.
	var recipe:=load("res://combat/strategy/campaign_strategy_recipe.gd")
	var domain:=preload("res://combat/core_attempt_seed.gd").NORMAL
	for rule in recipe.demo_rules(route,domain):
		if rule.wave==w.id:return baseline
	var cat:=Catalog.construction_indexes(enc)
	var aimed:Array[StringName]=[]
	for a in w.spawns:
		var def:EnemyDefinition=cat.enemies[a.enemy_id]
		if def.model_key()!=&"picket":continue
		if not a.reward_id.is_empty() or not a.demonstration_module.is_empty() or not a.controlled_attack_id.is_empty() or a.id in cat.clears[w.clear_id].required_carriers:return _bad("Wide aim source owned by another mechanic")
		for member in enc.waves:
			if member!=w and member.spawns.any(func(other):return other.enemy_id==a.enemy_id):return _bad("Nonlocal Picket aim source")
		var wide:=def.duplicate(false) as EnemyDefinition;wide.picket_aim_slope=0.35 if revision>=6 and w.id!=&"r23_3_8" else 0.20
		enc.enemies[enc.enemies.find(def)]=wide;aimed.append(a.id)
	baseline.aimed=aimed
	# Keep the entire marked ambush and its original warning clock. Shift
	# the shared ordinary Wraith arrival so the extra direct volley does
	# not coincide with three other independent physical sources.
	if revision>=5 and route=="crimson_nebula" and not w.ambushes.is_empty():
		for actor in w.spawns:
			if cat.enemies[actor.enemy_id].behavior==Enemy.Behavior.WRAITH:
				actor.at_seconds+=.6
	# A cross formation's second half-cycle used to commit while retreating
	# through the only escape lane. Shorten the shared idle rest, not the
	# individual visible warning; both modes retain the same first cue.
	if revision>=5 and not w.groups.is_empty():
		for group in w.groups:
			if is_equal_approx(group.rest,4.8):
				group.rest=3.0
				for actor in w.spawns:
					if String(actor.id).ends_with("_sweep"):actor.at_seconds+=.6
	return baseline

## Each randomized slot's alternatives have the same proven source debit.
## This preserves fixed tranche thresholds across seeds; selection never
## consults rank, pickups, score or player performance.
static func _pool(template:String,variants:Array,route:="",wave_id:="pool",pressure_revision:=0)->Dictionary:
	if variants.is_empty() or variants.size()>8:return _bad("Invalid variant pool")
	var prices:={};var total:=-1
	for variant in variants:
		if variant not in VARIANTS or prices.has(variant):return _bad("Unknown or repeated pool variant")
		for right in [false,true]:
			var enc:=CombatEncounter.new();enc.id=&"rc2_pool_proof"
			var wave:=add_packet(enc,wave_id,template,variant,right)
			if wave==null:return _bad("Invalid pool template")
			enc.waves.append(wave)
			if pressure_revision!=0:
				var applied:=apply_pressure_revision(enc,wave,route,pressure_revision,right)
				if not applied.ok:return _bad(applied.reason)
			var catalog:=Catalog.new(enc,Field.CLASSIC)
			if not catalog.errors.is_empty():return _bad(str(catalog.errors))
			var price:=new_price(wave,catalog)
			var proof:=legality(wave,catalog)
			if not price.ok or not proof.ok:return _bad("Unsafe pool alternative %s/%s: %s; %s"%[wave_id,variant,price.get("reason","priced"),proof.get("reason","legal")]) if pressure_revision>=15 else _bad("Unsafe pool alternative")
			if total<0:total=price.total
			if price.total!=total:return _bad("Pool alternatives have unequal source debit")
		prices[variant]=total
	return {"ok":true,"total":total,"prices":prices}


static func compile(route:String,seed:String,recipe:String,historical_normal:=false,historical_paced:=false,pressure_revision:=0)->Dictionary:
	if pressure_revision not in [0,Shared.VERSION,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,19,20] or (pressure_revision!=0 and (historical_normal or historical_paced)):return _bad("Unknown or historical shared base revision")
	if historical_paced and (recipe!="r38_expert" or historical_normal):return _bad("Historical paced source requires exact released Expert recipe")
	if historical_normal and recipe!=NormalRecipes.get(route):return _bad("Historical Normal source requires exact route recipe")
	var specs:=recipe_for(route,recipe,historical_normal or historical_paced)
	if specs.is_empty():return _bad("Unknown finite RC2 recipe")
	var base:=base_for(route,seed,recipe)
	if not base_valid(route,base,recipe):return _bad("Unverified exact baseline")
	var enc:=base.encounter.duplicate(false) as CombatEncounter
	enc.id=ID;enc.enemies=base.encounter.enemies.duplicate();enc.routes=base.encounter.routes.duplicate();enc.clear_conditions=base.encounter.clear_conditions.duplicate()
	enc.waves=[]
	var wave_map:={};var added:={};var mapping:={};var pools:={};var tuned:={}
	# Reuse the already verified real revised Normal prefix, rather than
	# make an expert player wait through the obsolete original arrival clocks.
	# The two new Expert waves and terminal remain exact original Expert source.
	var paced_prefix:Dictionary={}
	if recipe=="r38_expert":
		paced_prefix=compile(route,seed,NormalRecipes[route],historical_paced,false,pressure_revision)
		if not paced_prefix.ok:return _bad("Exact revised Normal prefix unavailable")
	for i in base.encounter.waves.size():
		var arrivals:=specs.filter(func(spec):return int(spec.before)==i)
		# Independent deterministic order within the same source boundary.
		if recipe in ["r18_orbital","r19_colony"] or recipe.begins_with("r20_crimson") or recipe in ["r21_hive","r22_horizon","r23_armada","r30_expert","r38_expert"] or recipe.begins_with("r30_bullet"):
			arrivals.sort_custom(func(a,b):return ("starfall:rc2:order:"+seed+":"+String(a.id)).sha256_text()<("starfall:rc2:order:"+seed+":"+String(b.id)).sha256_text())
		for spec in arrivals:
			var right:=("starfall:rc2:packet:v1:"+seed+":"+String(spec.id)).sha256_text().left(1).hex_to_int()%2==1
			var variant:String=spec.get("variant","")
			if spec.has("variants"):
				var pool:=_pool(spec.template,spec.variants,route,String(spec.id) if pressure_revision!=0 else "pool",pressure_revision)
				if not pool.ok:return pool
				pools[StringName(spec.id)]=pool
				var choice:int=("starfall:rc2:variant:v1:"+seed+":"+String(spec.id)).sha256_text().left(8).hex_to_int()%spec.variants.size()
				variant=spec.variants[choice]
			var wave:=add_packet(enc,spec.id,spec.template,variant,right)
			if wave==null:return _bad("Invalid named packet")
			added[wave.id]={"template":spec.template,"variant":variant,"right":right}
			enc.waves.append(wave)
			if pressure_revision!=0:
				var applied:=apply_pressure_revision(enc,wave,route,pressure_revision,right)
				if not applied.ok:return _bad(applied.reason)
		wave_map[enc.waves.size()]=i
		mapping[i]=enc.waves.size()
		var original:WaveDefinition=base.encounter.waves[i]
		var copy:=original
		if not paced_prefix.is_empty() and i<paced_prefix.base.encounter.waves.size()-1:
			var revised:WaveDefinition=paced_prefix.encounter.waves[paced_prefix.old_to_new[i]]
			if revised.id!=original.id or revised.terminal_encounter!=null or original.terminal_encounter!=null:return _bad("Expert prefix identity mismatch")
			if Pacing.signature(revised)!=Pacing.signature(original):
				var old_ids:Array=original.spawns.map(func(a):return a.id)
				var new_ids:Array=revised.spawns.map(func(a):return a.id)
				if old_ids!=new_ids or original.clear_id!=revised.clear_id:return _bad("Expert prefix actor or clear identity changed")
				copy=revised
				tuned[copy.id]={"paced_normal_prefix":true,"old_signature":Pacing.signature(original),"new_signature":Pacing.signature(revised)}
		if recipe=="r18_orbital" and original.id==&"rook_lanes":
			copy=original.duplicate(false) as WaveDefinition;copy.spawns=original.spawns.duplicate()
			var found:=false
			for j in copy.spawns.size():
				var actor:=copy.spawns[j]
				if actor.id==&"center_diver":
					if not is_equal_approx(actor.at_seconds,7.0):return _bad("Exact Rook-Lane actor timing mismatch")
					var changed:=actor.duplicate(false) as SpawnEvent;changed.at_seconds=6.5
					copy.spawns[j]=changed;found=true
			if not found:return _bad("Missing actual Rook-Lane diver")
			tuned[copy.id]={"actor":"center_diver","from":7.0,"to":6.5}
		if recipe=="r19_colony" and String(original.id).begins_with("p02_broken_conveyor"):
			copy=original.duplicate(false) as WaveDefinition;copy.spawns=original.spawns.duplicate();copy.rails=original.rails.duplicate()
			if copy.rails.size()!=2 or not is_equal_approx(copy.rails[1].warning_at,16.0):return _bad("Exact second conveyor rail clock mismatch")
			var rail:=copy.rails[1].duplicate(false) as WaveDefinition.Rail;rail.warning_at=14.0;copy.rails[1]=rail
			var found:=0
			for j in copy.spawns.size():
				var actor:=copy.spawns[j]
				if actor.id in [&"p02_right_needle",&"p02_last_needle"]:
					var last:=actor.id==&"p02_last_needle"
					if not is_equal_approx(actor.at_seconds,25.0 if last else 12.0):return _bad("Exact conveyor needle clock mismatch")
					var changed:=actor.duplicate(false) as SpawnEvent;changed.at_seconds=20.0 if last else 10.5
					if (copy.rails[1] if last else copy.rails[0]).ends_at()>changed.at_seconds:return _bad("Conveyor rail must settle before new entry")
					copy.spawns[j]=changed;found+=1
			if found!=2:return _bad("Missing conveyor needles")
			tuned[copy.id]={"actor":"p02_last_needle","from":25.0,"to":20.0,"right_from":12.0,"right_to":10.5,"rail_from":16.0,"rail_to":14.0}
		if recipe=="r19_colony" and String(original.id).begins_with("p03_loading_bay"):
			copy=original.duplicate(false) as WaveDefinition;copy.spawns=original.spawns.duplicate()
			var found:=false
			for j in copy.spawns.size():
				var actor:=copy.spawns[j]
				if actor.id==&"p03_loading_bastion":
					if not is_equal_approx(actor.at_seconds,8.0):return _bad("Exact loading bay Bastion clock mismatch")
					var changed:=actor.duplicate(false) as SpawnEvent;changed.at_seconds=6.5;copy.spawns[j]=changed;found=true
			if not found:return _bad("Missing loading bay Bastion")
			tuned[copy.id]={"actor":"p03_loading_bastion","from":8.0,"to":6.5}
		if recipe=="r19_colony" and String(original.id).begins_with("p05_furnace_approach"):
			if original.rails.size()!=1 or not is_equal_approx(original.rails[0].warning_at,5.5):return _bad("Exact Furnace rail clock mismatch")
			copy=original.duplicate(false) as WaveDefinition;copy.spawns=original.spawns.duplicate();copy.rails=original.rails.duplicate()
			var found:=false
			for j in copy.spawns.size():
				var actor:=copy.spawns[j]
				if actor.id==&"p05_furnace_pass":
					if not is_equal_approx(actor.at_seconds,8.0):return _bad("Exact Furnace pass clock mismatch")
					var changed:=actor.duplicate(false) as SpawnEvent;changed.at_seconds=6.0;copy.spawns[j]=changed;found=true
			if not found:return _bad("Missing Furnace pass")
			var rail:=original.rails[0].duplicate(false) as WaveDefinition.Rail;rail.warning_at=3.5;copy.rails[0]=rail
			tuned[copy.id]={"actor":"p05_furnace_pass","from":8.0,"to":6.0,"rail_from":5.5,"rail_to":3.5}
		if recipe.begins_with("r20_crimson") and original.id==&"crosswind":
			copy=original.duplicate(false) as WaveDefinition;copy.spawns=original.spawns.duplicate()
			var found:=0
			for j in copy.spawns.size():
				var actor:=copy.spawns[j]
				if actor.id in [&"crosswind_rook",&"crosswind_wraith"]:
					var rook:=actor.id==&"crosswind_rook"
					if not is_equal_approx(actor.at_seconds,9.0 if rook else 2.0):return _bad("Exact crosswind actor mismatch")
					var changed:=actor.duplicate(false) as SpawnEvent;changed.at_seconds=4.5 if rook else .5;copy.spawns[j]=changed;found+=1
			if found!=2:return _bad("Missing crosswind actors")
			tuned[copy.id]={"actor":"crosswind_rook","from":9.0,"to":4.5,"wraith_from":2.0,"wraith_to":.5}
		if recipe.begins_with("r20_crimson") and original.id==&"beacon_approach":
			copy=original.duplicate(false) as WaveDefinition;copy.spawns=original.spawns.duplicate();copy.drops=original.drops.duplicate()
			var found:=false
			for j in copy.spawns.size():
				var actor:=copy.spawns[j]
				if actor.id==&"beacon_bastion":
					if not is_equal_approx(actor.at_seconds,7.0):return _bad("Exact Beacon Bastion clock mismatch")
					var changed:=actor.duplicate(false) as SpawnEvent;changed.at_seconds=5.4;copy.spawns[j]=changed;found=true
			if not found or copy.drops.size()!=1 or not is_equal_approx(copy.drops[0].at_seconds,6.0):return _bad("Missing exact Beacon supply")
			var supply:=copy.drops[0].duplicate(false) as WaveDefinition.Drop;supply.at_seconds=4.8;copy.drops[0]=supply
			tuned[copy.id]={"actor":"beacon_bastion","from":7.0,"to":5.4,"cache_from":6.0,"cache_to":4.8}
		# The original Signal wing and marked Rook used to commit at the
		# very edge/after the visible body exited. Shared first-clock
		# changes leave both modes the same real visible flight path.
		if pressure_revision>=5 and copy.id in [&"split_signal",&"picket_line"]:
			var changed_wave:=copy.duplicate(false) as WaveDefinition
			changed_wave.spawns=copy.spawns.duplicate();changed_wave.ambushes=copy.ambushes.duplicate()
			for j in changed_wave.spawns.size():
				var actor:=changed_wave.spawns[j]
				if actor.id!=&"signal_wing":continue
				var adjusted:=actor.duplicate(false) as SpawnEvent
				adjusted.attack_at_seconds=2.4
				changed_wave.spawns[j]=adjusted
			for j in changed_wave.ambushes.size():
				var mark:=changed_wave.ambushes[j]
				if mark.spawn_id!=&"signal_rook":continue
				var adjusted:=mark.duplicate(false) as AmbushEvent
				adjusted.first_attack=3.2
				changed_wave.ambushes[j]=adjusted
			copy=changed_wave
			tuned[copy.id]={"original_direct_clock":true,"old_signature":Pacing.signature(original),"new_signature":Pacing.signature(copy)}
		if pressure_revision>=9 and copy.terminal_encounter==null:
			copy=Calibration.original_wave(copy,enc,pressure_revision)
			tuned[copy.id]={"base_increment":true}
		enc.waves.append(copy)
	if pressure_revision>=9:Calibration.apply_original_hulls(enc,base.encounter,pressure_revision)
	if added.size()!=specs.size():return _bad("Missing recipe insertion")
	var catalog:=Catalog.new(enc,Field.CLASSIC)
	if not catalog.errors.is_empty():return _bad(str(catalog.errors))
	var total:=0
	var receipts:Array[Dictionary]=[]
	var proofs:={};var gates:={}
	for i in enc.waves.size():
		var wave:=enc.waves[i]
		var cost:=0
		if wave.terminal_encounter==null:
			var price:Dictionary
			if wave_map.has(i):
				var facts:=Reference.wave_facts(wave,catalog)
				price=Price.price(facts.rows,facts.links)
			else:price=new_price(wave,catalog)
			if not price.ok or price.total<=0:return _bad("Missing source debit")
			cost=price.total
		var row:Dictionary
		if wave_map.has(i):
			row=base.receipts[wave_map[i]].duplicate()
			if (row.debit_q!=cost and not tuned.has(wave.id)) or row.wave!=wave.id:return _bad("Original source/receipt changed")
			if tuned.has(wave.id):tuned[wave.id].merge({"before_q":row.debit_q,"after_q":cost})
		else:
			var proof:=legality(wave,catalog)
			if not proof.ok:return _bad(String(wave.id)+": "+proof.reason)
			proofs[wave.id]=proof
			if pools.has(wave.id) and cost!=pools[wave.id].total:return _bad("Selected pool debit changed")
			row={"id":"rc2/"+String(wave.id),"variant":String(wave.id),"wave":wave.id,"kind":"packet","tags":[]}
		row.start_q=total;total+=cost;row.end_q=total;row.debit_q=cost
		if row.kind=="gate":gates[wave.id]=row.start_q
		row.make_read_only();receipts.append(row)
	if gates.size()!=2 or receipts.back().kind!="terminal" or not sector_q_fits(pressure_revision,total):return _bad("Bad gates or finite total")
	receipts.make_read_only()
	var manifest:={"ok":true,"version":VERSION,"route":route,"seed":seed,"recipe":recipe,"encounter":enc,"base":base,"base_signature":Pacing.signature(base.encounter),"source_signature":Pacing.signature(enc),"receipts":receipts,"total_q":total,"gates":gates,"wave_map":wave_map,"old_to_new":mapping,"added":added,"pools":pools,"tuned":tuned,"proofs":proofs}
	if pressure_revision!=0:manifest.pressure_revision=pressure_revision
	if historical_normal:manifest.historical_normal=true
	if historical_paced:manifest.historical_paced=true
	manifest.make_read_only();return manifest

# Independently reconstructed reference, restricted to the fixed RC7 bank.
static var _reference_cache := preload("res://shared/verification_reference_cache.gd").new()

static func verify(candidate:Dictionary)->bool:
	if not candidate.is_read_only() or not candidate.get("ok",false) or candidate.get("version")!=VERSION or candidate.get("encounter") is not CombatEncounter or candidate.get("base") is not Dictionary:return false
	if candidate.get("route") is not String or candidate.get("seed") is not String or candidate.get("recipe") is not String or candidate.get("receipts") is not Array or not candidate.receipts.is_read_only():return false
	for row in candidate.receipts:
		if row is not Dictionary or not row.is_read_only():return false
	if candidate.has("historical_normal") and candidate.historical_normal!=true:return false
	if candidate.has("historical_paced") and candidate.historical_paced!=true:return false
	var eligible:bool=load("res://rc/private_scope.gd").cyclic_active() and candidate.get("pressure_revision",0)==20
	var expected:Dictionary={}
	var certified_base:=false
	# Approved fixed-bank build certification supplies detached expectations
	# only for the exact active scene/attempt and candidate object. Existing
	# source signatures, receipts, base checks and fallback all remain.
	if eligible and OS.has_feature("starfall_rc7_certified_sources"):
		var registry:Script=load("res://rc/certified_source_registry.gd")
		expected=registry.certified_reference(candidate,"dynamic")
		if not expected.is_empty():certified_base=registry.certified_base_valid(candidate)
	if expected.is_empty() and eligible:expected=_reference_cache.get_reference(candidate)
	if expected.is_empty():
		expected=compile(candidate.route,candidate.seed,candidate.recipe,candidate.get("historical_normal",false),candidate.get("historical_paced",false),candidate.get("pressure_revision",0))
		if eligible:_reference_cache.remember(candidate,expected,["base","encounter"])
	if not expected.ok or candidate.size()!=expected.size():return false
	for key in expected:
		if key not in ["encounter","base"] and candidate.get(key)!=expected[key]:return false
	return (certified_base or base_valid(candidate.route,candidate.base,candidate.recipe)) and Pacing.signature(candidate.base.encounter)==expected.base_signature and Pacing.signature(candidate.encounter)==expected.source_signature
