extends "res://combat/terminal_encounter.gd"

## X12 real curve geometry, not a recast static Custodian. The moving
## physical source updates the preview before the lock; at commitment
## the same immutable object enters the real Sortie curve stream.
enum Phase { SUPPORT, INDEPENDENT, TRANSIT, OPEN }
const LEAD:=1.45
const SECOND_LEAD:=1.25
const WINDOW:=1.45
var phase:=Phase.SUPPORT
var elapsed:=0.0
var side:=0
var cycles:=0
var openings:=0
var early_interrupts:=0
var late_interrupts:=0
var support_curves:=0
var independent_curves:=0
var regulator_destroyed:=false
var preview:SortieCurve
var _committed_support:SortieCurve
var _old:Array[Vector2]=[]


func _init()->void:
	hp=[34,7,8]
	_warning()
	_old=[target_center(0),target_center(1),target_center(2)]


func configure_core_campaign_hull(source:Dictionary)->void:
	if outcome==Outcome.FIGHTING and hp==[34,7,8] and source.get("ok",false) and source.get("route","")=="event_horizon" and source.get("mode") in [&"expert", &"expert_bullet"]:
		hp[0]=68


func _support_center()->Vector2:
	var x:=lerpf(180.0,250.0,clampf(elapsed/0.9,0.0,1.0)) if phase==Phase.SUPPORT else 250.0
	return Vector2(x if side==0 else 720.0-x,245)


func _core_center()->Vector2:
	var x:=360.0
	if phase==Phase.OPEN:x+=lerpf(0.0,54.0,clampf(elapsed/_window(),0.0,1.0))*(1.0 if side==0 else -1.0)
	return Vector2(x,356)


func _window()->float:return WINDOW+(0.4 if regulator_destroyed else 0.0)


func target_center(part:int)->Vector2:
	if part==1:return _support_center()
	var core:=_core_center()
	return core if part==0 else core+Vector2(-58.0 if side==0 else 58.0,-48)


func target_radius(part:int)->float:return 24.0 if part==0 else 19.0
func exposed(part:int)->bool:
	return hp[part]>0 and (phase==Phase.OPEN if part in [0,2] else phase in [Phase.SUPPORT,Phase.INDEPENDENT,Phase.TRANSIT])


func previous_contact_center(part:int,_prior:Vector2)->Vector2:return _old[part]


func first_moving_contact(start:Vector2,end:Vector2,t0:=0.0,t1:=1.0)->Vector2:
	var nearest:=INF;var target:=-1
	for part in hp.size():
		if not exposed(part):continue
		var center:=target_center(part);var old:=_old[part].lerp(center,t0);var current:=_old[part].lerp(center,t1)
		var fraction:=0.0 if (start-old).length_squared()<=target_radius(part)**2 else Geometry2D.segment_intersects_circle(start-old,end-current,Vector2.ZERO,target_radius(part))
		if fraction>=0 and fraction<nearest:nearest=fraction;target=part
	return Vector2(target,nearest)


func _warning()->void:
	phase=Phase.SUPPORT;elapsed=0.0;_committed_support=null
	preview=null
	if hp[1]>0:
		preview=SortieCurve.new(side==1)
		preview.emitter_id=&"warden_support"
		_update_origin()


func _update_origin()->void:
	if preview==null or phase!=Phase.SUPPORT:return
	preview.origin=target_center(1)
	if preview.mirrored:preview.origin.x=720.0-preview.origin.x


func damage_part(target:int,damage:int)->void:
	var was:int=hp[target]
	super.damage_part(target,damage)
	if was<=0 or hp[target]>0:return
	if target==1:
		if phase==Phase.SUPPORT and preview!=null:preview=null;early_interrupts+=1
		elif _committed_support!=null:late_interrupts+=1
	elif target==2:regulator_destroyed=true


