class_name AmbushEvent
extends Resource

enum Side { LEFT, RIGHT }

@export var spawn_id: StringName
@export var side: Side
# Seconds after the referenced spawn. Its marker appears at spawn time.
@export var reveal_start := 1.0
@export var reveal_end := 2.0
@export var first_attack := 3.0


static func draw_exit(canvas: Node2D, y: float, left: bool, field := Rect2(0, 0, 720, 960)) -> void:
	var edge := Vector2(field.position.x + 6 if left else field.end.x - 6, y)
	var tip := edge + Vector2(30 if left else -30, 0)
	canvas.draw_polyline(PackedVector2Array([edge + Vector2.UP * 12, tip, edge + Vector2.DOWN * 12]), Color("ffcf81"), 5.0, true)
