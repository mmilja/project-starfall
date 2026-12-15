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
const RC2_SHIFT:=88.0
const RC2_SPEED:=110.0
var rc2_offset:=0.0
var rc2_destination:=RC2_SHIFT


func _init() -> void:
	hp = [18, 4, 5]


func target_center(part: int) -> Vector2:
	return CENTERS[part]+Vector2(rc2_offset,0.0) if rc2_redesign else CENTERS[part]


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
	if rc2_redesign and beat==Beat.OPEN:
		rc2_offset=move_toward(rc2_offset,rc2_destination,RC2_SPEED*minf(delta,maxf(0.0,DURATIONS[beat]-elapsed)))
	elapsed += delta
	while elapsed >= DURATIONS[beat]:
		elapsed -= DURATIONS[beat]
		beat = (beat + 1) % DURATIONS.size()
		if rc2_redesign and beat==Beat.SHOW_FIRST:rc2_destination=-rc2_destination
		if hp[Part.ORGAN] > 0:
			if beat == Beat.FIRE_FIRST and hp[Part.ASSEMBLY] > 0:
				bolt_launched.emit(target_center(Part.ASSEMBLY), Vector2.DOWN)
			elif beat == Beat.FIRE_SECOND:
				bolt_launched.emit(target_center(Part.ORGAN), Vector2.DOWN)
	queue_redraw()


func _draw() -> void:
	if rc2_redesign:_draw_rc2_carapace()
	else:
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


func _draw_rc2_carapace()->void:
	var core:=target_center(Part.CORE)
	var shell:=PackedVector2Array([core+Vector2(-150,-3),core+Vector2(-108,-56),core+Vector2(-52,-68),core+Vector2(0,-90),core+Vector2(52,-68),core+Vector2(108,-56),core+Vector2(150,-3),core+Vector2(112,62),core+Vector2(43,54),core+Vector2(0,77),core+Vector2(-43,54),core+Vector2(-112,62)])
	draw_colored_polygon(shell,Color("3b304d"))
	var edge:=shell.duplicate();edge.append(shell[0]);draw_polyline(edge,Color("c391c0"),4,true)
	for side in [-1,1]:
		for i in 3:
			var x:=float(side)*(43+i*32)
			var panel:=PackedVector2Array([core+Vector2(x*.55,-65+i*10),core+Vector2(x*1.1,-48+i*12),core+Vector2(x*1.24,23+i*7),core+Vector2(x*.65,43)])
			draw_colored_polygon(panel,Color("654c78") if i%2==0 else Color("534264"))
			draw_line(panel[0],panel[1],Color("bc83b8"),2,true)
	var assembly:=target_center(Part.ASSEMBLY);var organ:=target_center(Part.ORGAN)
	for pair in [[assembly,AMBER],[organ,PINK]]:
		var at:Vector2=pair[0];var color:Color=pair[1]
		draw_polyline(PackedVector2Array([core+Vector2(0,-25),core.lerp(at,.6)+Vector2(0,-28),at]),Color(color,.55),5,true)
		draw_arc(at,25,0,TAU,32,color,3,true)
	if hp[Part.ORGAN]>0 and beat in [Beat.SHOW_FIRST,Beat.SHOW_SECOND]:
		var source:=assembly if beat==Beat.SHOW_FIRST else organ
		if beat==Beat.SHOW_SECOND or hp[Part.ASSEMBLY]>0:
			draw_line(source,source+Vector2.DOWN*64,AMBER,3,true)
