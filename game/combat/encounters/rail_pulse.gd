extends Resource

## A nonempty ID designates a controller-owned attack.
@export var attack_id: StringName

@export var left := 0.0
@export var right := 0.0
@export var warning_at := 0.0
@export var warning_seconds := 0.0
@export var active_seconds := 0.0
@export var escape_x := 0.0
## Alternate debris passage presentation, same lane and timing.
@export var debris_passage := false


func active_at() -> float:
	return warning_at + warning_seconds


func ends_at() -> float:
	return active_at() + active_seconds


func draw(canvas: CanvasItem, height: float, active: bool, visual: Dictionary = {}) -> void:
	var lane := Rect2(left, 0.0, right - left, height)
	if debris_passage:
		_draw_debris(canvas, lane, active, visual)
		return
	var high_contrast: bool = visual.get("High contrast", false)
	var outline: float = 6.0 if visual.get("Warning outlines", false) else 4.0
	var ink := Color.WHITE if high_contrast else Color("ffe399")
	var fill := Color("855132") if active else Color("3c3530")
	if high_contrast:
		fill = Color("7a2424") if active else Color("171717")
	canvas.draw_rect(lane, fill)
	canvas.draw_rect(lane.grow(-outline * 0.5), ink, false, outline)
	for y in range(-16, ceili(height), 32):
		canvas.draw_line(Vector2(left, y + 16), Vector2(right, y), ink, 5.0 if active else 2.0)
	if active:
		canvas.draw_line(Vector2(lane.get_center().x, 0), Vector2(lane.get_center().x, height), Color.WHITE, 8.0)
	canvas.draw_texture_rect(preload("res://art/dead_colony/emitter.svg"), Rect2(lane.get_center().x - 32, 0, 64, 28), false)


func _draw_debris(canvas: CanvasItem, lane: Rect2, active: bool, visual: Dictionary) -> void:
	var ink := Color.WHITE if visual.get("High contrast", false) else Color("f5c27e")
	var outline := 6.0 if visual.get("Warning outlines", false) else 4.0
	canvas.draw_rect(lane, Color("75442e") if active else Color("293139"))
	canvas.draw_rect(lane.grow(-outline * 0.5), ink, false, outline)
	# Chunk silhouettes are confined to the actual dangerous column.
	for y in range(90, int(lane.end.y) - 25, 82):
		var x := lerpf(lane.position.x + 25, lane.end.x - 25, fposmod(float(y) * .013, 1.0))
		var at := Vector2(x, y)
		var chunk := PackedVector2Array([at + Vector2(-14,-8), at + Vector2(4,-17), at + Vector2(15,-3), at + Vector2(9,13), at + Vector2(-10,11), at + Vector2(-14,-8)])
		if active:
			canvas.draw_colored_polygon(chunk.slice(0,5), ink)
		else:
			canvas.draw_polyline(chunk, ink, 2.0, true)
	var gap := Vector2(escape_x, lane.end.y - 135)
	canvas.draw_polyline(PackedVector2Array([gap + Vector2(-18,-12), gap, gap + Vector2(18,-12)]), ink, outline, true)
	canvas.draw_string(ThemeDB.fallback_font, gap + Vector2(-55, -22), "SAFE GAP", HORIZONTAL_ALIGNMENT_CENTER, 110, 18, ink)
