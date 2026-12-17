extends Node2D
## Non-targetable training demonstrator, deliberately visible source for the
## actual timed shot. No health, collision or reward authority.
const WorldProjector := preload("res://combat/world_projector.gd")
var fixture := WorldProjector.new(&"practice/coach", Vector2.ZERO, WorldProjector.Kind.TRAINING)
const SHIELD_RADIUS := 31.0
var blocked_at := Vector2.ZERO
var blocked_until := -1.0
var reduced_flash := false
var age := 0.0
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
	fixture.muzzle = origin
	fixture.draw(self, false, Color("ffd08e") if charging else Color("7294ad"))
	var center := origin - Vector2(0, 15)
	draw_arc(center, SHIELD_RADIUS, 0.0, TAU, 44, cyan, 2.0, true)
	if age < blocked_until:
		draw_circle(blocked_at, 4.0 if reduced_flash else 7.0, cyan)
	if charging:
		draw_line(origin,origin+Vector2(0,62),Color("ffcf88"),2.0,true)
