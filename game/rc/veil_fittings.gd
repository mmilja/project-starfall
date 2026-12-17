extends RefCounted
## Compact faceted apertures for the actual Crimson hull, never decoys.
static func draw_mount(canvas: Node2D, at: Vector2, radius: float, core: bool, alive: bool, open: bool, ink: Color) -> void:
	var r := radius
	var shell := PackedVector2Array([at+Vector2(0,-.8)*r,at+Vector2(.58,-.54)*r,at+Vector2(.81,-.02)*r,at+Vector2(.43,.64)*r,at+Vector2(0,.8)*r,at+Vector2(-.43,.64)*r,at+Vector2(-.81,-.02)*r,at+Vector2(-.58,-.54)*r])
	canvas.draw_colored_polygon(shell,Color("483a53") if alive else Color("26252d"))
	shell.append(shell[0])
	canvas.draw_polyline(shell,Color("a689a7") if alive else Color("544b58"),2,true)
	if not alive:
		canvas.draw_polyline(PackedVector2Array([at+Vector2(-.42,-.22)*r,at+Vector2(.16,-.16)*r,at+Vector2(-.03,.15)*r,at+Vector2(.45,.32)*r]),Color("77707a"),2,true)
		return
	var dark := Color("201d2d")
	var facet := PackedVector2Array([at+Vector2(0,-.57)*r,at+Vector2(.35,-.06)*r,at+Vector2(0,.54)*r,at+Vector2(-.35,-.06)*r])
	canvas.draw_colored_polygon(facet,dark)
	for side in [-1.0,1.0]:
		canvas.draw_line(at+Vector2(side*.54,-.22)*r,at+Vector2(side*.38,.24)*r,Color("7e6689"),2,true)
	if open and core:
		canvas.draw_line(at+Vector2(0,-.35)*r,at+Vector2(0,.34)*r,ink,4,true)
	elif open:
		canvas.draw_line(at+Vector2(-.20,.12)*r,at+Vector2(.20,.12)*r,ink,3,true)
