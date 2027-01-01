extends Node2D
## Cosmetic live rank fitting and canonical preview. It owns no combat state.
const Deep := preload("res://shared/deep_weapon_profiles.gd")
const Pulse := preload("res://shared/expert_pulse_profile.gd")
const ExtendedPulse := preload("res://shared/extended_pulse_profile.gd")
const Spreader := preload("res://shared/expert_spreader_profile.gd")
const ExtendedSpreader := preload("res://shared/extended_spreader_profile.gd")
const Warden := preload("res://shared/expert_warden_profile.gd")
const ExtendedWarden := preload("res://shared/extended_warden_profile.gd")
const Flare := preload("res://shared/expert_flare_profile.gd")
const ExtendedFlare := preload("res://shared/extended_flare_profile.gd")
const Crossline := preload("res://shared/expert_crossline_profile.gd")
const ExtendedCrossline := preload("res://shared/extended_crossline_profile.gd")
const Beam := preload("res://shared/threadbeam_rank_profile.gd")
const ExpertBeam := preload("res://shared/expert_threadbeam_profile.gd")
const ExtendedThreadbeam := preload("res://shared/extended_threadbeam_profile.gd")
const Cannon := preload("res://shared/pulse_cannon.gd")
var model: Dictionary = {}
var reduced := false

# One real authored representative sample, not the next live volley and not a
# guarantee of unmodified equipment. Re-entry and trained cases only when
# that canonical profile supports them; preview never advances the cannon.
const MODEL_CACHE_MODULES := ["pulse_cannon","plasma_spreader","warden_plasma_cannon","flare_cannon","threadbeam","crossline_cannon"]
const MODEL_CACHE_LIMIT := 8
static var _model_cache: Dictionary = {}

static func describe(module: String, rank: int) -> Dictionary:
	# Bounded cosmetic-only snapshots. Return detached values because callers
	# historically receive mutable dictionaries with nested event arrays.
	var slot := MODEL_CACHE_MODULES.find(module)
	if slot < 0:
		return _describe_uncached(module, rank)
	var key := slot * 30 + clampi(rank,1,30)
	if _model_cache.has(key):
		return _model_cache[key].duplicate(true)
	var result := _describe_uncached(module, rank)
	if _model_cache.size() >= MODEL_CACHE_LIMIT:
		_model_cache.erase(_model_cache.keys()[0])
	_model_cache[key] = result.duplicate(true)
	return result

