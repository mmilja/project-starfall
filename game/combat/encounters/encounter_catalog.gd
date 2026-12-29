extends RefCounted

const Demo:=preload("res://combat/strategy/equipment_demo_patterns.gd")

const Brood:=preload("res://combat/strategy/brood_carrier_pattern.gd")
const Wellwright:=preload("res://combat/strategy/wellwright_pattern.gd")
const Dreadnought:=preload("res://combat/strategy/dreadnought_pattern.gd")
const Ghostwing:=preload("res://combat/strategy/ghostwing_pattern.gd")
const Bulwark:=preload("res://combat/strategy/bulwark_pattern.gd")
const Picket:=preload("res://combat/strategy/picket_pattern.gd")
const Modules := preload("res://profile/module_catalog.gd")
const CombatField := preload("res://combat/combat_field.gd")
const Vanguard = preload("res://prototype/vanguard.gd")
const Encounter = preload("res://combat/encounters/combat_encounter.gd")
const Enemy = preload("res://combat/encounters/enemy_definition.gd")
const Route = preload("res://combat/encounters/flight_route.gd")
const Reward = preload("res://combat/encounters/encounter_reward.gd")
const Wave = preload("res://combat/encounters/wave_definition.gd")
const Spawn = preload("res://combat/encounters/spawn_event.gd")
const Clear = preload("res://combat/encounters/wave_clear.gd")
const RunState = preload("res://combat/run_state.gd")

var errors := PackedStringArray()
var enemies: Dictionary[StringName, Resource]
var routes: Dictionary[StringName, Resource]
var rewards: Dictionary[StringName, Resource]
var clears: Dictionary[StringName, Resource]
var _field: Rect2


func _init(encounter: Encounter, field: Rect2 = CombatField.CLASSIC) -> void:
	_field = field
	if encounter == null:
		errors.append("An encounter resource is required.")
		return

	enemies = _index(encounter.enemies, "Enemy")
	routes = _index(encounter.routes, "Route")
	rewards = _index(encounter.rewards, "Reward")
	clears = _index(encounter.clear_conditions, "Clear condition")
	var waves := _index(encounter.waves, "Wave")
	if waves.is_empty():
		errors.append("The encounter needs at least one wave.")

	for index in encounter.waves.size():
		var wave := encounter.waves[index]
		if wave == null:
			continue
		if wave.terminal_encounter != null and index != encounter.waves.size() - 1:
			errors.append("Only the final wave can have a terminal encounter.")
		if encounter.requires_terminal and index == encounter.waves.size() - 1 and wave.terminal_encounter == null:
			errors.append("The sector needs a final terminal encounter.")

	for enemy: Enemy in enemies.values():
		if enemy.health < 1 or not is_finite(enemy.radius) or enemy.radius <= 0.0:
			errors.append("Enemy '%s' needs positive health and radius." % enemy.id)
		if not Enemy.Behavior.values().has(enemy.behavior):
			errors.append("Enemy '%s' has an unknown behavior." % enemy.id)
		elif not enemy.model_compatible():
			errors.append("Enemy '%s' has an incompatible explicit model." % enemy.id)
		if not is_finite(enemy.picket_aim_slope) or (enemy.picket_aim_slope!=0.0 and (enemy.behavior!=Enemy.Behavior.PICKET or enemy.picket_aim_slope not in [0.20,0.35])):
			errors.append("Enemy '%s' has an unadmitted Picket targeting profile." % enemy.id)
	for route: Route in routes.values():
		_validate_route(route)
	for reward: Reward in rewards.values():
		if not reward.unlock_id.is_empty() and reward.unlock_id not in Modules.RECOVERIES:
			errors.append("Unknown recovery ID in reward '%s'." % reward.id)
		elif not reward.unlock_id.is_empty() and reward.unlock_name.strip_edges().is_empty():
			errors.append("Recovery '%s' needs a display name." % reward.id)
		elif reward.unlock_id.is_empty() and not RunState.Pickup.values().has(reward.kind):
			errors.append("Reward '%s' has an unknown pickup kind." % reward.id)
	for wave: Wave in waves.values():
		_validate_wave(wave)
	for drop in encounter.timed_drops:
		if drop == null:
			errors.append("A timed drop is missing its resource.")
			continue
		if not _valid_time(drop.at_seconds) or not drop.position.is_finite() or not _field.has_point(drop.position):
			errors.append("Timed drop '%s' has invalid time or position." % drop.reward_id)
		if not rewards.has(drop.reward_id):
			errors.append("Timed drop references unknown reward '%s'." % drop.reward_id)
		elif not (rewards[drop.reward_id] as Reward).unlock_id.is_empty():
			errors.append("Timed drop '%s' must be a pickup." % drop.reward_id)


# Construction helpers sometimes only need exact first-by-ID lookup while
# building a candidate that is not yet a complete encounter. This is NOT a
# Catalog validation result and carries no acceptance/error status. Every
# authored/admitted candidate must still build its full validating Catalog.
static func construction_indexes(encounter:Encounter)->Dictionary:
	return {"enemies":_construction_index(encounter.enemies),"routes":_construction_index(encounter.routes),"clears":_construction_index(encounter.clear_conditions)}

static func _construction_index(resources:Array)->Dictionary[StringName,Resource]:
	var result:Dictionary[StringName,Resource]={}
	for item in resources:
		if item!=null and not String(item.id).strip_edges().is_empty() and not result.has(item.id):result[item.id]=item
	return result


func _index(resources: Array, label: String) -> Dictionary[StringName, Resource]:
	var result: Dictionary[StringName, Resource] = {}
	for item in resources:
		if item == null:
			errors.append("%s is missing its resource." % label)
		elif String(item.id).strip_edges().is_empty():
			errors.append("%s needs an ID." % label)
		elif result.has(item.id):
			errors.append("%s ID '%s' is duplicated." % [label, item.id])
		else:
			result[item.id] = item
	return result


func _validate_route(route: Route) -> void:
	if route.points.is_empty() or not _valid_time(route.travel_seconds):
		errors.append("Route '%s' needs a point and a valid duration." % route.id)
		return
	if (route.points.size() > 1 or route.exits_on_completion) and route.travel_seconds <= 0.0:
		errors.append("Route '%s' needs a positive duration to move or exit." % route.id)
	for point in route.points:
		if not point.is_finite():
			errors.append("Route '%s' contains an invalid point." % route.id)
			break


