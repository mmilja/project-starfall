extends "res://combat/terminal_encounter.gd"

@onready var _ceramic_hull := load("res://rc/art/flagships/expert_veil_marshal.webp") as Texture2D

const VeilFittings := preload("res://rc/veil_fittings.gd")

## X10 independent moving terminal. Decoy is a visual, never a target.
## Committed bolts keep their original path after their emitter is lost.
enum Phase { REVEAL, COMMITTED, OPEN }
const WINDUP:=1.75
const CROSSING:=0.85
const WINDOW:=1.45
var phase:=Phase.REVEAL
var elapsed:=0.0
var side:=0
var cycles:=0
var opening_count:=0
var committed_volleys:=0
var early_interrupts:=0
var late_interrupts:=0
var _early_recorded:=false
var _committed_parts:Array[int]=[]
var _previous:Array[Vector2]=[]


func _init()->void:
	hp=[32,6,6]
	_previous=[target_center(0),target_center(1),target_center(2)]


func configure_core_campaign_hull(source:Dictionary)->void:
	if outcome==Outcome.FIGHTING and hp==[32,6,6] and source.get("ok",false) and source.get("route","")=="crimson_nebula" and source.get("mode") in [&"expert",&"expert_bullet"]:
		hp[0]=48


func _body_x()->float:
	var edge:=180.0 if side==0 else 540.0
	var near:=318.0 if side==0 else 402.0
	match phase:
		Phase.REVEAL:return lerpf(edge,near,clampf(elapsed/WINDUP,0.0,1.0))
		Phase.COMMITTED:return lerpf(near,360.0,clampf(elapsed/CROSSING,0.0,1.0))
	return lerpf(360.0,402.0 if side==0 else 318.0,clampf(elapsed/WINDOW,0.0,1.0))


func target_center(part:int)->Vector2:
	var x:=_body_x()
	return Vector2(x,338) if part==0 else Vector2(x+(-55.0 if part==1 else 55.0),302)


func decoy_center()->Vector2:return Vector2(720.0-_body_x(),245)
func target_radius(part:int)->float:return 24.0 if part==0 else 18.0
func exposed(part:int)->bool:
	return hp[part]>0 and (phase==Phase.OPEN if part==0 else phase!=Phase.OPEN)


func first_moving_contact(start:Vector2,end:Vector2,t0:=0.0,t1:=1.0)->Vector2:
	var nearest:=INF
	var target:=-1
	for part in hp.size():
		if not exposed(part):continue
		var center:=target_center(part)
		var old:=_previous[part].lerp(center,t0)
		var current:=_previous[part].lerp(center,t1)
		var fraction:=0.0 if (start-old).length_squared()<=target_radius(part)**2 else Geometry2D.segment_intersects_circle(start-old,end-current,Vector2.ZERO,target_radius(part))
		if fraction>=0.0 and fraction<nearest:nearest=fraction;target=part
	return Vector2(target,nearest)


func previous_contact_center(part:int,_prior:Vector2)->Vector2:return _previous[part]


func damage_part(target:int,damage:int)->void:
	var was:int=hp[target]
	super.damage_part(target,damage)
	if target==0 or was<=0 or hp[target]>0:return
	if phase==Phase.REVEAL and not _early_recorded:
		early_interrupts+=1;_early_recorded=true
	elif phase==Phase.COMMITTED and target in _committed_parts:late_interrupts+=1


func advance_pattern(delta:float)->void:
	for i in hp.size():_previous[i]=target_center(i)
	elapsed+=delta
	match phase:
		Phase.REVEAL:
			if elapsed+0.000001>=WINDUP:
				_committed_parts.clear()
				for part in [1,2]:
					if hp[part]>0:
						_committed_parts.append(part)
						emit_sourced_bolt(target_center(part)+Vector2(0,18),Vector2.DOWN, StringName("emitter_%d" % part))
				# Independent hull discharge persists if both jammers were disabled.
				if _committed_parts.is_empty():emit_sourced_bolt(target_center(0)+Vector2(0,24),Vector2.DOWN, &"hull")
				committed_volleys+=1;phase=Phase.COMMITTED;elapsed=0.0
		Phase.COMMITTED:
			if elapsed+0.000001>=CROSSING:phase=Phase.OPEN;elapsed=0.0;opening_count+=1
		Phase.OPEN:
			if elapsed+0.000001>=WINDOW:
				cycles+=1;side=1-side;phase=Phase.REVEAL;elapsed=0.0;_early_recorded=false
				for i in hp.size():_previous[i]=target_center(i)
	queue_redraw()


func seconds_until_core()->float:
	if phase==Phase.REVEAL:return maxf(0.0,WINDUP-elapsed)+CROSSING
	if phase==Phase.COMMITTED:return maxf(0.0,CROSSING-elapsed)
	return 0.0


func proof()->Dictionary:
	return {"openings":opening_count,"committed_volleys":committed_volleys,"early_interrupts":early_interrupts,"late_interrupts":late_interrupts,"hp":hp.duplicate()}


func _draw()->void:
	var visual:Dictionary=get_node("/root/LocalProfile").profile.settings if is_inside_tree() else {}
	var ink:=Color.WHITE if visual.get("High contrast",false) else Color("ffcf81")
	var body:=target_center(0)
	var decoy:=decoy_center()
	# False return from the same hull family, not a geometric target or a new actor.
	var ghost:=Color(0.66,0.81,1.0,0.50) if visual.get("High contrast",false) else Color(0.55,0.72,0.95,0.34)
	draw_texture_rect(_ceramic_hull,Rect2(decoy+Vector2(-68,-46),Vector2(136,86)),false,ghost)
	draw_string(ThemeDB.fallback_font,decoy+Vector2(-50,53),"DECOY",HORIZONTAL_ALIGNMENT_CENTER,100,14,ink)
	draw_texture_rect(_ceramic_hull,Rect2(body+Vector2(-84,-62),Vector2(168,107)),false)
	for part in [1,2]:
		var at:=target_center(part)
		VeilFittings.draw_mount(self,at,target_radius(part),false,hp[part]>0,phase==Phase.REVEAL and hp[part]>0,ink)
		if phase==Phase.REVEAL and hp[part]>0:
			draw_line(at+Vector2(-8,12),at+Vector2(-8,29),ink,3)
			draw_line(at+Vector2(8,12),at+Vector2(8,29),ink,3)
	if phase==Phase.REVEAL and hp[1]<=0 and hp[2]<=0:
		# Independent hull discharge has a physical charge tell even
		# without either emitter. Prediction uses its fixed commit x.
		var commit_x:=318.0 if side==0 else 402.0
		draw_line(body+Vector2(-9,19),body+Vector2(-9,39),ink,4)
		draw_line(body+Vector2(9,19),body+Vector2(9,39),ink,4)
		draw_dashed_line(Vector2(commit_x,362),Vector2(commit_x,field_rect.end.y),ink,2,12,true,true)
	VeilFittings.draw_mount(self,body,target_radius(0),true,hp[0]>0,exposed(0),Color.WHITE if visual.get("High contrast",false) else Color("8cf0d4"))
	draw_arc(body,30,0,TAU,32,ink,2,true)
	var label:="CORE OPEN" if exposed(0) else "CORE OPENS %.1fs"%seconds_until_core()
	draw_string(ThemeDB.fallback_font,body+Vector2(-110,70),label,HORIZONTAL_ALIGNMENT_CENTER,220,16,ink)
