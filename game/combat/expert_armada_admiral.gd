extends "res://combat/terminal_encounter.gd"

## New final command craft with an actual conditional flank opening.
## Independent second command node remains live after the first is
## interrupted; committed bolts never follow later part movement.
enum Phase { COMMAND, RELAY, TRANSIT, OPEN }
const COMMAND_LEAD:=1.5
const RELAY_LEAD:=1.25
const TRANSIT:=0.65
const CORE_WINDOW:=1.6
var phase:=Phase.COMMAND
var elapsed:=0.0
var side:=0
var cycles:=0
var openings:=0
var flank_openings:=0
var early_interrupts:=0
var late_interrupts:=0
var command_volleys:=0
var relay_volleys:=0
var hull_volleys:=0
var _interrupted:=false
var _committed:Array[int]=[]
var _old:Array[Vector2]=[]


func _init()->void:
	hp=[40,8,8]
	_old=[target_center(0),target_center(1),target_center(2)]


func configure_core_campaign_hull(source:Dictionary)->void:
	if outcome==Outcome.FIGHTING and hp==[40,8,8] and source.get("ok",false) and source.get("route","")=="final_armada" and source.get("mode") in [&"expert", &"expert_bullet"]:
		hp[0]=72


func _command_center()->Vector2:
	var x:=lerpf(180.0,245.0,clampf(elapsed/0.95,0.0,1.0)) if phase==Phase.COMMAND else 245.0
	return Vector2(x if side==0 else 720.0-x,302)


func _relay_center()->Vector2:return Vector2(510 if side==0 else 210,314)


func _core_center()->Vector2:
	if phase==Phase.RELAY and _interrupted:
		return Vector2(294 if side==0 else 426,362)
	if phase==Phase.OPEN:
		return Vector2(lerpf(360.0,408.0 if side==0 else 312.0,clampf(elapsed/CORE_WINDOW,0.0,1.0)),362)
	return Vector2(360,362)


func target_center(part:int)->Vector2:
	if part==0:return _core_center()
	return _command_center() if part==side+1 else _relay_center()


func target_radius(part:int)->float:return 24.0 if part==0 else 20.0
func exposed(part:int)->bool:
	if hp[part]<=0:return false
	if part==0:return phase==Phase.OPEN or (phase==Phase.RELAY and _interrupted)
	return phase!=Phase.OPEN


func previous_contact_center(part:int,_prior:Vector2)->Vector2:return _old[part]


func first_moving_contact(start:Vector2,end:Vector2,t0:=0.0,t1:=1.0)->Vector2:
	var nearest:=INF;var target:=-1
	for part in hp.size():
		if not exposed(part):continue
		var center:=target_center(part);var old:=_old[part].lerp(center,t0);var current:=_old[part].lerp(center,t1)
		var fraction:=0.0 if (start-old).length_squared()<=target_radius(part)**2 else Geometry2D.segment_intersects_circle(start-old,end-current,Vector2.ZERO,target_radius(part))
		if fraction>=0.0 and fraction<nearest:nearest=fraction;target=part
	return Vector2(target,nearest)


func damage_part(target:int,damage:int)->void:
	var was:int=hp[target]
	super.damage_part(target,damage)
	if was<=0 or hp[target]>0 or target==0:return
	if target in _committed:late_interrupts+=1
	elif phase==Phase.COMMAND and target==side+1:_interrupted=true;early_interrupts+=1


func _emit_node(part:int)->void:
	var at:=target_center(part)+Vector2(0,20)
	_committed.append(part)
	for offset in [-13.0,13.0]:emit_sourced_bolt(at+Vector2(offset,0),Vector2.DOWN, StringName("pod_%d" % part))


