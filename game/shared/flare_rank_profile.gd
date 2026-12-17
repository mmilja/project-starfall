extends RefCounted

## C07 paper ladder from Next-Review §4. Not selected by GF05/GF06 or by
## ordinary launch. Each volley still launches a single distance-split parent.
const MODULE := "flare_cannon"
const REENTRY_SECONDS := 0.20
const INTERVALS := {4: 0.15, 5: 0.15, 6: 0.15, 7: 0.14, 8: 0.14, 9: 0.14, 10: 0.135}
const LABELS := {
	4: "Earlier split", 5: "Wider split", 6: "Alternating split depth",
	7: "Deeper fork covers the flanks", 8: "Periodic shallow fork",
	9: "Early re-entry split", 10: "Shallow / deep alternation",
}
const SPEED := 800.0
const RANGE := 1800.0


static func volley(tier: int, index: int, reentry: bool) -> Array[Dictionary]:
	if not INTERVALS.has(tier) or index < 1:
		return []
	var distance := 208.0
	var degrees := 15.0 if tier == 4 else 17.0
	if tier >= 6:
		distance = 192.0 if index % 2 == 1 else 240.0
		# The deep fork opens wider around a distant formation without
		# sacrificing the neighboring aimed shallow volley.
		if tier >= 7 and index % 2 == 0:
			degrees = 19.0
	if tier in [8, 9] and index % 4 == 0:
		distance = 176.0
		degrees = 12.0
	if tier == 9 and reentry:
		distance = 160.0
	if tier == 10:
		distance = 176.0 if index % 2 == 1 else 240.0
		degrees = 12.0 if index % 2 == 1 else 19.0
	return [{"offset": 0.0, "angle": 0.0, "delay": 0.0, "speed": SPEED,
		"range": RANGE, "payload": 1, "split": distance, "split_angle": deg_to_rad(degrees), "pierce": 0}]