func _validate_wave(wave: Wave) -> void:
	if not _valid_time(wave.minimum_survival_seconds):
		errors.append("Wave needs a finite nonnegative survival duration.")
	if not wave.clear_reward_id.is_empty():
		var reward := rewards.get(wave.clear_reward_id) as Reward
		if reward == null or not reward.unlock_id.is_empty() or not wave.clear_reward_position.is_finite() or not _field.has_point(wave.clear_reward_position):
			errors.append("Wave '%s' needs a valid clear pickup and position." % wave.id)
	var last_drop_time := 0.0
	for drop in wave.drops:
		if drop == null:
			errors.append("Wave '%s' has a missing pickup." % wave.id)
			continue
		var reward := rewards.get(drop.reward_id) as Reward
		if reward == null or not reward.unlock_id.is_empty() or not _valid_time(drop.at_seconds) or drop.at_seconds < last_drop_time or not _field.has_point(drop.position):
			errors.append("Wave '%s' needs ordered pickups inside the field." % wave.id)
		last_drop_time = drop.at_seconds
	var previous_end := 0.0
	for rail in wave.rails:
		if rail == null:
			errors.append("Wave '%s' has a missing rail." % wave.id)
			continue
		if not _valid_time(rail.warning_at) or not _valid_time(rail.warning_seconds) or rail.warning_seconds <= 0.0 or not _valid_time(rail.active_seconds) or rail.active_seconds <= 0.0 or rail.warning_at < previous_end:
			errors.append("Wave '%s' needs ordered, separate rail intervals with positive durations." % wave.id)
		previous_end = rail.ends_at()
		if not is_finite(rail.left) or not is_finite(rail.right) or rail.left < _field.position.x or rail.right > _field.end.x or rail.right <= rail.left:
			errors.append("Wave '%s' has an invalid rail lane." % wave.id)
		if not is_finite(rail.escape_x) or rail.escape_x < _field.position.x + CombatField.EDGE_INSET or rail.escape_x > _field.end.x - CombatField.EDGE_INSET or (rail.escape_x >= rail.left - Vanguard.CONTACT_RADIUS and rail.escape_x <= rail.right + Vanguard.CONTACT_RADIUS):
			errors.append("Wave '%s' needs a reachable escape outside the rail." % wave.id)
	var spawns := _index(wave.spawns, "Spawn in '%s'" % wave.id)
	var last_launch := 0.0
	var last_warning:=0.0
	var repeated:=wave.curves.any(func(e):return e!=null and e.cadence_repeat)
	for event in wave.curves:
		if event == null:
			errors.append("Wave '%s' has a missing curve." % wave.id)
			continue
		if not _valid_time(event.warning_at) or not _valid_time(event.lead) or event.lead <= 0 or event.warning_at < last_warning or (not repeated and event.warning_at < last_launch):
			errors.append("Wave '%s' needs ordered curve warnings with positive lead." % wave.id)
		if event.cadence_repeat and not event.physical_origin and event.emitter.is_empty():
			errors.append("A repeated remote projectile needs its actual named controller.")
		if event.cadence_repeat:
			var originals:=wave.curves.filter(func(a):return a!=null and not a.cadence_repeat and a.emitter==event.emitter and a.physical_origin==event.physical_origin and a.mirrored==event.mirrored and is_equal_approx(a.lead,event.lead) and is_equal_approx(a.warning_at+a.lead,event.warning_at))
			var repeats:=wave.curves.filter(func(a):return a!=null and a.cadence_repeat and a.emitter==event.emitter)
			if originals.size()!=1 or repeats.size()!=1:errors.append("Unmatched physical Lens repeat.")
			elif event.cadence_parent_id!=originals[0].attack_id or (not event.cadence_parent_id.is_empty() and event.attack_id!=StringName(String(event.cadence_parent_id)+"__rate2")) or (event.cadence_parent_id.is_empty() and not event.attack_id.is_empty()):
				errors.append("Unmatched physical controller repeat.")
		if not event.emitter.is_empty() and not spawns.has(event.emitter):
			errors.append("Wave '%s' references an unknown curve emitter." % wave.id)
		if event.physical_origin:
			var owner:=spawns.get(event.emitter) as Spawn
			var route:=routes.get(owner.route_id) as Route if owner!=null else null
			var def:=enemies.get(owner.enemy_id) as Enemy if owner!=null else null
			if owner==null or route==null or def==null or def.behavior!=Enemy.Behavior.TARGET or not route.exits_on_completion or owner.field_shield_seconds<=0.0 or owner.at_seconds+owner.field_shield_seconds>=event.warning_at+event.lead or event.warning_at<owner.at_seconds or event.warning_at+event.lead>=owner.at_seconds+route.travel_seconds:
				errors.append("Physical emitter needs a finite visible target with interrupt window.")
			elif route.position_at(event.warning_at-owner.at_seconds).distance_to(route.position_at(event.warning_at+event.lead-owner.at_seconds))>0.001:
				errors.append("Physical emitter must hold its actual origin through commitment.")
		last_launch = event.warning_at + event.lead
		last_warning=event.warning_at
	var marked := {}
	for event in wave.ambushes:
		if event == null or not spawns.has(event.spawn_id) or marked.has(event.spawn_id):
			errors.append("Wave '%s' needs a unique existing spawn for each ambush." % wave.id)
			continue
		marked[event.spawn_id] = true
		if not event.Side.values().has(event.side) or not _valid_time(event.reveal_start) or not _valid_time(event.reveal_end) or not _valid_time(event.first_attack) or not (0 < event.reveal_start and event.reveal_start < event.reveal_end and event.reveal_end < event.first_attack):
			errors.append("Ambush '%s' needs a side and ordered reveal and attack times." % event.spawn_id)
	for spawn: Spawn in spawns.values():
		if not _valid_time(spawn.at_seconds):
			errors.append("Spawn '%s' has an invalid time." % spawn.id)
		if not enemies.has(spawn.enemy_id):
			errors.append("Spawn '%s' references unknown enemy '%s'." % [spawn.id, spawn.enemy_id])
		if not routes.has(spawn.route_id):
			errors.append("Spawn '%s' references unknown route '%s'." % [spawn.id, spawn.route_id])
		if not spawn.reward_id.is_empty() and not rewards.has(spawn.reward_id):
			errors.append("Spawn '%s' references unknown reward '%s'." % [spawn.id, spawn.reward_id])
		var enemy := enemies.get(spawn.enemy_id) as Enemy
		if enemy != null:
			# A TARGET model is a distinct source-bound identity, not an arbitrary
			# alternate image. Historical unannotated sources retain old behavior.
			if enemy.behavior==Enemy.Behavior.TARGET and not enemy.model_id.is_empty():
				var expected:=&"escort" if not spawn.demo_rail_panel_for.is_empty() else &"scout"
				for group in wave.groups:
					if group==null:continue
					if group.coordinator==spawn.id:expected=&"coordinator"
					elif spawn.id in group.escorts:expected=&"escort"
				for curve in wave.curves:
					if curve!=null and curve.physical_origin and curve.emitter==spawn.id:expected=&"lens"
				if enemy.model_id!=expected:errors.append("Spawn '%s' has an explicit TARGET model without matching source context." % spawn.id)
			var curve_shield:=enemy.behavior==Enemy.Behavior.TARGET and spawn.reward_id.is_empty() and wave.curves.any(func(event):return event!=null and event.physical_origin and event.emitter==spawn.id)
			var convoy_shield:=spawn.convoy_deployment and enemy.behavior==Enemy.Behavior.REINFORCEMENT_COURIER and spawn.reward_id.is_empty() and spawn.field_shield_seconds>0.0 and spawn.field_shield_seconds+0.35<spawn.attack_at_seconds
			if spawn.convoy_deployment and not convoy_shield:errors.append("Invalid protected convoy source %s." % spawn.id)
			if enemy.model_id==&"brood_carrier" and not convoy_shield:errors.append("Brood Carrier requires a finite protected two-bay deployment %s."%spawn.id)
			# Only the explicit finite protected delivery schedule admits
			# a shield on a physical Signal/escort group member. The
			# shield expires before its first linked warning; required or
			# rewarded actors and arbitrary TARGET shields are excluded.
			var group_shield:=false
			if enemy.behavior==Enemy.Behavior.TARGET and spawn.reward_id.is_empty() and not marked.has(spawn.id) and not spawn.jammed_intent and spawn.jammer_source_id.is_empty():
				var path:=routes.get(spawn.route_id) as Route
				var clear:=clears.get(wave.clear_id) as Clear
				for group in wave.groups:
					if group==null or group.escorts.size()!=2 or not group.finite_exit_withdrawal or not is_equal_approx(group.first_cue,2.45) or path==null or not path.exits_on_completion or clear==null or spawn.id in clear.required_carriers:continue
					var member:=group.escorts.find(spawn.id)
					var carrier:=spawn.id==group.coordinator
					if not carrier and member<0:continue
					var start:=0.0 if carrier else 1.0+.3*member
					var expiry:=2.2 if carrier else .75
					if is_equal_approx(spawn.at_seconds,start) and is_equal_approx(spawn.field_shield_seconds,expiry) and start+expiry<group.first_cue:group_shield=true
			var panel_shield:=false
			if not spawn.demo_rail_panel_for.is_empty():
				var parent:=spawns.get(spawn.demo_rail_panel_for) as Spawn
				var path:=routes.get(spawn.route_id) as Route
				var owner_path:=routes.get(parent.route_id) as Route if parent!=null else null
				var owner_def:=enemies.get(parent.enemy_id) as Enemy if parent!=null else null
				if parent!=null and parent.demonstration_module==Demo.RAIL and path!=null and owner_path!=null and owner_def!=null and enemy.behavior==Enemy.Behavior.TARGET and enemy.radius<=15.0 and spawn.reward_id.is_empty() and path.exits_on_completion and is_equal_approx(spawn.at_seconds,parent.at_seconds):
					var expected:=Demo.final_commit(Demo.RAIL,parent.attack_at_seconds)+.1
					var anchor:=owner_path.position_at(parent.attack_at_seconds)+Vector2(0,owner_def.radius+Demo.RAIL_PANEL_DISTANCE)
					panel_shield=is_equal_approx(spawn.field_shield_seconds,expected) and path.position_at(expected).distance_to(anchor)<.01 and path.position_at(Demo.final_commit(Demo.RAIL,parent.attack_at_seconds)).distance_to(anchor)<.01
				if not panel_shield:errors.append("Invalid paid rail demonstration panel.")
			var demo_shield:=false
			if not spawn.demonstration_module.is_empty():
				var path:=routes.get(spawn.route_id) as Route
				var finish:=Demo.final_commit(spawn.demonstration_module,spawn.attack_at_seconds)
				demo_shield=Demo.supports_role(spawn.demonstration_module,enemy.behavior) and path!=null and path.exits_on_completion and spawn.reward_id.is_empty() and not spawn.jammed_intent and spawn.jammer_source_id.is_empty() and not marked.has(spawn.id) and spawn.attack_at_seconds>=Demo.warning(spawn.demonstration_module) and is_equal_approx(spawn.field_shield_seconds,finish+.1) and finish+.35<path.travel_seconds
				if demo_shield and spawn.demonstration_module==Demo.WARDEN and spawn.core_open_seconds<.5:demo_shield=false
				if demo_shield:
					var held:=path.position_at(spawn.attack_at_seconds-Demo.warning(spawn.demonstration_module))
					demo_shield=_field.has_point(held+Vector2(0,enemy.radius))
					for tick in range(floori((spawn.attack_at_seconds-Demo.warning(spawn.demonstration_module))*60),ceili(finish*60)+1):
						if path.position_at(tick/60.0).distance_to(held)>.01:demo_shield=false;break
				if not demo_shield:errors.append("Invalid finite equipment demonstration source %s." % spawn.id)
			if not is_finite(spawn.field_shield_seconds) or spawn.field_shield_seconds<0 or (spawn.field_shield_seconds>0 and not curve_shield and not convoy_shield and not demo_shield and not panel_shield and not group_shield):
				errors.append("Invalid temporary field shield for %s." % spawn.id)
			if spawn.expert_defense_cycles!=0:
				var path:=routes.get(spawn.route_id) as Route
				var clear:=clears.get(wave.clear_id) as WaveClear
				var valid_defense:=clear!=null and spawn.id not in clear.required_carriers and not wave.groups.any(func(g):return g.coordinator==spawn.id or spawn.id in g.escorts) and spawn.expert_defense_cycles in [2,3] and enemy.behavior==Enemy.Behavior.BASTION and path!=null and path.exits_on_completion and spawn.reward_id.is_empty() and spawn.demonstration_module.is_empty() and spawn.field_shield_seconds==0 and not spawn.jammed_intent and spawn.jammer_source_id.is_empty() and not marked.has(spawn.id) and spawn.attack_at_seconds>=.95 and spawn.core_open_seconds>=.8 and spawn.attack_interval_seconds>=spawn.core_open_seconds+.5
				if valid_defense:
					var last:=spawn.attack_at_seconds+(spawn.expert_defense_cycles-1)*spawn.attack_interval_seconds
					valid_defense=last+spawn.core_open_seconds+.35<path.travel_seconds
					for i in spawn.expert_defense_cycles:
						var fire:=spawn.attack_at_seconds+i*spawn.attack_interval_seconds
						if not _field.has_point(path.position_at(fire-.95)) or not _field.has_point(path.position_at(fire)+Vector2(0,enemy.radius)):valid_defense=false
				if not valid_defense:errors.append("Invalid finite Expert armored schedule %s."%spawn.id)
			if spawn.firing_interval_scale not in [1.0,.9,.81,.729,.6561,.59049,.531441,.4782969,.43046721,.387420489,.3486784401]:errors.append("Invalid shared firing interval scale %s."%spawn.id)
			if spawn.firing_rate_multiplier!=1:
				var clear:=clears.get(wave.clear_id) as Clear
				var path:=routes.get(spawn.route_id) as Route
				var ordinary:=enemy.behavior in [Enemy.Behavior.ROOK,Enemy.Behavior.BASTION]
				var valid_rate:=spawn.firing_rate_multiplier==2 and (enemy.behavior in preload("res://combat/strategy/direct_cadence.gd").TYPES or enemy.behavior in [Enemy.Behavior.WELLWRIGHT,Enemy.Behavior.MINE_LAYER]) and path!=null and clear!=null and spawn.demonstration_module.is_empty() and not spawn.jammed_intent and (not marked.has(spawn.id) or enemy.behavior==Enemy.Behavior.ROOK)
				if valid_rate and not ordinary:
					valid_rate=path.exits_on_completion and spawn.id not in clear.required_carriers and spawn.reward_id.is_empty()
				if valid_rate and enemy.behavior==Enemy.Behavior.BASTION:
					valid_rate=spawn.attack_interval_seconds*.5>.95 and spawn.core_open_seconds>0
				if valid_rate and enemy.behavior not in [Enemy.Behavior.ROOK,Enemy.Behavior.WELLWRIGHT,Enemy.Behavior.MINE_LAYER] and path.exits_on_completion and spawn.id not in clear.required_carriers:
					valid_rate=preload("res://combat/strategy/direct_cadence.gd").valid(spawn,path,enemy.behavior,_field,enemy.radius)
				if valid_rate and enemy.behavior==Enemy.Behavior.MINE_LAYER:
					var fire:=spawn.second_mine_clock()
					valid_rate=enemy.model_id==&"mine" and fire<path.travel_seconds and _field.has_point(path.position_at(fire-.6)) and _field.has_point(path.position_at(fire)+Vector2(0,enemy.radius+22))
				if not valid_rate:errors.append("Invalid explicit firing-rate source %s."%spawn.id)
			if spawn.rook_cadence_multiplier!=1:
				var cadence:=preload("res://combat/strategy/rook_cadence.gd")
				var path:=routes.get(spawn.route_id) as Route
				var clear:=clears.get(wave.clear_id) as WaveClear
				var valid_cadence:=spawn.rook_cadence_multiplier in [2,3] and enemy.behavior==Enemy.Behavior.ROOK and path!=null and path.exits_on_completion and clear!=null and spawn.id not in clear.required_carriers and spawn.reward_id.is_empty() and not spawn.jammed_intent and spawn.jammer_source_id.is_empty() and not marked.has(spawn.id) and spawn.demonstration_module.is_empty() and spawn.field_shield_seconds==0 and not wave.groups.any(func(g):return g.coordinator==spawn.id or spawn.id in g.escorts)
				if valid_cadence:
					var clocks:=cadence.clocks(spawn.attack_at_seconds,path.travel_seconds,spawn.rook_cadence_multiplier,spawn.firing_interval_scale)
					valid_cadence=not clocks.is_empty()
					for fire in clocks:
						if not _field.has_point(path.position_at(fire-cadence.WARNING)) or not _field.has_point(path.position_at(fire)+Vector2(0,enemy.radius)):valid_cadence=false
				if not valid_cadence:errors.append("Invalid finite Rook cadence %s."%spawn.id)
			if enemy.behavior==Enemy.Behavior.PICKET:
				var path:=routes.get(spawn.route_id) as Route
				var fire:=spawn.attack_at_seconds
				var clear:=clears.get(wave.clear_id) as Clear
				var approved:=enemy.model_id==&"picket" and path!=null and path.points.size()>=2 and path.exits_on_completion and fire>=Picket.WARNING+.2 and absf(fire*60.0-roundi(fire*60.0))<.001 and absf(spawn.at_seconds*60.0-roundi(spawn.at_seconds*60.0))<.001 and fire+.5<path.travel_seconds and clear!=null and spawn.id not in clear.required_carriers and spawn.reward_id.is_empty() and spawn.demonstration_module.is_empty() and spawn.field_shield_seconds==0 and spawn.attack_interval_seconds==0 and spawn.rook_cadence_multiplier==1 and not spawn.jammed_intent and spawn.jammer_source_id.is_empty() and not marked.has(spawn.id) and not wave.groups.any(func(g):return g.coordinator==spawn.id or spawn.id in g.escorts)
				if approved:
					var muzzle:=path.position_at(fire)+Vector2(0,enemy.radius)
					approved=_field.has_point(muzzle) and absf(path.position_at(path.travel_seconds-.1).x-muzzle.x)>32.0
					for tick in range(floori((fire-Picket.WARNING)*60),ceili(fire*60)+1):
						if path.position_at(float(tick)/60).distance_to(muzzle-Vector2(0,enemy.radius))>.01:approved=false;break
				if not approved:errors.append("Invalid finite Picket warning/fire/relocation %s."%spawn.id)
			if enemy.behavior==Enemy.Behavior.BULWARK:
				var path:=routes.get(spawn.route_id) as Route
				var clear:=clears.get(wave.clear_id) as Clear
				var target:=spawns.get(spawn.protected_spawn_ids[0]) as Spawn if spawn.protected_spawn_ids.size()==1 else null
				var target_def:=enemies.get(target.enemy_id) as Enemy if target!=null else null
				var target_path:=routes.get(target.route_id) as Route if target!=null else null
				var begin:=spawn.protection_starts_at_seconds
				var close:=begin+spawn.protection_seconds
				var approved:=enemy.model_id==&"bulwark" and path!=null and path.points.size()>=2 and path.exits_on_completion and clear!=null and spawn.id not in clear.required_carriers and spawn.reward_id.is_empty() and spawn.demonstration_module.is_empty() and spawn.field_shield_seconds==0 and spawn.attack_at_seconds==0 and target!=null and target!=spawn and target_def!=null and target_def.behavior in [Enemy.Behavior.ROOK,Enemy.Behavior.NEEDLE,Enemy.Behavior.TARGET] and target_path!=null and target_path.points.size()>=2 and target_path.exits_on_completion and target.id not in clear.required_carriers and target.reward_id.is_empty() and begin>=.5 and spawn.protection_seconds>=.5 and spawn.protection_seconds<=2.5 and close+.5<path.travel_seconds and target.at_seconds<=spawn.at_seconds+begin and spawn.at_seconds+close<target.at_seconds+target_path.travel_seconds and not marked.has(spawn.id) and not marked.has(target.id) and not wave.groups.any(func(g):return g.coordinator==spawn.id or spawn.id in g.escorts or g.coordinator==target.id or target.id in g.escorts)
				if approved:
					var origin:=path.position_at(begin)
					var ally_origin:=target_path.position_at(spawn.at_seconds+begin-target.at_seconds)
					approved=_field.has_point(origin) and _field.has_point(ally_origin) and Bulwark.covers(origin,enemy.radius,ally_origin,target_def.radius) and path.position_at(path.travel_seconds-.1).distance_to(origin)>32.0
					for tick in range(floori(begin*60),ceili(close*60)+1):
						var local:=float(tick)/60.0
						if path.position_at(local).distance_to(origin)>.01 or target_path.position_at(spawn.at_seconds+local-target.at_seconds).distance_to(ally_origin)>.01:approved=false;break
				if not approved:errors.append("Invalid finite Bulwark flank screen %s."%spawn.id)
			if enemy.behavior==Enemy.Behavior.GHOSTWING:
				var path:=routes.get(spawn.route_id) as Route
				var fire:=spawn.attack_at_seconds
				var clear:=clears.get(wave.clear_id) as Clear
				var approved:=enemy.model_id==&"ghostwing" and path!=null and path.points.size()>=2 and path.exits_on_completion and fire>=Ghostwing.WARNING+.5 and absf(fire*60.0-roundi(fire*60.0))<.001 and absf(spawn.at_seconds*60.0-roundi(spawn.at_seconds*60.0))<.001 and fire+.5<path.travel_seconds and clear!=null and spawn.id not in clear.required_carriers and spawn.reward_id.is_empty() and spawn.demonstration_module.is_empty() and spawn.field_shield_seconds==0 and spawn.attack_interval_seconds==0 and spawn.rook_cadence_multiplier==1 and not spawn.jammed_intent and spawn.jammer_source_id.is_empty() and not marked.has(spawn.id) and not wave.groups.any(func(g):return g.coordinator==spawn.id or spawn.id in g.escorts)
				if approved:
					var at:=path.position_at(fire)
					var entry:=path.points[0]
					approved=_field.has_point(at+Vector2(0,enemy.radius)) and (entry.x<=0 or entry.x>=_field.end.x) and absf(entry.x-at.x)>=180.0 and at.y<600.0
					for tick in range(floori((fire-Ghostwing.WARNING)*60),ceili(fire*60)+1):
						if path.position_at(float(tick)/60).distance_to(at)>.01:approved=false;break
				if not approved:errors.append("Invalid finite Ghostwing crossing/endpoint %s."%spawn.id)
			if enemy.behavior==Enemy.Behavior.DREADNOUGHT:
				var path:=routes.get(spawn.route_id) as Route
				var fire:=spawn.attack_at_seconds
				var last:=fire+(Dreadnought.COUNT-1)*Dreadnought.INTERVAL
				var clear:=clears.get(wave.clear_id) as Clear
				var approved:=enemy.model_id==&"dreadnought" and path!=null and path.points.size()>=2 and path.exits_on_completion and fire>=Dreadnought.WARNING+.5 and absf(fire*60.0-roundi(fire*60.0))<.001 and absf(spawn.at_seconds*60.0-roundi(spawn.at_seconds*60.0))<.001 and last+.5<path.travel_seconds and clear!=null and spawn.id not in clear.required_carriers and spawn.reward_id.is_empty() and spawn.demonstration_module.is_empty() and spawn.field_shield_seconds==0 and spawn.attack_interval_seconds==0 and spawn.rook_cadence_multiplier==1 and not spawn.jammed_intent and spawn.jammer_source_id.is_empty() and not marked.has(spawn.id) and not wave.groups.any(func(g):return g.coordinator==spawn.id or spawn.id in g.escorts)
				if approved:
					var at:=path.position_at(fire)
					approved=_field.has_point(at) and at.y<600.0 and path.position_at(path.travel_seconds-.1).distance_to(at)>32.0
					for i in Dreadnought.COUNT:
						for ray in Dreadnought.rays(at,enemy.radius,i):
							if not _field.has_point(ray.origin):approved=false
					for tick in range(floori((fire-Dreadnought.WARNING)*60),ceili(last*60)+1):
						if path.position_at(float(tick)/60).distance_to(at)>.01:approved=false;break
				if not approved:errors.append("Invalid finite Dreadnought fitted-port sequence %s."%spawn.id)
			if enemy.behavior==Enemy.Behavior.WELLWRIGHT:
				var path:=routes.get(spawn.route_id) as Route
				var fire:=spawn.attack_at_seconds
				var last:=fire+(Wellwright.COUNT-1)*Wellwright.INTERVAL
				var clear:=clears.get(wave.clear_id) as Clear
				var approved:=enemy.model_id==&"wellwright" and enemy.radius>=34.0 and path!=null and path.points.size()>=2 and path.exits_on_completion and fire>=Wellwright.WARNING+.5 and absf(fire*60.0-roundi(fire*60.0))<.001 and absf(spawn.at_seconds*60.0-roundi(spawn.at_seconds*60.0))<.001 and last+Wellwright.DURATION<path.travel_seconds and clear!=null and spawn.id not in clear.required_carriers and spawn.reward_id.is_empty() and spawn.demonstration_module.is_empty() and spawn.field_shield_seconds==0 and spawn.attack_interval_seconds==0 and spawn.rook_cadence_multiplier==1 and not spawn.jammed_intent and spawn.jammer_source_id.is_empty() and not marked.has(spawn.id) and not wave.groups.any(func(g):return g.coordinator==spawn.id or spawn.id in g.escorts)
				if approved:
					var at:=path.position_at(fire)
					approved=_field.has_point(at) and at.y<600.0 and path.position_at(path.travel_seconds-.1).distance_to(at)>32.0
					for i in Wellwright.COUNT:
						var lens:=Wellwright.lens(at,enemy.radius,i)
						if not _field.has_point(lens+Vector2(Wellwright.WIDTH*.5,0)) or not _field.has_point(lens-Vector2(Wellwright.WIDTH*.5,0)):approved=false
					for tick in range(floori((fire-Wellwright.WARNING)*60),ceili(last*60)+1):
						if path.position_at(float(tick)/60).distance_to(at)>.01:approved=false;break
				if not approved:errors.append("Invalid finite Wellwright lens sequence %s."%spawn.id)
			if spawn.starting_damage < 0 or spawn.starting_damage >= enemy.health:
				errors.append("Invalid starting damage for %s." % spawn.id)
			_validate_behavior(spawn, enemy.behavior, spawns)

	for spawn: Spawn in spawns.values():
		if spawn.jammer_source_id.is_empty(): continue
		var owner := spawns.get(spawn.jammer_source_id) as Spawn
		var owner_def := enemies.get(owner.enemy_id) as Enemy if owner else null
		var target_def := enemies.get(spawn.enemy_id) as Enemy
		if not spawn.jammed_intent or owner_def == null or owner_def.behavior != Enemy.Behavior.RELAY or target_def == null or target_def.behavior != Enemy.Behavior.ROOK or not owner.protected_spawn_ids.has(spawn.id) or owner.at_seconds > spawn.at_seconds:
			errors.append("Jammer '%s' needs an earlier same-wave Relay and an explicit Rook prediction target." % spawn.id)
	_validate_controllers(wave, spawns)
	_validate_groups(wave, spawns, marked)
	var clear := clears.get(wave.clear_id) as Clear
	if clear == null:
		errors.append("Wave '%s' references unknown clear condition '%s'." % [wave.id, wave.clear_id])
		return
	for spawn:Spawn in spawns.values():
		if spawn.demonstration_module==Demo.RAIL and wave.spawns.filter(func(a):return a.demo_rail_panel_for==spawn.id).size()!=1:errors.append("Rail requires one actual small panel.")
		if not spawn.demo_rail_panel_for.is_empty() and spawn.id in clear.required_carriers:errors.append("Rail panel may not replace a required carrier.")
		if not spawn.demonstration_module.is_empty() and (spawn.id in clear.required_carriers or wave.groups.any(func(g):return g.coordinator==spawn.id or spawn.id in g.escorts) or wave.spawns.any(func(a):return spawn.id in a.reinforcement_ids or spawn.id in a.protected_spawn_ids)):
			errors.append("Demo source cannot replace a required or linked actor.")
		if spawn.convoy_deployment and (spawn.id in clear.required_carriers or spawn.reinforcement_ids.any(func(id):return id in clear.required_carriers)):
			errors.append("Protected convoy cannot replace required carriers.")
	_validate_belt(wave, spawns, clear)
	# Withdrawal is an explicit group-member opt-in. Passive, nonreward,
	# nonrequired escorts only; their existing route cannot already depart.
	for group in wave.groups:
		if group == null:
			continue
		var marked_withdrawals := {}
		if group.finite_exit_withdrawal:
			var leader:=spawns.get(group.coordinator) as Spawn
			var leader_route:=routes.get(leader.route_id) as Route if leader!=null else null
			if leader_route==null or not leader_route.exits_on_completion or not leader.reward_id.is_empty() or clear.required_carriers.has(leader.id):
				errors.append("Finite moving conductor needs an unrewarded exiting leader.")
		for id in group.withdraw_on_coordinator_loss:
			var member := spawns.get(id) as Spawn
			var definition := enemies.get(member.enemy_id) as Enemy if member != null else null
			var route := routes.get(member.route_id) as Route if member != null else null
			if id not in group.escorts or marked_withdrawals.has(id) or member == null or definition == null or definition.behavior != Enemy.Behavior.TARGET or route == null or (route.exits_on_completion and not group.finite_exit_withdrawal) or clear.required_carriers.has(id) or not member.reward_id.is_empty():
				errors.append("Invalid disengaging escort '%s' in wave '%s'." % [id, wave.id])
			marked_withdrawals[id] = true

	for spawn: Spawn in spawns.values():
		var reward := rewards.get(spawn.reward_id) as Reward
		if reward != null and not reward.unlock_id.is_empty() and not clear.required_carriers.has(spawn.id):
			errors.append("Recovery spawn '%s' must be a required carrier." % spawn.id)
	var seen: Dictionary[StringName, bool] = {}
	for carrier_id in clear.required_carriers:
		if seen.has(carrier_id):
			errors.append("Wave '%s' lists carrier '%s' more than once." % [wave.id, carrier_id])
			continue
		seen[carrier_id] = true
		var carrier := spawns.get(carrier_id) as Spawn
		if carrier == null:
			errors.append("Wave '%s' requires unknown carrier '%s'." % [wave.id, carrier_id])
			continue
		var route := routes.get(carrier.route_id) as Route
		if route == null or route.points.is_empty():
			continue
		if route.exits_on_completion:
			errors.append("Required carrier '%s' cannot use an exiting route." % carrier_id)
		elif not _field.has_point(route.points[-1]):
			errors.append("Required carrier '%s' needs to finish inside the playfield." % carrier_id)


