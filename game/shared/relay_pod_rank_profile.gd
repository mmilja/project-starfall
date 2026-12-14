extends RefCounted

const Ledger := preload("res://combat/secondary_specialization.gd")
const MODULE := "relay_pod"
const STOCK_ANCHOR := 44.0
const STOCK_DELAY := 0.55
const STOCK_SPREAD := 0.055
const MISSILE_SPEED := 680.0
const PAYLOAD := 3

const A := {
	2: [44.0, 0.50, 0.055], 3: [34.0, 0.42, 0.055],
	4: [28.0, 0.36, 0.055], 5: [22.0, 0.30, 0.045],
}
const B := {
	2: [44.0, 0.50, 0.055], 3: [60.0, 0.60, 0.085],
	4: [72.0, 0.65, 0.105], 5: [84.0, 0.70, 0.130],
}


static func rank(path: Ledger.Path, level: int) -> Dictionary:
	if path not in Ledger.Path.values() or level < 1 or level > Ledger.MAX_RANK:
		return {}
	var row := [STOCK_ANCHOR, STOCK_DELAY, STOCK_SPREAD]
	if level >= 2 and path == Ledger.Path.A:
		row = A[level]
	elif level >= 2 and path == Ledger.Path.B:
		row = B[level]
	return {"anchor": row[0], "delay": row[1], "spread": row[2],
		"count": 3, "speed": MISSILE_SPEED, "payload": PAYLOAD, "charge": 1}
