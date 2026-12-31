extends Control
## Static, harmless actual fitted hull and schematic role pattern. No combat
## simulation, ownership mutation, hidden fit substitution or rank promise.
const PulseVisual := preload("res://art/vanguard/friendly_pulse_visual.gd")
const SpreaderVisual := preload("res://art/vanguard/friendly_spreader_visual.gd")
const WardenVisual := preload("res://art/vanguard/friendly_warden_visual.gd")
const FlareVisual := preload("res://art/vanguard/friendly_flare_visual.gd")
const ThreadbeamVisual := preload("res://art/vanguard/friendly_threadbeam_visual.gd")
const CrosslineVisual := preload("res://art/vanguard/friendly_crossline_visual.gd")
const SecondaryArt := preload("res://art/vanguard/friendly_secondary_art.gd")
const UtilityArt := preload("res://art/vanguard/core_utility_art.gd")
const HULL_PATH := "res://art/vanguard/fittings.tscn"
const AIM_TARGET_PATH := "res://rc/art/enemy_roles/ceramic/scout.png"
var _aim_target:Texture2D
const Fit := preload("res://profile/core_fit_contract.gd")
signal tier_preview_changed(feature: String)
var _fittings: Node2D
var _draft: Dictionary = {}
var _valid := false
var preview_tier := 3
var tier_model: Dictionary = {}
var _compact := false
var _ui_percent := 100

# Only the current campaign asks for the more concise visual panel.
func configure_compact(scale_percent:int)->void:
	_compact=true
	_ui_percent=scale_percent
const TierVisual := preload("res://art/vanguard/tier_visual.gd")

func _ready() -> void:
	_aim_target=load(AIM_TARGET_PATH) as Texture2D
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	custom_minimum_size = Vector2(220, 270 if _compact else 339)
	if _compact and _ui_percent>=150:custom_minimum_size.y=290
	accessibility_name="Fitted ship and representative weapon pattern"
	# Only a real fitting panel needs the packed hull and its mount artwork.
	_fittings = (load(HULL_PATH) as PackedScene).instantiate()
	_fittings.name = "ActualFittings"
	add_child(_fittings)
	_fittings.scale = Vector2(3.0, 3.0)
	_fittings.set_reduced_effects(true)
	_fittings.hide()
	resized.connect(_layout)
	_layout()

func _layout() -> void:
	if is_instance_valid(_fittings):
		_fittings.position = Vector2(size.x * 0.5, _body_height() * 0.64)
		if _compact:
			_fittings.scale=Vector2.ONE*clampf(_body_height()/92.0,1.9,3.0)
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
	accessibility_description=("Tier %d artwork preview. Primary %s; secondary %s, path %s; utility %s, path %s."%[preview_tier,_draft.gear.primary.replace("_"," ").capitalize(),_draft.gear.secondary.replace("_"," ").capitalize(),_draft.get("secondary_path","Stock"),Fit.Utility.LABELS.get(_draft.gear.utility,_draft.gear.utility.replace("_"," ").capitalize()) if preload("res://rc/private_scope.gd").cyclic_active() else _draft.gear.utility.replace("_"," ").capitalize(),_draft.get("utility_path","Stock")]) if _valid else "Unavailable fitting."
	tier_preview_changed.emit(String(tier_model.get("label","Unavailable")) if _valid else "Unavailable")
	_layout()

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
	_draw_secondary_sample()
	_draw_utility_sample()
	var from := Vector2(size.x * 0.5, _body_height() * 0.49)
	var top := _body_height() * 0.10
	if _draft.gear.primary=="threadbeam":
		# Static schematic of a settled contact, not a simulated damage rate.
		ThreadbeamVisual.draw_ray(self,from,Vector2(from.x,top),preview_tier,1.0,true,false,false,false)
		return
	# The two indirect patterns have an empty distant center. Show a real
	# small hostile hull on a representative useful lane instead of a
	# text-heavy explanation or a misleading target straight above the ship.
	var sample:=aim_sample_position(from,top)
	if not sample.is_empty() and _aim_target!=null:
		var point:Vector2=sample.position
		draw_texture_rect(_aim_target,Rect2(point-Vector2(12,12),Vector2(24,24)),false,Color.WHITE)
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


## Exact same compressed schematic geometry used in _draw. This is a
## canonical lane cue, not a promise of aim after optional utility bias.
func aim_sample_position(from:Vector2,top:float)->Dictionary:
	if not _valid or _draft.gear.primary not in ["crossline_cannon","flare_cannon"]:return {}
	var events:Array=tier_model.get("events",[])
	if events.is_empty():return {}
	var event:Dictionary=events[0]
	var origin:=from+Vector2(float(event.offset)*.65,0)
	var direction:=Vector2.UP.rotated(float(event.angle))
	var travel:=maxf(18.0,from.y-top)
	if _draft.gear.primary=="flare_cannon":
		if float(event.split)<0.0:return {}
		var split:=origin+direction*travel*clampf(float(event.split)/360.0,.22,.78)
		return {"position":split+direction.rotated(float(event.split_angle))*travel*.33,"kind":"fork"}
	return {"position":origin+direction*travel,"kind":"offset"}


