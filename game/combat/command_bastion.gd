extends "res://combat/terminal_encounter.gd"

enum Cycle { AMBUSH, LINK, CURVE }
const NAMES := ["Ambush", "Linked fire", "Gravity curve"]
const CENTERS := [Vector2(360, 338), Vector2(260, 300), Vector2(452, 298), Vector2(322, 278)]
const LEAD := 1.4
const SECOND := 1.95
const OPEN := 3.1
const PERIOD := 5.5
var cycle := Cycle.AMBUSH
var elapsed := 0.0
var _completed_cycles := 0
var _first_window_end := INF
var _first_flank_comparison := false
var curve := SortieCurve.new(false)
const RC2_SHIFT:=100.0
const RC2_SPEED:=180.0
var rc2_offset:=0.0
var rc2_destination:=-RC2_SHIFT


func _init() -> void:
	hp = [24, 3, 3, 3]


func target_center(part: int) -> Vector2:
	if rc2_redesign:return CENTERS[part]+Vector2(rc2_offset,0.0)
	if part == 0 and _first_flank_comparison and _completed_cycles == 0 and exposed(0):
		return CENTERS[0] + Vector2(-60, 0)
	return CENTERS[part]


func target_radius(part: int) -> float:
	return 24.0 if part == 0 else 18.0


func exposed(part: int) -> bool:
	return hp[part] > 0 and (part != 0 or (elapsed >= OPEN and (_completed_cycles > 0 or elapsed < _first_window_end)))


## One isolated C11 comparison; nothing calls this in an ordinary run.
## Attack schedules and subsequent windows are deliberately unchanged.
func compare_short_first_opening(until: float) -> void:
	if run.uses_core_rules() and _completed_cycles == 0 and elapsed < LEAD:
		_first_window_end = clampf(until, OPEN, PERIOD)


## N01 fixture-only comparison; no change to the opening duration or attacks.
## A sealed preview has no target contact. Later windows use the stock center.
func compare_first_flank_opening() -> void:
	if run.uses_core_rules() and _completed_cycles == 0 and elapsed < LEAD and is_inf(_first_window_end):
		_first_flank_comparison = true


func _rc2_curve_source()->void:
	var reverse:=_completed_cycles%2==1
	curve=SortieCurve.new(reverse)
	var source:=target_center(3)
	curve.origin=Vector2(720.0-source.x if reverse else source.x,source.y)
	curve.emitter_id=&"bastion_gravity_mount"
	curve.visual_source_owner=curve.emitter_id

func advance_pattern(delta: float) -> void:
	# Relocate the actual fitted hull after both existing committing
	# boundaries, before exposing the next flank. Live projectiles stay
	# immutable and warning/attack clocks retain the historical duration.
	if rc2_redesign and elapsed>=SECOND and elapsed<OPEN:
		rc2_offset=move_toward(rc2_offset,rc2_destination,RC2_SPEED*minf(delta,OPEN-elapsed))
	var before := elapsed
	elapsed += delta
	if hp[cycle + 1] > 0:
		if before < LEAD and elapsed >= LEAD:
			match cycle:
				Cycle.AMBUSH:
					bolt_launched.emit(ambush_exit(), Vector2.DOWN)
				Cycle.LINK:
					bolt_launched.emit(target_center(2), Vector2.DOWN)
				Cycle.CURVE:
					if rc2_redesign:curve.launched_at=run.elapsed_time
					curve_launched.emit(curve)
		if cycle == Cycle.LINK and before < SECOND and elapsed >= SECOND:
			bolt_launched.emit(target_center(2) + Vector2.RIGHT * 58, Vector2.DOWN)
	if elapsed >= PERIOD:
		elapsed -= PERIOD
		_completed_cycles += 1
		cycle = (cycle + 1) % NAMES.size()
		if rc2_redesign:
			rc2_destination=-rc2_destination
			if cycle==Cycle.CURVE:_rc2_curve_source()
	queue_redraw()


func ambush_exit() -> Vector2:
	return Vector2(300, 485)


