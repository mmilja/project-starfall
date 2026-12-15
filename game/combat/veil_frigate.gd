extends "res://combat/terminal_encounter.gd"

enum Part { CORE, EMITTER }
enum Phase { COVERED, MARKED, OPEN }
const BEACONS := [Vector2(242, 300), Vector2(478, 300)]
const CENTER := Vector2(360, 325)
const MARK := Color("#ffe677")
const CORE := Color("#88eaff")
const EMITTER := Color("#ff9ad7")

var phase := Phase.COVERED
var exit_index := 0
var elapsed := 0.0
var duration := 1.5


func _init() -> void:
	hp = [24, 6]


func target_center(part: int) -> Vector2:
	var progress := clampf(elapsed / duration, 0, 1)
	var core: Vector2 = BEACONS[exit_index].lerp(CENTER, progress)
	if rc2_redesign:
		# The hidden transit, marked reveal and vulnerable exit share a
		# continuous physical pose; no reset to the beacon when OPEN begins.
		match phase:
			Phase.COVERED:core=CENTER.lerp(BEACONS[exit_index],progress)
			Phase.MARKED:core=BEACONS[exit_index]
			Phase.OPEN:pass
	return core if part == Part.CORE else core + Vector2(56, -12)


func target_radius(part: int) -> float:
	return 20.0 if part == Part.CORE else 15.0


func exposed(part: int) -> bool:
	return phase == Phase.OPEN and hp[part] > 0


func salvage_names() -> Dictionary:
	return {Part.EMITTER: "Flare Cannon"}


func salvage_ids() -> Dictionary:
	return {Part.EMITTER: &"flare_cannon"}


func part_name(_part: int) -> String:
	return "Veil emitter"


func advance_pattern(delta: float) -> void:
	elapsed += delta
	while elapsed >= duration:
		elapsed -= duration
		match phase:
			Phase.COVERED:
				phase = Phase.MARKED
				duration = 1.0
			Phase.MARKED:
				phase = Phase.OPEN
				duration = 2.3 if hp[Part.EMITTER] > 0 else 3.5
			Phase.OPEN:
				bolt_launched.emit(CENTER, Vector2.DOWN) # Actual open pass ends at CENTER before hidden transit.
				exit_index = 1 - exit_index
				phase = Phase.COVERED
				duration = 1.5 if hp[Part.EMITTER] > 0 else 0.65
	queue_redraw()


func _draw() -> void:
	for index in BEACONS.size():
		var beacon: Vector2 = BEACONS[index]
		draw_arc(beacon, 24, 0, TAU, 32, MARK, 3, true)
		if phase == Phase.MARKED and index == exit_index:
			var inward := 1 if index == 0 else -1
			var arrow := PackedVector2Array([beacon + Vector2(-9 * inward, -12),
					beacon + Vector2(13 * inward, 0), beacon + Vector2(-9 * inward, 12)])
			draw_colored_polygon(arrow, MARK)
			draw_string(ThemeDB.fallback_font, beacon + Vector2(-46, -32), "ACTIVE EXIT", HORIZONTAL_ALIGNMENT_CENTER, 92, 16, MARK)
	if rc2_redesign:
		_draw_rc2_frigate()
		return
	if phase != Phase.OPEN:
		return
	var core := target_center(Part.CORE)
	draw_colored_polygon(PackedVector2Array([core + Vector2(-76, -21), core + Vector2(0, -33),
			core + Vector2(80, -20), core + Vector2(63, 8), core + Vector2(0, 27)]), Color("#67436d"))
	draw_circle(core, target_radius(Part.CORE), CORE)
	var emitter := target_center(Part.EMITTER)
	var radius := target_radius(Part.EMITTER)
	draw_colored_polygon(PackedVector2Array([emitter + Vector2.UP * radius, emitter + Vector2.RIGHT * radius,
			emitter + Vector2.DOWN * radius, emitter + Vector2.LEFT * radius]), EMITTER if hp[Part.EMITTER] > 0 else Color.DIM_GRAY)
	draw_string(ThemeDB.fallback_font, core + Vector2(-35, 49), "CORE", HORIZONTAL_ALIGNMENT_CENTER, 70, 15, CORE)
	draw_string(ThemeDB.fallback_font, emitter + Vector2(-38, -28), "EMITTER", HORIZONTAL_ALIGNMENT_CENTER, 76, 15, EMITTER)


func _draw_rc2_frigate()->void:
	var core:=target_center(Part.CORE)
	# Covered remains non-targetable and visually subdued. Marked is
	# a readable physical reveal at the actual selected beacon, not a decoy.
	var visible:=phase!=Phase.COVERED
	var hull:=PackedVector2Array([core+Vector2(-104,-18),core+Vector2(-65,-42),core+Vector2(-26,-55),core+Vector2(0,-29),core+Vector2(26,-55),core+Vector2(65,-42),core+Vector2(104,-18),core+Vector2(62,-5),core+Vector2(36,26),core+Vector2(0,39),core+Vector2(-36,26),core+Vector2(-62,-5)])
	var border:=hull.duplicate();border.append(hull[0])
	if not visible:
		draw_polyline(border,Color("75558b60"),2,true)
		return
	draw_colored_polygon(hull,Color("392f53"))
	draw_polyline(border,MARK if phase==Phase.MARKED else Color("b18cdd"),3,true)
	for side in [-1,1]:
		var wing:=PackedVector2Array([core+Vector2(side*90,-18),core+Vector2(side*60,-35),core+Vector2(side*21,-20),core+Vector2(side*33,15)])
		draw_colored_polygon(wing,Color("785287"))
		draw_line(core+Vector2(side*78,-17),core+Vector2(side*38,-5),Color("d2a7f0"),3,true)
		draw_line(core+Vector2(side*20,24),core+Vector2(side*11,45),Color("91d8eb"),4,true)
	var target_color:=CORE if phase==Phase.OPEN else Color("7184a1")
	draw_circle(core,target_radius(Part.CORE),Color("202438"))
	draw_arc(core,target_radius(Part.CORE),0,TAU,32,target_color,4,true)
	var emitter:=target_center(Part.EMITTER);var r:=target_radius(Part.EMITTER)
	var shapes:=PackedVector2Array([emitter+Vector2(-r,0),emitter+Vector2(-r*.4,-r),emitter+Vector2(r*.5,-r),emitter+Vector2(r,0),emitter+Vector2(r*.5,r),emitter+Vector2(-r*.4,r)])
	draw_colored_polygon(shapes,EMITTER if hp[Part.EMITTER]>0 else Color.DIM_GRAY)
	draw_line(emitter,core+Vector2(24,-14),Color("d6a2d9"),3,true)
	if phase==Phase.OPEN:
		draw_string(ThemeDB.fallback_font,core+Vector2(-46,65),"CORE OPEN",HORIZONTAL_ALIGNMENT_CENTER,92,15,CORE)
		draw_string(ThemeDB.fallback_font,emitter+Vector2(-42,-33),"EMITTER",HORIZONTAL_ALIGNMENT_CENTER,84,15,EMITTER)
	else:draw_string(ThemeDB.fallback_font,core+Vector2(-60,65),"REVEALING",HORIZONTAL_ALIGNMENT_CENTER,120,15,MARK)
