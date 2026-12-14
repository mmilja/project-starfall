extends RefCounted
## C15 internal schema. Only trusted combat/manifest adapters supply events.

const RunState := preload("res://combat/run_state.gd")
const VERSION := 1
const SCALE := 1000
const CLEAR := 500
const CONTROL := 150
const ANCHORS := [&"x", &"y", &"boss"]
const WEIGHTS := [[45, 45], [50, 60], [70, 80]]
const COHORT_FIELDS := [&"route", &"mode", &"rules", &"layout", &"pressure", &"gear"]

## Returns a recursively read-only snapshot of only the validated fields.
## Each row declares one independently attainable mark. Alternatives are exact
## [source instance ID, action/branch ID] pairs, not fallback score percentages.
static func build(cohort: Dictionary, anchors: Dictionary, rows: Array) -> Dictionary:
	if rows.size() != 6:
		return {}
	var identity := {}
	for field in COHORT_FIELDS:
		if not _id(cohort.get(field)):
			return {}
		identity[field] = StringName(cohort[field])
	var anchor_ids := {}
	var seen := {}
	for role in ANCHORS:
		if not _id(anchors.get(role)) or seen.has(StringName(anchors[role])):
			return {}
		anchor_ids[role] = StringName(anchors[role])
		seen[anchor_ids[role]] = true
	var proofs := {}
	var claims := {}
	for index in rows.size():
		if not rows[index] is Dictionary:
			return {}
		var row: Dictionary = rows[index]
		if not _id(row.get("key")) or not row.get("alternatives") is Array or row.alternatives.is_empty():
			return {}
		var key := StringName(row.key)
		if proofs.has(key):
			return {}
		var role: StringName = ANCHORS[index >> 1]
		var options := {}
		for option in row.alternatives:
			if not option is Array or option.size() != 2 or not _id(option[0]) or not _id(option[1]):
				return {}
			var source := StringName(option[0])
			var action := StringName(option[1])
			var source_claims: Dictionary = claims.get_or_add(role, {}).get_or_add(source, {})
			if source_claims.has(action):
				return {} # An exact proof cannot satisfy two different keys.
			source_claims[action] = true
			var actions: Dictionary = options.get_or_add(source, {})
			actions[action] = true
		for source in options:
			options[source].make_read_only()
		options.make_read_only()
		var proof := {"role": role, "anchor": anchor_ids[role], "points": WEIGHTS[index >> 1][index % 2], "options": options}
		proof.make_read_only()
		proofs[key] = proof
	identity.make_read_only()
	anchor_ids.make_read_only()
	proofs.make_read_only()
	var snapshot := {"version": VERSION, "cohort": identity, "anchors": anchor_ids, "proofs": proofs}
	snapshot.make_read_only()
	return snapshot


static func _id(value: Variant) -> bool:
	return (value is String or value is StringName) and not String(value).is_empty()


## One instance per live Core attempt, attached immediately after reset. The
## trusted director reports real opportunities and outcomes; this engine never
## infers dodge from elapsed time, warnings, kills or lack of a contact.
class Attempt:
	extends RefCounted

	var _run: RunState
	var _contract := {}
	var _valid := false
	var _offerings := {}
	var _marks := {}
	var _events := {}
	var _contacts := {}
	var _tier_losses := 0
	var _frozen := {}

	## Both inputs are independently authored: the contract is immutable, the
	## manifest has the exact cohort and every declared source/action binding.
	func _init(run: RunState, contract: Dictionary, manifest: Dictionary) -> void:
		_run = run
		_contract = contract
		_valid = (contract.is_read_only() and contract.get("version") == VERSION
			and manifest.get("cohort") == contract.get("cohort")
			and manifest.get("anchors") == contract.get("anchors")
			and manifest.get("proofs") == contract.get("proofs"))
		if _run.uses_core_rules():
			_run.core_damage_accepted.connect(_accepted_contact)

	## A genuine resolved opportunity may have been missed. It proves metadata
	## coverage without awarding points. Invalid or canceled-only windows are
	## not offered. An allowed alternate action can itself prove opportunity.
	func observe_opportunity(key: StringName, anchor: StringName, source: StringName, action: StringName) -> bool:
		if not _matches(key, anchor, source, action):
			return false
		_offerings[key] = true
		return true

	## Trusted adapter calls only for actual validated action or safe geometry
	## during a real applicable window, including tested rapid-clear alternatives.
	func observe_proof(key: StringName, anchor: StringName, source: StringName, action: StringName, event_id: StringName) -> bool:
		if event_id.is_empty() or _events.has(event_id) or _marks.has(key):
			return false
		if not observe_opportunity(key, anchor, source, action):
			return false
		_events[event_id] = true
		_marks[key] = event_id
		return true

	func _matches(key: StringName, anchor: StringName, source: StringName, action: StringName) -> bool:
		if not _valid or not _frozen.is_empty() or not _run.uses_core_rules() or not _run.is_alive():
			return false
		var proof: Dictionary = _contract.proofs.get(key, {})
		return proof.get("anchor") == anchor and proof.options.get(source, {}).has(action)

	func _accepted_contact(event: Dictionary) -> void:
		if not _frozen.is_empty() or _contacts.has(event.id):
			return
		_contacts[event.id] = true
		if not event.absorbed and event.after < event.before:
			_tier_losses += 1

	## Freeze once at terminal arbitration. A legal clear with broken scoring
	## metadata remains a clear; defer reward/bank handling to C16.
	func finish(boss_destroyed: bool) -> Dictionary:
		if not _frozen.is_empty():
			return _frozen
		var clear := _run.uses_core_rules() and _run.is_alive() and _run.allows_terminal_victory(boss_destroyed)
		var evaluated: bool = clear and _valid and _offerings.size() == _contract.proofs.size()
		var tactics := 0
		if evaluated:
			for key in _marks:
				tactics += _contract.proofs[key].points
		var control := CONTROL - 25 * mini(6, _contacts.size()) if evaluated else 0
		var total := CLEAR + tactics + control if evaluated else 0
		var grade := &"gold" if total >= 925 else (&"silver" if total >= 750 else (&"bronze" if evaluated else &""))
		var trace := _marks.duplicate()
		trace.make_read_only()
		_frozen = {"version": VERSION, "clear": clear, "evaluated": evaluated, "score": total if evaluated else null,
			"grade": grade, "tactics": tactics, "control": control, "accepted_contacts": _contacts.size(),
			"tier_losses": _tier_losses, "proof_trace": trace}
		_frozen.make_read_only()
		if _run.core_damage_accepted.is_connected(_accepted_contact):
			_run.core_damage_accepted.disconnect(_accepted_contact)
		return _frozen
