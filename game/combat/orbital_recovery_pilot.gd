extends RefCounted
## C04 internal authored pilot only. C05 may supply its isolated attempt loot seed.

const Profile := preload("res://combat/recovery_profile.gd")
const Drop := preload("res://combat/adaptive_recovery.gd")
const Encounter := preload("res://combat/encounters/combat_encounter.gd")
const State := preload("res://combat/run_state.gd")
const PickupRange := preload("res://combat/weapon_range.gd")

const FIXED_SEED := 706
const FALL_Y := 610.0
const LANE_DRIFT := 30.0
const LAST_ORDINARY_WAVE := 8
const ENTRY_TIER := 3
const EXPECTED_FINISH_TIER := 8
const PROFILE_ID := "orbital_c04_candidate_v1"
const CALIBRATION_PROFILE_ID := "orbital_c25r_offer_candidate_v1"
# Matched baseline 8 T3 trials collect 23 total upgrades (2.875/trial),
# versus 5 needed for T8. Round(2500 * 5 / 2.875) = 4348. Only the
# named diagnostic comparison uses this candidate; no final balance claim.
const CALIBRATION_BASE := 4348
const ANCHORS := [Vector2i(0, 300), Vector2i(102, 500), Vector2i(170, 650), Vector2i(358, 800)]
const WAVE_IDS := [&"scout_entries", &"rook_lanes", &"staggered_dives", &"relay_formation",
	&"bastion_lane", &"wraith_sweeps", &"center_flanks", &"guarded_dives", &"offset_passes"]

# id, wave, actual spawn, approximate planned quarter-BP position, authored
# pickup lane, and whether a true wave clear can resolve a missed source.
# The same token covers the actor and fallback; nothing here counts kills.
const SLOTS := [
	[&"orbital.scout.lead", 0, &"first_left", 4, 280.0, false],
	[&"orbital.scout.tail", 0, &"second_right", 24, 440.0, true],
	[&"orbital.rook.escort", 1, &"rook_escort", 40, 260.0, false],
	[&"orbital.rook.diver", 1, &"center_diver", 55, 390.0, false],
	[&"orbital.dives.right", 2, &"cross_right", 70, 300.0, false],
	[&"orbital.dives.left", 2, &"cross_left", 90, 420.0, false],
	[&"orbital.relay.escort", 3, &"relay_right_rook", 114, 480.0, false],
	[&"orbital.bastion", 4, &"bastion", 148, 360.0, false],
	[&"orbital.sweep.left", 5, &"left_sweep", 164, 260.0, false],
	[&"orbital.sweep.right", 5, &"right_sweep", 170, 460.0, true],
	[&"orbital.flank.center", 6, &"center_right", 201, 420.0, false],
	[&"orbital.guard.diver", 7, &"cross_right", 260, 310.0, false],
	[&"orbital.offset.rook", 8, &"shield_rook", 300, 240.0, false],
	[&"orbital.offset.sweep", 8, &"right_sweep", 332, 450.0, false],
]

var _evaluator: Drop
var _right_first := false
var _queued: Dictionary = {}
var physical_drop_origins := false
var trace: Array[Dictionary] = []


static func supports(encounter: Encounter) -> bool:
	if encounter.waves.size() != WAVE_IDS.size() + 1 or encounter.waves.back().id != &"iron_warden":
		return false
	for index in WAVE_IDS.size():
		if encounter.waves[index].id != WAVE_IDS[index]:
			return false
	for slot: Array in SLOTS:
		if not encounter.waves[slot[1]].spawns.any(func(spawn) -> bool: return spawn.id == slot[2]):
			return false
	return true


func _init(loot_seed := FIXED_SEED, right_first := false, base := Drop.BASE, rank_cap := 10, paced:Dictionary={}) -> void:
	assert(rank_cap in [10,15],"Only the guarded Expert control may pair cap15 with its recovery profile")
	_right_first = right_first
	# Pacing changes actual budget receipt coordinates, not the intended
	# expected rank at a finite named reward opportunity. Preserve the
	# exact original recovery profile and keyed chance for each token.
	assert(paced.is_empty() or paced.get("pacing_version")==1,"Named hardened source only")
	var opportunities: Array[Dictionary] = []
	for slot: Array in SLOTS:
		opportunities.append({"id": slot[0], "source": slot[2], "branch": &"orbital_fixed", "progress_quarters": slot[3]})
	var profile := Profile.create(Profile.VERSION, rank_cap,
			ANCHORS, opportunities) as Profile
	assert(profile != null, "C04 authored recovery profile")
	_evaluator = Drop.new(profile, loot_seed, base)


func enemy_killed(wave: int, source: StringName, position: Vector2) -> void:
	for slot: Array in SLOTS:
		if slot[1] == wave and slot[2] == source:
			var lane: float = _lane(slot)
			_queue(slot, &"kill", position if physical_drop_origins else Vector2(clampf(position.x, lane - LANE_DRIFT, lane + LANE_DRIFT), FALL_Y))


func wave_cleared(wave: int, pickup_range: PickupRange) -> void:
	pickup_range.expire_adaptive_offers(wave, &"wave_clear")
	for slot: Array in SLOTS:
		if slot[1] == wave and slot[5]:
			_queue(slot, &"clear", Vector2(_lane(slot), FALL_Y))


func _lane(slot: Array) -> float:
	# Only the two actual source roles in wraith_sweeps switch flanks;
	# canonical opportunity ID, progress and independent loot draw do not.
	return 720.0 - float(slot[4]) if _right_first and slot[1] == 5 else float(slot[4])


func _queue(slot: Array, proof: StringName, position: Vector2) -> void:
	var id: StringName = slot[0]
	if not _queued.has(id):
		_queued[id] = {"proof": proof, "position": position, "wave": slot[1]}


func settle(run: State, pickup_range: PickupRange, current_wave: int) -> void:
	if not run.is_alive():
		pickup_range.expire_adaptive_offers(LAST_ORDINARY_WAVE, &"fatal")
	var ids := _queued.keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for id: StringName in ids:
		var candidate: Dictionary = _queued[id]
		var result := _evaluator.evaluate(id, run.primary_tier, int(pickup_range.has_adaptive_offer()), run.is_alive(),
				candidate.wave <= LAST_ORDINARY_WAVE if physical_drop_origins else current_wave <= LAST_ORDINARY_WAVE)
		if result.outcome == Drop.Outcome.DUPLICATE:
			continue
		var event := result.duplicate()
		event.merge({"id": id, "proof": candidate.proof, "position": candidate.position,
			"source_wave": candidate.wave, "offer_wave": current_wave})
		if physical_drop_origins:event.merge({"placement_policy":"physical_origin_v2","source_position":candidate.position})
		trace.append(event)
		if result.outcome == Drop.Outcome.OFFERED:
			pickup_range.add_adaptive_offer(id, candidate.position, current_wave,candidate.proof if physical_drop_origins else &"")
	_queued.clear()


func offer_removed(id: StringName, reason: StringName) -> void:
	trace.append({"id": id, "removed": reason})