func _validate_belt(wave: Wave, spawns: Dictionary, clear: Clear) -> void:
	var ids := {}
	var controlled := {}
	var barge_counts := {}
	var barge_last_release := {}
	for event in wave.tethers:
		if event == null or event.id.is_empty() or ids.has(event.id):
			errors.append("Tether needs a unique authored ID.")
			continue
		ids[event.id] = true
		var owner := spawns.get(event.owner_id) as Spawn
		var anchor := spawns.get(event.anchor_id) as Spawn
		var owner_def := enemies.get(owner.enemy_id) as Enemy if owner else null
		var anchor_def := enemies.get(anchor.enemy_id) as Enemy if anchor else null
		var repeat_ok:=false
		if not event.cadence_parent_id.is_empty():
			var originals:=wave.tethers.filter(func(t):return t!=null and t.id==event.cadence_parent_id and t.cadence_parent_id.is_empty())
			if originals.size()==1:
				var prior:TetherSweep=originals[0]
				repeat_ok=event.id==StringName(String(prior.id)+"__rate2") and event.owner_id==prior.owner_id and event.anchor_id==prior.anchor_id and is_equal_approx(event.warning_at,prior.ends_at()) and event.warning_seconds==prior.warning_seconds and event.active_seconds==prior.active_seconds and event.from_x==prior.from_x and event.to_x==prior.to_x and event.top==prior.top and event.bottom==prior.bottom and event.width==prior.width and event.escape_x==prior.escape_x
		if owner_def == null or owner_def.behavior != Enemy.Behavior.GRAPPLER or anchor_def == null or anchor_def.behavior != Enemy.Behavior.TARGET or owner == anchor or (controlled.has(event.owner_id) and not repeat_ok) or (not event.cadence_parent_id.is_empty() and not repeat_ok):
			errors.append("Tether '%s' needs a Grappler and a separate visible anchor." % event.id)
		else:
			controlled[event.owner_id] = true
			if not _belt_source_visible(wave, owner, event.warning_at, event.active_at()) or not _belt_source_visible(wave, anchor, event.warning_at, event.active_at()):
				errors.append("Tether '%s' must have visible sources through commitment." % event.id)
		var values := [event.warning_at, event.warning_seconds, event.active_seconds, event.from_x, event.to_x, event.top, event.bottom, event.width, event.escape_x]
		if values.any(func(value): return not is_finite(value)) or event.warning_at < 0 or event.warning_seconds <= 0 or event.active_seconds <= 0 or event.width <= 0 or event.width > 40 or is_equal_approx(event.from_x, event.to_x) or event.top < _field.position.y or event.bottom > _field.end.y or event.bottom <= event.top:
			errors.append("Tether '%s' has invalid timing or dimensions." % event.id)
			continue
		var area: Rect2 = event.warning_rect()
		if area.position.x < _field.position.x or area.end.x > _field.end.x or event.escape_x < _field.position.x + CombatField.EDGE_INSET or event.escape_x > _field.end.x - CombatField.EDGE_INSET or (event.escape_x >= area.position.x - Vanguard.CONTACT_RADIUS and event.escape_x <= area.end.x + Vanguard.CONTACT_RADIUS):
			errors.append("Tether '%s' needs a reachable escape outside the sweep." % event.id)
	for event in wave.escort_releases:
		if event == null or event.id.is_empty() or ids.has(event.id):
			errors.append("Escort release needs a unique authored ID.")
			continue
		ids[event.id] = true
		var owner := spawns.get(event.owner_id) as Spawn
		var escort := spawns.get(event.escort_id) as Spawn
		var owner_def := enemies.get(owner.enemy_id) as Enemy if owner else null
		var escort_def := enemies.get(escort.enemy_id) as Enemy if escort else null
		if owner_def == null or owner_def.behavior != Enemy.Behavior.SALVAGE_BARGE or escort_def == null or escort_def.behavior != Enemy.Behavior.ROOK or owner == escort or controlled.has(event.escort_id):
			errors.append("Escort release '%s' needs a Barge and unique ordinary escort." % event.id)
			continue
		controlled[event.escort_id] = true
		barge_counts[event.owner_id] = barge_counts.get(event.owner_id, 0) + 1
		var previous: float = barge_last_release.get(event.owner_id, -1.0)
		barge_last_release[event.owner_id] = event.release_at
		if not _valid_time(event.warning_at) or not _valid_time(event.release_at) or not _belt_source_visible(wave, owner, event.warning_at, event.release_at) or event.warning_at < previous or event.release_at <= event.warning_at or event.release_at <= previous or escort.at_seconds <= event.release_at or escort.attack_at_seconds < 0.6:
			errors.append("Escort release '%s' needs ordered warning, release, entry and attack times." % event.id)
		if clear.required_carriers.has(event.escort_id) or not escort.reward_id.is_empty() or not escort.reinforcement_ids.is_empty():
			errors.append("Interruptible escort release '%s' cannot be a required recovery." % event.id)
		for spawn in wave.spawns:
			if event.escort_id in spawn.reinforcement_ids:
				errors.append("Escort release '%s' cannot belong to another call." % event.id)
		for ambush in wave.ambushes:
			if ambush != null and ambush.spawn_id == event.escort_id:
				errors.append("Escort release '%s' already has its own entry cue." % event.id)
	for spawn in wave.spawns:
		var definition := enemies.get(spawn.enemy_id) as Enemy
		if definition == null:
			continue
		if definition.behavior == Enemy.Behavior.GRAPPLER and not controlled.has(spawn.id):
			errors.append("Grappler '%s' needs an authored tether." % spawn.id)
		if definition.behavior == Enemy.Behavior.SALVAGE_BARGE and barge_counts.get(spawn.id, 0) != 2:
			errors.append("Barge '%s' needs two staggered releases." % spawn.id)