static func _describe_uncached(module: String, rank: int) -> Dictionary:
	var tier := clampi(rank,1,30)
	var label := "Standard pattern"
	var events: Array[Dictionary] = []
	var index := 12
	var returning := false
	if module=="threadbeam":
		var beam:=ExtendedThreadbeam.rank(tier) if tier>15 else (ExpertBeam.rank(tier) if tier>10 else Beam.rank(tier))
		label=beam.get("label","Single-target beam")
		return {"module":module,"tier":tier,"label":label,"events":events,"beam":beam,"stage":ceili(float(tier)/3.0)}
	if tier<=3:
		var spread := module=="plasma_spreader"
		var count := tier+2 if spread else tier
		if module in ["crossline_cannon","flare_cannon"]:count=1
		for i in count:
			var lane:=float(i)-(count-1)*.5
			var offset:=lane*Cannon.VOLLEY_SPACING
			var angle:=lane*12.0 if spread else 0.0
			if module=="warden_plasma_cannon":offset*=.5
			if module=="crossline_cannon":
				offset=-6;angle=-(6.0+3.0*tier)
			var event:=Deep.shot(offset,angle,0.0,480.0 if spread else 800.0,1800.0,Cannon.FLARE_DISTANCE if module=="flare_cannon" else -1.0,rad_to_deg(Cannon.FLARE_ANGLE) if module=="flare_cannon" else 0.0)
			event.payload=3 if module=="warden_plasma_cannon" else 1
			events.append(event)
	elif tier<=10:
		label=Deep.feature_label(module,tier)
		if module=="plasma_spreader" and tier==10:index=11
		if module=="flare_cannon" and tier==10:index=11
		events=Deep.volley(module,tier,index,false,-1)
	elif tier>15:
		match module:
			"pulse_cannon":
				label=ExtendedPulse.LABELS[tier];events=ExtendedPulse.volley(tier,index,false,12)
			"plasma_spreader":
				label=ExtendedSpreader.LABELS[tier];index=11;events=ExtendedSpreader.volley(tier,index,false,true)
			"warden_plasma_cannon":
				label=ExtendedWarden.LABELS[tier];events=ExtendedWarden.volley(tier,index,false,12)
			"flare_cannon":
				label=ExtendedFlare.LABELS[tier];index=11;events=ExtendedFlare.volley(tier,index,false,12)
			"crossline_cannon":
				label=ExtendedCrossline.LABELS[tier];index=9
				events=[ExtendedCrossline.row(tier,index,-1,false,9,"").event]
	else:
		match module:
			"pulse_cannon":
				label=Pulse.LABELS[tier];returning=tier==13;events=Pulse.volley(tier,index,returning,1 if returning else 12)
			"plasma_spreader":
				label=Spreader.LABELS[tier];index=12 if tier in [12,14] else 11
				events=Spreader.volley(tier,index,false,tier==15)
			"warden_plasma_cannon":
				label=Warden.LABELS[tier];returning=tier==13;events=Warden.volley(tier,index,returning,1 if returning else 12)
			"flare_cannon":
				label=Flare.LABELS[tier];index=11 if tier in [11,15] else (10 if tier==12 else 12)
				returning=tier==13;events=Flare.volley(tier,index,returning,1 if returning else index)
			"crossline_cannon":
				label=Crossline.LABELS[tier]
				index=21 if tier==14 else (9 if tier==15 else 7)
				returning=tier==13
				events=[Crossline.row(tier,index,-1,returning,9 if tier==15 else 1,"").event]
	return {"module":module,"tier":tier,"label":label,"events":events,"stage":ceili(float(tier)/3.0),"index":index,"returning":returning}

func configure(module: String, tier: int) -> void:
	var next:=describe(module,tier)
	if model==next:return
	model=next;queue_redraw()

## Physical upgrade overlays are mounted to the existing Vanguard primary.
## They use solid panel geometry first, then a small static status light.
const MOUNT_MILESTONES := [4, 7, 11, 15, 20, 25, 30]
const MOUNT_FORMS := {
	"pulse_cannon": [Vector2(7,-11),Vector2(7,-23),Vector2(9,-26),Vector2(12,-26),Vector2(12,-14),Vector2(10,-10)],
	"plasma_spreader": [Vector2(7,-11),Vector2(7,-21),Vector2(13,-26),Vector2(15,-24),Vector2(14,-17),Vector2(10,-10)],
	"warden_plasma_cannon": [Vector2(7,-11),Vector2(7,-22),Vector2(9,-26),Vector2(13,-26),Vector2(14,-23),Vector2(14,-13),Vector2(11,-10)],
	"flare_cannon": [Vector2(7,-10),Vector2(7,-19),Vector2(10,-24),Vector2(15,-25),Vector2(15,-21),Vector2(11,-17),Vector2(10,-10)],
	"threadbeam": [Vector2(7,-10),Vector2(7,-16),Vector2(8,-22),Vector2(11,-25),Vector2(14,-24),Vector2(14,-21),Vector2(12,-15),Vector2(10,-10)],
	"crossline_cannon": [Vector2(7,-10),Vector2(7,-20),Vector2(10,-22),Vector2(12,-25),Vector2(15,-25),Vector2(14,-19),Vector2(10,-15),Vector2(11,-11)],
}

