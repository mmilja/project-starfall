extends RefCounted
## Purely visual dock gear. The caller owns positions and live state.
const BED := Color("#172a3a")
const SHADOW := Color("#10202d")
const STEEL := Color("#617986")
const LIGHT := Color("#c4cbc6")
const SEAM := Color("#344f62")

static func draw_mount(canvas: Node2D, at: Vector2, radius: float, role: StringName, alive: bool, active: bool, signal_ink: Color) -> void:
	var r := radius
	var ink := signal_ink if active and alive else Color("#7299a9")
	match role:
		&"core":
			canvas.draw_circle(at,r*.96,BED)
			canvas.draw_arc(at,r*.87,0,TAU,32,STEEL,2.4,true)
			if not alive:
				_wreck(canvas,at,r)
				return
			for i in 4:
				var trans := Vector2.from_angle(PI*.5*i)
				canvas.draw_line(at+trans*r*.67,at+trans*r*.96,LIGHT,4,true)
			if active:
				canvas.draw_circle(at,r*.53,Color("#295d60"))
				canvas.draw_arc(at,r*.43,0,TAU,28,ink,2.5,true)
				canvas.draw_circle(at,r*.21,ink)
			else:
				for side in [-1.0,1.0]:
					var flap := PackedVector2Array([at+Vector2(.065*side,-.58)*r,at+Vector2(.55*side,-.31)*r,at+Vector2(.55*side,.36)*r,at+Vector2(.065*side,.58)*r])
					canvas.draw_colored_polygon(flap,SEAM)
					canvas.draw_polyline(flap,STEEL,1.5,true)
		&"curve":
			canvas.draw_circle(at,r*.83,SHADOW)
			canvas.draw_arc(at,r*.82,0,TAU,28,STEEL,2,true)
			if not alive:
				_wreck(canvas,at,r)
				return
			for side in [-1.0,1.0]:
				canvas.draw_line(at+Vector2(.48*side,-.63)*r,at+Vector2(.60*side,.49)*r,LIGHT,3,true)
			canvas.draw_arc(at,r*.49,PI*.13,PI*1.63,24,ink,4,true)
			canvas.draw_circle(at,r*.19,ink)
		&"relay":
			var block := Rect2(at-Vector2(.83,.63)*r,Vector2(1.66,1.26)*r)
			canvas.draw_rect(block,SHADOW)
			canvas.draw_rect(block,STEEL,false,2)
			if not alive:
				_wreck(canvas,at,r)
				return
			for i in [-1.0,0.0,1.0]:
				var pin := at+Vector2(i*.42,-.50)*r
				var mouth := at+Vector2(i*.42,.55)*r
				canvas.draw_line(pin,mouth,LIGHT,4.7,true)
				canvas.draw_line(mouth-Vector2(0,4),mouth,ink,3.8,true)
		_:
			canvas.draw_rect(Rect2(at-Vector2(.79,.71)*r,Vector2(1.58,1.42)*r),BED)
			for side in [-1.0,1.0]:
				canvas.draw_line(at+Vector2(side*.69,-.74)*r,at+Vector2(side*.68,.69)*r,STEEL,3,true)
			if not alive:
				_wreck(canvas,at,r)
				return
			for side in [-1.0,1.0]:
				var hinge := at+Vector2(side*.65,-.61)*r
				var point := at+Vector2(side*(.49 if active else .16),.52)*r
				canvas.draw_line(hinge,point,LIGHT,5,true)
				canvas.draw_line(point-Vector2(0,3),point,ink,2,true)

static func _wreck(canvas: Node2D, at: Vector2, r: float) -> void:
	canvas.draw_polyline(PackedVector2Array([at+Vector2(-.47,-.15)*r,at+Vector2(-.1,-.28)*r,at+Vector2(.07,.22)*r,at+Vector2(.5,.32)*r]),Color("#404b52"),2,true)