func _belt_source_visible(wave: Wave, source: Spawn, warning: float, boundary: float) -> bool:
	var route := routes.get(source.route_id) as Route
	if route == null or source.at_seconds > warning or (route.exits_on_completion and source.at_seconds + route.travel_seconds <= boundary + RunState.TIME_EPSILON):
		return false
	for ambush in wave.ambushes:
		if ambush != null and ambush.spawn_id == source.id:
			return false
	return true


func _validate_behavior(spawn: Spawn, behavior: Enemy.Behavior, spawns: Dictionary[StringName, Resource]) -> void:
	match behavior:
		Enemy.Behavior.SCREEN_GUARD:
			if spawn.plate_normals.is_empty() or not _valid_time(spawn.plate_phase_seconds) or not _valid_time(spawn.plate_hold_seconds) or spawn.plate_hold_seconds <= 0 or not _valid_time(spawn.plate_recovery_seconds) or spawn.plate_recovery_seconds <= 0:
				errors.append("Guard %s needs timed plate poses and recovery." % spawn.id)
			for normal in spawn.plate_normals:
				if not normal.is_finite() or normal.is_zero_approx():
					errors.append("Guard %s has an invalid plate direction." % spawn.id)
		Enemy.Behavior.REINFORCEMENT_COURIER:
			var route := routes.get(spawn.route_id) as Route
			if route == null or not _valid_time(spawn.attack_at_seconds) or spawn.attack_at_seconds <= 0 or spawn.attack_at_seconds >= route.travel_seconds:
				errors.append("Courier %s needs a signal before route completion." % spawn.id)
			if spawn.reinforcement_ids.size() != 2 or spawn.reinforcement_ids[0] == spawn.reinforcement_ids[1]:
				errors.append("Courier %s needs a distinct escort pair." % spawn.id)
			for id in spawn.reinforcement_ids:
				var member := spawns.get(id) as Spawn
				if member == null or member.at_seconds <= spawn.at_seconds + spawn.attack_at_seconds:
					errors.append("Courier %s needs scheduled escorts after its signal." % spawn.id)
				elif spawn.convoy_deployment:
					var child_route:=routes.get(member.route_id) as Route
					var child_def:=enemies.get(member.enemy_id) as Enemy
					var call:=spawn.at_seconds+spawn.attack_at_seconds
					var bay:=route.position_at(spawn.attack_at_seconds) if route!=null else Vector2.INF
					var owner_def:EnemyDefinition=enemies[spawn.enemy_id]
					var entry:=Brood.bay(bay,owner_def.radius,spawn.reinforcement_ids.find(id)) if owner_def.model_id==&"brood_carrier" else bay
					if child_route==null or child_def==null or child_def.behavior!=Enemy.Behavior.ROOK or child_route.points.is_empty() or not child_route.exits_on_completion or not member.reward_id.is_empty() or member.at_seconds-call>0.12 or not _field.has_point(bay) or not route.position_at(member.at_seconds-spawn.at_seconds).is_equal_approx(bay) or not child_route.points[0].is_equal_approx(entry) or not _field.has_point(entry) or member.attack_at_seconds<0.6:
						errors.append("Convoy %s must deploy actual paid escorts from its held physical bay." % spawn.id)
		Enemy.Behavior.MENDER:
			var escort := spawns.get(spawn.escort_id) as Spawn
			var target := enemies.get(escort.enemy_id) as Enemy if escort else null
			if not target or target.behavior not in [Enemy.Behavior.TARGET, Enemy.Behavior.NEEDLE, Enemy.Behavior.ROOK]:
				errors.append("Mender '%s' needs an ordinary escort in its wave." % spawn.id)
			if not _valid_time(spawn.attack_at_seconds) or spawn.attack_at_seconds < 0.6 or not is_finite(spawn.repair_fraction) or spawn.repair_fraction <= 0 or spawn.repair_fraction > 0.2 or not is_finite(spawn.repair_range) or spawn.repair_range <= 0:
				errors.append("Invalid repair parameters for '%s'." % spawn.id)
		Enemy.Behavior.MINE_LAYER:
			if not _valid_time(spawn.attack_at_seconds) or spawn.attack_at_seconds < 0.6 or not _valid_time(spawn.mine_fuse) or spawn.mine_fuse <= 0 or not _valid_time(spawn.mine_duration) or spawn.mine_duration <= 0 or not _valid_time(spawn.mine_width) or spawn.mine_width <= 0 or spawn.mine_width >= _field.size.x:
				errors.append("Invalid mine timing or width for '%s'." % spawn.id)
		Enemy.Behavior.BROADSIDE:
			if not _valid_time(spawn.attack_at_seconds) or spawn.attack_at_seconds < 0.6 or spawn.broadside_lanes.size() < 2:
				errors.append("Broadside '%s' needs an opening cue and alternating lanes." % spawn.id)
			for i in spawn.broadside_lanes.size():
				var lane := spawn.broadside_lanes[i]
				if not lane.is_finite() or lane.x * spawn.broadside_lanes[i-1].x >= 0 or lane.y < 10 or lane.y > 30:
					errors.append("Invalid alternating broadside lane for '%s'." % spawn.id)
		Enemy.Behavior.NEEDLE:
			if not _valid_time(spawn.attack_at_seconds) or not _valid_time(spawn.dive_seconds) or spawn.dive_seconds <= 0.0:
				errors.append("Needle spawn '%s' needs a valid attack time and positive dive duration." % spawn.id)
		Enemy.Behavior.ROOK:
			if not _valid_time(spawn.attack_at_seconds):
				errors.append("Rook spawn '%s' needs a valid attack time." % spawn.id)
		Enemy.Behavior.RELAY:
			if not _valid_time(spawn.protection_starts_at_seconds) or not _valid_time(spawn.protection_seconds) or spawn.protection_seconds <= 0.0:
				errors.append("Relay spawn '%s' needs a valid protection window." % spawn.id)
			if spawn.protected_spawn_ids.is_empty():
				errors.append("Relay spawn '%s' needs at least one protection target." % spawn.id)
			var seen: Dictionary[StringName, bool] = {}
			for target_id in spawn.protected_spawn_ids:
				var target := spawns.get(target_id) as Spawn
				var definition := enemies.get(target.enemy_id) as Enemy if target != null else null
				if definition == null or definition.behavior == Enemy.Behavior.RELAY or seen.has(target_id):
					errors.append("Relay spawn '%s' has an invalid protection target '%s'." % [spawn.id, target_id])
				seen[target_id] = true
		Enemy.Behavior.BASTION:
			if not _valid_time(spawn.attack_at_seconds) or not _valid_time(spawn.attack_interval_seconds) or not _valid_time(spawn.core_open_seconds) or spawn.core_open_seconds <= 0.0 or spawn.core_open_seconds >= spawn.attack_interval_seconds:
				errors.append("Bastion spawn '%s' needs a valid attack time and a core opening shorter than its interval." % spawn.id)


