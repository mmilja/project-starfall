extends RefCounted

const Arena = preload("res://prototype/arena.gd")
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


func _init(encounter: Encounter) -> void:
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

	for enemy: Enemy in enemies.values():
		if enemy.health < 1 or not is_finite(enemy.radius) or enemy.radius <= 0.0:
			errors.append("Enemy '%s' needs positive health and radius." % enemy.id)
		if not Enemy.Behavior.values().has(enemy.behavior):
			errors.append("Enemy '%s' has an unknown behavior." % enemy.id)
	for route: Route in routes.values():
		_validate_route(route)
	for reward: Reward in rewards.values():
		if not reward.unlock_id.is_empty() and reward.unlock_name.strip_edges().is_empty():
			errors.append("Recovery '%s' needs a display name." % reward.id)
		elif reward.unlock_id.is_empty() and not RunState.Pickup.values().has(reward.kind):
			errors.append("Reward '%s' has an unknown pickup kind." % reward.id)
	for wave: Wave in waves.values():
		_validate_wave(wave)
	for drop in encounter.timed_drops:
		if drop == null:
			errors.append("A timed drop is missing its resource.")
			continue
		if not _valid_time(drop.at_seconds) or not drop.position.is_finite():
			errors.append("Timed drop '%s' has invalid time or position." % drop.reward_id)
		if not rewards.has(drop.reward_id):
			errors.append("Timed drop references unknown reward '%s'." % drop.reward_id)
		elif not (rewards[drop.reward_id] as Reward).unlock_id.is_empty():
			errors.append("Timed drop '%s' must be a pickup." % drop.reward_id)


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
	if not wave.clear_reward_id.is_empty():
		var reward := rewards.get(wave.clear_reward_id) as Reward
		if reward == null or not reward.unlock_id.is_empty() or not wave.clear_reward_position.is_finite():
			errors.append("Wave '%s' needs a valid clear pickup and position." % wave.id)
	var spawns := _index(wave.spawns, "Spawn in '%s'" % wave.id)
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
		if enemy != null and enemy.behavior != Enemy.Behavior.TARGET:
			if not _valid_time(spawn.attack_at_seconds) or not _valid_time(spawn.dive_seconds):
				errors.append("Spawn '%s' has an invalid attack time." % spawn.id)
			elif enemy.behavior == Enemy.Behavior.NEEDLE and spawn.dive_seconds <= 0.0:
				errors.append("Needle spawn '%s' needs a positive dive duration." % spawn.id)

	var clear := clears.get(wave.clear_id) as Clear
	if clear == null:
		errors.append("Wave '%s' references unknown clear condition '%s'." % [wave.id, wave.clear_id])
		return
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
		elif not Rect2(Vector2.ZERO, Arena.FIELD_SIZE).has_point(route.points[-1]):
			errors.append("Required carrier '%s' needs to finish inside the playfield." % carrier_id)


func _valid_time(seconds: float) -> bool:
	return is_finite(seconds) and seconds >= 0.0
