extends RefCounted

## C10 fixed-angle alternating primary candidate, internal only.
const MODULE := "crossline_cannon"
const REENTRY_SECONDS := 0.20
const INTERVALS := {4: 0.125, 5: 0.125, 6: 0.125, 7: 0.118, 8: 0.118, 9: 0.118, 10: 0.110}
const LABELS := {
	4: "Wider alternating lanes", 5: "Periodic narrow pair", 6: "Alternating wide / narrow pairs",
	7: "Faster paired cadence", 8: "Periodic close lane", 9: "Paired center crossing", 10: "Fast crossing cadence",
}


static func volley(tier: int, index: int, reentry: bool, side: int) -> Array[Dictionary]:
	if not INTERVALS.has(tier) or index < 1 or absi(side) != 1:
		return []
	var pair := ((index - 1) >> 1) + 1
	var angle := 17.0
	if tier == 5 and pair % 4 == 0:
		angle = 10.0
	if tier >= 6 and pair % 2 == 0:
		angle = 12.0
	if tier in [8, 9] and index % 4 == 0:
		angle = 7.0
	# Once per four pairs, both halves now cross nearer the center.
	# Holding fire earns it without breaking the left/right sequence.
	if tier >= 9 and pair % 4 == 0:
		angle = 7.0
	if tier == 9 and reentry:
		angle = 8.0
	return [{"offset": 6.0 * side, "angle": deg_to_rad(angle * side), "delay": 0.0,
		"speed": 800.0, "range": 1800.0, "payload": 1, "split": -1.0, "split_angle": 0.0, "pierce": 0}]
