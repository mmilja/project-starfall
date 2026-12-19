extends Control
## Compact, non-interactive readout. Solid/outline silhouettes carry state
## without requiring a particular color or stealing pointer input.
const Console := preload("res://rc/console_theme.gd")
const CombatConsole := preload("res://rc/combat_console_skin.gd")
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
	# Keep the entire old 218×26 draw frame and the 220×28 layout footprint.
	# Tiny diagonal seams are physical trim, not another HUD item.
	var panel := PackedVector2Array([Vector2(4,0),Vector2(214,0),Vector2(218,4),Vector2(218,22),Vector2(214,26),Vector2(4,26),Vector2(0,22),Vector2(0,4)])
	draw_colored_polygon(panel, CombatConsole.PANEL)
	panel.append(panel[0])
	draw_polyline(panel, Color.WHITE if high_contrast else CombatConsole.EDGE, 1.0, true)
	draw_line(Vector2(5,2),Vector2(75,2),Color.WHITE if high_contrast else CombatConsole.STEEL,1.0,true)
	# Chevrons denote weapon rank; its exact number stays readable at any cap.
	var rank_icon := Console.glyph("rank")
	if rank_icon!=null:draw_texture_rect(rank_icon,Rect2(5,5,16,16),false,tint)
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
