extends RefCounted

const Wellwright:=preload("res://combat/strategy/wellwright_pattern.gd")
const Price := preload("res://combat/pressure/quarter_pricing.gd")
const Catalog := preload("res://combat/encounters/encounter_catalog.gd")
const Enemy := preload("res://combat/encounters/enemy_definition.gd")
const BentShot := preload("res://combat/encounters/gravity_curve.gd")
const Field := preload("res://combat/combat_field.gd")
const HOLD_REFERENCE_SECONDS := 8.0
const QUARTERS := {
	Enemy.Behavior.TARGET: 0, Enemy.Behavior.NEEDLE: 2, Enemy.Behavior.ROOK: 3,
	Enemy.Behavior.RELAY: 3, Enemy.Behavior.BASTION: 4, Enemy.Behavior.WRAITH: 2,
	Enemy.Behavior.MENDER: 3, Enemy.Behavior.MINE_LAYER: 4, Enemy.Behavior.BROADSIDE: 4,
	Enemy.Behavior.RAIL_TENDER: 5, Enemy.Behavior.DRIFT_PYLON: 5, Enemy.Behavior.SCREEN_GUARD: 4,
	Enemy.Behavior.REINFORCEMENT_COURIER: 4, Enemy.Behavior.GRAPPLER: 4, Enemy.Behavior.SALVAGE_BARGE: 4,
	# ceil(3 * 440 / (2 * 360) * sqrt(1 + .1^2)) = 2q, one slow ray vs stock pair.
	Enemy.Behavior.PICKET: 2,
	# Same physical plate base weight as Screen Guard, ally link priced separately.
	Enemy.Behavior.BULWARK: 4,
	# ceil(3 * 440 / 800 * (1 + 2 / cos(12°))) = 6q.
	Enemy.Behavior.GHOSTWING: 6,
	# ceil(3 * 440 / 800 * (3 + 2 / cos(10°))) = 9q.
	Enemy.Behavior.DREADNOUGHT: 9,
	# Physical pulse rows are separately priced; no duplicated emitter weight.
	Enemy.Behavior.WELLWRIGHT: 0,
}
# Label, exact authored file, X, Y, terminal. The route budget is not stored here.
const ROUTES := {
	&"orbital_defense": ["opening_waves", &"relay_formation", &"center_flanks", &"iron_warden"],
	&"dead_colony": ["dead_colony", &"broken_conveyor", &"relay_gantry", &"foundry_sentinel"],
	&"crimson_nebula": ["crimson_nebula", &"escort_blind", &"beacon_approach", &"veil_frigate"],
	&"the_hive": ["hive", &"feeding_lane", &"queens_corridor", &"brood_regent"],
	&"event_horizon": ["event_horizon", &"lagrange_pocket", &"anchor_bridge", &"gravity_custodian"],
	&"final_armada": ["final_armada", &"relay_wall", &"fleet_gate", &"command_bastion"],
}


static func seconds(start: float, finish: float) -> Vector2i:
	return Vector2i(floori(start * Price.TICK_RATE + 0.000001), ceili(finish * Price.TICK_RATE - 0.000001))


static func actor_q(behavior: Enemy.Behavior, health: int, travel_seconds: float, exits: bool, marked: bool) -> int:
	if not QUARTERS.has(behavior) or health < 1:
		return -1
	return 2 + ((health + 1) >> 1) + int(QUARTERS[behavior]) + int(travel_seconds > 12.0) + int(travel_seconds > 20.0) + int(not exits) + int(marked)


static func expected_reference(route_id: StringName) -> Dictionary:
	if not ROUTES.has(route_id):
		return {"ok": false, "reason": "Unknown authored reference route"}
	var route: Array = ROUTES[route_id]
	var encounter := load("res://combat/encounters/%s.tres" % route[0]) as CombatEncounter
	var catalog := Catalog.new(encounter, Field.CLASSIC)
	if not catalog.errors.is_empty():
		return {"ok": false, "reason": catalog.errors}
	var waves: Dictionary[StringName, Dictionary] = {}
	var anchors: Dictionary[StringName, int] = {}
	var total := 0
	var terminal := &""
	for wave in encounter.waves:
		if wave.terminal_encounter != null:
			terminal = wave.id
			break
		anchors[wave.id] = total
		var facts := wave_facts(wave, catalog)
		var priced := Price.price(facts.rows, facts.links)
		if not priced.ok:
			return priced
		waves[wave.id] = priced
		total += int(priced.total)
	if terminal != route[3] or not anchors.has(route[1]) or not anchors.has(route[2]):
		return {"ok": false, "reason": "Authored gate or terminal identity changed: %s (%s)" % [route_id, terminal]}
	return {"ok": true, "version": Price.VERSION, "field": Field.CLASSIC, "waves": waves,
		"x_id": route[1], "x": anchors[route[1]], "y_id": route[2], "y": anchors[route[2]],
		"terminal": terminal, "total": total, "production_balance": false, "geometry_proven": false}


