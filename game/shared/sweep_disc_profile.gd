extends RefCounted
## E02 geometry/speed candidates only. Caller owns charge, targets, collision
## and the E01 specialization ledger. No public activation or saved rank.
const VERSION := 1
const POINTS_PER_LEG := 17
const STOCK := &"stock"
const PATH_A := &"A"
const PATH_B := &"B"

# Reach, outward bow, return bow, return offset, speed.
const STOCK_ROW := [510.0, 42.0, 100.0, 36.0, 740.0]
const COMMON_RANK2 := [510.0, 42.0, 100.0, 36.0, 780.0]
const FAST_NEAR := [
	STOCK_ROW, COMMON_RANK2,
	[460.0, 42.0, 100.0, 36.0, 780.0],
	[460.0, 42.0, 100.0, 28.0, 820.0],
	[420.0, 36.0, 90.0, 28.0, 840.0],
]
const DEEP_FLANK := [
	STOCK_ROW, COMMON_RANK2,
	[540.0, 52.0, 100.0, 36.0, 780.0],
	[540.0, 52.0, 120.0, 36.0, 740.0],
	[570.0, 62.0, 132.0, 36.0, 740.0],
]

static func snapshot(path: StringName, rank: int) -> Dictionary:
	if path not in [STOCK, PATH_A, PATH_B] or rank < 1 or rank > FAST_NEAR.size():
		return {}
	var row: Array = STOCK_ROW
	match path:
		PATH_A: row = FAST_NEAR[rank - 1]
		PATH_B: row = DEEP_FLANK[rank - 1]
	var result := {"version": VERSION, "path": path, "rank": rank, "reach": row[0],
		"outward_bow": row[1], "return_bow": row[2], "return_offset": row[3], "speed": row[4]}
	result.make_read_only()
	return result

static func route(origin: Vector2, forward: Vector2, firing: Dictionary) -> PackedVector2Array:
	var points := PackedVector2Array()
	if not origin.is_finite() or not forward.is_normalized() or firing.is_empty() or not firing.is_read_only():
		return points
	if firing.get("path") is not StringName or firing.get("rank") is not int:
		return points
	var expected := snapshot(firing.path, firing.rank)
	if expected.is_empty() or firing != expected:
		return points
	var right := Vector2(-forward.y, forward.x)
	for i in POINTS_PER_LEG:
		var t := i / 16.0
		points.append(origin + forward * (firing.reach * t) + right * (firing.outward_bow * sin(PI * t)))
	for i in POINTS_PER_LEG:
		var t := i / 16.0
		points.append(origin + forward * (firing.reach * (1.0 - t)) -
			right * (firing.return_offset * (1.0 - t) + firing.return_bow * sin(PI * t)))
	return points
