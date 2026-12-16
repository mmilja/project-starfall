extends RefCounted

const COLONY := [&"approach", &"salvage_line", &"broken_conveyor", &"loading_bay", &"relay_gantry", &"furnace_approach", &"foundry_sentinel"]
const CLEAR_ACTOR := {
	&"scout_entries": &"second_right", &"bastion_lane": &"bastion",
	&"wraith_sweeps": &"right_sweep", &"center_flanks": &"center_right",
	&"guarded_dives": &"bastion", &"offset_passes": &"right_sweep",
	&"approach": &"last_rook", &"broken_conveyor": &"last_needle",
	&"furnace_approach": &"furnace_pass", &"red_inlet": &"inlet_lead",
	&"escort_blind": &"escort_relay", &"split_brood": &"left_signal",
	&"relay_wall": &"outer_signal",
}
const TIMED_ACTOR := {
	&"loading_bay": &"loading_pass", &"beacon_approach": &"beacon_bastion",
	&"shedding_chamber": &"diver", &"flyby": &"flyby_rook",
	&"lagrange_pocket": &"pocket_rook",
}

static func _colony_actor(value: StringName) -> StringName:
	var id := String(value)
	if id.length() > 4 and id[0] == "p" and id.substr(1,2).is_valid_int() and id[3] == "_":
		return StringName(id.substr(4))
	return value


static func _bind_one(wave: WaveDefinition, carrier: StringName, reward: StringName, rows: Dictionary, colony: bool) -> bool:
	if carrier.is_empty() or reward.is_empty():
		return false
	var matched: Array[StringName] = []
	for spawn in wave.spawns:
		if (_colony_actor(spawn.id) if colony else spawn.id) == carrier:
			matched.append(spawn.id)
	if matched.size() != 1:
		return false
	if not rows.has(wave.id):
		rows[wave.id] = {}
	if not rows[wave.id].has(matched[0]):
		rows[wave.id][matched[0]] = []
	rows[wave.id][matched[0]].append(reward)
	return true


static func bind(encounter: CombatEncounter, route: String, wave_map: Dictionary) -> Dictionary:
	if encounter == null or not encounter.timed_drops.is_empty():
		return {"ok": false, "error": "Unsupported encounter-global reward declaration"}
	var rows := {}
	for index in encounter.waves.size():
		var wave := encounter.waves[index]
		if wave.clear_reward_id.is_empty() and wave.drops.is_empty():
			continue
		var key := wave.id
		var original: int = wave_map.get(index, -1)
		var colony := route == "dead_colony" and original >= 0 and original < COLONY.size()
		if colony: key = COLONY[original]
		if not wave.clear_reward_id.is_empty() and not _bind_one(wave, CLEAR_ACTOR.get(key, &""), wave.clear_reward_id, rows, colony):
			return {"ok": false, "error": "Missing clear reward carrier: " + String(wave.id)}
		for drop in wave.drops:
			if not _bind_one(wave, TIMED_ACTOR.get(key, &""), drop.reward_id, rows, colony):
				return {"ok": false, "error": "Missing timed reward carrier: " + String(wave.id)}
	return {"ok": true, "rows": rows}