func _valid_time(seconds: float) -> bool:
	return is_finite(seconds) and seconds >= 0.0


func _validate_groups(wave: Wave, spawns: Dictionary, ambushes: Dictionary) -> void:
	var used := {}
	for group in wave.groups:
		if group == null or group.escorts.is_empty():
			errors.append("Conductor group needs escorts.")
			continue
		if not _valid_time(group.first_cue) or not is_finite(group.lead) or group.lead <= RunState.TIME_EPSILON or not is_finite(group.rest) or group.rest <= 0.0:
			errors.append("Conductor group needs valid cue, lead and rest times.")
		if group.firing_rate_multiplier not in [1,2]:
			errors.append("Invalid finite doubled conductor cadence.")
		var members := group.escorts.duplicate()
		members.push_front(group.coordinator)
		for index in members.size():
			var id: StringName = members[index]
			var spawn := spawns.get(id) as Spawn
			if spawn == null or used.has(id) or ambushes.has(id):
				errors.append("Invalid Conductor member '%s'." % id)
				continue
			used[id] = true
			var cue := group.first_cue + maxi(0, index - 1) * group.lead
			var route := routes.get(spawn.route_id) as Route
			if spawn.at_seconds > cue or (route != null and route.exits_on_completion and spawn.at_seconds + route.travel_seconds <= cue + group.lead + RunState.TIME_EPSILON):
				errors.append("Conductor member '%s' misses its first turn." % id)
			if group.firing_rate_multiplier==2 and index>0:
				var leader:=spawns.get(group.coordinator) as Spawn
				var leader_path:=routes.get(leader.route_id) as Route if leader!=null else null
				if route==null or leader_path==null or route.exits_on_completion!=leader_path.exits_on_completion or group.finite_exit_withdrawal!=route.exits_on_completion:
					errors.append("Doubled conductor requires matching finite or held living members.")
					continue
				var held:=not route.exits_on_completion
				# Same authored hold reference; it does not cap a live held source.
				var end_at:=minf(spawn.at_seconds+route.travel_seconds,leader.at_seconds+leader_path.travel_seconds)+(8.0 if held else 0.0)
				var stock:=group.held_clocks(index-1,end_at,1) if held else group.clocks(index-1,end_at,1)
				var faster:=group.held_clocks(index-1,end_at,2) if held else group.clocks(index-1,end_at,2)
				if faster.size()<=stock.size():
					errors.append("Doubled conductor escort lacks an extra visible firing opportunity.")
				for fire in faster:
					if fire-group.lead<spawn.at_seconds or fire-group.lead<leader.at_seconds or not _field.has_point(route.position_at(fire-group.lead-spawn.at_seconds)) or not _field.has_point(route.position_at(fire-spawn.at_seconds)):
						errors.append("Doubled conductor cue or fire is hidden.")


