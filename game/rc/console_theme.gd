extends RefCounted
# Current Ceramic menus never need the legacy artwork. Resolve it only for legacy.
const LEGACY_BACKDROP_PATH := "res://rc/art/flight_console.svg"
const CERAMIC_BACKDROP_PATH := "res://rc/art/ceramic_console.svg"
const CERAMIC_INACTIVE := Color("162538")
const CERAMIC_PANEL := Color("101c2a")
const CERAMIC_EDGE := Color("687989")
const CERAMIC_COBALT := Color("27486a")
const CERAMIC_PRESS := Color("315579")
const CERAMIC_SEAM := Color("c2baaa")
const CERAMIC_FOCUS := Color("f6e8cb")
const TEXT := Color("e4edf4")
const MUTED := Color("b4c6d0")
const CYAN := Color("9be7e2")
const AMBER := Color("ffcf88")

const GLYPHS := {
	"campaign":"M4 19l8-14 8 14-8-4z M12 11v4",
	"settings":"M4 7h16M4 12h16M4 17h16 M9 5v4M15 10v4M7 15v4",
	"extras":"M6 4h12l3 8-3 8H6l-3-8z M12 8v8M8 12h8",
	"exit":"M11 4H5v16h6M10 12h11m-4-4 4 4-4 4",
	"back":"M19 12H5m6-6-6 6 6 6",
	"forward":"M5 12h14m-6-6 6 6-6 6",
	"restart":"M6 9a7 7 0 1 1-1 6 M6 4v5h5",
	"lab":"M8 4h8m-6 0v7l-4 6v3h12v-3l-4-6V4M8 16h8",
	"aim":"M12 3v4m0 10v4M3 12h4m10 0h4 M8 8h8v8H8z",
	"steer":"M3 12h18m-14-4-4 4 4 4m10-8 4 4-4 4",
	"shield":"M12 3l8 4-2 10-6 4-6-4L4 7z M9 12h6",
	"rank":"M5 16l7-7 7 7M5 11l7-7 7 7",
	"ammo":"M12 3l4 5v8l3 4-7-2-7 2 3-4V8z",
	"display":"M3 5h18v12H3z M9 21h6m-3-4v4",
	"controls":"M7 8h10l4 8-2 3-6-3h-2l-6 3-2-3z M7 12v4m-2-2h4m7-1h2",
	"accessibility":"M12 4v2m-7 3 7 2 7-2m-7 2v4m0 0-5 5m5-5 5 5",
	"audio":"M4 9h4l5-4v14l-5-4H4z M16 9l2 3-2 3m3-8 3 5-3 5",
	"confirm":"m5 12 4 4 10-9",
	"hangar":"M4 10l8-6 8 6v9H4z M8 19v-7h8v7",
	"rail":"M4 5h16M7 9v10m10-10v10M11 11l3 0-2 3h2l-3 5",
}
static var _glyph_cache := {}

static func glyph(kind: String) -> Texture2D:
	if not GLYPHS.has(kind): return null
	if not _glyph_cache.has(kind):
		var svg := '<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 24 24"><path d="%s" fill="none" stroke="#fff" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/></svg>' % GLYPHS[kind]
		var bitmap := Image.new()
		if bitmap.load_svg_from_string(svg)!=OK:return null
		_glyph_cache[kind]=ImageTexture.create_from_image(bitmap)
	return _glyph_cache[kind]

static func action_glyph(binding_name: String, role: String) -> String:
	match binding_name:
		"Campaign", "StartNormalRouteQualification": return "campaign"
		"Settings": return "settings"
		"Extras": return "extras"
		"OptionalCorePractice": return "controls"
		"TestLab": return "lab"
		"ExitGame": return "exit"
		"OptionsPageDisplay": return "display"
		"OptionsPageControls": return "controls"
		"OptionsPageAccessibility": return "accessibility"
		"OptionsPageAudio": return "audio"
		"Retry", "RetrySortie", "SaveRetry": return "restart"
		"LaunchSortie", "NextSector": return "forward"
		_: return "back" if role=="back" else ""

static func decorate(button: Button, scale: int, kind: String) -> void:
	var shape := glyph(kind)
	if shape==null:return
	button.icon = shape
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", roundi(17 * scale / 100.0))
	button.add_theme_constant_override("h_separation", roundi(9 * scale / 100.0))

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

static func _ceramic_box(fill: Color, edge: Color, border := 1) -> StyleBoxFlat:
	var style := box(fill, edge, border)
	style.set_corner_radius_all(3)
	return style

