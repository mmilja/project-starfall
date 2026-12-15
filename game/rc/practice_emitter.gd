extends Node2D
## Non-targetable training demonstrator, deliberately visible source for the
## actual opt-in shot. No health, collision or reward authority.
var active := false
var charging := false
var origin := Vector2.ZERO
var lane_markers := false
var marker_y := 894.0

func update_visual() -> void:
	queue_redraw()

func _draw() -> void:
	var cyan := Color("9be7e2")
	if lane_markers:
		for x in [155.0,565.0]:
			var p := Vector2(x,marker_y)
			draw_line(p+Vector2(-12,0),p+Vector2(12,0),cyan,3.0,true)
			draw_line(p+Vector2(0,-8),p+Vector2(0,8),cyan,2.0,true)
	if not active: return
	var shape := PackedVector2Array([origin+Vector2(-28,-10),origin+Vector2(-15,-24),origin+Vector2(15,-24),origin+Vector2(28,-10),origin+Vector2(14,15),origin+Vector2(-14,15)])
	draw_colored_polygon(shape,Color("1b425b"))
	for i in shape.size(): draw_line(shape[i],shape[(i+1)%shape.size()],cyan,2.0,true)
	draw_arc(origin,36.0,0.0,TAU,32,cyan,2.0,true)
	draw_circle(origin+Vector2(0,16),6.0,Color("ffd08e") if charging else Color("7294ad"),true,-1.0,true)
	if charging:
		draw_line(origin+Vector2(0,38),origin+Vector2(0,100),Color("ffcf88"),2.0,true)
	draw_string(ThemeDB.fallback_font,origin+Vector2(-70,-45),"TRAINING EMITTER",HORIZONTAL_ALIGNMENT_CENTER,140,14,cyan)
