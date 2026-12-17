extends RefCounted

## Candidate alone adds a finite ray and a centerline tolerance. Legacy has
## a bounds-diagonal ray; Interceptor's nearby 160-pixel cone is unrelated.
const MODULE := "threadbeam"
const MAX_TIER := 10
const HEIGHT_RATIO := 0.75
const ROWS := {
	4: [0.55, 0, 45, 1.0, "Faster precision ramp"],
	5: [0.50, 0, 40, 1.0, "Tighter acquisition"],
	6: [0.50, 8, 40, 1.0, "Extended precise reach"],
	7: [0.45, 8, 40, 1.0, "Faster target lock"],
	8: [0.45, 8, 40, 1.10, "Sustained lock +10%"],
	9: [0.40, 8, 37, 1.10, "Lock survives a brief tracking slip"],
	10: [0.40, 16, 37, 1.15, "Extended sustained lock +15%"],
}
const BASE_RANK := 3
const MAX_BASE_RATE := 42.0


static func rank(tier: int) -> Dictionary:
	if not ROWS.has(tier):
		return {}
	var row: Array = ROWS[tier]
	return {"ramp": row[0], "reach_delta": row[1], "aim_cos": cos(deg_to_rad(row[2])),
		"hold_bonus": row[3], "label": row[4], "grace": 0.035 if tier >= 9 else 0.0}


static func aimed_at(start: Vector2, forward: Vector2, center: Vector2, limit_cos: float) -> bool:
	var relative := center - start
	return relative.length_squared() <= 0.000001 or forward.dot(relative.normalized()) >= limit_cos
