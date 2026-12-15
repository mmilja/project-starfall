extends "res://combat/terminal_encounter.gd"

const LEAD := 1.25
const OPEN_AT := LEAD + SortieCurve.DURATION
const CYCLE := OPEN_AT + 2.0
var cycle := 0
var elapsed := 0.0
var preview := SortieCurve.new(false)


func _init() -> void:
	hp = [24, 5]


func target_center(part: int) -> Vector2:
	return Vector2(360, 355) if part == 0 else Vector2(460, 285)


func target_radius(part: int) -> float:
	return 24.0 if part == 0 else 20.0


func exposed(part: int) -> bool:
	return hp[part] > 0 and (part == 1 or elapsed >= OPEN_AT)


func salvage_names() -> Dictionary:
	return {1: "Flux Regulator"}


func salvage_ids() -> Dictionary:
	return {1: &"flux_regulator"}


func advance_pattern(delta: float) -> void:
	var before := elapsed
	elapsed += delta
	if before < LEAD and elapsed >= LEAD and preview != null:
		curve_launched.emit(preview)
		preview = null
	if elapsed >= CYCLE:
		elapsed -= CYCLE
		cycle += 1
		if hp[1] > 0:
			preview = SortieCurve.new(cycle % 2 == 1)
	queue_redraw()


func _draw() -> void:
	if preview != null:
		if core_threat_sources and hp[1] > 0:
			draw_dashed_line(target_center(1), preview.position_at(0), Color.WHITE if threat_visual().get("High contrast", false) else Color("ffe3a0"), 2, 8)
		preview.draw_warning(self, threat_visual() if core_threat_sources else {})
	var core := target_center(0)
	draw_line(core, target_center(1), Color("#716281"), 12)
	draw_circle(core, 31, Color("#39304b"))
	draw_circle(core, target_radius(0), Color("#afffeb") if exposed(0) else Color("#786484"))
	draw_string(ThemeDB.fallback_font, core + Vector2(-40, 48), "Core open" if exposed(0) else "Core sealed")
	draw_texture_rect(preload("res://art/event_horizon/emitter.svg"), Rect2(target_center(1) - Vector2(32, 24), Vector2(64, 48)), false, Color.WHITE if hp[1] > 0 else Color.DIM_GRAY)
