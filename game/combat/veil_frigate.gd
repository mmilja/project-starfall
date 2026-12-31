extends "res://combat/terminal_encounter.gd"

@onready var _ceramic_hull := load("res://rc/art/flagships/veil_frigate.webp") as Texture2D

const VeilFittings := preload("res://rc/veil_fittings.gd")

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
var _intact_core_exposure := INF
var core_open_after_emitter:=3.5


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


func configure_core_campaign_shutter(source:Dictionary)->void:
	if outcome==Outcome.FIGHTING and source.get("ok",false) and source.get("route","")=="crimson_nebula" and source.get("mode") in [&"normal",&"bullet"]:
		_intact_core_exposure=1.2


func exposed(part: int) -> bool:
	return phase == Phase.OPEN and hp[part] > 0 and (part!=Part.CORE or hp[Part.EMITTER]==0 or elapsed<_intact_core_exposure)


func salvage_names() -> Dictionary:
	return {Part.EMITTER: "Flare Cannon"}


func salvage_ids() -> Dictionary:
	return {Part.EMITTER: &"flare_cannon"}


func part_name(_part: int) -> String:
	return "Veil emitter"


func advance_pattern(delta: float) -> void:
	var before:=elapsed
	elapsed += delta
	# Additional complete actual hull shot during the existing visible
	# open pass, at its moving physical center, not a new hazard phase.
	if firing_rate_multiplier==2 and phase==Phase.OPEN and before<duration*.5 and elapsed>=duration*.5:
		emit_sourced_bolt(target_center(Part.CORE),Vector2.DOWN,&"hull")
	while elapsed >= duration:
		elapsed -= duration
		match phase:
			Phase.COVERED:
				phase = Phase.MARKED
				duration = 1.0
			Phase.MARKED:
				phase = Phase.OPEN
				duration = 2.3 if hp[Part.EMITTER] > 0 else core_open_after_emitter
			Phase.OPEN:
				emit_sourced_bolt(CENTER, Vector2.DOWN, &"hull") # Actual open pass ends at CENTER before hidden transit.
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
	if phase==Phase.COVERED:
		draw_texture_rect(_ceramic_hull,Rect2(core+Vector2(-104,-55),Vector2(208,94)),false,Color(0.7,0.65,0.87,0.26))
		return
	draw_texture_rect(_ceramic_hull,Rect2(core+Vector2(-104,-55),Vector2(208,94)),false)
	var target_color:=CORE if exposed(Part.CORE) else Color("7184a1")
	var visual := threat_visual()
	var fitting_ink := Color.WHITE if visual.get("High contrast",false) else CORE
	VeilFittings.draw_mount(self,core,target_radius(Part.CORE),true,hp[Part.CORE]>0,exposed(Part.CORE),fitting_ink)
	draw_arc(core,target_radius(Part.CORE),0,TAU,32,target_color,4,true)
	var emitter:=target_center(Part.EMITTER);var r:=target_radius(Part.EMITTER)
	VeilFittings.draw_mount(self,emitter,r,false,hp[Part.EMITTER]>0,exposed(Part.EMITTER),Color.WHITE if visual.get("High contrast",false) else EMITTER)
	if phase==Phase.OPEN:
		draw_string(ThemeDB.fallback_font,core+Vector2(-46,65),"CORE OPEN" if exposed(Part.CORE) else "CORE SEALED",HORIZONTAL_ALIGNMENT_CENTER,92,15,target_color)
	else:draw_string(ThemeDB.fallback_font,core+Vector2(-60,65),"REVEALING",HORIZONTAL_ALIGNMENT_CENTER,120,15,MARK)
