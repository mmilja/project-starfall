extends RefCounted
const BACKDROP := preload("res://rc/art/flight_console.svg")
const TEXT := Color("e4edf4")
const MUTED := Color("b4c6d0")
const CYAN := Color("9be7e2")
const AMBER := Color("ffcf88")

static func box(fill: Color, edge: Color, border := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(border)
	s.set_corner_radius_all(7)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 9
	s.content_margin_bottom = 9
	return s

static func apply(options: Control, scale: int) -> void:
	var theme := Theme.new()
	theme.default_font_size = roundi(18 * scale / 100.0)
	theme.set_color("font_color", "Label", TEXT)
	theme.set_color("font_color", "Button", TEXT)
	theme.set_color("font_hover_color", "Button", CYAN)
	theme.set_color("font_focus_color", "Button", CYAN)
	theme.set_color("font_disabled_color", "Button", Color("899ba5"))
	theme.set_stylebox("normal", "Button", box(Color("142b3c"), Color("3c6277")))
	theme.set_stylebox("hover", "Button", box(Color("214356"), CYAN, 2))
	theme.set_stylebox("pressed", "Button", box(Color("1c5260"), CYAN, 2))
	theme.set_stylebox("disabled", "Button", box(Color("101e2b"), Color("38505f")))
	var focus := box(Color(0,0,0,0), CYAN, 2)
	theme.set_stylebox("focus", "Button", focus)
	theme.set_stylebox("panel", "PanelContainer", box(Color("0d1e2c"), Color("314b5d")))
	options.theme = theme

# Shared roles for Core console actions. The label is independent of route IDs.
static func action(button: Button, scale: int, role := "secondary") -> void:
	button.custom_minimum_size.y = roundi(44 * scale / 100.0)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if button.tooltip_text.is_empty():
		button.tooltip_text = button.text
	match role:
		"primary":
			button.add_theme_stylebox_override("normal", box(Color("1c5260"), CYAN, 2))
		"back":
			button.add_theme_stylebox_override("normal", box(Color("0d1e2c"), Color("314b5d")))
		_:
			button.remove_theme_stylebox_override("normal")

static func backdrop(parent: Control) -> void:
	var image := TextureRect.new()
	image.name = "PrivateConsoleBackdrop"
	image.texture = BACKDROP
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(image)
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.move_child(image, 0)
