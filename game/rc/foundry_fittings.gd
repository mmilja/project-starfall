extends RefCounted
## Industrial mounting plates over existing live Foundry targets.
static func draw_mount(canvas: Node2D, at: Vector2, radius: float, role: StringName, alive: bool, open: bool, high: bool) -> void:
	var frame := Color("926e50") if alive else Color("4a4741")
	var case_ink := Color("463e35") if alive else Color("292b2d")
	var energy := Color.WHITE if high else Color("ffba7d")
	var profile := PackedVector2Array([Vector2(-.82,-.68),Vector2(.82,-.68),Vector2(.96,-.24),Vector2(.86,.64),Vector2(.44,.82),Vector2(-.44,.82),Vector2(-.86,.64),Vector2(-.96,-.24)])
	for i in profile.size(): profile[i]=at+profile[i]*radius
	canvas.draw_colored_polygon(profile,case_ink)
	profile.append(profile[0])
	canvas.draw_polyline(profile,frame,2.0,true)
	for side in [-1.0,1.0]:
		canvas.draw_circle(at+Vector2(side*.69,-.32)*radius,2.0,frame)
		canvas.draw_circle(at+Vector2(side*.69,.42)*radius,2.0,frame)
	if not alive:
		canvas.draw_polyline(PackedVector2Array([at+Vector2(-.52,-.30)*radius,at+Vector2(.05,.06)*radius,at+Vector2(-.08,.22)*radius,at+Vector2(.52,.46)*radius]),frame,2.0,true)
		return
	match role:
		&"vent":
			for i in range(-2,3):
				var center := at+Vector2(0,float(i)*.22)*radius
				canvas.draw_line(center-Vector2(.49*radius,0),center+Vector2(.49*radius,0),energy if open else frame,2.6,true)
		&"rail":
			for side in [-1.0,1.0]:
				canvas.draw_line(at+Vector2(side*.21,-.5)*radius,at+Vector2(side*.21,.44)*radius,frame,4.0,true)
			canvas.draw_line(at+Vector2(0,-.31)*radius,at+Vector2(0,.54)*radius,energy if open else Color("aa8061"),2.6,true)
		_:
			for i in range(-2,3):
				var center := at+Vector2(float(i)*.20,0)*radius
				canvas.draw_line(center+Vector2(0,-.36)*radius,center+Vector2(0,.46)*radius,energy if open else frame,2.4,true)
