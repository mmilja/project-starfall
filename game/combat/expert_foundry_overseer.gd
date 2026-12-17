extends "res://combat/terminal_encounter.gd"

## X09 distinct rotating foundry geometry. The side emitter's announced
## immutable rail either commits or is actually interrupted. The
## independent narrow heat-discharge lane is not that canceled rail.
const Rail:=preload("res://combat/encounters/rail_pulse.gd")
const WorldProjector := preload("res://combat/world_projector.gd")
var _main_projectors: Array[WorldProjector] = [
	WorldProjector.new(&"expert_foundry/left_relay", Vector2(210, 0), WorldProjector.Kind.RAIL),
	WorldProjector.new(&"expert_foundry/right_relay", Vector2(510, 0), WorldProjector.Kind.RAIL),
]
var _heat_projectors: Array[WorldProjector] = [
	WorldProjector.new(&"expert_foundry/right_heat_duct", Vector2(620, 0), WorldProjector.Kind.DEBRIS_HATCH),
	WorldProjector.new(&"expert_foundry/left_heat_duct", Vector2(100, 0), WorldProjector.Kind.DEBRIS_HATCH),
]
enum Phase { WARNING, COMMITTED, HEAT_WARNING, HEAT_PULSE, COOLDOWN, OPEN }
const EMITTERS:=[Vector2(218,310),Vector2(502,310)]
const VENTS:=[Vector2(230,370),Vector2(490,370)]
const WARNING_SECONDS:=1.65
const RAIL_SECONDS:=0.80
const HEAT_WARNING_SECONDS:=0.85
const HEAT_SECONDS:=0.45
const COOLDOWN_SECONDS:=0.30
const WINDOW:=1.12
var phase:=Phase.WARNING
var elapsed:=0.0
var side:=0
var vent_side:=1
var cycles:=0
var early_interrupts:=0
var committed_rails:=0
var late_interrupts:=0
var early_heat_rails:=0
var openings:=0
var _rail:Resource
var _committed:Resource
var _cancelled:Resource
var _serial:=0


func _init()->void:
	hp=[30,7,7]
	_new_warning()


func configure_core_campaign_hull(source:Dictionary)->void:
	if outcome==Outcome.FIGHTING and hp==[30,7,7] and source.get("ok",false) and source.get("route","")=="dead_colony" and source.get("mode") in [&"expert",&"expert_bullet"]:
		hp[0]=60


func _new_warning()->void:
	phase=Phase.WARNING;elapsed=0.0
	vent_side=1-side
	_rail=Rail.new()
	_rail.attack_id=StringName("foundry_emitter_%d"%cycles)
	_rail.left=0.0 if side==0 else 300.0
	_rail.right=420.0 if side==0 else 720.0
	_rail.escape_x=600.0 if side==0 else 120.0
	_rail.warning_seconds=WARNING_SECONDS;_rail.active_seconds=RAIL_SECONDS
	_committed=null


func _begin_heat()->void:
	_cancelled=_rail
	vent_side=side
	phase=Phase.HEAT_WARNING;elapsed=0.0
	# Independent vent discharge threatens the opposite outer flank,
	# leaving the disabled-emitter vent approach open.
	_rail=Rail.new();_rail.attack_id=StringName("foundry_heat_%d"%cycles)
	_rail.left=520.0 if side==0 else 0.0
	_rail.right=720.0 if side==0 else 200.0
	_rail.escape_x=120.0 if side==0 else 600.0
	_rail.warning_seconds=HEAT_WARNING_SECONDS;_rail.active_seconds=HEAT_SECONDS


func target_center(part:int)->Vector2:return VENTS[vent_side] if part==0 else EMITTERS[part-1]
func target_radius(part:int)->float:return 24.0 if part==0 else 20.0


func exposed(part:int)->bool:
	return hp[part]>0 and (phase==Phase.OPEN if part==0 else phase in [Phase.WARNING,Phase.COMMITTED] and part==side+1)


func damage_part(target:int,damage:int)->void:
	var prior:int=hp[target]
	super.damage_part(target,damage)
	if target==side+1 and prior>0 and hp[target]==0:
		if phase==Phase.WARNING:
			early_interrupts+=1;_begin_heat()
		elif phase==Phase.COMMITTED:
			late_interrupts+=1


func active_pressure_rail()->Resource:
	return _committed if phase in [Phase.COMMITTED,Phase.HEAT_PULSE] else null


func pressure_rail_serial()->int:return _serial


