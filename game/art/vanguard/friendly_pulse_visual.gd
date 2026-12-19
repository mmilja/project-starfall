extends RefCounted
## Pure draw model. Rank is captured at launch, not read from the current
## player or from damage, so a pickup never restyles shots already aloft.
## No visual dimensions feed collision, projectile travel or cadence.
const ROWS := [
	[5, 9, 1.6, 0, 0], [5, 10, 1.8, 0, 0], [6, 10, 1.8, 1, 0],
	[6, 11, 1.9, 1, 0], [7, 11, 2.0, 1, 1], [7, 12, 2.0, 2, 1],
	[8, 12, 2.1, 2, 1], [8, 13, 2.1, 2, 2], [8, 14, 2.2, 3, 2],
	[9, 14, 2.2, 3, 3], [9, 15, 2.3, 1, 3], [10, 15, 2.3, 2, 3],
	[10, 16, 2.4, 3, 3], [10, 17, 2.4, 2, 4], [11, 17, 2.5, 3, 4],
	[11, 18, 2.5, 1, 4], [11, 19, 2.6, 2, 4], [12, 19, 2.6, 3, 4],
	[12, 20, 2.7, 2, 5], [12, 21, 2.7, 3, 5], [13, 21, 2.8, 1, 5],
	[13, 22, 2.8, 2, 5], [13, 23, 2.9, 3, 5], [14, 23, 2.9, 2, 6],
	[14, 24, 3.0, 3, 6], [14, 25, 3.0, 1, 6], [15, 25, 3.1, 2, 6],
	[15, 26, 3.1, 3, 6], [15, 27, 3.2, 2, 7], [16, 28, 3.2, 3, 7],
]

static func row(rank: int) -> Array:
	return ROWS[clampi(rank,1,30)-1]

static func draw_shot(canvas: CanvasItem, at: Vector2, heading: Vector2, rank: int, reduced: bool, high: bool) -> void:
	var shape := row(rank)
	var rail := Color.WHITE if high else Color("8ee3ec")
	var core := Color("f1ffff")
	var direction := heading.normalized()
	var normal := direction.orthogonal()
	var body: float = shape[0]
	var tail: float = shape[1]
	var width: float = shape[2]
	var tip := at
	if reduced:
		canvas.draw_line(tip - direction * body, tip, core, maxf(1.7, width - .4), true)
		return
	var tint := Color(rail, .24 if high else .34)
	canvas.draw_line(tip - direction * tail, tip - direction * (body * .40), tint, 1.4, true)
	var neck := tip-direction*body*.31
	var base := tip-direction*body
	var half := width*.5
	var shard := PackedVector2Array([tip,neck+normal*half,base+normal*half*.54,
		base-direction*1.25,base-normal*half*.54,neck-normal*half])
	canvas.draw_colored_polygon(shard,rail)
	canvas.draw_line(tip - direction * (body * .51), tip, core, 1.1, true)
	var notch: int = shape[3]
	for i in notch:
		var step := 2.4 + i * 2.2
		var point := tip - direction * step
		var taper := 1.1 + float(shape[4]) * .22
		canvas.draw_line(point - normal * taper, point + normal * taper, rail, .75, true)
	var jacket: int = shape[4]
	if jacket > 0:
		var space := 1.25 + float(jacket)*.24
		var length := minf(body, 3.0 + jacket)
		for side in [-1, 1]:
			var edge: Vector2 = normal * side * space
			canvas.draw_line(tip - direction * length + edge, tip - direction * 1.7 + edge*.6, Color(rail,.68), .8, true)
