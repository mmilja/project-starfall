extends RefCounted
## Foundry Fleet cosmetic plates and inset parts. The encounter supplies
## exact positions, drawn bounds, HP and exposure; no combat state here.

const ART_ROOT := "res://rc/art/flagships/foundry_fleet/"
static var _hardware_textures: Dictionary = {}

static func draw_hull(canvas: Node2D, key: String, bounds: Rect2) -> void:
	if not _hardware_textures.has(key):
		_hardware_textures[key] = load(ART_ROOT + key + ".svg") as Texture2D
	canvas.draw_texture_rect(_hardware_textures[key], bounds, false)

static func _rect(canvas: Node2D, at: Vector2, radius: float, x: float, y: float, w: float, h: float, ink: Color) -> void:
	canvas.draw_rect(Rect2(at + Vector2(x, y)*radius, Vector2(w, h)*radius), ink)

static func _trace(canvas: Node2D, at: Vector2, radius: float, shape: PackedVector2Array, ink: Color, width: float = 1.4) -> void:
	for i in shape.size(): shape[i] = at + shape[i]*radius
	canvas.draw_polyline(shape, ink, width, true)

static func draw_mount(canvas: Node2D, at: Vector2, radius: float, role: StringName, alive: bool, open: bool, high: bool) -> void:
	var iron := Color("80847a")
	var cut := Color("151d22")
	var recess := Color("252b2a")
	var lip := Color("ae7955")
	var warm := Color.WHITE if high else Color("ffc492")
	var pilot := Color("91664e")
	# Fit hardware into each prepainted recess, no common icon frame.
	match role:
		&"rail":
			_rect(canvas, at, radius, -.47, -.75, .94, 1.5, cut)
			for side in [-1.0, 1.0]:
				var x: float = side*.34
				_rect(canvas, at, radius, x-.09, -.61, .18, 1.22, lip if alive else Color("575048"))
				_rect(canvas, at, radius, x-.06, -.46, .12, .70, iron if alive else recess)
				canvas.draw_circle(at+Vector2(x,.67)*radius,1.35,iron if alive else cut,true,-1,true)
			if alive:
				_rect(canvas, at, radius, -.13, -.54, .26, 1.11, recess)
				_rect(canvas, at, radius, -.06, -.43, .12, .87, warm if open else pilot)
				_trace(canvas, at, radius, PackedVector2Array([Vector2(-.21,.52),Vector2(-.13,.63),Vector2(.13,.63),Vector2(.21,.52)]),warm if open else iron)
			else:
				_trace(canvas, at, radius, PackedVector2Array([Vector2(-.23,-.33),Vector2(.11,-.06),Vector2(-.14,.20),Vector2(.22,.42)]),Color("565048"))
		&"coil":
			canvas.draw_circle(at, radius*.71, cut, true, -1, true)
			canvas.draw_arc(at,radius*.65,.18,TAU-.18,24,iron if alive else Color("55544d"),2.4,true)
			canvas.draw_arc(at,radius*.50,.18,TAU-.18,24,lip if alive else recess,2.4,true)
			if alive:
				for side in [-1.0, 1.0]:
					_rect(canvas,at,radius,side*.44-.07,-.20,.14,.40,iron)
				canvas.draw_circle(at,radius*.30,warm if open else pilot,true,-1,true)
				canvas.draw_circle(at,radius*.12,Color("fff0d6") if open else recess,true,-1,true)
			else:
				_trace(canvas, at, radius, PackedVector2Array([Vector2(-.41,-.27),Vector2(-.09,-.10),Vector2(-.13,.10),Vector2(.38,.37)]),Color("615248"))
		&"vent":
			_rect(canvas,at,radius,-.78,-.56,1.56,1.12,cut)
			for side in [-1.0, 1.0]:
				_rect(canvas,at,radius,-.73,side*.53-.06,1.46,.12,lip if alive else Color("4a4741"))
			if alive and open:
				_rect(canvas,at,radius,-.56,-.39,1.12,.78,Color("a75e3f") if not high else Color("5d5547"))
				for i in range(-2,3):
					_rect(canvas,at,radius,-.54,float(i)*.15-.025,1.08,.055,warm)
				_trace(canvas, at, radius, PackedVector2Array([Vector2(-.79,.43),Vector2(-.79,-.43),Vector2(-.62,-.43)]),warm,2.0)
				_trace(canvas, at, radius, PackedVector2Array([Vector2(.79,.43),Vector2(.79,-.43),Vector2(.62,-.43)]),warm,2.0)
			elif alive:
				for i in range(-2,3):
					_rect(canvas,at,radius,-.54,float(i)*.15-.055,1.08,.10,iron)
					_rect(canvas,at,radius,-.52,float(i)*.15-.055,1.04,.018,Color("b49f86"))
			else:
				_trace(canvas, at, radius, PackedVector2Array([Vector2(-.57,-.3),Vector2(-.12,-.15),Vector2(.10,.21),Vector2(.52,.28)]),Color("5e554a"))
