extends RefCounted

## Sortie-local, independent secondary rank. Nothing in this ledger writes
## to primary tier, shield, charge capacity, score, or a persistent profile.
enum Path { STOCK, A, B }
const VERSION := 1
const MAX_RANK := 5
var _path := Path.STOCK
var _rank := 1
var _rules: Array[Dictionary] = []
var _consumed: Dictionary[StringName, bool] = {}
var _pending: Dictionary[StringName, bool] = {}
var _attempt: Dictionary = {}
var _valid := false


func configure(selected: Path, rules: Array[Dictionary], attempt: Dictionary) -> bool:
	_valid = false
	_rank = 1
	_consumed.clear()
	_pending.clear()
	_rules.clear()
	_attempt = {}
	if selected not in Path.values() or rules.size() != MAX_RANK - 1 or attempt.is_empty():
		return false
	var seen := {}
	var facts := {}
	for rule in rules:
		var id := StringName(rule.get("id", &""))
		var wave := StringName(rule.get("wave", &""))
		var kind := StringName(rule.get("kind", &""))
		var source := StringName(rule.get("source", &""))
		var fact := [wave, kind, source]
		if id.is_empty() or wave.is_empty() or seen.has(id) or facts.has(fact):
			return false
		if not ((kind == &"clear" and source.is_empty()) or (kind == &"priority" and not source.is_empty())):
			return false
		seen[id] = true
		facts[fact] = true
		_rules.append({"id": id, "wave": wave, "kind": kind, "source": source})
	_path = selected
	_attempt = _frozen(attempt)
	_valid = true
	return true


static func _frozen(value: Variant) -> Variant:
	if value is Dictionary:
		var result := {}
		for key in value:
			result[key] = _frozen(value[key])
		result.make_read_only()
		return result
	if value is Array:
		var result := []
		for item in value:
			result.append(_frozen(item))
		result.make_read_only()
		return result
	return value


func active() -> bool:
	return _valid


func rank() -> int:
	return _rank


func path() -> Path:
	return _path


func observe(wave: StringName, kind: StringName, source := &"") -> bool:
	if not _valid:
		return false
	for rule in _rules:
		if rule.wave == wave and rule.kind == kind and rule.source == source:
			if _consumed.has(rule.id) or _pending.has(rule.id):
				return false
			_pending[rule.id] = true
			return true
	return false


## Facts are committed only after the actual combat step, in authored order.
## Fatal damage discards pending grants. A launch during the step uses the
## rank before settlement; ordinary charge or score is never awarded here.
func settle(survived: bool) -> Array[StringName]:
	var committed: Array[StringName] = []
	for rule in _rules:
		if not _pending.has(rule.id):
			continue
		_consumed[rule.id] = true
		if survived and _rank < MAX_RANK:
			_rank += 1
			committed.append(rule.id)
	_pending.clear()
	return committed


func launch_context() -> Dictionary:
	if not _valid:
		return {}
	var context := {"version": VERSION, "path": _path, "attempt": _attempt}
	context.make_read_only()
	return context
