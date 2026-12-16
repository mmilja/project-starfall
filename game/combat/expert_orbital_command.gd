extends "res://combat/terminal_encounter.gd"

## X08 dual-flank command craft. Center is exposed only after an actual
## optional support interrupt or a real committed side-lane attack.
enum Phase { TELL, EARLY_APPROACH, COMMITTED, OPEN }
const CORE_CENTER := Vector2(360,330)
const SUPPORTS := [Vector2(210,315),Vector2(510,315)]
const TELL_SECONDS := 1.6
const EARLY_FIRE := 0.65
const EARLY_OPEN := 1.95
const COMMITTED_OPEN := 1.45
const EARLY_WINDOW := 0.95
const COMMITTED_WINDOW := 0.80
const SIDE_OFFSETS := [-22.0,0.0,22.0]
var phase:=Phase.TELL
var elapsed:=0.0
var active_side:=0
var cycles:=0
var early_interrupts:=0
var committed_volleys:=0
var late_interrupts:=0
var early_volleys:=0
var openings:=0
var _early_fired:=false
var _early_path:=false


func _init()->void:
	hp=[32,6,6]


func target_center(part:int)->Vector2:
	return CORE_CENTER if part==0 else SUPPORTS[part-1]


func target_radius(part:int)->float:
	return 24.0 if part==0 else 20.0


func exposed(part:int)->bool:
	return hp[part]>0 and (phase==Phase.OPEN if part==0 else phase in [Phase.TELL,Phase.COMMITTED] and part==active_side+1)


func damage_part(target:int,damage:int)->void:
	var prior:int=hp[target]
	super.damage_part(target,damage)
	if target==active_side+1 and prior>0 and hp[target]==0:
		if phase==Phase.TELL:
			early_interrupts+=1
			_begin_early()
		elif phase==Phase.COMMITTED:
			late_interrupts+=1


func _begin_early()->void:
	phase=Phase.EARLY_APPROACH
	elapsed=0.0
	_early_fired=false
	_early_path=true


func _open()->void:
	phase=Phase.OPEN
	elapsed=0.0
	openings+=1


func advance_pattern(delta:float)->void:
	var before:=elapsed
	elapsed+=delta
	match phase:
		Phase.TELL:
			if hp[active_side+1]<=0:
				# A previously destroyed support cannot mint a free opening.
				# The craft's independent opposite approach still fires.
				_begin_early()
			elif elapsed+0.000001>=TELL_SECONDS:
				phase=Phase.COMMITTED;elapsed=0.0;_early_path=false
				committed_volleys+=1
				for offset in SIDE_OFFSETS:
					emit_sourced_bolt(SUPPORTS[active_side]+Vector2(offset,20),Vector2.DOWN, StringName("support_%d" % active_side))
		Phase.EARLY_APPROACH:
			if not _early_fired and before<EARLY_FIRE and elapsed+0.000001>=EARLY_FIRE:
				_early_fired=true;early_volleys+=1
				emit_sourced_bolt(SUPPORTS[1-active_side]+Vector2(0,20),Vector2.DOWN, StringName("support_%d" % (1-active_side)))
			if elapsed+0.000001>=EARLY_OPEN:_open()
		Phase.COMMITTED:
			if elapsed+0.000001>=COMMITTED_OPEN:_open()
		Phase.OPEN:
			if elapsed+0.000001>=(EARLY_WINDOW if _early_path else COMMITTED_WINDOW):
				cycles+=1;active_side=1-active_side;phase=Phase.TELL;elapsed=0.0
	queue_redraw()


func proof()->Dictionary:
	return {"early_interrupts":early_interrupts,"committed_volleys":committed_volleys,"late_interrupts":late_interrupts,"early_volleys":early_volleys,"openings":openings,"cycles":cycles,"hp":hp.duplicate()}


func _draw()->void:
	draw_texture_rect(preload("res://rc/art/flagships/expert_orbital_command.webp"),Rect2(Vector2(130,225),Vector2(460,177)),false)
	for i in 2:
		var at:Vector2=SUPPORTS[i]
		var ink:=Color("f7c77d") if exposed(i+1) else Color("273241")
		draw_circle(at,20,ink);draw_arc(at,25,0,TAU,32,Color.WHITE if exposed(i+1) else Color("8ba1af"),2,true)
		draw_texture_rect(preload("res://rc/art/flagships/part_barrels.webp"),Rect2(at-Vector2.ONE*(target_radius(i+1)),Vector2.ONE*2.0*(target_radius(i+1))),false,Color.WHITE if hp[i+1]>0 else Color("646465"))
		draw_string(ThemeDB.fallback_font,at+Vector2(-55,45),("SUPPORT" if hp[i+1]>0 else "DISABLED"),HORIZONTAL_ALIGNMENT_CENTER,110,15)
	draw_texture_rect(preload("res://rc/art/flagships/part_reactor.webp"),Rect2(CORE_CENTER-Vector2.ONE*(target_radius(0)),Vector2.ONE*2.0*(target_radius(0))),false,Color.WHITE if exposed(0) else Color("63717d"))
	var core_label:="CORE OPEN" if exposed(0) else "CORE SEALED"
	# Actual center exposure timing is visible before it begins; slower
	# firing patterns can commit a ray while crossing instead of waiting
	# for a window too short for the projectile's flight.
	if phase in [Phase.EARLY_APPROACH,Phase.COMMITTED]:
		var duration:=EARLY_OPEN if phase==Phase.EARLY_APPROACH else COMMITTED_OPEN
		var remaining:=maxf(0.0,duration-elapsed)
		core_label="CORE OPENS %.1fs"%remaining
		draw_arc(CORE_CENTER,30,-PI/2,-PI/2+TAU*clampf(elapsed/duration,0.0,1.0),32,Color.WHITE,3,true)
	draw_string(ThemeDB.fallback_font,CORE_CENTER+Vector2(-95,65),core_label,HORIZONTAL_ALIGNMENT_CENTER,190,16)
	if phase in [Phase.TELL,Phase.EARLY_APPROACH]:
		var side:=active_side if phase==Phase.TELL else 1-active_side
		var point:Vector2=SUPPORTS[side]+Vector2(0,20)
		var width:=44.0 if phase==Phase.TELL else 8.0
		for x in [point.x-width,point.x+width]:
			draw_dashed_line(Vector2(x,point.y),Vector2(x,field_rect.end.y),Color("ffd19a"),3,10,true,true)
		var label:="INTERRUPT SUPPORT OR CROSS" if phase==Phase.TELL else "OPPOSITE APPROACH"
		draw_string(ThemeDB.fallback_font,Vector2(point.x-140,760),label,HORIZONTAL_ALIGNMENT_CENTER,280,16)
