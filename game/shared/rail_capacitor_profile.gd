extends RefCounted

const VERSION := 1
const STOCK := &"stock"
const PRECISION := &"A"
const TIMING := &"B"
const A_SPEED := [680.0, 740.0, 820.0, 900.0, 960.0]
const B_SPEED := [680.0, 740.0, 880.0, 960.0, 1080.0]
const B_LEAD := [0.0, 0.0, 0.06, 0.09, 0.12]

static func profile(path: StringName, rank: int) -> Dictionary:
	if rank < 1 or rank > A_SPEED.size() or path not in [STOCK, PRECISION, TIMING]:
		return {}
	var speed := 680.0
	var lead := 0.0
	if path == PRECISION:
		speed = A_SPEED[rank - 1]
	elif path == TIMING:
		speed = B_SPEED[rank - 1]
		lead = B_LEAD[rank - 1]
	var result := {"version": VERSION, "path": path, "rank": rank, "speed": speed, "lead": lead,
		"ranked_contact": path != STOCK and rank > 1, "one_pierce": true}
	result.make_read_only()
	return result

static func edge_distance(origin: Vector2, heading: Vector2, field: Rect2) -> float:
	var distance := INF
	for axis in 2:
		if heading[axis] > 0.000001:
			distance = minf(distance, (field.end[axis] - origin[axis]) / heading[axis])
		elif heading[axis] < -0.000001:
			distance = minf(distance, (field.position[axis] - origin[axis]) / heading[axis])
	return maxf(distance, 0.0)
