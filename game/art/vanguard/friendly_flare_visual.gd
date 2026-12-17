extends RefCounted
## Pale-gold parent casing and two separately drawn mint child sparks.
## The fork is the real split event; the draw code never creates children.
const ROWS := [
	[5,2.1,8,0], [5,2.2,9,0], [6,2.2,9,1], [6,2.3,10,1], [6,2.4,11,2],
	[7,2.4,11,1], [7,2.5,12,2], [7,2.6,12,1], [8,2.6,13,2], [8,2.7,14,3],
	[8,2.8,14,1], [9,2.8,15,2], [9,2.9,15,3], [9,3.0,16,2], [10,3.0,16,3],
	[10,3.1,17,1], [10,3.2,17,2], [11,3.2,18,3], [11,3.3,19,2], [11,3.4,19,3],
	[12,3.4,20,1], [12,3.5,20,2], [12,3.6,21,3], [13,3.6,21,2], [13,3.7,22,3],
	[13,3.8,23,1], [14,3.8,23,2], [14,3.9,24,3], [14,4.0,25,2], [15,4.0,26,3],
]

static func row(rank: int) -> Array:
	return ROWS[clampi(rank,1,30)-1]

static func draw_shot(canvas: CanvasItem, tip: Vector2, heading: Vector2, rank: int, state: int, reduced: bool, high: bool) -> void:
	var shape := row(rank)
	var f := heading.normalized()
	var n := f.orthogonal()
	var length: float = float(shape[0]) * (.64 if state == 2 else 1.0)
	var width: float = float(shape[1]) * (.6 if state != 1 else 1.0)
	var tail: float = float(shape[2]) * (.7 if state == 2 else 1.0)
	var ribs: int = shape[3]
	var core := Color.WHITE if high else Color("fffbed")
	var trim := Color.WHITE if high else (Color("a7efd8") if state == 2 else Color("efe6b0"))
	var side := tip-f*(length*.53)
	var end := tip-f*length
	var shell := PackedVector2Array([tip,side-n*width,end,side+n*width,tip])
	if reduced:
		canvas.draw_polyline(shell,core,1.05,true)
		return
	canvas.draw_line(end,tip-f*tail,Color(trim,.29),1.2,true)
	canvas.draw_colored_polygon(shell.slice(0,4),Color(trim,.33))
	canvas.draw_polyline(shell,trim,1.05,true)
	canvas.draw_line(end,tip,core,1.18,true)
	if state == 1:
		for j in ribs:
			var point := side-f*j*1.25
			var span := width*(.74-j*.14)
			canvas.draw_polyline(PackedVector2Array([point-n*span,point+f*1.25,point+n*span]),Color(core,.62),.75,true)
	elif state == 2:
		canvas.draw_line(side-n*width*.55,side+n*width*.55,trim,.8,true)
