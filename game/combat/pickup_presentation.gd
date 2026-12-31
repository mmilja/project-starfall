extends RefCounted
## Ceramic Patrol recovery hardware. The pickup kind changes the case shape,
## not just its accent. These coordinates are artwork, not collection bounds.
const State:=preload("res://combat/run_state.gd")
const RECESS:=Color("152330")
const EDGE:=Color("6f8998")
const PLATE:=Color("c9c6b6")
const HIGHLIGHT:=Color("e5dcc6")

static func _points(at:Vector2,local:PackedVector2Array)->PackedVector2Array:
	var world := PackedVector2Array()
	for point in local:
		world.append(at+point)
	return world

static func _case(canvas:Node2D,at:Vector2,profile:PackedVector2Array,high:bool)->void:
	var shell := _points(at,profile)
	canvas.draw_colored_polygon(shell,RECESS)
	shell.append(shell[0])
	canvas.draw_polyline(shell,Color.WHITE if high else EDGE,2.0 if high else 1.3,true)

static func _plate(canvas:Node2D,at:Vector2,profile:PackedVector2Array)->void:
	canvas.draw_colored_polygon(_points(at,profile),PLATE)

const DROP_ART_PATH := "res://rc/art/pickups/ceramic_drops.svg"
const CELL_PIXELS := 96
const DRAW_FRAME := 32.0
const OUTLINES := [
	[Vector2(0,-13),Vector2(5,-9),Vector2(5,-6),Vector2(7,-4),Vector2(7,8),Vector2(4,12),Vector2(-4,12),Vector2(-7,8),Vector2(-7,-4),Vector2(-5,-6),Vector2(-5,-9)],
	[Vector2(-12,-9),Vector2(-7,-8.8),Vector2(0,-11),Vector2(7,-8.8),Vector2(12,-9),Vector2(11,0),Vector2(8,5.5),Vector2(4,9.1),Vector2(0,12),Vector2(-4,9.1),Vector2(-8,5.5),Vector2(-11,0)],
	[Vector2(-13,-5),Vector2(-9,-8),Vector2(-4,-8),Vector2(0,-6),Vector2(4,-8),Vector2(9,-8),Vector2(13,-5),Vector2(13,5),Vector2(9,8),Vector2(4,8),Vector2(0,6),Vector2(-4,8),Vector2(-9,8),Vector2(-13,5)],
	[Vector2(-4,-10),Vector2(4,-10),Vector2(10,-4),Vector2(10,4),Vector2(4,10),Vector2(-4,10),Vector2(-10,4),Vector2(-10,-4)],
]
static var _drop_art: Texture2D

static func drop_atlas() -> Texture2D:
	if _drop_art == null: _drop_art = load(DROP_ART_PATH) as Texture2D
	return _drop_art

static func sprite_source(kind: int) -> Rect2i:
	match kind:
		State.Pickup.WEAPON: return Rect2i(0,0,CELL_PIXELS,CELL_PIXELS)
		State.Pickup.SHIELD: return Rect2i(CELL_PIXELS,0,CELL_PIXELS,CELL_PIXELS)
		State.Pickup.MISSILE: return Rect2i(CELL_PIXELS*2,0,CELL_PIXELS,CELL_PIXELS)
		State.Pickup.SCORE: return Rect2i(CELL_PIXELS*3,0,CELL_PIXELS,CELL_PIXELS)
	return Rect2i()

static func icon(canvas:Node2D,at:Vector2,kind:int,_color:Color,high:=false)->void:
	var region := sprite_source(kind)
	if not region.has_area(): return
	var sheet := drop_atlas()
	var profile := PackedVector2Array(OUTLINES[kind])
	if sheet == null:
		_case(canvas,at,profile,high)
		return
	var frame := Rect2(at-Vector2.ONE*DRAW_FRAME*.5,Vector2.ONE*DRAW_FRAME)
	canvas.draw_texture_rect_region(sheet,frame,Rect2(region))
	if high:
		var outline := _points(at,profile)
		outline.append(outline[0])
		canvas.draw_polyline(outline,Color.WHITE,1.8,true)

