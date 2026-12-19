extends RefCounted
## Compact Ceramic Patrol surfaces for flight UI. Copy faces from the caller's
## existing theme so content margins, border widths and font sizes do not move.

const PANEL := Color("101c2a")
const FACET := Color("172438")
const EDGE := Color("687989")
const STEEL := Color("c2baaa")
const COBALT := Color("27486a")
const PRESS := Color("315579")
const FOCUS := Color("f6e8cb")
const CYAN := Color("9be7e2")
const AMBER := Color("ffcf88")
const DISABLED := Color("101a26")

static func face(original: StyleBox, fill: Color, edge: Color) -> StyleBoxFlat:
	if not original is StyleBoxFlat: return null
	var painted := original.duplicate() as StyleBoxFlat
	painted.bg_color = fill
	painted.border_color = edge
	painted.set_corner_radius_all(3)
	return painted

static func _theme_face(theme: Theme, kind: StringName, item: StringName, fill: Color, edge: Color) -> void:
	var painted := face(theme.get_stylebox(item,kind), fill, edge)
	if painted != null: theme.set_stylebox(item,kind,painted)

## The caller owns a newly allocated local theme; never mutate a stock
## DefaultTheme resource or an ancestor's shared settings/navigation theme.
static func paint_local_theme(control: Control) -> void:
	var theme := control.theme
	if theme==null: return
	_theme_face(theme,&"PanelContainer",&"panel",PANEL,EDGE)
	_theme_face(theme,&"Button",&"normal",FACET,EDGE)
	_theme_face(theme,&"Button",&"hover",COBALT,CYAN)
	_theme_face(theme,&"Button",&"pressed",PRESS,AMBER)
	_theme_face(theme,&"Button",&"focus",Color.TRANSPARENT,FOCUS)
	_theme_face(theme,&"Button",&"disabled",DISABLED,EDGE)

## An existing action role already supplies the button padding and alignment.
static func paint_action(button: Button, role: String) -> void:
	if not button.has_theme_stylebox_override(&"normal"): return
	var fill := COBALT if role=="primary" else PANEL
	var painted := face(button.get_theme_stylebox(&"normal"),fill,STEEL if role=="primary" else EDGE)
	if painted != null: button.add_theme_stylebox_override(&"normal",painted)