func _validate_controllers(wave: Wave, spawns: Dictionary) -> void:
	var attacks := {}
	for events: Array in [wave.rails, wave.curves]:
		for event in events:
			if event == null or event.attack_id.is_empty():
				continue
			if attacks.has(event.attack_id):
				errors.append("Duplicate attack '%s' in wave '%s'." % [event.attack_id, wave.id])
			attacks[event.attack_id] = event
	var owners := {}
	for spawn: Spawn in spawns.values():
		var definition := enemies.get(spawn.enemy_id) as Enemy
		if definition == null:
			continue
		var id := spawn.controlled_attack_id
		var attack: Resource = attacks.get(id)
		match definition.behavior:
			Enemy.Behavior.RAIL_TENDER:
				if not attack is Wave.Rail or not _valid_time(spawn.attack_at_seconds) or spawn.at_seconds + spawn.attack_at_seconds >= attack.warning_at:
					errors.append("Tender '%s' needs a switch and a positive charge window." % spawn.id)
			Enemy.Behavior.DRIFT_PYLON:
				var escort := spawns.get(spawn.escort_id) as Spawn
				var target: Enemy = enemies.get(escort.enemy_id) if escort != null else null
				if not attack is Wave.CurveEvent or attack.emitter != spawn.escort_id or target == null or target.behavior not in [Enemy.Behavior.ROOK, Enemy.Behavior.TARGET] or maxf(spawn.at_seconds, escort.at_seconds) > attack.warning_at:
					errors.append("Pylon '%s' needs an assisted curve and its tagged escort." % spawn.id)
			_:
				if not id.is_empty():
					errors.append("Spawn '%s' cannot control an attack." % spawn.id)
				continue
		if owners.has(id):
			errors.append("Duplicate controller for attack '%s'." % id)
		owners[id] = spawn
	for id in attacks:
		if owners.has(id):continue
		var attack:Resource=attacks[id]
		if attack is Wave.Rail and not attack.cadence_parent_id.is_empty() and owners.has(attack.cadence_parent_id):
			var owner:Spawn=owners[attack.cadence_parent_id]
			var prior:Resource=attacks[attack.cadence_parent_id]
			if prior is Wave.Rail and enemies[owner.enemy_id].behavior==Enemy.Behavior.RAIL_TENDER and attack.attack_id==StringName(String(prior.attack_id)+"__rate2") and is_equal_approx(attack.cadence_charge_seconds,prior.warning_at-owner.at_seconds-owner.attack_at_seconds) and is_equal_approx(attack.warning_at,prior.ends_at()+attack.cadence_charge_seconds) and attack.left==prior.left and attack.right==prior.right and attack.escape_x==prior.escape_x and attack.warning_seconds==prior.warning_seconds and attack.active_seconds==prior.active_seconds:
				owners[id]=owner
				continue
		if attack is Wave.CurveEvent and attack.cadence_repeat and owners.has(attack.cadence_parent_id):
			var owner:Spawn=owners[attack.cadence_parent_id]
			if enemies[owner.enemy_id].behavior==Enemy.Behavior.DRIFT_PYLON and owner.escort_id==attack.emitter and attack.warning_at>=owner.at_seconds:
				owners[id]=owner
				continue
		errors.append("Attack '%s' needs an owner." % id)
