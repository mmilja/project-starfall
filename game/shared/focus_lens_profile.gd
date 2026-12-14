extends RefCounted
## E10: bounded own-pattern geometry for the named internal loaner.
const ID := "reflection_lens"
const A := [0.95, 0.93, 0.90, 0.85, 0.80]
const B := [0.95, 0.93, 1.05, 1.10, 1.15]
const SPACING := {"pulse_cannon": 18.0, "warden_plasma_cannon": 12.0}
const ANGLES := {"plasma_spreader": 37.0, "crossline_cannon": 18.0}
const FLARE_MAX := 18.0
const DEEP_FLARE_MAX := 22.0 # C07 authored max 19° × candidate 1.15.
const DEEP_CROSSLINE_MAX := 20.0 # C10 authored max 17° × candidate 1.15.

static func supports(module: String) -> bool:
	return SPACING.has(module) or ANGLES.has(module) or module == "flare_cannon"

static func width(rank: int, path: String) -> float:
	return (B if path == "B" else A)[clampi(rank, 1, 5) - 1]

static func offset(module: String, stock: float, factor: float) -> float:
	return clampf(stock * factor, -SPACING[module], SPACING[module]) if SPACING.has(module) else stock

static func heading(module: String, stock: float, factor: float, deep := false) -> float:
	if not ANGLES.has(module):
		return stock
	var cap := deg_to_rad(DEEP_CROSSLINE_MAX if deep and module == "crossline_cannon" else float(ANGLES[module]))
	return clampf(stock * factor, -cap, cap)

static func split(module: String, stock: float, factor: float, deep := false) -> float:
	return clampf(stock * factor, 0.0, deg_to_rad(DEEP_FLARE_MAX if deep else FLARE_MAX)) if module == "flare_cannon" else stock
