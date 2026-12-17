extends "res://combat/terminal_encounter.gd"

## Independent ordered brood nodes. An early kill cancels that node's
## announced volley only. Previously emitted bolts do not belong to a
## live node and cannot be removed by its late destruction.
enum Phase { FIRST, SECOND, TRANSIT, OPEN }
const NODES:=[Vector2(225,312),Vector2(495,312)]
const CORE:=Vector2(360,367)
const LEAD:=1.3
const TRANSIT:=0.65
const WINDOW:=1.5
var phase:=Phase.FIRST
var elapsed:=0.0
var first_side:=0
var active_side:=0
var cycles:=0
var openings:=0
var committed_volleys:=0
var early_interrupts:=0
var late_interrupts:=0
var fallback_volleys:=0
var _committed:Array[int]=[]
var _cancelled:Array[int]=[]


func _init()->void:
	hp=[34,7,7]


func configure_core_campaign_hull(source:Dictionary)->void:
	if outcome==Outcome.FIGHTING and hp==[34,7,7] and source.get("ok",false) and source.get("route","")=="the_hive" and source.get("mode") in [&"expert", &"expert_bullet"]:
		hp[0]=44


func target_center(part:int)->Vector2:return CORE if part==0 else NODES[part-1]
func target_radius(part:int)->float:return 24.0 if part==0 else 20.0
func exposed(part:int)->bool:
	return hp[part]>0 and (phase==Phase.OPEN if part==0 else phase!=Phase.OPEN)


func damage_part(target:int,damage:int)->void:
	var was:int=hp[target]
	super.damage_part(target,damage)
	if target==0 or was<=0 or hp[target]>0:return
	if target in _committed:
		late_interrupts+=1
	elif phase in [Phase.FIRST,Phase.SECOND]:
		early_interrupts+=1;_cancelled.append(target)


func _commit()->void:
	var part:=active_side+1
	if hp[part]>0:
		_committed.append(part);committed_volleys+=1
		var at:=target_center(part)+Vector2(0,20)
		for offset in [-14.0,14.0]:emit_sourced_bolt(at+Vector2(offset,0),Vector2.DOWN, StringName("node_%d" % part))
	elif phase==Phase.SECOND and _committed.is_empty():
		# When both independent nodes are absent, the hull's own clearly
		# marked central discharge preserves a repeated danger decision.
		fallback_volleys+=1
		emit_sourced_bolt(CORE+Vector2(0,24),Vector2.DOWN, &"hull")


func advance_pattern(delta:float)->void:
	elapsed+=delta
	match phase:
		Phase.FIRST:
			if elapsed+0.000001>=LEAD:
				_commit();phase=Phase.SECOND;active_side=1-first_side;elapsed=0.0
		Phase.SECOND:
			if elapsed+0.000001>=LEAD:
				_commit();phase=Phase.TRANSIT;elapsed=0.0
		Phase.TRANSIT:
			if elapsed+0.000001>=TRANSIT:phase=Phase.OPEN;elapsed=0.0;openings+=1
		Phase.OPEN:
			if elapsed+0.000001>=WINDOW:
				cycles+=1;first_side=1-first_side;active_side=first_side;phase=Phase.FIRST;elapsed=0.0;_committed.clear();_cancelled.clear()
	queue_redraw()


func seconds_until_core()->float:
	match phase:
		Phase.FIRST:return maxf(0.0,LEAD-elapsed)+LEAD+TRANSIT
		Phase.SECOND:return maxf(0.0,LEAD-elapsed)+TRANSIT
		Phase.TRANSIT:return maxf(0.0,TRANSIT-elapsed)
	return 0.0


func proof()->Dictionary:
	return {"openings":openings,"committed_volleys":committed_volleys,"early_interrupts":early_interrupts,"late_interrupts":late_interrupts,"fallback_volleys":fallback_volleys,"cycles":cycles,"hp":hp.duplicate()}


func _draw()->void:
	var visual:Dictionary=get_node("/root/LocalProfile").profile.settings if is_inside_tree() else {}
	var ink:=Color.WHITE if visual.get("High contrast",false) else Color("ffcf81")
	draw_texture_rect(preload("res://rc/art/flagships/expert_hive_sovereign.webp"),Rect2(Vector2(130,245),Vector2(460,210)),false)
	for i in 2:
		var at:Vector2=NODES[i]
		var alive:bool=hp[i+1]>0
		draw_texture_rect(preload("res://rc/art/flagships/part_organ.webp"),Rect2(at-Vector2.ONE*(target_radius(i+1)),Vector2.ONE*2.0*(target_radius(i+1))),false,Color.WHITE if alive else Color("646465"))
		draw_arc(at,28,0,TAU,32,ink if alive else Color("596356"),2,true)
		draw_string(ThemeDB.fallback_font,at+Vector2(-70,-34),"ORDER %d"%(1 if i==first_side else 2) if alive else "OFFLINE",HORIZONTAL_ALIGNMENT_CENTER,140,16,ink)
		if phase in [Phase.FIRST,Phase.SECOND] and i==active_side and alive:
			for offset in [-14.0,14.0]:
				draw_line(at+Vector2(offset,20),at+Vector2(offset,36),ink,5)
				draw_dashed_line(at+Vector2(offset,36),Vector2(at.x+offset,field_rect.end.y),ink,2,12,true,true)
	if phase==Phase.SECOND and hp[active_side+1]<=0 and _committed.is_empty():
		draw_dashed_line(CORE+Vector2(0,24),Vector2(CORE.x,field_rect.end.y),ink,3,10,true,true)
		draw_arc(CORE,35,0,TAU,32,ink,4,true)
	draw_texture_rect(preload("res://rc/art/flagships/part_reactor.webp"),Rect2(CORE-Vector2.ONE*(target_radius(0)),Vector2.ONE*2.0*(target_radius(0))),false,Color.WHITE if exposed(0) else Color("63717d"))
	draw_arc(CORE,31,0,TAU,32,ink,2,true)
	var label:="CORE OPEN" if exposed(0) else "CORE OPENS %.1fs"%seconds_until_core()
	draw_string(ThemeDB.fallback_font,CORE+Vector2(-135,75),label,HORIZONTAL_ALIGNMENT_CENTER,270,16,ink)
