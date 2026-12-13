class_name EscortRelease
extends Resource

@export var id: StringName
@export var owner_id: StringName
@export var escort_id: StringName
@export var warning_at := 1.0
@export var release_at := 2.0


func draw(canvas: CanvasItem, owner: Vector2, entry: Vector2, committed: bool, visual: Dictionary, show_connector := true) -> void:
	var ink := Color.WHITE if visual.get("High contrast", false) else Color("83e1df")
	var line_width := 4.0 if visual.get("Warning outlines", false) else 2.0
	if show_connector:
		canvas.draw_dashed_line(owner, entry, ink, line_width, 10.0)
	var diamond := PackedVector2Array([entry + Vector2.UP * 14, entry + Vector2.RIGHT * 14, entry + Vector2.DOWN * 14, entry + Vector2.LEFT * 14, entry + Vector2.UP * 14])
	if committed:
		canvas.draw_colored_polygon(diamond.slice(0,4), ink)
	else:
		canvas.draw_polyline(diamond, ink, line_width, true)