## Uses only the authored baseline (all explicit branches present as reserve).
## Held lifetime is a documented estimation horizon, not a despawn command.
static func wave_facts(wave: WaveDefinition, catalog: Catalog) -> Dictionary:
	var rows: Array[Dictionary] = []
	var links: Array[Dictionary] = []
	var release_at := {}
	var ambushes := {}
	for release in wave.escort_releases:
		release_at[release.escort_id] = release.release_at
	for ambush in wave.ambushes:
		ambushes[ambush.spawn_id] = true
	for spawn in wave.spawns:
		var enemy := catalog.enemies[spawn.enemy_id] as Enemy
		var flight := catalog.routes[spawn.route_id] as FlightRoute
		var start: float = release_at.get(spawn.id, spawn.at_seconds)
		var end := start + flight.travel_seconds + (0.0 if flight.exits_on_completion else HOLD_REFERENCE_SECONDS)
		var q := actor_q(enemy.behavior, enemy.health, flight.travel_seconds, flight.exits_on_completion,
			spawn.jammed_intent or ambushes.has(spawn.id))
		rows.append({"id": spawn.id, "q": q, "spans": [seconds(start, end)]})
		if enemy.behavior==Enemy.Behavior.WELLWRIGHT:
			for i in Wellwright.count(spawn.firing_rate_multiplier):
				var fire:=spawn.at_seconds+Wellwright.clock(spawn.attack_at_seconds,i,spawn.firing_rate_multiplier,spawn.firing_interval_scale)
				var id:=StringName("%s:well%d"%[spawn.id,i])
				var q_pulse:=ceili(5.0+2.0*Wellwright.WIDTH/Field.CLASSIC.size.x+Wellwright.DURATION-.000001)
				rows.append({"id":id,"q":q_pulse,"spans":[seconds(fire-Wellwright.WARNING,fire+Wellwright.DURATION)]})
				links.append({"a":spawn.id,"b":id,"kind":&"owned_attack"})
		if not spawn.jammer_source_id.is_empty():
			links.append({"a": spawn.jammer_source_id, "b": spawn.id, "kind": &"jammed_intent"})
		for ally in spawn.protected_spawn_ids:
			links.append({"a": spawn.id, "b": ally, "kind": &"protection"})
	for group in wave.groups:
		for escort in group.escorts:
			links.append({"a": group.coordinator, "b": escort, "kind": &"firing_order"})
	for i in wave.rails.size():
		var rail := wave.rails[i]
		var id := StringName("rail:%d" % i)
		var q := ceili(5.0 + 2.0 * (rail.right - rail.left) / Field.CLASSIC.size.x + rail.active_seconds - 0.000001)
		rows.append({"id": id, "q": q, "spans": [seconds(rail.warning_at, rail.ends_at())]})
	for i in wave.curves.size():
		var curve := wave.curves[i]
		var id := StringName("curve:%d" % i)
		rows.append({"id": id, "q": 6 + curve.additional_mirrors.size(),
			"spans": [seconds(curve.warning_at, curve.warning_at + curve.lead + BentShot.DURATION)]})
		if not curve.emitter.is_empty():
			links.append({"a": curve.emitter, "b": id, "kind": &"owned_attack"})
	for tether in wave.tethers:
		var id := StringName("tether:%s" % tether.id)
		rows.append({"id": id, "q": 8, "spans": [seconds(tether.warning_at, tether.ends_at())]})
		links.append({"a": tether.owner_id, "b": id, "kind": &"owned_attack"})
	return {"rows": rows, "links": links}