func advance_pattern(delta:float)->void:
	for i in hp.size():_old[i]=target_center(i)
	elapsed+=delta
	match phase:
		Phase.COMMAND:
			if elapsed+0.000001>=COMMAND_LEAD:
				if hp[side+1]>0:_emit_node(side+1);command_volleys+=1
				else:_interrupted=true;flank_openings+=1
				phase=Phase.RELAY;elapsed=0.0
				# A disconnected flank hatch slides open on the announced
				# side boundary, not a target sweeping the entire ship.
				_old[0]=target_center(0)
		Phase.RELAY:
			if elapsed+0.000001>=RELAY_LEAD:
				if hp[2-side]>0:_emit_node(2-side);relay_volleys+=1
				elif _committed.is_empty():hull_volleys+=1;emit_sourced_bolt(Vector2(360,386),Vector2.DOWN, &"hull")
				phase=Phase.TRANSIT;elapsed=0.0;_old[0]=target_center(0)
		Phase.TRANSIT:
			if elapsed+0.000001>=TRANSIT:phase=Phase.OPEN;elapsed=0.0;openings+=1
		Phase.OPEN:
			if elapsed+0.000001>=CORE_WINDOW:
				cycles+=1;side=1-side;phase=Phase.COMMAND;elapsed=0.0;_committed.clear();_interrupted=false
				for i in hp.size():_old[i]=target_center(i)
	queue_redraw()


func seconds_until_center()->float:
	match phase:
		Phase.COMMAND:return maxf(0.0,COMMAND_LEAD-elapsed)+RELAY_LEAD+TRANSIT
		Phase.RELAY:return maxf(0.0,RELAY_LEAD-elapsed)+TRANSIT
		Phase.TRANSIT:return maxf(0.0,TRANSIT-elapsed)
	return 0.0


func proof()->Dictionary:
	return {"openings":openings,"flank_openings":flank_openings,"early_interrupts":early_interrupts,"late_interrupts":late_interrupts,"command_volleys":command_volleys,"relay_volleys":relay_volleys,"hull_volleys":hull_volleys,"cycles":cycles,"hp":hp.duplicate()}


func _draw()->void:
	var visual:Dictionary=get_node("/root/LocalProfile").profile.settings if is_inside_tree() else {}
	var ink:=Color.WHITE if visual.get("High contrast",false) else Color("ffcf81")
	var core:=target_center(0)
	draw_texture_rect(preload("res://rc/art/flagships/expert_armada_admiral.webp"),Rect2(Vector2(142,235),Vector2(436,225)),false)
	for part in [1,2]:
		var at:=target_center(part)
		draw_line(core,at,Color("8391b0"),8,true)
		draw_texture_rect(preload("res://rc/art/flagships/part_barrels.webp"),Rect2(at-Vector2.ONE*(target_radius(part)),Vector2.ONE*2.0*(target_radius(part))),false,Color.WHITE if hp[part]>0 else Color("646465"))
		draw_string(ThemeDB.fallback_font,at+Vector2(-65,-35),("COMMAND" if part==side+1 else "RELAY") if hp[part]>0 else "OFFLINE",HORIZONTAL_ALIGNMENT_CENTER,130,15,ink)
		var active:bool=(phase==Phase.COMMAND and part==side+1) or (phase==Phase.RELAY and part==2-side)
		if active and hp[part]>0:
			var final_x:=245.0 if side==0 else 475.0
			if phase==Phase.RELAY:final_x=at.x
			for offset in [-13.0,13.0]:
				draw_line(at+Vector2(offset,16),at+Vector2(offset,34),ink,4)
				draw_dashed_line(Vector2(final_x+offset,at.y+25),Vector2(final_x+offset,field_rect.end.y),ink,2,12,true,true)
	if phase==Phase.RELAY and hp[2-side]<=0 and _committed.is_empty():
		draw_dashed_line(Vector2(360,386),Vector2(360,field_rect.end.y),ink,3,10,true,true)
	draw_texture_rect(preload("res://rc/art/flagships/part_reactor.webp"),Rect2(core-Vector2.ONE*(target_radius(0)),Vector2.ONE*2.0*(target_radius(0))),false,Color.WHITE if exposed(0) else Color("63717d"))
	draw_arc(core,31,0,TAU,32,ink,2,true)
	var label:="FLANK HATCH OPEN" if phase==Phase.RELAY and _interrupted else ("CORE OPEN" if phase==Phase.OPEN else "CENTRAL CORE %.1fs"%seconds_until_center())
	draw_string(ThemeDB.fallback_font,core+Vector2(-140,75),label,HORIZONTAL_ALIGNMENT_CENTER,280,16,ink)