func _body_height() -> float:
	return size.y-80.0 if _draft.get("gear",{}).get("secondary","") in SecondaryArt.MODULES else size.y-28.0


func _draw_secondary_sample() -> void:
	var path: String = _draft.get("secondary_path","Stock")
	var sample := SecondaryArt.preview(_draft.gear.secondary,path,1 if path=="Stock" else 5)
	if sample.is_empty(): return
	var width := size.x - 16.0
	var box := Rect2(8,size.y-80,width,44)
	draw_rect(box,Color("101e2b"))
	draw_rect(box,Color("476575"),false,1)
	var point := box.position+Vector2(29,36)
	var ink := Color("9bd8f1")
	var readout := ""
	match sample.kind:
		"fan":
			for shot in sample.rows:
				var f := Vector2.UP.rotated(deg_to_rad(float(shot.angle)))
				draw_line(point,point+f*25.0,ink,1.3,true)
			readout = "  ±%.0f°" % float(sample.rows[2].angle)
		"arc":
			var route := PackedVector2Array()
			for waypoint: Vector2 in sample.route:
				route.append(point+waypoint*Vector2(.11,.046))
			draw_polyline(route,ink,1.1,true)
			readout = "  %.0f px" % float(sample.reach)
		"lock":
			var half := deg_to_rad(float(sample.firing.half_angle))
			draw_arc(point,18,-PI/2-half,-PI/2+half,18,ink,1.1,true)
			draw_dashed_line(point,point+Vector2.UP*24,ink,1.1,3.0,true)
			readout = "  %.2f s" % float(sample.firing.guidance_delay) if float(sample.firing.guidance_delay)>0.0 else "  ±%.0f°" % float(sample.firing.half_angle)
		"pod":
			var pod_at := point+Vector2.UP*clampf(float(sample.firing.anchor)*.27,8,21)
			draw_dashed_line(point,pod_at,ink,1.0,2.4,true)
			SecondaryArt.pod(self,pod_at,Vector2.UP,0.0,true,false)
			readout = "  %.2f s" % float(sample.firing.delay)
		"rail":
			SecondaryArt.lance(self,point+Vector2.UP*17.0,Vector2.UP,false,false)
			readout = "  %.2f s lead" % float(sample.firing.lead) if float(sample.firing.lead)>0.0 else "  %.0f px/s" % float(sample.firing.speed)
		"interceptor":
			var radius := float(sample.firing.range)*.115
			SecondaryArt.intercept_pulse(self,point,-PI/2,radius,float(sample.firing.half_angle),true,false)
			readout = "  %.0f px" % float(sample.firing.range)
		"signal":
			SecondaryArt.dart(self,point+Vector2.UP*19.0,Vector2.UP,false,false)
			readout = "  %.1f s" % float(sample.firing.mark_seconds)
		"anchor":
			var depth := clampf(float(sample.firing.distance)*.04,12.0,24.0)
			var span := minf(18,float(sample.firing.half_length)*.165)
			var at := point+Vector2.UP*depth
			SecondaryArt.anchor_link(self,at-Vector2.RIGHT*span,at+Vector2.RIGHT*span,false,false,false,true)
			readout = "  %.2f s" % float(sample.firing.arm)
	draw_string(ThemeDB.fallback_font,box.position+Vector2(62,17),"Secondary" if _compact else "Secondary preview",HORIZONTAL_ALIGNMENT_LEFT,width-65,15 if _compact else 13,ink)
	var label := "Stock" if path=="Stock" else ("Path %s · R5"%path if _compact else "Path %s · rank 5 sample"%path)
	draw_string(ThemeDB.fallback_font,box.position+Vector2(62,34),label+readout,HORIZONTAL_ALIGNMENT_LEFT,width-65,14 if _compact else 11,Color("e0edf5"))


func _draw_utility_sample() -> void:
	var id := UtilityArt.preview_id(_draft)
	if id.is_empty(): return
	var path: String = _draft.utility_path
	var width := size.x-16.0
	var box := Rect2(8,size.y-32,width,24)
	draw_rect(box,Color("101e2b"))
	draw_rect(box,Color("476575"),false,1)
	var ink := Color("a6e7d8")
	UtilityArt.glyph(self,box.position+Vector2(16,12),id,path,ink)
	draw_string(ThemeDB.fallback_font,box.position+Vector2(34,17),"%s · %s"%[UtilityArt.LABELS[id],path],HORIZONTAL_ALIGNMENT_LEFT,width-36,14 if _compact else 12,ink)
