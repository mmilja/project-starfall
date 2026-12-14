extends RefCounted

## Actual geometry/contacts adapter for the existing C15 immutable contract.
## Missing or canceled opportunities remain unscored; no synthesized marks.
const Score := preload("res://combat/score_contract.gd")
const State := preload("res://combat/run_state.gd")
const Director := preload("res://combat/wave_director.gd")
const Sentinel := preload("res://combat/foundry_sentinel.gd")
const Ship := preload("res://prototype/vanguard.gd")
const X := &"p02_broken_conveyor"
const Y := &"p04_relay_gantry"
const BOSS := &"p06_foundry_sentinel"
const RELAY := &"p04_gantry_relay"
const LEFT := &"p04_gantry_left"
const RIGHT := &"p04_gantry_right"
const LANE := &"safe_lane"
const INTERRUPT := &"interrupt"
const OPEN := &"opening"
const RESPONSE := &"sentinel_response"
const CORE := &"sentinel_core"
const CONTROLLER := &"sentinel_controller"
const PULSE := &"sentinel_pulse"

var attempt: Score.Attempt
var _rail_proof: Array[StringName] = []
var _rail_ticks := 0
var _rail_inside := false
var _protected := {}
var _protecting_now := false
var _still_protected := {}
var _boss_pulse := false
var _boss_inside := false


func _init(run: State, receipts: Array[Dictionary], gear: Dictionary, qualification: Dictionary = {}) -> void:
	var cohort := {"route": &"dead_colony", "mode": &"internal_qualification", "rules": &"core_v1",
		"layout": &"classic", "pressure": &"c22_v0", "gear": "%s/%s/%s" % [gear.primary, gear.secondary, gear.utility]}
	if not qualification.is_empty():
		cohort.mode = &"guarded_normal_live_candidate_v1"
		cohort.pressure = StringName("c26r/%s/%s" % [qualification.pace, qualification.profile])
		cohort.gear = "%s/%s/%s/%s/%s" % [gear.primary, gear.secondary, gear.utility, qualification.secondary_path, qualification.utility_path]
	var contract := {}
	if receipts.size() == 7 and receipts[2].wave == X and receipts[4].wave == Y and receipts[6].wave == BOSS:
		contract = Score.build(cohort, {"x": X, "y": Y, "boss": BOSS}, [
			{"key": &"conveyor_left", "alternatives": [[&"conveyor_0", LANE]]},
			{"key": &"conveyor_right", "alternatives": [[&"conveyor_1", LANE]]},
			{"key": &"gantry_rail", "alternatives": [[&"gantry_0", LANE]]},
			{"key": &"gantry_link", "alternatives": [[RELAY, INTERRUPT], [LEFT, OPEN], [RIGHT, OPEN]]},
			{"key": RESPONSE, "alternatives": [[PULSE, LANE], [CONTROLLER, INTERRUPT]]},
			{"key": CORE, "alternatives": [[CORE, OPEN]]},
		])
	attempt = Score.Attempt.new(run, contract, contract)


func rail_step(wave: int, slot: int, active: bool, overlaps_hull: bool) -> void:
	var next: Array[StringName] = []
	if wave == 2 and slot in [0, 1]:
		next = [&"conveyor_left" if slot == 0 else &"conveyor_right", X,
			&"conveyor_0" if slot == 0 else &"conveyor_1"]
	elif wave == 4 and slot == 0:
		next = [&"gantry_rail", Y, &"gantry_0"]
	if next != _rail_proof:
		flush_rail()
		_rail_proof = next
	if active and not _rail_proof.is_empty():
		_rail_ticks += 1
		_rail_inside = _rail_inside or overlaps_hull


func flush_rail() -> void:
	if _rail_ticks > 0 and not _rail_proof.is_empty():
		_record(_rail_proof[0], _rail_proof[1], _rail_proof[2], LANE, not _rail_inside)
	_rail_ticks = 0
	_rail_inside = false
	_rail_proof = []


func gantry_step(director: Director) -> void:
	_protecting_now = false
	_still_protected.clear()
	if director.wave_index != 4:
		return
	for actor in director.live_enemies:
		if actor.spawn.id not in [LEFT, RIGHT]:
			continue
		var owner := director.protecting_relay(actor)
		if owner != null and owner.spawn.id == RELAY:
			_protected[actor.serial] = actor.spawn.id
			_still_protected[actor.serial] = true
			_protecting_now = true
	if _protecting_now:
		_record(&"gantry_link", Y, RELAY, INTERRUPT, false)


func defeated(wave: int, id: StringName) -> void:
	if wave == 4 and id == RELAY and _protecting_now:
		_record(&"gantry_link", Y, RELAY, INTERRUPT, true)


func enemy_hit(wave: int, id: StringName, serial: int) -> void:
	if wave == 4 and _protected.get(serial) == id and not _still_protected.has(serial):
		_record(&"gantry_link", Y, id, OPEN, true)


func boss_step(boss: Sentinel, from: Vector2, to: Vector2) -> void:
	var active: bool = boss.phase == Sentinel.Phase.PULSE and boss.hp[Sentinel.Part.CONTROLLER] > 0
	if _boss_pulse and not active:
		_record(RESPONSE, BOSS, PULSE, LANE, not _boss_inside)
		_boss_inside = false
	if active:
		var x := boss.target_center(Sentinel.Part.CORE).x
		var reach := Sentinel.HALF_LANE + Ship.CONTACT_RADIUS
		_boss_inside = _boss_inside or (minf(from.x, to.x) <= x + reach and maxf(from.x, to.x) >= x - reach)
	_boss_pulse = active
	if boss.phase == Sentinel.Phase.OPEN and boss.hp[Sentinel.Part.CORE] > 0:
		_record(CORE, BOSS, CORE, OPEN, false)


func boss_hit(boss: Sentinel, part: int, destroyed: bool) -> void:
	if part == Sentinel.Part.CORE and boss.phase == Sentinel.Phase.OPEN:
		_record(CORE, BOSS, CORE, OPEN, true)
	if part == Sentinel.Part.CONTROLLER and destroyed:
		_record(RESPONSE, BOSS, CONTROLLER, INTERRUPT, true)


func finish(won: bool) -> Dictionary:
	return attempt.finish(won)


func _record(key: StringName, anchor: StringName, source: StringName, action: StringName, proof: bool) -> void:
	if proof:
		attempt.observe_proof(key, anchor, source, action, StringName("%s/%s/%s" % [anchor, source, action]))
	else:
		attempt.observe_opportunity(key, anchor, source, action)
