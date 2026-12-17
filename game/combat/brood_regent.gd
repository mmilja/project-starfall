extends "res://combat/terminal_encounter.gd"

const HiveFittings := preload("res://rc/hive_fittings.gd")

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
var _intact_organ_core_window:=INF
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


func configure_core_campaign_organ_window(source:Dictionary)->void:
	if outcome==Outcome.FIGHTING and source.get("ok",false) and source.get("route","")=="the_hive" and source.get("mode") in [&"normal", &"bullet"]:
		_intact_organ_core_window=2.0
		if hp==[18,4,5]:hp[0]=36


func exposed(part: int) -> bool:
	return hp[part] > 0 and (part != Part.CORE or (beat == Beat.OPEN and (hp[Part.ORGAN] == 0 or elapsed < _intact_organ_core_window)))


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
				emit_sourced_bolt(target_center(Part.ASSEMBLY), Vector2.DOWN, &"assembly")
			elif beat == Beat.FIRE_SECOND:
				emit_sourced_bolt(target_center(Part.ORGAN), Vector2.DOWN, &"organ")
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
	if rc2_redesign:
		var high: bool = threat_visual().get("High contrast",false)
		HiveFittings.draw_mount(self,core,target_radius(Part.CORE),&"core",hp[Part.CORE]>0,exposed(Part.CORE),Color.WHITE if high else CYAN)
		HiveFittings.draw_mount(self,outer,target_radius(Part.ASSEMBLY),&"assembly",hp[Part.ASSEMBLY]>0,exposed(Part.ASSEMBLY),Color.WHITE if high else AMBER)
		HiveFittings.draw_mount(self,organ,target_radius(Part.ORGAN),&"order",hp[Part.ORGAN]>0,exposed(Part.ORGAN),Color.WHITE if high else PINK)
	else:
		draw_texture_rect(preload("res://rc/art/flagships/part_reactor.webp"),Rect2(core-Vector2.ONE*(target_radius(Part.CORE)),Vector2.ONE*2.0*(target_radius(Part.CORE))),false,Color.WHITE if exposed(Part.CORE) else Color("63717d"))
		draw_arc(core, 27, 0, TAU, 36, CYAN, 2, true)
		draw_texture_rect(preload("res://rc/art/flagships/part_vent.webp"),Rect2(outer-Vector2.ONE*(target_radius(Part.ASSEMBLY)),Vector2.ONE*2.0*(target_radius(Part.ASSEMBLY))),false,Color.WHITE if exposed(Part.ASSEMBLY) else Color("646465"))
		draw_texture_rect(preload("res://rc/art/flagships/part_organ.webp"),Rect2(organ-Vector2.ONE*(target_radius(Part.ORGAN)),Vector2.ONE*2.0*(target_radius(Part.ORGAN))),false,Color.WHITE if exposed(Part.ORGAN) else Color("646465"))
	var label := "CORE OPEN" if exposed(Part.CORE) else "CORE SEALED"
	draw_string(ThemeDB.fallback_font, core + Vector2(-65, -55), label, HORIZONTAL_ALIGNMENT_CENTER, 130, 17, CYAN)
	draw_string(ThemeDB.fallback_font, outer + Vector2(-70, -31), "1   ASSEMBLY", HORIZONTAL_ALIGNMENT_CENTER, 140, 16, AMBER)
	draw_string(ThemeDB.fallback_font, organ + Vector2(-70, -31), "2   SIGNAL", HORIZONTAL_ALIGNMENT_CENTER, 140, 16, PINK)
	if hp[Part.ORGAN] > 0 and (beat == Beat.SHOW_SECOND or (beat == Beat.SHOW_FIRST and hp[Part.ASSEMBLY] > 0)):
		var tip := (outer if beat == Beat.SHOW_FIRST else organ) + Vector2.DOWN * 43
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-10, -13), tip + Vector2(10, -13)]), AMBER)


func _draw_rc2_carapace()->void:
	var core:=target_center(Part.CORE)
	draw_texture_rect(preload("res://rc/art/flagships/brood_regent.webp"),Rect2(core+Vector2(-150,-90),Vector2(300,167)),false)
	var assembly:=target_center(Part.ASSEMBLY);var organ:=target_center(Part.ORGAN)
	for pair in [[assembly,AMBER,Part.ASSEMBLY],[organ,PINK,Part.ORGAN]]:
		var at:Vector2=pair[0];var color:Color=pair[1] if hp[pair[2]]>0 else Color("4c4149")
		draw_polyline(PackedVector2Array([core+Vector2(0,-25),core.lerp(at,.6)+Vector2(0,-28),at]),Color(color,.55),5,true)
		draw_arc(at,25,0,TAU,32,color,3,true)
	if hp[Part.ORGAN]>0 and beat in [Beat.SHOW_FIRST,Beat.SHOW_SECOND]:
		var source:=assembly if beat==Beat.SHOW_FIRST else organ
		if beat==Beat.SHOW_SECOND or hp[Part.ASSEMBLY]>0:
			draw_line(source,source+Vector2.DOWN*64,AMBER,3,true)
