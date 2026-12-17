extends RefCounted
## One slash-shaped bolt on the true outgoing heading. Side shaping
## follows the real vector, while near-straight shots have a centered core.
const ROWS := [
	[5,1.5,8,0], [5,1.6,9,0], [6,1.6,9,1], [6,1.7,10,1], [6,1.8,11,2],
	[7,1.8,11,1], [7,1.9,12,2], [7,2.0,12,1], [8,2.0,13,2], [8,2.1,14,3],
	[8,2.2,14,1], [9,2.2,15,2], [9,2.3,15,3], [9,2.4,16,2], [10,2.4,16,3],
	[10,2.5,17,1], [10,2.6,17,2], [11,2.6,18,3], [11,2.7,19,2], [11,2.8,19,3],
	[12,2.8,20,1], [12,2.9,20,2], [12,3.0,21,3], [13,3.0,21,2], [13,3.1,22,3],
	[13,3.2,23,1], [14,3.2,23,2], [14,3.3,24,3], [14,3.4,25,2], [15,3.4,26,3],
]

static func row(rank: int) -> Array:
	return ROWS[clampi(rank,1,30)-1]

static func side_for(heading: Vector2) -> float:
	return 0.0 if absf(heading.x)<.06 else signf(heading.x)

static func draw_shot(canvas: CanvasItem, tip: Vector2, heading: Vector2, rank: int, reduced: bool, high: bool) -> void:
	var shape := row(rank)
	var f := heading.normalized()
	var n := f.orthogonal()
	var lane := side_for(f)
	var length: float = shape[0]
	var width: float = shape[1]
	var tail: float = shape[2]
	var cuts: int = shape[3]
	var core := Color.WHITE if high else Color("f0fbff")
	var rail := Color.WHITE if high else Color("a3dcf9")
	var middle := tip - f * (length * .5)
	var base := tip - f * length
	var left := middle - n * width * (1.0 - lane*.34)
	var right := middle + n * width * (1.0 + lane*.34)
	var shell := PackedVector2Array([tip,left,base,right,tip])
	if reduced:
		canvas.draw_polyline(shell,core,1.05,true)
		return
	canvas.draw_line(base,tip-f*tail,Color(rail,.25),1.1,true)
	canvas.draw_colored_polygon(shell.slice(0,4),Color(rail,.23))
	canvas.draw_polyline(shell,rail,1.05,true)
	canvas.draw_line(tip,tip-f*(length*.65),core,1.3,true)
	for j in cuts:
		var at := middle-f*j*1.25
		canvas.draw_line(at-n*width*.55,at+n*width*.55-f*.7*lane,Color(core,.62),.65,true)
