extends RefCounted
## Keep at most two independently generated reference snapshots for repeated
## validation of the identical candidate. This never caches a boolean verdict.
var _rows: Array[Dictionary] = []
const LIMIT := 2

# Leaving a completed/abandoned scene does not need its strong candidate
# references. A later verification always reconstructs when no row matches.
func clear() -> void:
	_rows.clear()

func get_reference(candidate:Dictionary)->Dictionary:
	for row in _rows:
		if is_same(row.candidate,candidate):return row.reference
	return {}

func remember(candidate:Dictionary,expected:Dictionary,excluded:Array)->void:
	if not expected.get("ok",false):return
	var reference:Dictionary={}
	for key in expected:
		# Retain the keys and size for exact comparison, not live resources.
		if key in excluded:reference[key]=null
		elif not _plain(expected[key]):return
		else:reference[key]=expected[key]
	# No resource/node/object references in the detached expected result.
	reference=reference.duplicate(true)
	_freeze(reference)
	if _rows.size()>=LIMIT:_rows.pop_front()
	_rows.append({"candidate":candidate,"reference":reference})

func _plain(value:Variant)->bool:
	if value is Object or value is Callable or value is Signal:return false
	if value is Dictionary:
		for key in value:
			if not _plain(key) or not _plain(value[key]):return false
	elif value is Array:
		for row in value:
			if not _plain(row):return false
	return true

func _freeze(value:Variant)->void:
	if value is Dictionary:
		for key in value:_freeze(value[key])
		value.make_read_only()
	elif value is Array:
		for row in value:_freeze(row)
		value.make_read_only()