func advance_pattern(delta:float)->void:
	for i in hp.size():_old[i]=target_center(i)
	elapsed+=delta
	match phase:
		Phase.SUPPORT:
			_update_origin()
			if elapsed+0.000001>=LEAD:
				if preview!=null:
					_committed_support=preview;support_curves+=1;emit_sourced_curve(preview, &"support_mount")
				phase=Phase.INDEPENDENT;elapsed=0.0
				preview=SortieCurve.new(side==0);preview.emitter_id=&"warden_independent_lens"
		Phase.INDEPENDENT:
			if elapsed+0.000001>=SECOND_LEAD:
				independent_curves+=1;emit_sourced_curve(preview, &"independent_lens", ThreatSource.Kind.WORLD_FIXTURE);preview=null;phase=Phase.TRANSIT;elapsed=0.0
		Phase.TRANSIT:
			if elapsed+0.000001>=SortieCurve.DURATION:phase=Phase.OPEN;elapsed=0.0;openings+=1
		Phase.OPEN:
			if elapsed+0.000001>=_window():
				cycles+=1;side=1-side;_warning()
				for i in hp.size():_old[i]=target_center(i)
	queue_redraw()


func seconds_until_open()->float:
	match phase:
		Phase.SUPPORT:return maxf(0.0,LEAD-elapsed)+SECOND_LEAD+SortieCurve.DURATION
		Phase.INDEPENDENT:return maxf(0.0,SECOND_LEAD-elapsed)+SortieCurve.DURATION
		Phase.TRANSIT:return maxf(0.0,SortieCurve.DURATION-elapsed)
	return 0.0


func proof()->Dictionary:
	return {"openings":openings,"support_curves":support_curves,"independent_curves":independent_curves,"early_interrupts":early_interrupts,"late_interrupts":late_interrupts,"regulator_destroyed":regulator_destroyed,"hp":hp.duplicate()}


func _draw()->void:
	var visual:Dictionary=threat_visual()
	var ink:=Color.WHITE if visual.get("High contrast",false) else Color("ffe3a0")
	if preview!=null:preview.draw_warning(self,visual)
	var core:=target_center(0);var support:=target_center(1);var regulator:=target_center(2)
	var lens:=Vector2(504,220) if side==0 else Vector2(216,220)
	draw_line(core,support,Color("756d98"),12,true)
	draw_line(core,lens,Color("756d98"),8,true)
	const Projectors := preload("res://combat/world_projector.gd")
	for at: Vector2 in [Vector2(216,220), Vector2(504,220)]:
		var projector := Projectors.new(&"expert_horizon/independent_lens", at, Projectors.Kind.CURVE)
		projector.draw(self, visual.get("High contrast", false), ink if phase == Phase.INDEPENDENT and at == lens else Color.TRANSPARENT)
	draw_texture_rect(preload("res://rc/art/flagships/expert_horizon_warden.webp"),Rect2(core+Vector2(-90,-65),Vector2(180,115)),false)
	draw_texture_rect(preload("res://rc/art/flagships/part_barrels.webp"),Rect2(support-Vector2.ONE*(target_radius(1)),Vector2.ONE*2.0*(target_radius(1))),false,Color.WHITE if hp[1]>0 else Color("646465"))
	draw_texture_rect(preload("res://rc/art/flagships/part_vent.webp"),Rect2(regulator-Vector2.ONE*(target_radius(2)),Vector2.ONE*2.0*(target_radius(2))),false,Color.WHITE if exposed(2) else Color("63717d"))
	draw_texture_rect(preload("res://rc/art/flagships/part_reactor.webp"),Rect2(core-Vector2.ONE*(target_radius(0)),Vector2.ONE*2.0*(target_radius(0))),false,Color.WHITE if exposed(0) else Color("63717d"))
	draw_arc(core,31,0,TAU,32,ink,2,true)
	draw_string(ThemeDB.fallback_font,regulator+Vector2(-65,-25),"REGULATOR" if hp[2]>0 else "OFFLINE",HORIZONTAL_ALIGNMENT_CENTER,130,15,ink)
	var msg:="CORE / REGULATOR OPEN" if phase==Phase.OPEN else "CORE OPENS %.1fs"%seconds_until_open()
	draw_string(ThemeDB.fallback_font,core+Vector2(-130,75),msg,HORIZONTAL_ALIGNMENT_CENTER,260,16,ink)
