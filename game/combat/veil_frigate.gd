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
				bolt_launched.emit(CENTER, Vector2.DOWN)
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
