extends "res://combat/terminal_encounter.gd"

const HorizonFittings := preload("res://rc/horizon_fittings.gd")

const LEAD := 1.25
const OPEN_AT := LEAD + SortieCurve.DURATION
const CYCLE := OPEN_AT + 2.0
var cycle := 0
var elapsed := 0.0
var preview := SortieCurve.new(false)
const RC2_SHIFT:=86.0
const RC2_SPEED:=110.0
var core_travel_speed:=RC2_SPEED
var core_open_window:=2.0
var early_open_when_disarmed:=false
var _curve_committed_this_cycle:=false
var rc2_offset:=0.0


func _init() -> void:
	hp = [24, 5]


func configure_core_campaign_hull(source:Dictionary)->void:
	if outcome==Outcome.FIGHTING and hp==[24,5] and source.get("ok",false) and source.get("route","")=="event_horizon" and source.get("mode") in [&"normal", &"bullet"]:
		hp[0]=36


func target_center(part: int) -> Vector2:
	var center:=Vector2(360,355) if part==0 else Vector2(460,285)
	return center+Vector2(rc2_offset,0) if rc2_redesign else center


func target_radius(part: int) -> float:
	return 24.0 if part == 0 else 20.0


func opening_at()->float:
	return LEAD if early_open_when_disarmed and hp[1]<=0 and not _curve_committed_this_cycle else OPEN_AT

func cycle_duration()->float:
	return opening_at()+core_open_window

func exposed(part: int) -> bool:
	return hp[part] > 0 and (part == 1 or elapsed >= opening_at())


func salvage_names() -> Dictionary:
	return {1: "Flux Regulator"}


func salvage_ids() -> Dictionary:
	return {1: &"flux_regulator"}


func _rc2_prepare_source()->void:
	if preview==null:return
	if hp[1]<=0:
		preview=null
		return
	var actual:=target_center(1)
	preview.origin=Vector2(720.0-actual.x if preview.mirrored else actual.x,actual.y)
	preview.emitter_id=&"custodian_regulator"
	preview.visual_source_owner=preview.emitter_id

func advance_pattern(delta: float) -> void:
	if rc2_redesign:
		# The actual regulator remains fixed throughout warning/commit.
		# A physical destruction can interrupt the pending warning only.
		if elapsed<LEAD*float(firing_rate_multiplier):_rc2_prepare_source()
		if elapsed>=opening_at():
			var target:=RC2_SHIFT if cycle%2==0 else -RC2_SHIFT
			rc2_offset=move_toward(rc2_offset,target,core_travel_speed*minf(delta,maxf(0.0,cycle_duration()-elapsed)))
	var before := elapsed
	elapsed += delta
	if before < LEAD and elapsed >= LEAD and preview != null:
		_curve_committed_this_cycle=true
		if rc2_redesign:preview.launched_at=run.elapsed_time
		if rc2_redesign:
			emit_sourced_curve(preview, &"regulator")
		else:
			emit_sourced_curve(preview, &"remote_regulator_relay", ThreatSource.Kind.WORLD_FIXTURE)
		preview = null
		if firing_rate_multiplier==2 and hp[1]>0:
			preview=SortieCurve.new(cycle%2==1)
			if rc2_redesign:_rc2_prepare_source()
	if firing_rate_multiplier==2 and before<2*LEAD and elapsed>=2*LEAD and preview!=null:
		if hp[1]>0:
			if rc2_redesign:
				preview.launched_at=run.elapsed_time
				emit_sourced_curve(preview,&"regulator")
			else:emit_sourced_curve(preview,&"remote_regulator_relay",ThreatSource.Kind.WORLD_FIXTURE)
		preview=null
	if elapsed >= cycle_duration():
		elapsed -= cycle_duration()
		cycle += 1
		_curve_committed_this_cycle=false
		if hp[1] > 0:
			preview = SortieCurve.new(cycle % 2 == 1)
			if rc2_redesign:_rc2_prepare_source()
	queue_redraw()


func _draw() -> void:
	if preview != null:
		if core_threat_sources and hp[1] > 0 and not rc2_redesign:
			draw_dashed_line(target_center(1), preview.position_at(0), Color.WHITE if threat_visual().get("High contrast", false) else Color("ffe3a0"), 2, 8)
		preview.draw_warning(self, threat_visual() if core_threat_sources else {})
	var core := target_center(0)
	if rc2_redesign:
		_draw_rc2_chassis()
		var energy := Color.WHITE if threat_visual().get("High contrast", false) else Color("e4c690")
		HorizonFittings.draw_mount(self,core,target_radius(0),&"core",hp[0]>0,exposed(0),energy)
		HorizonFittings.draw_mount(self,target_center(1),target_radius(1),&"lens",hp[1]>0,preview!=null and hp[1]>0,energy)
		draw_string(ThemeDB.fallback_font,core+Vector2(-40,48),"Core open" if exposed(0) else "Core sealed")
	else:
		draw_line(core, target_center(1), Color("#716281"), 12)
		draw_circle(core, 31, Color("#39304b"))
		draw_texture_rect(preload("res://rc/art/flagships/part_reactor.webp"),Rect2(core-Vector2.ONE*(target_radius(0)),Vector2.ONE*2.0*(target_radius(0))),false,Color.WHITE if exposed(0) else Color("63717d"))
		draw_string(ThemeDB.fallback_font, core + Vector2(-40, 48), "Core open" if exposed(0) else "Core sealed")
		draw_texture_rect(preload("res://art/event_horizon/emitter.svg"), Rect2(target_center(1) - Vector2(32, 24), Vector2(64, 48)), false, Color.WHITE if hp[1] > 0 else Color.DIM_GRAY)


func _draw_rc2_chassis()->void:
	HorizonFittings.draw_chassis(self,target_center(0),false)
