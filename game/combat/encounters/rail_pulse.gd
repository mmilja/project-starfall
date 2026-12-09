extends Resource

## A nonempty ID designates a controller-owned attack.
@export var attack_id: StringName

@export var left := 0.0
@export var right := 0.0
@export var warning_at := 0.0
@export var warning_seconds := 0.0
@export var active_seconds := 0.0
@export var escape_x := 0.0


func active_at() -> float:
	return warning_at + warning_seconds


func ends_at() -> float:
	return active_at() + active_seconds


func draw(canvas: Node2D, height: float, active: bool) -> void:
	var lane := Rect2(left, 0.0, right - left, height)
	var ink := Color("ffe399")
	canvas.draw_rect(lane, Color("855132") if active else Color("3c3530"))
	canvas.draw_rect(lane.grow(-2.0), ink, false, 4.0)
	for y in range(-16, ceili(height), 32):
		canvas.draw_line(Vector2(left, y + 16), Vector2(right, y), ink, 5.0 if active else 2.0)
	if active:
		canvas.draw_line(Vector2(lane.get_center().x, 0), Vector2(lane.get_center().x, height), Color.WHITE, 8.0)
	canvas.draw_texture_rect(preload("res://art/dead_colony/emitter.svg"), Rect2(lane.get_center().x - 32, 0, 64, 28), false)
