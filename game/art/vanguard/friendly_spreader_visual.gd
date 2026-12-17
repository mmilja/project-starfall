extends RefCounted
## One cosmetic petal per actual emitted shot, including fork children.
## The tip is centered on the true live contact line. No row feeds combat.
const ROWS := [
	[5, 1.8, 8, 0], [5, 1.9, 9, 0], [6, 1.9, 9, 1],
	[6, 2.0, 10, 1], [6, 2.1, 11, 2], [7, 2.1, 11, 1],
	[7, 2.2, 12, 2], [7, 2.3, 12, 1], [8, 2.3, 13, 2],
	[8, 2.4, 14, 3], [8, 2.5, 14, 1], [9, 2.5, 15, 2],
	[9, 2.6, 15, 3], [9, 2.7, 16, 2], [10, 2.7, 16, 3],
	[10, 2.8, 17, 1], [10, 2.9, 17, 2], [11, 2.9, 18, 3],
	[11, 3.0, 19, 2], [11, 3.1, 19, 3], [12, 3.1, 20, 1],
	[12, 3.2, 20, 2], [12, 3.3, 21, 3], [13, 3.3, 21, 2],
	[13, 3.4, 22, 3], [13, 3.5, 23, 1], [14, 3.5, 23, 2],
	[14, 3.6, 24, 3], [14, 3.7, 25, 2], [15, 3.8, 26, 3],
]

static func row(rank: int) -> Array:
	return ROWS[clampi(rank,1,30)-1]

static func draw_shot(canvas: CanvasItem, tip: Vector2, heading: Vector2, rank: int, reduced: bool, high: bool) -> void:
	var shape := row(rank)
	var f := heading.normalized()
	var n := f.orthogonal()
	var length: float = shape[0]
	var width: float = shape[1]
	var tail: float = shape[2]
	var ribs: int = shape[3]
	var core := Color.WHITE if high else Color("defff3")
	var light := Color.WHITE if high else Color("68ddca")
	var shoulder := tip - f * (length * .57)
	var back := tip - f * length
	var left := shoulder - n * width
	var right := shoulder + n * width
	var petal := PackedVector2Array([tip,left,back,right,tip])
	if reduced:
		canvas.draw_polyline(petal,core,1.15,true)
		return
	canvas.draw_line(back,tip-f*tail,Color(light,.27),1.2,true)
	canvas.draw_colored_polygon(petal.slice(0,4),Color(light,.3))
	canvas.draw_polyline(petal,light,1.1,true)
	canvas.draw_line(tip,tip-f*(length*.42),core,1.45,true)
	for j in ribs:
		var at := shoulder - f * j * 1.45
		var span := width * (0.66 - j * .12)
		canvas.draw_polyline(PackedVector2Array([at-n*span,at+f*1.35,at+n*span]),Color(core,.58),.75,true)
