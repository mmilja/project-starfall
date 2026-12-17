extends RefCounted
## Dense narrow capacitor shot. Outer casing is decorative; the bright
## head stays on the actual path and retains a single-shot silhouette.
const ROWS := [
	[6,1.8,9,0], [6,1.9,10,0], [7,1.9,10,1], [7,2.0,11,1], [8,2.0,11,2],
	[8,2.1,12,1], [8,2.2,12,2], [9,2.2,13,1], [9,2.3,13,2], [10,2.3,14,3],
	[10,2.4,14,1], [10,2.5,15,2], [11,2.5,15,3], [11,2.6,16,2], [12,2.6,16,3],
	[12,2.7,17,1], [12,2.8,17,2], [13,2.8,18,3], [13,2.9,18,2], [14,2.9,19,3],
	[14,3.0,19,1], [14,3.1,20,2], [15,3.1,20,3], [15,3.2,21,2], [16,3.2,21,3],
	[16,3.3,22,1], [16,3.4,22,2], [17,3.4,23,3], [17,3.5,23,2], [18,3.5,24,3],
]

static func row(rank: int) -> Array:
	return ROWS[clampi(rank,1,30)-1]

static func draw_shot(canvas: CanvasItem, at: Vector2, heading: Vector2, rank: int, reduced: bool, high: bool) -> void:
	var shape := row(rank)
	var f := heading.normalized()
	var n := f.orthogonal()
	var length: float = shape[0]
	var width: float = shape[1]
	var tail: float = shape[2]
	var braces: int = shape[3]
	var core := Color.WHITE if high else Color("eff6ff")
	var rail := Color.WHITE if high else Color("a3c6ff")
	var back := at - f * length
	var head := at - f * 2.2
	var casing := PackedVector2Array([at,head-n*width,back-n*width*.73,back+n*width*.73,head+n*width,at])
	if reduced:
		canvas.draw_polyline(casing,core,1.0,true)
		canvas.draw_line(at,at-f*(length*.5),core,1.7,true)
		return
	canvas.draw_line(back,at-f*tail,Color(rail,.32),1.1,true)
	canvas.draw_colored_polygon(casing.slice(0,5),Color(rail,.26))
	canvas.draw_polyline(casing,rail,1.1,true)
	canvas.draw_line(at,at-f*(length*.74),core,2.0,true)
	for j in braces:
		var brace := back + f * (2.0 + j * 2.2)
		var bar := n * width * .73
		canvas.draw_line(brace-bar,brace+bar,Color(rail,.66),.75,true)