static func mount_step(tier: int) -> int:
	var step := 0
	for boundary in MOUNT_MILESTONES:
		if tier < boundary: break
		step+=1
	return step


static func mount_outline(module: String, tier: int) -> PackedVector2Array:
	var step := mount_step(tier)
	var shape := PackedVector2Array()
	if step==0 or not MOUNT_FORMS.has(module): return shape
	# Keep the inside mount touching the primary. Advance alternating
	# outer edges and nose length; never move the real firing pivot.
	for point: Vector2 in MOUNT_FORMS[module]:
		var shoulder := clampf((point.x-7.0)/8.0,0.0,1.0)
		var nose := clampf((-point.y-12.0)/14.0,0.0,1.0)
		shape.append(point+Vector2(shoulder*floorf(float(step)/2.0)*.8,-nose*ceilf(float(step)/2.0)*1.25))
	return shape


func _draw_mount(module: String, tier: int, ink: Color) -> void:
	var shape := mount_outline(module,tier)
	if shape.is_empty(): return
	var step := mount_step(tier)
	var trim := Color("#d0c8b7") if step>=4 else Color("#abb9b8")
	var metal := Color("#3d5672") if step>=5 else Color("#2a4057")
	var dark := Color("#10202d")
	for side: float in [-1.0,1.0]:
		var plate := PackedVector2Array()
		for point in shape: plate.append(Vector2(point.x*side,point.y))
		draw_colored_polygon(plate,metal)
		plate.append(plate[0])
		draw_polyline(plate,dark,1.2,true)
		var bevel := PackedVector2Array()
		# The beveled end follows each primary's form: rails, fins,
		# casing, split yoke, lens bracket, or stepped offset guide.
		for i in range(1,mini(5,shape.size())):
			bevel.append(Vector2(shape[i].x*side,shape[i].y)+Vector2(-side*.65,.75))
		draw_polyline(bevel,trim,1.35,true)
		var join := Vector2(8.6*side,-14.0)
		draw_line(join+Vector2(-side*.6,2.1),join+Vector2(side*2.7,-1.7),dark,2.2,true)
		if step>=2:
			draw_line(join+Vector2(side*.2,.2),join+Vector2(side*2.3,-1.4),trim,1.45,true)
		if step>=3:
			draw_line(join+Vector2(side*.65,-2.8),join+Vector2(side*3.1,-3.9),Color("#8b674d"),1.4,true)
		if step>=5:
			draw_line(join+Vector2(side*1.1,-6.0),join+Vector2(side*3.1,-7.2),trim,1.4,true)
		if step>=6:
			draw_circle(join+Vector2(side*3.5,-4.8),.9,dark)
		# No pulse or additional emission: this is a mounted status pin.
		draw_circle(join+Vector2(side*1.4,-3.6),.85 if step<7 else 1.15,ink)


func _draw()->void:
	if model.is_empty():return
	var tier:int=model.tier
	var module:String=model.module
	var ink:=Color("ffe2a0") if tier>20 else (Color("d4b8ff") if tier>10 else Color("94e6ed"))
	if reduced:ink=Color(ink,.8)
	_draw_mount(module,tier,ink)
	# Exact rank is visible even between milestone shapes. Five segments
	# across each of three static banks; only accepted rank is displayed.
	for i in tier:
		var bank:=i/5
		var cell:=i%5
		# Keep original art through T15. Beyond it, six compact banks
		# show all thirty accepted ranks within the same cosmetic hull.
		var x:float=-20.0+float(cell)*3.1 if bank==0 else (7.5+float(cell)*3.1 if bank==1 else -6.2+float(cell)*3.1)
		var y:float=4.0 if bank<2 else 13.0
		if tier>15:
			x=-22.0+float(bank%3)*16.0+float(cell)*2.8
			y=4.0+float(bank/3)*7.0
		draw_rect(Rect2(Vector2(x,y),Vector2(2.2,3.8)),ink)
