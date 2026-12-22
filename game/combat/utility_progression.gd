extends RefCounted
## E09 internal fixed-authored proof ledger. Never linked to primary rank.
const State := preload("res://combat/run_state.gd")
const Focus := preload("res://shared/focus_lens_profile.gd")
const Vector := preload("res://shared/vector_lens_profile.gd")
const Induction := preload("res://shared/induction_travel_profile.gd")
const VERSION := 1
const RIG := "standard_shield"
const ENGINE := "engine_accelerator"
const SHIELD := "warden_shield_core"
const FLUX := "flux_regulator"
const SUPPLY := "quick_charge_cell"
const SUPPLY_A := [190.0, 180.0, 165.0, 150.0, 135.0]
const SUPPLY_B := [190.0, 180.0, 215.0, 230.0, 245.0]
const SUPPLY_REACH_B := [0, 0, 2, 3, 4]
const FLUX_A := [190.0, 180.0, 170.0, 155.0, 140.0]
const FLUX_B := [190.0, 180.0, 215.0, 230.0, 245.0]
const SHIELD_REACH_B := [0, 2, 4, 6, 8]
const LABELS := {RIG: "Standard Rig", ENGINE: "Engine Accelerator", Focus.ID: "Focus Lens", Vector.ID: "Vector Lens", SHIELD: "Shield Carrier Core", Induction.ID: "Induction Coil", FLUX: "Flux Regulator", SUPPLY: "Supply Cell"}
const WAVE_PROOFS := [&"scout_entries", &"bastion_lane"]
const PRIORITY_PROOFS := {&"center_flanks": &"center_right", &"offset_passes": &"shield_rook"}
const ENGINE_A := [1.25, 1.27, 1.30, 1.32, 1.35]
const ENGINE_B := [1.25, 1.27, 1.34, 1.39, 1.45]
const ENGINE_B_FIRING := [1.25, 1.27, 1.20, 1.15, 1.10]
const REACH := [0, 2, 4, 6, 8]

var _id := ""
var _path := ""
var _rig_timing := false
var _accepted := {}
var _pending := {}
var _wave_proofs: Array = WAVE_PROOFS
var _priority_proofs: Dictionary = PRIORITY_PROOFS
var rank: int:
	get: return 1 + _accepted.size()


func configure(id: String, path: String, rig_timing := false) -> bool:
	_id = id if LABELS.has(id) and path in ["A", "B"] and (id != SHIELD or path == "B") else ""
	_path = path if not _id.is_empty() else ""
	_rig_timing = _id == RIG and rig_timing
	_accepted.clear()
	_pending.clear()
	_wave_proofs = WAVE_PROOFS
	_priority_proofs = PRIORITY_PROOFS
	return not _id.is_empty()


## Only the verified route adapter configures these two distinct real
## wing clears and two before-first-attack actor proofs. Old E09 remains
## the default for every other fixture.
func configure_route_proofs(wing: Array, priority: Dictionary) -> bool:
	if wing.size() != 2 or wing[0] == wing[1] or priority.size() != 2 or not _accepted.is_empty() or not _pending.is_empty(): return false
	for id in wing:
		if id is not StringName or id.is_empty(): return false
	for id in priority:
		if id is not StringName or id.is_empty() or priority[id] is not StringName or priority[id].is_empty(): return false
	_wave_proofs = wing.duplicate()
	_wave_proofs.make_read_only()
	_priority_proofs = priority.duplicate()
	_priority_proofs.make_read_only()
	return true


func wing_clear(wave: StringName) -> void:
	if wave in _wave_proofs:
		_queue(StringName("clear:%s" % wave))


func priority_defeat(wave: StringName, source: StringName, before_first_attack: bool) -> void:
	if before_first_attack and _priority_proofs.get(wave) == source:
		_queue(StringName("priority:%s" % wave))


func _queue(token: StringName) -> void:
	if not _id.is_empty() and not _accepted.has(token):
		_pending[token] = true


func settle(state: State) -> bool:
	var changed := not _pending.is_empty() and state.is_alive()
	if changed:
		_accepted.merge(_pending)
	_pending.clear()
	return changed


func reach_bonus(kind: int) -> float:
	if _id == SUPPLY:
		return float(SUPPLY_REACH_B[rank - 1]) if kind == State.Pickup.MISSILE and _path == "B" else 0.0
	if _id == SHIELD:
		return float(SHIELD_REACH_B[rank - 1]) if kind == State.Pickup.SHIELD else 0.0
	if _id != RIG or kind not in [State.Pickup.WEAPON, State.Pickup.MISSILE, State.Pickup.SCORE]:
		return 0.0
	if rank <= 2 or (kind == State.Pickup.WEAPON) == (_path == "A"):
		return REACH[rank - 1]
	return 2.0


func steering(firing: bool, recovering := false) -> float:
	if _id != ENGINE:
		return 1.0
	if _path == "A":
		return ENGINE_A[rank - 1]
	# Transit specialization should reward genuinely ceasing fire, not
	# releasing the button between two still-committed volleys.
	return (ENGINE_B_FIRING if firing or (rank >= 3 and recovering) else ENGINE_B)[rank - 1]


func primary_width() -> float:
	return Focus.width(rank, _path) if _id == Focus.ID else 1.0


func moving_heading(actual_ratio: float) -> float:
	return Vector.bias(rank, _path, actual_ratio) if _id == Vector.ID else 0.0


func label() -> String:
	return LABELS.get(_id, "")


func secondary_travel(id: String) -> Dictionary:
	return Induction.snapshot(id, rank, _path) if _id == Induction.ID else {}


func fall_speed(kind: int, stock: float) -> float:
	if _rig_timing:
		if _path == "A" and kind == State.Pickup.WEAPON: return FLUX_A[rank-1]
		if _path == "B" and kind == State.Pickup.MISSILE: return SUPPLY_B[rank-1]
	if _id == SUPPLY and kind == State.Pickup.MISSILE:
		return (SUPPLY_B if _path == "B" else SUPPLY_A)[rank - 1]
	if _id != FLUX or kind != State.Pickup.WEAPON:
		return stock
	return (FLUX_B if _path == "B" else FLUX_A)[rank - 1]


func freeze_missile_reach(kind: int) -> bool:
	return (_id == SUPPLY or (_rig_timing and _path == "B")) and kind == State.Pickup.MISSILE


func snapshot() -> Dictionary:
	var value := {"version": VERSION, "id": _id, "path": _path, "rank": rank}
	value.make_read_only()
	return value