static func birth(canvas: Node2D, at: Vector2, age: float, ink: Color, reduced: bool) -> void:
	var progress := clampf(age/.7,0.0,1.0)
	var radius := 17.0 if reduced else 14.0+7.0*progress
	var dim := Color(ink,.85 if reduced else (.8 if ink==Color.WHITE else .65)-.4*progress)
	for side in [-1.0,1.0]:
		canvas.draw_line(at+Vector2(side*radius,-4),at+Vector2(side*radius,4),dim,1.5,true)
		canvas.draw_line(at+Vector2(side*radius,4),at+Vector2(side*(radius-4),8),dim,1.5,true)

const Modules := preload("res://profile/module_catalog.gd")
const GEAR_ART_PATH := "res://rc/art/pickups/gear_payload_symbols.svg"
const GEAR_CELL_PIXELS := 48
const GEAR_SLOTS := ["primary","secondary","utility"]
const GEAR_COLORS := [Color("#a3e9b5"),Color("#f6d489"),Color("#9fdcfd")]
const UNCLASSIFIED_GEAR := Color("#eadac0")
static var _gear_art: Texture2D

# Current display names never replace authored source/collection identities.
static func recovery_caption(id:StringName,authored:String,current:bool)->String:
	if current:
		var upgrade:=Modules.rig_upgrade_label(String(id))
		if not upgrade.is_empty():return upgrade
	return authored

static func gear_atlas() -> Texture2D:
	if _gear_art == null: _gear_art=load(GEAR_ART_PATH) as Texture2D
	return _gear_art

static func gear_slot(id: StringName) -> int:
	for slot in GEAR_SLOTS.size():
		if Modules.SLOT_MODULES[GEAR_SLOTS[slot]].has(String(id)): return slot
	return -1

static func gear_ink(id: StringName, high: bool) -> Color:
	if high: return Color.WHITE
	var slot := gear_slot(id)
	return GEAR_COLORS[slot] if slot>=0 else UNCLASSIFIED_GEAR

static func gear_symbol_source(id: StringName) -> Rect2i:
	var slot := gear_slot(id)
	if slot<0: return Rect2i()
	var item: int=Modules.SLOT_MODULES[GEAR_SLOTS[slot]].find(String(id))
	return Rect2i(item*GEAR_CELL_PIXELS,slot*GEAR_CELL_PIXELS,GEAR_CELL_PIXELS,GEAR_CELL_PIXELS)

static func capsule(canvas:Node2D,at:Vector2,ink:Color,phase:float,reduced:bool,id: StringName = &"")->void:
	var high:=ink==Color.WHITE
	_case(canvas,at,PackedVector2Array([Vector2(-7,-13),Vector2(7,-13),Vector2(12,-9),Vector2(14,-3),Vector2(14,3),Vector2(12,9),Vector2(7,13),Vector2(-7,13),Vector2(-12,9),Vector2(-14,3),Vector2(-14,-3),Vector2(-12,-9)]),high)
	for side in [-1.0,1.0]:
		var y:float=side*8.0
		_plate(canvas,at,PackedVector2Array([Vector2(-7,y+side*2),Vector2(7,y+side*2),Vector2(10,y-side*2),Vector2(8,y-side*4),Vector2(-8,y-side*4),Vector2(-10,y-side*2)]))
		canvas.draw_line(at+Vector2(-6,y),at+Vector2(6,y),HIGHLIGHT,1.3,true)
	var region := gear_symbol_source(id)
	var sheet := gear_atlas() if region.has_area() else null
	if sheet == null:
		canvas.draw_rect(Rect2(at-Vector2(5,3),Vector2(10,6)),ink,false,1.5)
	else:
		# The white source glyph is tinted in combat; High Contrast keeps
		# the same distinctive silhouette and the name in white.
		canvas.draw_texture_rect_region(sheet,Rect2(at-Vector2(8,8),Vector2(16,16)),Rect2(region),ink)
	var radius:=18.0 if reduced else 18.0+2.0*sin(phase*3)
	var dim:=ink if high or reduced else Color(ink,.62)
	canvas.draw_arc(at,radius,.25,2.9,18,dim,1.5,true)
	canvas.draw_arc(at,radius,3.35,6.0,18,dim,1.5,true)
