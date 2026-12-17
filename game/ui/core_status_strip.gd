extends Control
## Compact, non-interactive readout. Solid/outline silhouettes carry state
## without requiring a particular color or stealing pointer input.
var tier := 1
var tier_cap := 20
var charges := 0
var charge_cap := 0
var shields := 0
var shield_cap := 0
var high_contrast := false
var ui_scale := 1.0

func configure(rank: int, rank_cap: int, ammo: int, ammo_cap: int, stock: int, stock_cap: int, contrast: bool) -> void:
	tier = rank
	tier_cap = rank_cap
	charges = ammo
	charge_cap = ammo_cap
	shields = stock
	shield_cap = stock_cap
	high_contrast = contrast
	queue_redraw()

func apply_scale(percent: int) -> void:
	ui_scale = percent / 100.0
	custom_minimum_size = Vector2(220, 28) * ui_scale
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE * ui_scale)
	var ink := Color.WHITE if high_contrast else Color("d2eef4")
	var quiet := Color("bdc9d1") if high_contrast else Color("668396")
	var tint := Color.WHITE if high_contrast else Color("9ee8d7")
	var panel := Rect2(0, 0, 218, 26)
	draw_rect(panel, Color("101e2b"))
	draw_rect(panel, quiet, false, 1)
	# Chevrons denote weapon rank; its exact number stays readable at any cap.
	draw_polyline(PackedVector2Array([Vector2(7,15), Vector2(12,10), Vector2(17,15)]), tint, 2, true)
	draw_polyline(PackedVector2Array([Vector2(7,19), Vector2(12,14), Vector2(17,19)]), tint, 2, true)
	draw_string(ThemeDB.fallback_font, Vector2(22,18), "%d/%d" % [tier,tier_cap], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, ink)
	for x in [81.0,147.0]:
		draw_line(Vector2(x,5),Vector2(x,21),quiet,1)
	for index in mini(charge_cap, 4):
		var x := 92.0 + index * 12.0
		_slot(PackedVector2Array([Vector2(x,8),Vector2(x+4,13),Vector2(x,18),Vector2(x-4,13)]), index < charges, ink, quiet)
	if charge_cap > 4:
		draw_string(ThemeDB.fallback_font, Vector2(88,23), "%d/%d" % [charges,charge_cap], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, ink)
	for index in mini(shield_cap, 4):
		var x := 159.0 + index * 13.0
		_slot(PackedVector2Array([Vector2(x-5,8),Vector2(x+5,8),Vector2(x+4,15),Vector2(x,19),Vector2(x-4,15)]), index < shields, tint, quiet)

func _slot(points: PackedVector2Array, filled: bool, ink: Color, quiet: Color) -> void:
	if filled:
		draw_colored_polygon(points, ink)
	else:
		points.append(points[0])
		draw_polyline(points, quiet, 1.4, true)
