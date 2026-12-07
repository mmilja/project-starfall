extends "res://combat/terminal_encounter.gd"

enum Part { CORE, ASSEMBLY, ORGAN }
enum Beat { SHOW_FIRST, SHOW_SECOND, FIRE_FIRST, FIRE_SECOND, OPEN }
const DURATIONS := [0.85, 0.85, 0.45, 0.45, 2.5]
const CENTERS := [Vector2(360, 350), Vector2(258, 375), Vector2(462, 375)]
const RADII := [24.0, 19.0, 16.0]
const AMBER := Color("ffcf81")
const CYAN := Color("8ce9eb")
const PINK := Color("ff9ad7")
var beat := Beat.SHOW_FIRST
var elapsed := 0.0


func _init() -> void:
	hp = [18, 4, 5]


func target_center(part: int) -> Vector2:
	return CENTERS[part]


func target_radius(part: int) -> float:
	return RADII[part]


func exposed(part: int) -> bool:
	return hp[part] > 0 and (part != Part.CORE or beat == Beat.OPEN)


func salvage_names() -> Dictionary:
	return {Part.ORGAN: "Relay Pod"}


func salvage_ids() -> Dictionary:
	return {Part.ORGAN: &"relay_pod"}


func part_name(_part: int) -> String:
	return "Signal organ"


func advance_pattern(delta: float) -> void:
	elapsed += delta
	while elapsed >= DURATIONS[beat]:
		elapsed -= DURATIONS[beat]
		beat = (beat + 1) % DURATIONS.size()
		if hp[Part.ORGAN] > 0:
			if beat == Beat.FIRE_FIRST and hp[Part.ASSEMBLY] > 0:
				bolt_launched.emit(target_center(Part.ASSEMBLY), Vector2.DOWN)
			elif beat == Beat.FIRE_SECOND:
				bolt_launched.emit(target_center(Part.ORGAN), Vector2.DOWN)
	queue_redraw()


func _draw() -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(227, 347), Vector2(295, 330),
			Vector2(360, 304), Vector2(425, 330), Vector2(493, 347), Vector2(475, 397),
			Vector2(404, 364), Vector2(360, 390), Vector2(316, 364), Vector2(245, 397)]), Color("58415d"))
	var core := target_center(Part.CORE)
	var outer := target_center(Part.ASSEMBLY)
	var organ := target_center(Part.ORGAN)
	draw_circle(core, target_radius(Part.CORE), CYAN if exposed(Part.CORE) else Color("34404b"))
	draw_arc(core, 27, 0, TAU, 36, CYAN, 2, true)
	draw_rect(Rect2(outer - Vector2(16, 16), Vector2(32, 32)), AMBER if exposed(Part.ASSEMBLY) else Color.DIM_GRAY)
	draw_colored_polygon(PackedVector2Array([organ + Vector2.UP * 18, organ + Vector2.RIGHT * 18,
			organ + Vector2.DOWN * 18, organ + Vector2.LEFT * 18]), PINK if exposed(Part.ORGAN) else Color.DIM_GRAY)
	var label := "CORE OPEN" if beat == Beat.OPEN else "CORE SEALED"
	draw_string(ThemeDB.fallback_font, core + Vector2(-65, -55), label, HORIZONTAL_ALIGNMENT_CENTER, 130, 17, CYAN)
	draw_string(ThemeDB.fallback_font, outer + Vector2(-70, -31), "1   ASSEMBLY", HORIZONTAL_ALIGNMENT_CENTER, 140, 16, AMBER)
	draw_string(ThemeDB.fallback_font, organ + Vector2(-70, -31), "2   SIGNAL", HORIZONTAL_ALIGNMENT_CENTER, 140, 16, PINK)
	if hp[Part.ORGAN] > 0 and (beat == Beat.SHOW_SECOND or (beat == Beat.SHOW_FIRST and hp[Part.ASSEMBLY] > 0)):
		var tip := (outer if beat == Beat.SHOW_FIRST else organ) + Vector2.DOWN * 43
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-10, -13), tip + Vector2(10, -13)]), AMBER)
