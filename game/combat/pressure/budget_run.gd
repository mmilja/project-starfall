extends RefCounted

## Attempt-local accounting driven only by the existing WaveDirector.
## No grants, score, refunds, wall-time thresholds or gameplay RNG.
var _receipts: Array[Dictionary]
var _total_q := 0
var committed_q := 0
var resolved_q := 0
var active := -1
var next := 0
var ended := false
var failed := false
var _history: Array[Dictionary] = []


func _init(receipts: Array[Dictionary], total: int) -> void:
	_receipts = receipts
	_total_q = total


func reset() -> void:
	committed_q = 0
	resolved_q = 0
	active = -1
	next = 0
	ended = false
	failed = false
	_history.clear()


func commit(index: int, wave: StringName) -> bool:
	if ended or active >= 0 or index != next or index >= _receipts.size():
		return false
	var row := _receipts[index]
	if row.wave != wave or row.start_q != resolved_q or (row.kind == "terminal" and resolved_q != _total_q):
		return false
	active = index
	committed_q = row.end_q
	_mark("commit", row)
	return true


func settle(index: int, terminal_destroyed: bool) -> bool:
	if ended or index != active or index < 0:
		return false
	var row := _receipts[index]
	if (row.kind == "terminal") != terminal_destroyed:
		return false
	resolved_q = committed_q
	active = -1
	next += 1
	_mark("settle", row)
	ended = terminal_destroyed
	return true


func stop() -> void:
	if not ended and active >= 0:
		_mark("loss", _receipts[active])
		ended = true
		failed = true


func events() -> Array[Dictionary]:
	return _history.duplicate()


func _mark(event: String, row: Dictionary) -> void:
	var receipt := {"event": event, "packet": row.id, "variant": row.variant, "kind": row.kind,
		"committed_q": committed_q, "resolved_q": resolved_q}
	receipt.make_read_only()
	_history.append(receipt)
