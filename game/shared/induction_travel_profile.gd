extends RefCounted

const ID := "induction_coil"
const COMPATIBLE := ["missile_burst", "warden_missile_rack", "rail_capacitor", "signal_dart"]
## These four Legacy stock streams have no independent distance limit. Use a
## common bounded internal comparison window, not a proposed Legacy cap.
const BASE_SPEED := 680.0
const BASE_RANGE := 640.0
const MAX_SPEED := 816.0
const MAX_RANGE := 736.0
const SPEED_A := [1.03, 1.05, 1.10, 1.15, 1.20]
const SPEED_B := [1.03, 1.05, 0.97, 0.94, 0.90]
const RANGE_A := [1.00, 1.00, 0.95, 0.90, 0.85]
const RANGE_B := [1.00, 1.00, 1.05, 1.10, 1.15]

static func supports(id: String) -> bool:
	return id in COMPATIBLE

static func snapshot(id: String, rank: int, path: String, base_speed := BASE_SPEED, base_range := BASE_RANGE) -> Dictionary:
	if not supports(id):
		return {}
	var index := clampi(rank, 1, 5) - 1
	var speed: float = (SPEED_B if path == "B" else SPEED_A)[index]
	var travel: float = (RANGE_B if path == "B" else RANGE_A)[index]
	var result := {"id": id, "rank": index + 1, "path": path,
		"speed": minf(base_speed * speed, MAX_SPEED), "range": minf(base_range * travel, MAX_RANGE)}
	result.make_read_only()
	return result


static func inside_step(from: Vector2, direction: Vector2, requested: float, field: Rect2) -> float:
	if not field.has_point(from):
		return 0.0
	var distance := requested
	for i in 2:
		if absf(direction[i]) > 0.000001:
			var edge := field.end[i] if direction[i] > 0.0 else field.position[i]
			distance = minf(distance, (edge - from[i]) / direction[i])
	return maxf(distance, 0.0)
