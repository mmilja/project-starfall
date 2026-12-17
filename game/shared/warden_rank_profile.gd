extends RefCounted

## C08 narrow heavy profile candidate. No broadening fan, extra projectiles,
## payload increase or bulk opt-in for other internal/Legacy contexts.
const MODULE := "warden_plasma_cannon"
const REENTRY_SECONDS := 0.20
const PAYLOAD := 3
const SPEED := 800.0
const RANGE := 1800.0
const INTERVALS := {4: 0.25, 5: 0.235, 6: 0.235, 7: 0.225, 8: 0.225, 9: 0.225, 10: 0.215}
const LABELS := {
	4: "Staggered heavy volley", 5: "Faster heavy volley", 6: "Tight inner pair",
	7: "Faster inner pair", 8: "Periodic compact volley", 9: "Compact volley with a drive bolt",
	10: "Fast heavy cadence",
}


static func volley(tier: int, index: int, reentry: bool) -> Array[Dictionary]:
	if not INTERVALS.has(tier) or index < 1:
		return []
	var side := 1.0 if index % 2 == 1 else -1.0
	var inner := 0.0 if tier < 6 else 2.5
	var outer := 5.0
	var delay := 0.040 if tier < 6 else 0.035
	if tier >= 8 and index % 4 == 0:
		inner = 1.25
		outer = 3.0
	if tier >= 9 and reentry:
		delay = 0.015
	var tail := _shot(outer * side, delay)
	# The earned fourth volley can put its last heavy bolt through a
	# moving opening earlier, without increasing its payload or count.
	if tier >= 9 and index % 4 == 0:
		tail.speed = 920.0
	return [_shot(0.0 if tier < 6 else -inner * side, 0.0),
		_shot(-outer * side if tier < 6 else inner * side, 0.0), tail]


static func _shot(offset: float, delay: float) -> Dictionary:
	return {"offset": offset, "angle": 0.0, "delay": delay, "speed": SPEED, "range": RANGE,
		"payload": PAYLOAD, "split": -1.0, "split_angle": 0.0, "pierce": 0}
