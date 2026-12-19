extends RefCounted
## Pure decoration for existing world installations. The encounter owns
## source identity, position and energy; no art state can issue an attack.

enum Kind { RAIL, CURVE, DEBRIS_HATCH, TRAINING, ARMADA_BATTERY }
const DARK := Color("#121f2b")
const STEEL := Color("#37495a")
const BLUE := Color("#456983")
const IVORY := Color("#b3b4a9")
const HIGHLIGHT := Color("#ded7c7")
const HEAT := Color("#a16f4c")
const GLASS := Color("#38465d")

var id: StringName
var muzzle: Vector2
var kind: Kind

func _init(source_id: StringName, anchor: Vector2, visual_kind: Kind) -> void:
	id = source_id
	muzzle = anchor
	kind = visual_kind

func draw(canvas: CanvasItem, high: bool = false, energy: Color = Color.TRANSPARENT) -> void:
	var size := Vector2(72, 48)
	var uv := Vector2(.5, .85)
	var shell := IVORY
	var stripe := BLUE
	var ceiling := false
	match kind:
		Kind.CURVE:
			size = Vector2(64, 48)
			uv = Vector2(.5, .5)
		Kind.ARMADA_BATTERY:
			size *= .5
		Kind.DEBRIS_HATCH, Kind.RAIL:
			shell = Color("#807762")
			stripe = HEAT
			if muzzle.y <= 0.0:
				ceiling = true
				size = Vector2(72, 28)
				uv = Vector2(.5, 0)
	if high:
		shell = HIGHLIGHT
		stripe = STEEL
	var origin := muzzle - size * uv
	var center := origin + size * .5
	var skin := PackedVector2Array([Vector2(.05,.29),Vector2(.20,.05),Vector2(.80,.05),Vector2(.95,.29),Vector2(.93,.73),Vector2(.77,.94),Vector2(.23,.94),Vector2(.07,.73)])
	if ceiling:
		skin = PackedVector2Array([Vector2(.08,.02),Vector2(.92,.02),Vector2(.85,.55),Vector2(.67,.88),Vector2(.33,.88),Vector2(.15,.55)])
	elif kind == Kind.CURVE:
		skin = PackedVector2Array([Vector2(.19,.12),Vector2(.39,.03),Vector2(.67,.08),Vector2(.88,.24),Vector2(.94,.56),Vector2(.80,.83),Vector2(.57,.95),Vector2(.30,.87),Vector2(.11,.68),Vector2(.07,.38)])
	elif kind == Kind.TRAINING:
		skin = PackedVector2Array([Vector2(.15,.27),Vector2(.34,.08),Vector2(.66,.08),Vector2(.85,.27),Vector2(.87,.64),Vector2(.63,.91),Vector2(.37,.91),Vector2(.13,.64)])
	elif kind == Kind.ARMADA_BATTERY:
		skin = PackedVector2Array([Vector2(.15,.06),Vector2(.85,.06),Vector2(.97,.41),Vector2(.80,.91),Vector2(.20,.91),Vector2(.03,.41)])
	_plate(canvas,origin,size,skin,DARK,HIGHLIGHT if high else STEEL)
	for side in [-1.0,1.0]:
		var shoulder := PackedVector2Array([Vector2(.5+side*.12,.16),Vector2(.5+side*.29,.12),Vector2(.5+side*.39,.31),Vector2(.5+side*.37,.68),Vector2(.5+side*.22,.80),Vector2(.5+side*.14,.65)])
		_plate(canvas,origin,size,shoulder,shell,STEEL)
		var upper := origin+Vector2(.5+side*.27,.21)*size
		var lower := origin+Vector2(.5+side*.34,.40)*size
		canvas.draw_line(upper,lower,HIGHLIGHT if high else shell.lightened(.18),1.2,true)
		var inset := origin+Vector2(.5+side*.34,.48)*size
		canvas.draw_line(inset,inset+Vector2(-side*.08,.14)*size,stripe,maxf(1.0,size.y*.071),true)
		canvas.draw_circle(origin+Vector2(.5+side*.28,.69)*size,maxf(1.0,size.y*.032),DARK,true,-1,true)
	var mark := Color.WHITE if high else energy
	var active := energy.a > 0.0
	match kind:
		Kind.CURVE:
			_optic(canvas,muzzle,size.y,active,mark)
		Kind.DEBRIS_HATCH:
			_hatch(canvas,center,muzzle,size,ceiling,active,mark)
		Kind.TRAINING:
			_barrel(canvas,center,muzzle,size,active,mark,true)
		_:
			_barrel(canvas,center,muzzle,size,active,mark,false)

static func _plate(canvas: CanvasItem, origin: Vector2, size: Vector2, outline: PackedVector2Array, fill: Color, rim: Color) -> void:
	for i in outline.size():
		outline[i] = origin+outline[i]*size
	canvas.draw_colored_polygon(outline,fill)
	outline.append(outline[0])
	canvas.draw_polyline(outline,rim,1.25,true)

static func _barrel(canvas: CanvasItem, center: Vector2, mouth: Vector2, size: Vector2, active: bool, mark: Color, coils: bool) -> void:
	var width := size.x*(.16 if coils else .21)
	var shaft := Rect2(Vector2(center.x-width*.5,minf(center.y,mouth.y)),Vector2(width,absf(center.y-mouth.y)))
	canvas.draw_rect(shaft,STEEL)
	for side in [-1.0,1.0]:
		canvas.draw_line(center+Vector2(side*width*.42,0),mouth+Vector2(side*width*.42,0),IVORY,2,true)
	for percent in [.15,.40,.65]:
		var band := center.lerp(mouth,float(percent))
		canvas.draw_line(band-Vector2(width*.5,0),band+Vector2(width*.5,0),DARK,2.4,true)
		if coils:
			canvas.draw_line(band-Vector2(width*.37,0),band+Vector2(width*.37,0),BLUE,1.1,true)
	canvas.draw_circle(mouth,maxf(4.0,width*.37),STEEL,true,-1,true)
	canvas.draw_circle(mouth,3.8,mark if active else DARK,true,-1,true)

static func _optic(canvas: CanvasItem, center: Vector2, height: float, active: bool, mark: Color) -> void:
	var radius := height*.32
	canvas.draw_circle(center,radius,STEEL,true,-1,true)
	canvas.draw_arc(center,radius*.92,0,TAU,32,IVORY,2,true)
	canvas.draw_circle(center,radius*.73,DARK,true,-1,true)
	canvas.draw_circle(center,radius*.59,GLASS,true,-1,true)
	canvas.draw_arc(center,radius*.53,PI,TAU,18,BLUE,1.5,true)
	if active:
		canvas.draw_circle(center,4.0,mark,true,-1,true)

static func _hatch(canvas: CanvasItem, center: Vector2, mouth: Vector2, size: Vector2, ceiling: bool, active: bool, mark: Color) -> void:
	var length := size.y*.32
	var seat := Rect2(center-Vector2(size.x*.18,length*.5),Vector2(size.x*.36,length))
	canvas.draw_rect(seat,DARK)
	canvas.draw_rect(seat,STEEL,false,2)
	var outlet := center.lerp(mouth,.64)
	for side in [-1.0,1.0]:
		var hinge := seat.get_center()+Vector2(side*seat.size.x*.37,length*(.40 if ceiling else -.4))
		var tail := outlet+Vector2(side*seat.size.x*(.4 if active else .08),0)
		canvas.draw_line(hinge,tail,IVORY,4,true)
	canvas.draw_circle(mouth,4.0,mark if active else DARK,true,-1,true)
