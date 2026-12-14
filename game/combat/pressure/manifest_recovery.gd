extends RefCounted

## Fixed opportunity identity/count by priced packet, never number of spawned
## enemies or speed of clear. Exact C22 flank changes keep the same actor IDs.
const Profile := preload("res://combat/recovery_profile.gd")
const Drop := preload("res://combat/adaptive_recovery.gd")
const State := preload("res://combat/run_state.gd")
const PickupRange := preload("res://combat/weapon_range.gd")
const TOP := 635.0
const SLOTS := [
	[&"colony.approach.lead", 0, &"p00_first_rook", 4, 480.0, &"exit"],
	[&"colony.approach.tail", 0, &"p00_last_rook", 36, 480.0, &"clear"],
	[&"colony.salvage.carrier", 1, &"p01_rook_carrier", 55, 360.0, &""],
	[&"colony.salvage.tail", 1, &"p01_tail_escort", 88, 360.0, &"clear"],
	[&"colony.conveyor.lead", 2, &"p02_left_needle", 103, 480.0, &"exit"],
	[&"colony.conveyor.tail", 2, &"p02_last_needle", 130, 220.0, &"clear"],
	[&"colony.loading.bastion", 3, &"p03_loading_bastion", 150, 360.0, &""],
	[&"colony.gantry.relay", 4, &"p04_gantry_relay", 173, 570.0, &""],
	[&"colony.gantry.tail", 4, &"p04_gantry_tail", 216, 570.0, &"clear"],
	[&"colony.furnace.rook", 5, &"p05_furnace_rook", 235, 570.0, &"exit"],
	[&"colony.furnace.pass", 5, &"p05_furnace_pass", 255, 570.0, &"exit"],
]
const ANCHORS := [Vector2i(0, 300), Vector2i(98, 450), Vector2i(156, 600), Vector2i(266, 800)]
const BASELINE_PROFILE := "colony_c23_candidate_v1"
const CARRYOVER_PROFILE := "colony_c26r_carryover_candidate_v1"
# C25 actual eight ordinary-entry guided finish ranks 5,5,5,6,6,6,7,7
# yield median T6. Preserve C23's relative 0/30/60/100% rise to T8.
const CARRYOVER_ANCHORS := [Vector2i(0, 600), Vector2i(98, 660), Vector2i(156, 720), Vector2i(266, 800)]

var _drop: Drop
var _queue := {}
var _encounter: CombatEncounter
var trace: Array[Dictionary] = []


static func create(encounter: CombatEncounter, receipts: Array[Dictionary], loot_seed: int, profile_mode := BASELINE_PROFILE) -> RefCounted:
	if receipts.size() != 7 or encounter.waves.size() != 7 or receipts[2].start_q != 98 or receipts[4].start_q != 156 or receipts[-1].start_q != 266:
		return null
	var opportunities: Array[Dictionary] = []
	for row: Array in SLOTS:
		if row[3] < receipts[row[1]].start_q or row[3] >= receipts[row[1]].end_q:
			return null
		if not encounter.waves[row[1]].spawns.any(func(spawn) -> bool: return spawn.id == row[2]):
			return null
		opportunities.append({"id": row[0], "source": row[2], "branch": &"colony_equivalent_v1", "progress_quarters": row[3]})
	if profile_mode not in [BASELINE_PROFILE, CARRYOVER_PROFILE]: return null
	var profile := Profile.create(Profile.VERSION, 10, CARRYOVER_ANCHORS if profile_mode == CARRYOVER_PROFILE else ANCHORS, opportunities) as Profile
	if profile == null:
		return null
	var pilot := new()
	pilot._drop = Drop.new(profile, loot_seed)
	pilot._encounter = encounter
	return pilot


func actor(wave: int, source: StringName, proof: StringName) -> void:
	for row: Array in SLOTS:
		if row[1] == wave and row[2] == source and (proof == &"kill" or proof == row[5]):
			_offer(row, proof)


func clear(wave: int, pickup_range: PickupRange) -> void:
	pickup_range.expire_adaptive_offers(wave, &"wave_clear")
	for row: Array in SLOTS:
		if row[1] == wave and row[5] == &"clear":
			_offer(row, &"clear")


func _offer(row: Array, proof: StringName) -> void:
	if not _queue.has(row[0]):
		_queue[row[0]] = {"row": row, "proof": proof}


func settle(run: State, pickup_range: PickupRange, current_wave: int, rail: Resource) -> void:
	if not run.is_alive():
		pickup_range.expire_adaptive_offers(6, &"fatal")
	var ids := _queue.keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for id: StringName in ids:
		var candidate: Dictionary = _queue[id]
		var row: Array = candidate.row
		var answer := _drop.evaluate(id, run.primary_tier, int(pickup_range.has_adaptive_offer()), run.is_alive(), current_wave < 6)
		if answer.outcome == Drop.Outcome.DUPLICATE:
			continue
		var lane: float = row[4]
		var position := Vector2(lane, TOP)
		if rail != null:
			position.x = rail.escape_x
		elif current_wave == 5 and not _encounter.waves[5].rails.is_empty():
			position.x = _encounter.waves[5].rails[0].escape_x
		var event := answer.duplicate()
		event.merge({"id": id, "proof": candidate.proof, "source_wave": row[1],
			"offer_wave": current_wave, "position": position})
		event.make_read_only()
		trace.append(event)
		if answer.outcome == Drop.Outcome.OFFERED:
			pickup_range.add_adaptive_offer(id, position, current_wave)
	_queue.clear()


func removed(id: StringName, reason: StringName) -> void:
	trace.append({"id": id, "removed": reason})
