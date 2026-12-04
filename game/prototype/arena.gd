@tool
extends Node2D

const FlightPath = preload("res://prototype/flight_path.gd")

const FIELD_SIZE := Vector2(720.0, 960.0)
const CENTER_MARKER := FlightPath.CENTER
const LEFT_MARKER := CENTER_MARKER - Vector2(FlightPath.HALF_WIDTH, 0.0)
const RIGHT_MARKER := CENTER_MARKER + Vector2(FlightPath.HALF_WIDTH, 0.0)

const FIELD_COLOR := Color("1b2430")
const BORDER_COLOR := Color("708096")
const GUIDE_COLOR := Color("344255")
const FLANK_COLOR := Color("adbdcc")
const CENTER_COLOR := Color("8ee3ec")


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, FIELD_SIZE), BORDER_COLOR)
	draw_rect(Rect2(Vector2(2.0, 2.0), FIELD_SIZE - Vector2(4.0, 4.0)), FIELD_COLOR)
	draw_line(Vector2(CENTER_MARKER.x, 2.0), Vector2(CENTER_MARKER.x, FIELD_SIZE.y - 2.0), GUIDE_COLOR, 2.0)
	draw_line(LEFT_MARKER, RIGHT_MARKER, GUIDE_COLOR, 2.0)

	draw_marker(LEFT_MARKER, FLANK_COLOR)
	draw_marker(CENTER_MARKER, CENTER_COLOR)
	draw_marker(RIGHT_MARKER, FLANK_COLOR)


func draw_marker(center: Vector2, color: Color) -> void:
	draw_circle(center, 11.0, FIELD_COLOR, true, -1.0, true)
	draw_arc(center, 10.0, 0.0, TAU, 40, color, 2.0, true)
	draw_circle(center, 3.0, color, true, -1.0, true)