func _draw() -> void:
	var core := target_center(0)
	if rc2_redesign:_draw_rc2_flagship()
	else:
		draw_colored_polygon(PackedVector2Array([Vector2(195, 201), Vector2(350, 267),
			Vector2(515, 234), Vector2(512, 316), Vector2(408, 309), Vector2(360, 377),
			Vector2(310, 314), Vector2(233, 328)]), Color("#475870"))
	for part in range(1, 4):
		var at := target_center(part)
		var tint := Color("#ffd18a") if part == cycle + 1 else Color("#9bb7ca")
		draw_circle(at, target_radius(part), tint if hp[part] > 0 else Color("#273241"))
		draw_string(ThemeDB.fallback_font, at + Vector2(-65, -24), NAMES[part - 1], HORIZONTAL_ALIGNMENT_CENTER, 130, 16)
	if _first_flank_comparison and _completed_cycles == 0:
		var flank := CENTERS[0] + Vector2(-60, 0)
		draw_line(CENTERS[0], flank, Color("#9bb7ca"), 6.0)
		draw_circle(flank, target_radius(0), Color("#475870"), true)
		draw_arc(flank, target_radius(0), 0.0, TAU, 40, Color("#ffd18a"), 2.0)
		if not exposed(0):
			draw_string(ThemeDB.fallback_font, flank + Vector2(-60, 43), "NEXT CORE", HORIZONTAL_ALIGNMENT_CENTER, 120, 15)
	draw_circle(core, target_radius(0), Color("#a1ffe1") if exposed(0) else Color("#273241"))
	var label := "CORE OPEN" if exposed(0) else "%s · core sealed" % NAMES[cycle]
	draw_string(ThemeDB.fallback_font, core + Vector2(-95, 66), label, HORIZONTAL_ALIGNMENT_CENTER, 190, 17)
	if hp[cycle + 1] == 0:
		return
	if cycle == Cycle.AMBUSH and elapsed < LEAD + 0.4:
		var exit := ambush_exit()
		AmbushEvent.draw_exit(self, exit.y, true, field_rect)
		var reveal := smoothstep(0.25, LEAD, elapsed)
		var scout := Vector2(field_rect.position.x, exit.y).lerp(exit, reveal)
		draw_texture_rect(preload("res://art/enemies/wraith.png"), Rect2(scout - Vector2(22, 22), Vector2(44, 44)), false)
	if cycle == Cycle.CURVE and elapsed < LEAD:
		draw_line(target_center(3), curve.position_at(0), Color("#ffe3a0"), 3)
		curve.draw_warning(self, threat_visual() if core_threat_sources else {})
	elif cycle != Cycle.CURVE:
		for index in (2 if cycle == Cycle.LINK else 1):
			if elapsed >= (LEAD if index == 0 else SECOND):
				continue
			var origin := ambush_exit() if cycle == Cycle.AMBUSH else target_center(2) + Vector2.RIGHT * 58 * index
			draw_line(origin, Vector2(origin.x, 870), Color("#edbd85"), 2)
			draw_string(ThemeDB.fallback_font, Vector2(origin.x + 8, 765), str(index + 1) if cycle == Cycle.LINK else "EXIT")


func _draw_rc2_flagship()->void:
	var o:=Vector2(rc2_offset,0.0)
	var hull:=PackedVector2Array([o+Vector2(360,174),o+Vector2(420,215),o+Vector2(493,185),o+Vector2(515,244),o+Vector2(498,326),o+Vector2(424,345),o+Vector2(360,400),o+Vector2(296,345),o+Vector2(222,326),o+Vector2(205,244),o+Vector2(227,185),o+Vector2(300,215)])
	draw_colored_polygon(hull,Color("26384f"))
	var edge:=hull.duplicate();edge.append(hull[0]);draw_polyline(edge,Color("a7c3d6"),4,true)
	for side in [-1,1]:
		var yoke:=PackedVector2Array([o+Vector2(360+side*25,235),o+Vector2(360+side*132,215),o+Vector2(360+side*140,278),o+Vector2(360+side*80,323)])
		draw_colored_polygon(yoke,Color("536980"))
		draw_line(yoke[0],yoke[1],Color("c9d5db"),3,true)
		draw_line(o+Vector2(360+side*91,311),o+Vector2(360+side*94,351),Color("8cf0dc"),5,true)
	for p in range(1,4):
		var at:=target_center(p)
		draw_line(at,target_center(0),Color("8aa3bd"),5,true)
		draw_arc(at,target_radius(p)+7,0,TAU,32,Color("f7c78c") if cycle+1==p and hp[p]>0 else Color("697e91"),3,true)
	var link:=target_center(2)+Vector2.RIGHT*58
	draw_rect(Rect2(link-Vector2(8,12),Vector2(16,24)),Color("aabcce") if hp[2]>0 else Color("28323b"))
	draw_line(target_center(2),link,Color("b8ceda"),4,true)
	draw_arc(target_center(0),target_radius(0)+9,0,TAU,40,Color("a1ffe1") if exposed(0) else Color("8291ad"),4,true)
