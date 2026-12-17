extends Control
## Static, harmless actual fitted hull and schematic role pattern. No combat
## simulation, ownership mutation, hidden fit substitution or rank promise.
const PulseVisual := preload("res://art/vanguard/friendly_pulse_visual.gd")
const SpreaderVisual := preload("res://art/vanguard/friendly_spreader_visual.gd")
const WardenVisual := preload("res://art/vanguard/friendly_warden_visual.gd")
const FlareVisual := preload("res://art/vanguard/friendly_flare_visual.gd")
const ThreadbeamVisual := preload("res://art/vanguard/friendly_threadbeam_visual.gd")
const CrosslineVisual := preload("res://art/vanguard/friendly_crossline_visual.gd")
const Hull := preload("res://art/vanguard/fittings.tscn")
const Fit := preload("res://profile/core_fit_contract.gd")
signal tier_preview_changed(feature: String)
var _fittings: Node2D
var _draft: Dictionary = {}
var _valid := false
var preview_tier := 3
var tier_model: Dictionary = {}
const TierVisual := preload("res://art/vanguard/tier_visual.gd")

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
		# Preview only: no changes to equipped draft or starting tier.
		_fittings.fit_core(draft.style, draft.gear, preview_tier, draft.choices)
		_fittings.set_reduced_effects(true)
		tier_model=TierVisual.describe(draft.gear.primary,preview_tier)
		_valid = _fittings._gear == draft.gear
	_fittings.visible = _valid
	tier_preview_changed.emit(String(tier_model.get("label","Unavailable")) if _valid else "Unavailable")
	queue_redraw()

func set_preview_tier(tier: int) -> void:
	preview_tier=clampi(tier,1,30)
	if not _draft.is_empty():set_draft(_draft)


func _draw() -> void:
	var c := Color("70b2c5")
	draw_rect(Rect2(Vector2(1,1), size - Vector2(2,2)), Color("0b1926"), true)
	draw_rect(Rect2(Vector2(1,1), size - Vector2(2,2)), Color("385c70"), false, 1.0)
	for x in range(24, int(size.x), 32):
		draw_line(Vector2(x, 12), Vector2(x, size.y - 12), Color("183443"), 1.0)
	if not _valid: return
	var from := Vector2(size.x * 0.5, size.y * 0.49)
	var top := size.y * 0.10
	if _draft.gear.primary=="threadbeam":
		# Static schematic of a settled contact, not a simulated damage rate.
		ThreadbeamVisual.draw_ray(self,from,Vector2(from.x,top),preview_tier,1.0,true,false,false,false)
		return
	# A representative real canonical volley, not a simultaneous promise
	# or literal trajectory after optional utility modifiers. Delayed
	# rows are dashed; a real fork branches at its compressed split range.
	for event in tier_model.get("events",[]):
		var origin:=from+Vector2(float(event.offset)*.65,0)
		var direction:=Vector2.UP.rotated(float(event.angle))
		var travel:=maxf(18.0,from.y-top)
		var end:=origin+direction*travel
		var ink:=Color("eac9ff") if preview_tier>10 else c
		if float(event.split)>=0.0:
			var split:=origin+direction*travel*clampf(float(event.split)/360.0,.22,.78)
			draw_line(origin,split,ink,2,true)
			for side in [-1,1]:
				var child_heading := direction.rotated(float(event.split_angle)*side)
				draw_line(split,split+child_heading*travel*.33,ink,2,true)
				if _draft.gear.primary == "flare_cannon":
					FlareVisual.draw_shot(self,split+child_heading*travel*.23,child_heading,preview_tier,2,false,false)
			if _draft.gear.primary == "flare_cannon":
				FlareVisual.draw_shot(self,origin.lerp(split,.60),direction,preview_tier,1,false,false)
		elif float(event.delay)>0.0:
			draw_dashed_line(origin,end,ink,2,7,true)
		else:
			draw_line(origin,end,ink,2,true)
			if _draft.gear.primary == "pulse_cannon":
				# Same rank art as a real pulse. The guide remains a schematic.
				PulseVisual.draw_shot(self,origin.lerp(end,.48),direction,preview_tier,false,false)
		if _draft.gear.primary == "plasma_spreader":
			var fraction := clampf(float(event.split)/360.0,.22,.78)*.65 if float(event.split)>=0.0 else .48
			SpreaderVisual.draw_shot(self,origin.lerp(end,fraction),direction,preview_tier,false,false)
		if _draft.gear.primary == "warden_plasma_cannon":
			WardenVisual.draw_shot(self,origin.lerp(end,.48),direction,preview_tier,false,false)
		if _draft.gear.primary == "flare_cannon" and float(event.split)<0.0:
			FlareVisual.draw_shot(self,origin.lerp(end,.48),direction,preview_tier,0,false,false)
		if _draft.gear.primary == "crossline_cannon":
			CrosslineVisual.draw_shot(self,origin.lerp(end,.48),direction,preview_tier,false,false)
