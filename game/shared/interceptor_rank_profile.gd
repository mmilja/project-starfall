extends RefCounted

const Ledger := preload("res://combat/secondary_specialization.gd")
const MODULE := "interceptor_pod"
const LIMIT := 4
const A := [[160.0,45.0], [170.0,45.0], [190.0,35.0], [210.0,30.0], [225.0,25.0]]
const B := [[160.0,45.0], [170.0,45.0], [150.0,55.0], [145.0,65.0], [140.0,75.0]]


static func rank(path: Ledger.Path, level: int) -> Dictionary:
	if path not in Ledger.Path.values() or level < 1 or level > Ledger.MAX_RANK:
		return {}
	var row: Array = A[0] if path == Ledger.Path.STOCK else (A if path == Ledger.Path.A else B)[level - 1]
	return {"range": row[0], "half_angle": deg_to_rad(row[1]), "cap": LIMIT, "charge": 1}
