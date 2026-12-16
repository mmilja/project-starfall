extends RefCounted

## S09c2 candidate authority: one exact earlier signature and distinct
## later existing recovery carrier. No persistent or campaign authority.
const Demo:=preload("res://combat/strategy/equipment_demo_patterns.gd")
const Variants:=preload("res://combat/strategy/physical_source_variants.gd")
const Pacing:=preload("res://combat/pressure/hardening_pacing.gd")
const Threat:=preload("res://combat/threat_source.gd")
const Secondary:=preload("res://combat/strategy/equipment_demo_secondary.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Beam:=preload("res://combat/strategy/equipment_demo_beam.gd")
const Hive:=preload("res://combat/encounters/hive.tres")
const Armada:=preload("res://combat/encounters/final_armada.tres")
const Crimson:=preload("res://combat/encounters/crimson_nebula.tres")
const Opening:=preload("res://combat/encounters/opening_waves.tres")
const Moved:=preload("res://combat/core_sector_rewards.gd")
const Targets:={
	Demo.SPREADER:[&"rook_lanes",&"rook_carrier",&"rook_recovery"],
	Demo.CROSSLINE:[&"bastion_lane",&"bastion",&""],
	Demo.THREADBEAM:[&"split_signal",&"signal_rook",&""],
	Demo.DART:[&"picket_line",&"signal_rook",&""],
	Demo.INTERCEPT:[&"feeding_lane",&"center",&""],
	Demo.RAIL:[&"",&"p01_rook_carrier",&"p01_carrier_capacitor"],
	Demo.SWEEP:[&"p00_approach",&"p00_second_rook",&""],
	Demo.ANCHOR:[&"p04_relay_gantry",&"p04_gantry_tail",&""],
}
const TerminalTargets:={Demo.WARDEN:&"iron_warden",Demo.RACK:&"iron_warden",Demo.FLARE:&"veil_frigate",Demo.RELAY:&"brood_regent"}
var terminal_scene_path:=""
var _flare_parent
var _pod:Dictionary={}
var valid:=false
var module:StringName
var intro_wave:=-1
var intro_actor:StringName
var carrier_wave:=-1
var carrier_actor:StringName
var _source_serial:=-1
var _next:=0
var _used:=false
var _seen_bolts:={}
var _beam:Beam
var _secondary:Secondary
var events:Array[Dictionary]=[]

static func _actor(enc:CombatEncounter,wave_id:StringName,actor_id:StringName)->Dictionary:
	for i in enc.waves.size():
		if enc.waves[i].id!=wave_id:continue
		for a in enc.waves[i].spawns:
			if a.id==actor_id:return {"index":i,"actor":a}
	return {}

func _init(base:CombatEncounter,actual:CombatEncounter,wave_id:StringName,owner:StringName,weapon:StringName,available:int,moved:Dictionary,reference:Dictionary={})->void:
	if base==null or actual==null or not Targets.has(weapon) and not TerminalTargets.has(weapon):return
	var expected:=Variants.equipment_demo(base,wave_id,owner,weapon,available)
	if not expected.ok or Pacing.signature(actual)!=expected.signature:return
	var target:Array=Targets.get(weapon,[])
	var stock_source:CombatEncounter=Crimson if weapon in [Demo.THREADBEAM,Demo.FLARE] else (Armada if weapon==Demo.DART else (Hive if weapon in [Demo.INTERCEPT,Demo.RELAY] else Opening))
	var route_id:="the_hive" if weapon==Demo.INTERCEPT else String(stock_source.id)
	# Current authentic Orbital source retains the exact stock carrier or
	# terminal in its independently compiled dynamic encounter. Historical
	# Lab fixtures still compare against the original authored source.
	if weapon in [Demo.SPREADER,Demo.CROSSLINE,Demo.WARDEN,Demo.RACK] and not reference.is_empty():
		if reference.get("route")!="orbital_defense" or reference.get("recipe")!=Dynamic.NormalRecipes["orbital_defense"] or not Dynamic.verify(reference):return
		stock_source=reference.encounter;route_id="orbital_defense"
	if weapon in [Demo.THREADBEAM,Demo.FLARE] and not reference.is_empty():
		if reference.get("route")!="crimson_nebula" or reference.get("recipe")!=Dynamic.NormalRecipes["crimson_nebula"] or not Dynamic.verify(reference):return
		stock_source=reference.encounter;route_id="crimson_nebula"
	if weapon in [Demo.INTERCEPT,Demo.RELAY] and not reference.is_empty():
		if reference.get("route")!="the_hive" or reference.get("recipe")!=Dynamic.NormalRecipes["the_hive"] or not Dynamic.verify(reference):return
		stock_source=reference.encounter;route_id="the_hive"
	if weapon==Demo.DART and not reference.is_empty():
		if reference.get("route")!="final_armada" or reference.get("recipe")!=Dynamic.NormalRecipes["final_armada"] or not Dynamic.verify(reference):return
		stock_source=reference.encounter;route_id="final_armada"
	if weapon in [Demo.ANCHOR,Demo.SWEEP,Demo.RAIL]:
		if reference.get("route")!="dead_colony" or reference.get("recipe")!=Dynamic.NormalRecipes["dead_colony"] or not Dynamic.verify(reference):return
		stock_source=reference.encounter;route_id="dead_colony"
		if weapon==Demo.RAIL:
			var matches:=stock_source.waves.filter(func(w):return String(w.id).begins_with("p01_salvage_line") and w.spawns.any(func(a):return a.id==&"p01_rook_carrier" and a.reward_id==&"p01_carrier_capacitor"))
			if matches.size()!=1:return
			target=[matches[0].id,target[1],target[2]]
	var strategic_sweep:=weapon==Demo.SWEEP and wave_id==&"r19_salvage_dive" and owner==&"r19_salvage_dive_relief"
	if strategic_sweep:
		var carriers:=stock_source.waves.filter(func(w):return String(w.id).begins_with("p04_relay_gantry") and w.spawns.any(func(a):return a.id==&"p04_gantry_right" and a.reward_id.is_empty()))
		if carriers.size()!=1:return
		target=[carriers[0].id,&"p04_gantry_right",&""]
	var strategic_dart:=weapon==Demo.DART and wave_id==&"r23_1_2" and owner==&"r23_1_2_relief"
	if strategic_dart:target=[&"r23_2_3",&"r23_2_3_relief",&""]
	if base.id!=stock_source.id:return
	if TerminalTargets.has(weapon):
		var later_id:StringName=TerminalTargets[weapon]
		var first_terminal:=_actor(actual,wave_id,owner)
		if first_terminal.is_empty():return
		var stock_scene:PackedScene
		for w in stock_source.waves:
			if w.id==later_id:stock_scene=w.terminal_encounter
		for i in actual.waves.size():
			var w:=actual.waves[i]
			if w.id!=later_id or w.terminal_encounter==null or stock_scene==null or w.terminal_encounter.resource_path!=stock_scene.resource_path or i<=first_terminal.index:continue
			var terminal:=w.terminal_encounter.instantiate()
			var ids:Dictionary=terminal.salvage_ids()
			terminal.free()
			if weapon not in ids.values():return
			module=weapon;intro_wave=first_terminal.index;intro_actor=owner;carrier_wave=i;terminal_scene_path=stock_scene.resource_path;valid=true
		return
	var first:=_actor(actual,wave_id,owner)
	var later:=_actor(actual,target[0],target[1])
	var original:=_actor(stock_source,target[0],target[1])
	if first.is_empty() or later.is_empty() or original.is_empty() or first.index>=later.index or Pacing.signature(later.actor)!=Pacing.signature(original.actor):return
	var stock_catalog:=Catalog.new(stock_source);var actual_catalog:=Catalog.new(actual)
	if Pacing.signature(stock_catalog.routes[original.actor.route_id])!=Pacing.signature(actual_catalog.routes[later.actor.route_id]) or Pacing.signature(stock_catalog.enemies[original.actor.enemy_id])!=Pacing.signature(actual_catalog.enemies[later.actor.enemy_id]):return
	if target[2].is_empty():
		var known:=Moved.bind(route_id,actual,[],strategic_sweep,strategic_dart)
		if not known.ok or moved.get(target[0],{}).get(target[1],{})!=known.rows[target[0]][target[1]]:return
	else:
		var reward:EncounterReward
		var stock:EncounterReward
		for r in actual.rewards:
			if r.id==target[2]:reward=r
		for r in stock_source.rewards:
			if r.id==target[2]:stock=r
		if reward==null or stock==null or reward.unlock_id!=weapon or Pacing.signature(reward)!=Pacing.signature(stock):return
	module=weapon;intro_wave=first.index;intro_actor=owner;carrier_wave=later.index;carrier_actor=target[1];valid=true

func reset()->void:
	_source_serial=-1;_next=0;_used=false;_seen_bolts.clear();events.clear();_beam=null;_secondary=null;_flare_parent=null;_pod.clear()

func ready()->bool:return valid and _next==Demo.count(module) and not _used

# Called only by the actual Sortie after adding genuine projectiles.
# Match live enemy, current committed index and exact ray objects.
func observe(director,weapon:StringName,source:Threat,index:int,bolts:Array,live_bolts:Array)->bool:
	if not valid or _used or weapon!=module or director.wave_index!=intro_wave or source==null or source.kind!=Threat.Kind.ENEMY_MUZZLE or source.authored_id!=intro_actor or index!=_next or absf(source.committed_at-director._time)>.0001:return false
	if _source_serial>=0 and source.instance_serial!=_source_serial:return false
	var actor=director.live_enemies.filter(func(e):return e.serial==source.instance_serial and e.spawn.id==intro_actor)
	if actor.size()!=1 or actor[0].spawn.demonstration_module!=module or actor[0].demonstration_index!=index or actor[0].visibility<1.0 or not source.launch_anchor.is_equal_approx(actor[0].position+Vector2(0,actor[0].radius)):return false
	var rays:=Demo.shots(module,index)
	if rays.is_empty() or bolts.size()!=rays.size():return false
	var ids:={}
	for i in bolts.size():
		var bolt=bolts[i]
		var ray:=rays[i]
		if bolt==null or bolt not in live_bolts or bolt.serial<0 or ids.has(bolt.serial) or _seen_bolts.has(bolt.serial) or bolt.threat_source==null or bolt.threat_source.kind!=Threat.Kind.ENEMY_MUZZLE or bolt.threat_source.instance_serial!=source.instance_serial or bolt.threat_source.authored_id!=intro_actor or bolt.threat_source.committed_at!=source.committed_at or not bolt.position.is_equal_approx(source.launch_anchor+ray.offset) or not bolt.threat_source.launch_anchor.is_equal_approx(bolt.position) or not bolt.velocity.is_equal_approx(ray.velocity) or bolt.demonstration_effect!=ray.get("effect",&""):return false
		ids[bolt.serial]=true
	_seen_bolts.merge(ids);_source_serial=source.instance_serial;_next+=1
	events.append({"kind":&"committed","module":module,"wave":intro_wave,"actor":intro_actor,"serial":_source_serial,"index":index,"bolts":ids.keys()})
	return true

# Beam proof requires the same actual live object from real start to
# finite expiry. Contact with the player is not a criterion.
func observe_beam_start(director,beam:Beam,live:Array)->bool:
	if not valid or module!=Demo.THREADBEAM or _beam!=null or _used or beam==null or beam not in live or director.wave_index!=intro_wave or beam.source==null or beam.source.kind!=Threat.Kind.ENEMY_MUZZLE or beam.source.authored_id!=intro_actor or absf(beam.source.committed_at-director._time)>.0001 or beam.age!=0.0:return false
	var actors=director.live_enemies.filter(func(e):return e.serial==beam.source.instance_serial and e.spawn.id==intro_actor)
	if actors.size()!=1 or actors[0].spawn.demonstration_module!=module or actors[0].demonstration_index!=0 or actors[0].visibility<1.0 or not beam.source.launch_anchor.is_equal_approx(actors[0].position+Vector2(0,actors[0].radius)):return false
	_beam=beam;_source_serial=beam.source.instance_serial
	return true

func observe_beam_completion(director,beam:Beam,live:Array)->bool:
	if not valid or module!=Demo.THREADBEAM or _beam==null or _beam!=beam or _used or _next!=0 or beam not in live or director.wave_index!=intro_wave or not is_equal_approx(beam.age,Demo.BEAM_DURATION) or absf(director._time-beam.source.committed_at-Demo.BEAM_DURATION)>.035:return false
	_next=1
	events.append({"kind":&"committed","module":module,"wave":intro_wave,"actor":intro_actor,"serial":_source_serial,"index":0,"beam":beam.serial})
	return true

# Anchor proof happens once the actual line arms; disc proof after the
# actual outward and return legs. Neither requires a player contact.
func observe_secondary_start(director,value:Secondary,live:Array)->bool:
	if not valid or module not in [Demo.ANCHOR,Demo.SWEEP] or _secondary!=null or _used or value==null or value.module!=module or value not in live or director.wave_index!=intro_wave or value.source==null or value.source.kind!=Threat.Kind.ENEMY_MUZZLE or value.source.authored_id!=intro_actor or absf(value.source.committed_at-director._time)>.0001 or value.witnessed:return false
	var actors=director.live_enemies.filter(func(e):return e.serial==value.source.instance_serial and e.spawn.id==intro_actor)
	if actors.size()!=1 or actors[0].spawn.demonstration_module!=module or actors[0].demonstration_index!=0 or actors[0].visibility<1.0 or not value.source.launch_anchor.is_equal_approx(actors[0].position+Vector2(0,actors[0].radius)):return false
	_secondary=value;_source_serial=value.source.instance_serial
	return true

func observe_secondary_witness(director,value:Secondary,live:Array)->bool:
	if not valid or _secondary==null or _secondary!=value or _used or _next!=0 or not value.witnessed or value not in live or director.wave_index!=intro_wave:return false
	if module==Demo.ANCHOR:
		if value.anchor==null or director._time<value.anchor.arms_at-.00001 or director._time-value.anchor.arms_at>.035:return false
	elif module==Demo.SWEEP:
		if value.next!=value.route.size() or not value.position.is_equal_approx(value.source.launch_anchor) or absf(value.traveled-Demo.disc_length())>.01:return false
	else:return false
	_next=1
	events.append({"kind":&"committed","module":module,"wave":intro_wave,"actor":intro_actor,"serial":_source_serial,"index":0,"secondary":value.serial})
	return true

# Actual stock cone removed real player projectile objects. Empty
# activations do not fabricate proof; either finite attempt can witness.
func observe_intercept(director,source:Threat,index:int,before:Array,removed:Array,remaining:Array)->bool:
	if not valid or module!=Demo.INTERCEPT or _used or _next!=0 or director.wave_index!=intro_wave or source==null or source.kind!=Threat.Kind.ENEMY_MUZZLE or source.authored_id!=intro_actor or index<0 or index>=Demo.count(module) or absf(source.committed_at-director._time)>.0001 or removed.is_empty() or removed.size()>Demo.INTERCEPT_LIMIT:return false
	var actors=director.live_enemies.filter(func(e):return e.serial==source.instance_serial and e.spawn.id==intro_actor)
	if actors.size()!=1 or actors[0].spawn.demonstration_module!=module or actors[0].demonstration_index!=index or not source.launch_anchor.is_equal_approx(actors[0].position+Vector2(0,actors[0].radius)):return false
	var seen:={}
	for shot in removed:
		if shot==null or shot not in before or shot in remaining or seen.has(shot) or not Demo.in_intercept(source.launch_anchor,shot.position):return false
		seen[shot]=true
	_source_serial=source.instance_serial;_next=Demo.count(module)
	events.append({"kind":&"committed","module":module,"wave":intro_wave,"actor":intro_actor,"serial":_source_serial,"index":index,"removed":removed.size()})
	return true

# Physical accepted small panel penetration, not launch or warning.
func observe_rail(director,bolt,target,before:int,live:Array)->bool:
	if not valid or module!=Demo.RAIL or _used or _next!=0 or director.wave_index!=intro_wave or bolt==null or bolt not in live or bolt.demonstration_effect!=&"rail" or bolt.threat_source==null or bolt.threat_source.kind!=Threat.Kind.ENEMY_MUZZLE or bolt.threat_source.authored_id!=intro_actor or target==null or target.spawn.demo_rail_panel_for!=intro_actor or target.spawn.reward_id!=&"" or target.radius>15.0 or target.health>=before or bolt.demonstration_pierced_serial!=target.serial or bolt.position.distance_to(target.position)>target.radius+bolt.radius+Demo.POD_SPEED/60.0+.01:return false
	var actors=director.live_enemies.filter(func(e):return e.serial==bolt.threat_source.instance_serial and e.spawn.id==intro_actor)
	if actors.size()!=1 or actors[0].spawn.demonstration_module!=module:return false
	_source_serial=bolt.threat_source.instance_serial;_next=1
	events.append({"kind":&"committed","module":module,"wave":intro_wave,"actor":intro_actor,"serial":_source_serial,"index":0,"bolt":bolt.serial,"panel":target.serial})
	return true

func _actual_origin(director,source:Threat)->bool:
	if not valid or _used or _next!=0 or director.wave_index!=intro_wave or source==null or source.kind!=Threat.Kind.ENEMY_MUZZLE or source.authored_id!=intro_actor or absf(source.committed_at-director._time)>.0001:return false
	var actors=director.live_enemies.filter(func(e):return e.serial==source.instance_serial and e.spawn.id==intro_actor)
	return actors.size()==1 and actors[0].spawn.demonstration_module==module and actors[0].demonstration_index==0 and actors[0].visibility>=1.0 and source.launch_anchor.is_equal_approx(actors[0].position+Vector2(0,actors[0].radius))

func observe_flare_launch(director,bolt,live:Array)->bool:
	if module!=Demo.FLARE or _flare_parent!=null or bolt==null or bolt not in live or not _actual_origin(director,bolt.threat_source) or not is_equal_approx(bolt.demonstration_split_remaining,Demo.SPLIT_DISTANCE):return false
	_flare_parent=bolt;_source_serial=bolt.threat_source.instance_serial
	return true

func observe_flare_split(director,parent,children:Array,live:Array)->bool:
	if module!=Demo.FLARE or _flare_parent==null or _flare_parent!=parent or _next!=0 or _used or director.wave_index!=intro_wave or children.size()!=2 or parent in live:return false
	var center:Vector2=parent.threat_source.launch_anchor+parent.velocity.normalized()*Demo.SPLIT_DISTANCE
	var velocities:=Demo.split_velocities(parent.velocity)
	for i in children.size():
		var b=children[i]
		if b not in live or b.threat_source.kind!=Threat.Kind.PROJECTILE_SPLIT or b.threat_source.instance_serial!=_source_serial or not b.threat_source.launch_anchor.is_equal_approx(center) or not b.velocity.is_equal_approx(velocities[i]):return false
	_next=1
	events.append({"kind":&"committed","module":module,"wave":intro_wave,"actor":intro_actor,"serial":_source_serial,"index":0,"parent":parent.serial})
	return true

func observe_pod_start(director,pod:Dictionary,live:Array)->bool:
	if module!=Demo.RELAY or not _pod.is_empty() or pod not in live or not _actual_origin(director,pod.source) or not pod.position.is_equal_approx(pod.source.launch_anchor+Vector2.DOWN*Demo.POD_ANCHOR):return false
	_pod=pod.duplicate();_source_serial=pod.source.instance_serial
	return true

func observe_pod_fired(director,pod:Dictionary,bolts:Array,live:Array)->bool:
	if module!=Demo.RELAY or _pod.is_empty() or _pod!=pod or _next!=0 or _used or director.wave_index!=intro_wave or bolts.size()!=3 or director._time<pod.due-.0001:return false
	var velocities:=Demo.pod_rays()
	for i in bolts.size():
		var b=bolts[i]
		if b not in live or b.threat_source.kind!=Threat.Kind.POD_MUZZLE or b.threat_source.instance_serial!=_source_serial or not b.threat_source.launch_anchor.is_equal_approx(pod.position) or not b.velocity.is_equal_approx(velocities[i]):return false
	_next=1
	events.append({"kind":&"committed","module":module,"wave":intro_wave,"actor":intro_actor,"serial":_source_serial,"index":0,"pod":pod.serial})
	return true

func terminal_eligible(weapon:StringName,wave:int,scene_path:String)->bool:
	if weapon!=module:return true
	return not terminal_scene_path.is_empty() and ready() and wave==carrier_wave and scene_path==terminal_scene_path

func consume_terminal(weapon:StringName,wave:int,scene_path:String,part:int)->bool:
	if weapon!=module:return true
	if not terminal_eligible(weapon,wave,scene_path):return false
	_used=true
	events.append({"kind":&"terminal_recovered","module":module,"wave":wave,"part":part,"demonstration_serial":_source_serial})
	return true

# Only WaveDirector's accepted lethal source path calls consume.
# Any other source is unaffected unless it attempts the gated module.
func consume(weapon:StringName,wave:int,actor:StringName,serial:int)->bool:
	if weapon!=module:return true
	if not terminal_scene_path.is_empty() or not ready() or wave!=carrier_wave or actor!=carrier_actor or serial<0 or serial==_source_serial:return false
	_used=true
	events.append({"kind":&"recovered","module":module,"wave":wave,"actor":actor,"serial":serial,"demonstration_serial":_source_serial})
	return true
