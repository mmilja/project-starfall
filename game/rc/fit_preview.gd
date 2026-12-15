extends Control
## Static, harmless actual fitted hull and schematic role pattern. No combat
## simulation, ownership mutation, hidden fit substitution or rank promise.
const Hull := preload("res://art/vanguard/fittings.tscn")
const Fit := preload("res://profile/core_fit_contract.gd")
var _fittings: Node2D
var _draft: Dictionary = {}
var _valid := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	custom_minimum_size = Vector2(220, 260)
	_fittings = Hull.instantiate()
	_fittings.name = "ActualFittings"
	add_child(_fittings)
	_fittings.scale = Vector2(3.0, 3.0)
	_fittings.set_reduced_effects(true)
	_fittings.hide()
	resized.connect(_layout)
	_layout()

func _layout() -> void:
	if is_instance_valid(_fittings):
		_fittings.position = Vector2(size.x * 0.5, size.y * 0.68)
	queue_redraw()

func set_draft(draft: Dictionary) -> void:
	_draft = draft.duplicate(true)
	_valid = true
	for slot in Fit.Modules.SLOT_MODULES:
		if draft.get("gear", {}).get(slot, "") not in Fit.Modules.SLOT_MODULES[slot]:
			_valid = false
	if _valid:
		# Existing visual art only defines T1–3. R12 extends the actual ladder;
		# this preview depicts the installed fitting, not a chosen combat tier.
		_fittings.fit(draft.style, draft.gear, 3, draft.choices)
		_valid = _fittings._gear == draft.gear
	_fittings.visible = _valid
	queue_redraw()

func _draw() -> void:
	var c := Color("70b2c5")
	draw_rect(Rect2(Vector2(1,1), size - Vector2(2,2)), Color("0b1926"), true)
	draw_rect(Rect2(Vector2(1,1), size - Vector2(2,2)), Color("385c70"), false, 1.0)
	for x in range(24, int(size.x), 32):
		draw_line(Vector2(x, 12), Vector2(x, size.y - 12), Color("183443"), 1.0)
	if not _valid: return
	var from := Vector2(size.x * 0.5, size.y * 0.49)
	var top := size.y * 0.10
	var left := size.x * 0.25
	var right := size.x * 0.75
	match _draft.gear.primary:
		"pulse_cannon":
			for x in [-12.0, 0.0, 12.0]: draw_line(from + Vector2(x,0), Vector2(from.x+x,top), c, 2.0, true)
		"plasma_spreader":
			for end in [left, from.x, right]: draw_line(from, Vector2(end,top), c, 2.0, true)
		"warden_plasma_cannon": draw_line(from, Vector2(from.x,top), Color("ffcf88"), 5.0, true)
		"flare_cannon":
			var split := from.lerp(Vector2(from.x,top),0.50)
			draw_line(from,split,c,3.0,true)
			for end in [left, right]: draw_line(split,Vector2(end,top),c,2.0,true)
		"threadbeam":
			draw_line(from, Vector2(from.x,top), Color("7fe9e2"), 6.0,true)
		"crossline_cannon":
			draw_line(from,Vector2(left,top),c,2.0,true)
			draw_line(from,Vector2(right,top),Color("416e86"),2.0,true)