func advance_pattern(delta:float)->void:
	elapsed+=delta
	match phase:
		Phase.WARNING:
			if hp[side+1]<=0:_begin_heat()
			elif elapsed+0.000001>=WARNING_SECONDS:
				phase=Phase.COMMITTED;elapsed=0.0
				_committed=_rail;_serial+=1;committed_rails+=1
		Phase.COMMITTED:
			if elapsed+0.000001>=RAIL_SECONDS:
				phase=Phase.COOLDOWN;elapsed=0.0
		Phase.HEAT_WARNING:
			if elapsed+0.000001>=HEAT_WARNING_SECONDS:
				phase=Phase.HEAT_PULSE;elapsed=0.0
				_committed=_rail;_serial+=1;early_heat_rails+=1
		Phase.HEAT_PULSE:
			if elapsed+0.000001>=HEAT_SECONDS:
				phase=Phase.COOLDOWN;elapsed=0.0
		Phase.COOLDOWN:
			if elapsed+0.000001>=COOLDOWN_SECONDS:
				phase=Phase.OPEN;elapsed=0.0;openings+=1
		Phase.OPEN:
			if elapsed+0.000001>=WINDOW:
				cycles+=1;side=1-side;_new_warning()
	queue_redraw()


func proof()->Dictionary:
	return {"early_interrupts":early_interrupts,"committed_rails":committed_rails,"late_interrupts":late_interrupts,"early_heat_rails":early_heat_rails,"openings":openings,"cycles":cycles,"hp":hp.duplicate()}


func seconds_until_vent()->float:
	match phase:
		Phase.WARNING:return maxf(0.0,WARNING_SECONDS-elapsed)+RAIL_SECONDS+COOLDOWN_SECONDS
		Phase.COMMITTED:return maxf(0.0,RAIL_SECONDS-elapsed)+COOLDOWN_SECONDS
		Phase.HEAT_WARNING:return maxf(0.0,HEAT_WARNING_SECONDS-elapsed)+HEAT_SECONDS+COOLDOWN_SECONDS
		Phase.HEAT_PULSE:return maxf(0.0,HEAT_SECONDS-elapsed)+COOLDOWN_SECONDS
		Phase.COOLDOWN:return maxf(0.0,COOLDOWN_SECONDS-elapsed)
	return 0.0


func _draw()->void:
	var visual:Dictionary=threat_visual()
	if core_threat_sources:
		for projector in _main_projectors + _heat_projectors:
			projector.draw(self, visual.get("High contrast", false))
	if phase in [Phase.WARNING,Phase.COMMITTED,Phase.HEAT_WARNING,Phase.HEAT_PULSE]:
		var live := active_pressure_rail() != null
		_rail.draw(self,field_rect.end.y,live,visual)
		if core_threat_sources:
			var heat := phase in [Phase.HEAT_WARNING, Phase.HEAT_PULSE]
			var projector := _heat_projectors[side] if heat else _main_projectors[side]
			var controller: Vector2 = VENTS[side] if heat else EMITTERS[side]
			var ink := Color.WHITE if visual.get("High contrast", false) else Color("ff9c6a") if live else Color("ffe399")
			# The installed relay holds the committed rail independently of its controller.
			# Only draw a powering link from a real live part, or the independent heat vent.
			if heat or hp[side + 1] > 0:
				draw_dashed_line(controller, projector.muzzle, ink, 2, 8)
			projector.draw(self, visual.get("High contrast", false), ink)
	draw_texture_rect(preload("res://rc/art/flagships/expert_foundry_overseer.webp"),Rect2(Vector2(130,250),Vector2(460,165)),false)
	for i in 2:
		var at:Vector2=EMITTERS[i]
		draw_texture_rect(preload("res://rc/art/flagships/part_barrels.webp"),Rect2(at-Vector2.ONE*(target_radius(i+1)),Vector2.ONE*2.0*(target_radius(i+1))),false,Color.WHITE if exposed(i+1) else Color("76655e"))
		draw_string(ThemeDB.fallback_font,at+Vector2(-60,35),"EMITTER" if hp[i+1]>0 else "OFFLINE",HORIZONTAL_ALIGNMENT_CENTER,120,15)
	for i in 2:
		var at:Vector2=VENTS[i]
		draw_texture_rect(preload("res://rc/art/flagships/part_vent.webp"),Rect2(at-Vector2.ONE*(target_radius(0)),Vector2.ONE*2.0*(target_radius(0))),false,Color.WHITE if i==vent_side and exposed(0) else Color("63717d"))
		if i==vent_side:draw_arc(at,30,0,TAU,32,Color.WHITE,2,true)
	var label:="VENT OPEN" if exposed(0) else "VENT %.1fs"%seconds_until_vent()
	if phase==Phase.WARNING:label+=" · STOP OR DODGE"
	elif phase in [Phase.HEAT_WARNING,Phase.HEAT_PULSE]:label+=" · HEAT"
	elif phase==Phase.COMMITTED:label+=" · RAIL LOCKED"
	var label_width:=minf(300.0,field_rect.size.x-24.0)
	var label_x:=clampf(VENTS[vent_side].x-label_width*0.5,field_rect.position.x+12.0,field_rect.end.x-label_width-12.0)
	draw_string(ThemeDB.fallback_font,Vector2(label_x,VENTS[vent_side].y+70.0),label,HORIZONTAL_ALIGNMENT_CENTER,label_width,16)