## Use on already-sized/current briefing controls: duplicate stock surfaces,
## preserving their content metrics rather than importing another page layout.
static func ceramic_surface(control: Control, element: String, fill: Color, edge: Color, owner := "") -> void:
	var original := control.get_theme_stylebox(element, owner) as StyleBoxFlat
	if original == null: return
	var face := original.duplicate() as StyleBoxFlat
	face.bg_color = fill
	face.border_color = edge
	face.set_corner_radius_all(3)
	control.add_theme_stylebox_override(element, face)

static func ceramic_briefing_button(button: Button, primary := false) -> void:
	ceramic_surface(button, "normal", CERAMIC_COBALT if primary else CERAMIC_INACTIVE, CERAMIC_SEAM if primary else CERAMIC_EDGE)
	ceramic_surface(button, "hover", CERAMIC_COBALT, CYAN)
	ceramic_surface(button, "pressed", CERAMIC_PRESS, AMBER)
	ceramic_surface(button, "disabled", Color("101a26"), CERAMIC_EDGE)
	ceramic_surface(button, "focus", Color.TRANSPARENT, CERAMIC_FOCUS)

static func apply(options: Control, scale: int, ceramic := false) -> void:
	var theme := Theme.new()
	theme.default_font_size = roundi(18 * scale / 100.0)
	theme.set_color("font_color", "Label", TEXT)
	theme.set_color("font_color", "Button", TEXT)
	theme.set_color("font_hover_color", "Button", CYAN)
	theme.set_color("font_focus_color", "Button", CYAN)
	theme.set_color("font_disabled_color", "Button", Color("899ba5"))
	if ceramic:
		theme.set_stylebox("normal", "Button", _ceramic_box(CERAMIC_INACTIVE, CERAMIC_EDGE))
		theme.set_stylebox("hover", "Button", _ceramic_box(CERAMIC_COBALT, CYAN, 2))
		theme.set_stylebox("pressed", "Button", _ceramic_box(CERAMIC_PRESS, AMBER, 2))
		theme.set_stylebox("disabled", "Button", _ceramic_box(Color("101a26"), CERAMIC_EDGE))
		theme.set_stylebox("focus", "Button", _ceramic_box(Color.TRANSPARENT, CERAMIC_FOCUS, 2))
		theme.set_stylebox("panel", "PanelContainer", _ceramic_box(CERAMIC_PANEL, CERAMIC_EDGE))
	else:
		theme.set_stylebox("normal", "Button", box(Color("142b3c"), Color("3c6277")))
		theme.set_stylebox("hover", "Button", box(Color("214356"), CYAN, 2))
		theme.set_stylebox("pressed", "Button", box(Color("1c5260"), CYAN, 2))
		theme.set_stylebox("disabled", "Button", box(Color("101e2b"), Color("38505f")))
		var focus := box(Color(0,0,0,0), CYAN, 2)
		theme.set_stylebox("focus", "Button", focus)
		theme.set_stylebox("panel", "PanelContainer", box(Color("0d1e2c"), Color("314b5d")))
	options.theme = theme

# Shared roles for Core console actions. The label is independent of route IDs.
static func action(button: Button, scale: int, role := "secondary", icon_kind := "", ceramic := false) -> void:
	decorate(button,scale,action_glyph(button.name,role) if icon_kind.is_empty() else icon_kind)
	button.custom_minimum_size.y = roundi(44 * scale / 100.0)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if button.tooltip_text.is_empty():
		button.tooltip_text = button.text
	match role:
		"primary":
			button.add_theme_stylebox_override("normal", _ceramic_box(CERAMIC_COBALT, CERAMIC_SEAM, 2) if ceramic else box(Color("1c5260"), CYAN, 2))
		"back":
			button.add_theme_stylebox_override("normal", _ceramic_box(CERAMIC_PANEL, CERAMIC_EDGE) if ceramic else box(Color("0d1e2c"), Color("314b5d")))
		_:
			button.remove_theme_stylebox_override("normal")

# Fixed navigation must reserve the real caption plus the expanded glyph.
# Godot's expanded icon is not included in the intrinsic caption minimum.
static func require_full_caption(button:Button,alternate_caption:="")->void:
	button.text_overrun_behavior=TextServer.OVERRUN_NO_TRIMMING
	var font:=button.get_theme_font("font")
	var font_size:=button.get_theme_font_size("font_size")
	var width:=maxf(font.get_string_size(button.text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x,font.get_string_size(alternate_caption,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x)+button.get_theme_stylebox("normal").get_minimum_size().x
	if button.icon!=null:width+=button.get_theme_constant("icon_max_width")+button.get_theme_constant("h_separation")
	button.custom_minimum_size.x=ceilf(width)

static func backdrop(parent: Control, ceramic := false) -> void:
	var image := TextureRect.new()
	image.name = "PrivateConsoleBackdrop"
	image.texture = load(CERAMIC_BACKDROP_PATH if ceramic else LEGACY_BACKDROP_PATH) as Texture2D
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(image)
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.move_child(image, 0)
