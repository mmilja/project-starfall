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
static func describe(module: String, rank: int) -> Dictionary:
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

func _draw()->void:
	if model.is_empty():return
	var stage:int=mini(model.stage,6)
	var tier:int=model.tier
	var module:String=model.module
	var ink:=Color("ffe2a0") if tier>20 else (Color("d4b8ff") if tier>10 else Color("94e6ed"))
	var armor:=Color("30485e")
	if reduced:ink=Color(ink,.8)
	# Distinct milestone hardware around the existing fitted weapon. No
	# moving muzzle, transform, player-contact or projectile offsets.
	if tier>=4:
		for side in [-1,1]:
			var x:float=side*(11.0+minf(stage-2,3))
			var tip:=Vector2(x,-20.0-stage)
			match module:
				"pulse_cannon":
					draw_rect(Rect2(tip-Vector2(2,0),Vector2(4,12+stage)),armor)
					draw_line(tip,tip+Vector2(0,7),ink,2,true)
				"plasma_spreader":
					var out:=Vector2(side*(4+stage),-4)
					draw_colored_polygon(PackedVector2Array([tip,tip+out,tip+Vector2(side*2,12),tip+Vector2(-side*3,11)]),armor)
					draw_line(tip+out,tip,ink,2,true)
				"warden_plasma_cannon":
					draw_rect(Rect2(tip-Vector2(3,0),Vector2(6,15)),armor)
					draw_line(tip+Vector2(-3,1),tip+Vector2(3,1),ink,2,true)
				"flare_cannon":
					draw_polyline(PackedVector2Array([tip+Vector2(0,12),tip,tip+Vector2(side*(3+stage),-5)]),ink,2,true)
				"threadbeam":
					draw_arc(Vector2(0,-18),10+stage*.7,(-1.0 if side==1 else 2.1),(.9 if side==1 else 4.0),16,ink,2,true)
				"crossline_cannon":
					draw_polyline(PackedVector2Array([tip+Vector2(0,10),tip,tip+Vector2(side*5,-3)]),ink,2,true)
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
	if tier>=11:
		draw_arc(Vector2(0,-16),13.5,PI,TAU,20,ink,1.5,true)
