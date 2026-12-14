extends RefCounted

const ID := "vector_lens"
const MIN_LATERAL_RATIO := 0.1
const DEGREES_A := [2.0, 3.0, 4.0, 5.0, 6.0]
const DEGREES_B := [2.0, 3.0, -4.0, -5.0, -6.0]
const COMPATIBLE := ["pulse_cannon", "warden_plasma_cannon", "plasma_spreader", "crossline_cannon", "flare_cannon"]

static func supports(module: String) -> bool:
	return module in COMPATIBLE

static func bias(rank: int, path: String, actual_ratio: float) -> float:
	if absf(actual_ratio) < MIN_LATERAL_RATIO:
		return 0.0
	var degrees: float = (DEGREES_B if path == "B" else DEGREES_A)[clampi(rank, 1, 5) - 1]
	return deg_to_rad(degrees * signf(actual_ratio))
