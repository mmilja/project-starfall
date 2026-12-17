extends RefCounted
## Pure C03 authoring data. Budget progress is in quarter points, target rank
## in hundredths. No scene, inventory, encounter RNG, or live route wiring.

const VERSION := 1
const RANK_SCALE := 100
const MAX_RANK := 30
const MAX_PROGRESS_QUARTERS := 1_000_000

var _cap := 0
var _anchors: Array[Vector2i] = []
var _opportunities: Dictionary = {}


static func create(version: int, cap: int, anchors: Array, opportunities: Array) -> RefCounted:
	if version != VERSION or cap < 1 or cap > MAX_RANK or anchors.size() < 2:
		return null
	var profile := new()
	profile._cap = cap
	var previous := Vector2i(-1, 0)
	for value in anchors:
		if typeof(value) != TYPE_VECTOR2I:
			return null
		var point: Vector2i = value
		if point.x <= previous.x or point.x > MAX_PROGRESS_QUARTERS or point.y < RANK_SCALE or point.y < previous.y or point.y > cap * RANK_SCALE:
			return null
		profile._anchors.append(point)
		previous = point
	if profile._anchors[0].x != 0:
		return null
	for value in opportunities:
		if not value is Dictionary:
			return null
		var token: Dictionary = value
		if not _valid_name(token.get("id")) or not _valid_name(token.get("source")) or not _valid_name(token.get("branch")):
			return null
		var progress: Variant = token.get("progress_quarters")
		var id := StringName(token.id)
		if typeof(progress) != TYPE_INT or progress < 0 or progress > previous.x or profile._opportunities.has(id):
			return null
		var row := {"id": id, "source": StringName(token.source), "branch": StringName(token.branch), "progress_quarters": progress,
			"expected_rank_centi": profile.expected_rank_centi(progress)}
		row.make_read_only()
		profile._opportunities[id] = row
	profile._anchors.make_read_only()
	profile._opportunities.make_read_only()
	return profile


static func _valid_name(value: Variant) -> bool:
	return (typeof(value) == TYPE_STRING or typeof(value) == TYPE_STRING_NAME) and not String(value).is_empty()


func rank_cap() -> int:
	return _cap


func final_expected_rank_centi() -> int:
	return _anchors.back().y if not _anchors.is_empty() else -1


func opportunity(id: StringName) -> Dictionary:
	return _opportunities.get(id, {})


func expected_rank_centi(progress_quarters: int) -> int:
	if _anchors.size() < 2 or progress_quarters < 0 or progress_quarters > _anchors.back().x:
		return -1
	for i in range(1, _anchors.size()):
		var end := _anchors[i]
		if progress_quarters <= end.x:
			var start := _anchors[i - 1]
			var span := end.x - start.x
			@warning_ignore("integer_division")
			return start.y + ((end.y - start.y) * (progress_quarters - start.x) + span / 2) / span
	return -1
