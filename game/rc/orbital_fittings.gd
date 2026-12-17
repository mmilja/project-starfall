extends RefCounted
## Pure draw-on-hull fittings; caller supplies actual centers and exposure.
## The emitter mouth is a graphic anchor only, not a projectile source.

static func draw_mount(canvas: Node2D, at: Vector2, radius: float, role: StringName, alive: bool, open: bool, cue: Color) -> void:
	var r := radius
	var rim := PackedVector2Array([Vector2(-.76,-.62),Vector2(.76,-.62),Vector2(.99,-.20),Vector2(.82,.61),Vector2(.5,.84),Vector2(-.5,.84),Vector2(-.82,.61),Vector2(-.99,-.20)])
	for i in rim.size(): rim[i]=at+rim[i]*r
	canvas.draw_colored_polygon(rim,Color("263544") if alive else Color("222a32"))
	rim.append(rim[0])
	canvas.draw_polyline(rim,Color("8596a1") if alive else Color("4c535a"),2,true)
	var metal := Color("bdc6c6") if alive else Color("5e6267")
	var inset := Color("132329")
	var glow := cue if open and alive else Color("647783")
	if not alive:
		# Collapsed, dark plate. No lit lens or emitter after destruction.
		canvas.draw_colored_polygon(PackedVector2Array([at+Vector2(-.57,-.49)*r,at+Vector2(.19,-.36)*r,at+Vector2(.64,.36)*r,at+Vector2(.31,.60)*r,at+Vector2(-.52,.40)*r]),inset)
		canvas.draw_polyline(PackedVector2Array([at+Vector2(-.64,.35)*r,at+Vector2(-.09,-.09)*r,at+Vector2(.22,.20)*r,at+Vector2(.60,-.34)*r]),metal,1.8,true)
		return
	match role:
		&"core", &"shield":
			for side in [-1.0,1.0]:
				canvas.draw_line(at+Vector2(side*.54,-.48)*r,at+Vector2(side*.54,.47)*r,metal,3,true)
			var lens := PackedVector2Array([at+Vector2(0,-.55)*r,at+Vector2(.39,-.21)*r,at+Vector2(.31,.38)*r,at+Vector2(0,.60)*r,at+Vector2(-.31,.38)*r,at+Vector2(-.39,-.21)*r])
			canvas.draw_colored_polygon(lens,inset)
			canvas.draw_line(at+Vector2(0,-.32)*r,at+Vector2(0,.37)*r,glow,4,true)
		&"sweep":
			canvas.draw_colored_polygon(PackedVector2Array([at+Vector2(-.50,-.43)*r,at+Vector2(.50,-.43)*r,at+Vector2(.24,.51)*r,at+Vector2(-.24,.51)*r]),metal)
			canvas.draw_line(at+Vector2(0,-.35)*r,at+Vector2(0,.61)*r,glow,4,true)
		_:
			for side in [-1.0,1.0]:
				var base := at+Vector2(side*.29,-.39)*r
				var mouth := at+Vector2(side*.29,.56)*r
				canvas.draw_line(base,mouth,metal,5,true)
				canvas.draw_line(mouth-Vector2(0,4),mouth,glow,3,true)
	if open:
		for side in [-1.0,1.0]:
			canvas.draw_line(at+Vector2(side*.82,-.29)*r,at+Vector2(side*.82,.18)*r,cue,2,true)
