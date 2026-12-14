extends RefCounted

const VERSION := 1
const STOCK := &"stock"
const REACTION := &"A"
const PLANNING := &"B"
const STOCK_ROW := [510.0, 76.0, 0.30, 2.10]
const RANK_TWO := [510.0, 76.0, 0.27, 2.10]
const A := [STOCK_ROW, RANK_TWO, [440.0, 64.0, 0.22, 1.90], [390.0, 60.0, 0.20, 1.75], [340.0, 54.0, 0.16, 1.60]]
const B := [STOCK_ROW, RANK_TWO, [560.0, 88.0, 0.35, 2.20], [590.0, 94.0, 0.40, 2.35], [620.0, 100.0, 0.45, 2.50]]

static func profile(path: StringName, rank: int) -> Dictionary:
	if rank < 1 or rank > A.size() or path not in [STOCK, REACTION, PLANNING]:
		return {}
	var row: Array = A[rank - 1] if path == REACTION else (B[rank - 1] if path == PLANNING else STOCK_ROW)
	var result := {"version": VERSION, "path": path, "rank": rank, "distance": row[0],
		"half_length": row[1], "arm": row[2], "active": row[3], "bounded": path != STOCK and rank > 1}
	result.make_read_only()
	return result

static func placement(origin: Vector2, forward: Vector2, row: Dictionary, field: Rect2, stroke: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	if not origin.is_finite() or not forward.is_normalized() or row.is_empty():
		return result
	var center := origin + forward * float(row.distance)
	var side := forward.orthogonal() * float(row.half_length)
	var a := center - side
	var b := center + side
	if not row.bounded:
		return PackedVector2Array([a, b])
	# Clip the actual segment, not the two endpoints independently; steering
	# never shifts or projects the line sideways when near an arena edge.
	var inset := field.grow(-stroke)
	if not inset.has_area():
		return result
	var low := 0.0
	var high := 1.0
	var d := b - a
	for axis in 2:
		if absf(d[axis]) <= 0.000001:
			if a[axis] < inset.position[axis] or a[axis] > inset.end[axis]:
				return result
			continue
		var enter := (inset.position[axis] - a[axis]) / d[axis]
		var exit := (inset.end[axis] - a[axis]) / d[axis]
		low = maxf(low, minf(enter, exit))
		high = minf(high, maxf(enter, exit))
	if high - low < 0.5:
		return result
	return PackedVector2Array([a.lerp(b, low), a.lerp(b, high)])
