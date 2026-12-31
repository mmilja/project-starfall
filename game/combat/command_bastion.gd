extends "res://combat/terminal_encounter.gd"

@onready var _ceramic_hull := load("res://rc/art/flagships/command_bastion.webp") as Texture2D

const ArmadaFittings := preload("res://rc/armada_fittings.gd")

enum Cycle { AMBUSH, LINK, CURVE }
const NAMES := ["Ambush", "Linked fire", "Gravity curve"]
const CENTERS := [Vector2(360, 338), Vector2(260, 300), Vector2(452, 298), Vector2(322, 278)]
const LEAD := 1.4
const SECOND := 1.95
const OPEN := 3.1
const PERIOD := 5.5
var cycle := Cycle.AMBUSH
var elapsed := 0.0
var _completed_cycles := 0
var _first_window_end := INF
var _first_flank_comparison := false
var curve := SortieCurve.new(false)
var repeated_curve:SortieCurve
const RC2_SHIFT:=100.0
const RC2_SPEED:=180.0
var _current_opening_with_active_mount:=INF
var rc2_offset:=0.0
var rc2_destination:=-RC2_SHIFT


func _init() -> void:
	hp = [24, 3, 3, 3]


func target_center(part: int) -> Vector2:
	if rc2_redesign:return CENTERS[part]+Vector2(rc2_offset,0.0)
	if part == 0 and _first_flank_comparison and _completed_cycles == 0 and exposed(0):
		return CENTERS[0] + Vector2(-60, 0)
	return CENTERS[part]


func target_radius(part: int) -> float:
	return 24.0 if part == 0 else 18.0


func configure_core_campaign_mounts(source:Dictionary)->void:
	if outcome==Outcome.FIGHTING and hp==[24,3,3,3] and source.get("ok",false) and source.get("route","")=="final_armada" and source.get("mode") in [&"normal", &"bullet"]:
		hp[0]=36
		_current_opening_with_active_mount=.95


func exposed(part: int) -> bool:
	if hp[part]<=0:return false
	if part!=0:return true
	if elapsed<OPEN or (_completed_cycles==0 and elapsed>=_first_window_end):return false
	return cycle==Cycle.CURVE or hp[cycle+1]==0 or elapsed<OPEN+_current_opening_with_active_mount


## One isolated C11 comparison; nothing calls this in an ordinary run.
## Attack schedules and subsequent windows are deliberately unchanged.
func compare_short_first_opening(until: float) -> void:
	if _completed_cycles == 0 and elapsed < LEAD:
		_first_window_end = clampf(until, OPEN, PERIOD)


## N01 fixture-only comparison; no change to the opening duration or attacks.
## A sealed preview has no target contact. Later windows use the stock center.
func compare_first_flank_opening() -> void:
	if _completed_cycles == 0 and elapsed < LEAD and is_inf(_first_window_end):
		_first_flank_comparison = true


func _rc2_curve_source()->void:
	var reverse:=_completed_cycles%2==1
	curve=SortieCurve.new(reverse)
	var source:=target_center(3)
	curve.origin=Vector2(720.0-source.x if reverse else source.x,source.y)
	curve.emitter_id=&"bastion_gravity_mount"
	curve.visual_source_owner=curve.emitter_id

func advance_pattern(delta: float) -> void:
	# Relocate the actual fitted hull after both existing committing
	# boundaries, before exposing the next flank. Live projectiles stay
	# immutable and warning/attack clocks retain the historical duration.
	if rc2_redesign and elapsed>=SECOND and elapsed<OPEN:
		rc2_offset=move_toward(rc2_offset,rc2_destination,RC2_SPEED*minf(delta,OPEN-elapsed))
	var before := elapsed
	elapsed += delta
	if hp[cycle + 1] > 0:
		if firing_rate_multiplier==2:
			# The second gravity tell starts early enough to preserve the
			# full lead and commit before the original relocation begins.
			if cycle==Cycle.CURVE and before<SECOND-LEAD and elapsed>=SECOND-LEAD:
				repeated_curve=SortieCurve.new(curve.mirrored)
				if rc2_redesign:
					var mount:=target_center(3)
					repeated_curve.origin=Vector2(720.0-mount.x if repeated_curve.mirrored else mount.x,mount.y)
					repeated_curve.emitter_id=&"bastion_gravity_mount"
					repeated_curve.visual_source_owner=repeated_curve.emitter_id
			var interleave:=(SECOND-LEAD)*.5*firing_interval_scale
			if before<LEAD+interleave and elapsed>=LEAD+interleave:
				if cycle==Cycle.AMBUSH:emit_sourced_bolt(ambush_exit(),Vector2.DOWN,&"ambush_wraith_muzzle")
				elif cycle==Cycle.LINK:emit_sourced_bolt(target_center(2),Vector2.DOWN,&"link_mount")
			if cycle==Cycle.LINK and before<LEAD+1.5*(SECOND-LEAD)*firing_interval_scale and elapsed>=LEAD+1.5*(SECOND-LEAD)*firing_interval_scale:
				emit_sourced_bolt(target_center(2)+Vector2.RIGHT*58,Vector2.DOWN,&"link_outboard_mount")
			if cycle==Cycle.CURVE and before<SECOND and elapsed>=SECOND and repeated_curve!=null:
				repeated_curve.launched_at=run.elapsed_time
				if rc2_redesign:emit_sourced_curve(repeated_curve,&"gravity_mount")
				else:emit_sourced_curve(repeated_curve,&"remote_gravity_relay",ThreatSource.Kind.WORLD_FIXTURE)
				repeated_curve=null
		if before < LEAD and elapsed >= LEAD:
			match cycle:
				Cycle.AMBUSH:
					emit_sourced_bolt(ambush_exit(), Vector2.DOWN, &"ambush_wraith_muzzle")
				Cycle.LINK:
					emit_sourced_bolt(target_center(2), Vector2.DOWN, &"link_mount")
				Cycle.CURVE:
					if rc2_redesign:curve.launched_at=run.elapsed_time
					if rc2_redesign:
						emit_sourced_curve(curve, &"gravity_mount")
					else:
						emit_sourced_curve(curve, &"remote_gravity_relay", ThreatSource.Kind.WORLD_FIXTURE)
		if cycle == Cycle.LINK and before < LEAD+(SECOND-LEAD)*firing_interval_scale and elapsed >= LEAD+(SECOND-LEAD)*firing_interval_scale:
			emit_sourced_bolt(target_center(2) + Vector2.RIGHT * 58, Vector2.DOWN, &"link_outboard_mount")
	if hp[cycle+1]<=0:repeated_curve=null
	if elapsed >= PERIOD:
		repeated_curve=null
		elapsed -= PERIOD
		_completed_cycles += 1
		cycle = (cycle + 1) % NAMES.size()
		if rc2_redesign:
			rc2_destination=-rc2_destination
			if cycle==Cycle.CURVE:_rc2_curve_source()
	queue_redraw()


func ambush_exit() -> Vector2:
	return Vector2(300, 485)


func _draw() -> void:
	var core := target_center(0)
	if rc2_redesign:_draw_rc2_flagship()
	else:
		draw_colored_polygon(PackedVector2Array([Vector2(195, 201), Vector2(350, 267),
			Vector2(515, 234), Vector2(512, 316), Vector2(408, 309), Vector2(360, 377),
			Vector2(310, 314), Vector2(233, 328)]), Color("#475870"))
	for part in range(1, 4):
		var at := target_center(part)
		var tint := Color("#ffd18a") if part == cycle + 1 else Color("#9bb7ca")
		if rc2_redesign:
			var roles: Array[StringName] = [&"bay",&"relay",&"curve"]
			var ink := Color.WHITE if threat_visual().get("High contrast",false) else Color("ffd18a")
			ArmadaFittings.draw_mount(self,at,target_radius(part),roles[part-1],hp[part]>0,cycle+1==part,ink)
		else:
			draw_texture_rect(preload("res://rc/art/flagships/part_barrels.webp"),Rect2(at-Vector2.ONE*(target_radius(part)),Vector2.ONE*2.0*(target_radius(part))),false,tint if hp[part]>0 else Color("646465"))
			draw_string(ThemeDB.fallback_font, at + Vector2(-65, -24), NAMES[part - 1], HORIZONTAL_ALIGNMENT_CENTER, 130, 16)
	if _first_flank_comparison and _completed_cycles == 0:
		var flank := CENTERS[0] + Vector2(-60, 0)
		draw_line(CENTERS[0], flank, Color("#9bb7ca"), 6.0)
		draw_circle(flank, target_radius(0), Color("#475870"), true)
		draw_arc(flank, target_radius(0), 0.0, TAU, 40, Color("#ffd18a"), 2.0)
		if not exposed(0):
			draw_string(ThemeDB.fallback_font, flank + Vector2(-60, 43), "NEXT CORE", HORIZONTAL_ALIGNMENT_CENTER, 120, 15)
	if rc2_redesign:
		ArmadaFittings.draw_mount(self,core,target_radius(0),&"core",hp[0]>0,exposed(0),Color.WHITE if threat_visual().get("High contrast",false) else Color("a1ffe1"))
	else:
		draw_texture_rect(preload("res://rc/art/flagships/part_reactor.webp"),Rect2(core-Vector2.ONE*(target_radius(0)),Vector2.ONE*2.0*(target_radius(0))),false,Color.WHITE if exposed(0) else Color("63717d"))
	var label := "CORE OPEN" if exposed(0) else "%s · core sealed" % NAMES[cycle]
	draw_string(ThemeDB.fallback_font, core + Vector2(-95, 66), label, HORIZONTAL_ALIGNMENT_CENTER, 190, 17)
	if hp[cycle + 1] == 0:
		return
	if cycle == Cycle.AMBUSH and elapsed < LEAD + 0.4:
		var exit := ambush_exit()
		AmbushEvent.draw_exit(self, exit.y, true, field_rect)
		var reveal := smoothstep(0.25, LEAD, elapsed)
		var scout := Vector2(field_rect.position.x, exit.y).lerp(exit, reveal)
		draw_texture_rect(preload("res://art/enemies/wraith.png"), Rect2(scout - Vector2(22, 22), Vector2(44, 44)), false)
	if cycle == Cycle.CURVE:
		if elapsed < LEAD:
			draw_line(target_center(3), curve.position_at(0), Color("#ffe3a0"), 3)
			curve.draw_warning(self, threat_visual() if core_threat_sources else {})
		if repeated_curve!=null and elapsed<SECOND:
			draw_line(target_center(3),repeated_curve.position_at(0),Color("#ffe3a0"),3)
			repeated_curve.draw_warning(self,threat_visual() if core_threat_sources else {})
	else:
		for index in (2 if cycle == Cycle.LINK else 1):
			if elapsed >= (LEAD if index == 0 else LEAD+(SECOND-LEAD)*firing_interval_scale)+((SECOND-LEAD)*.5*firing_interval_scale if firing_rate_multiplier==2 else 0.0):
				continue
			var origin := ambush_exit() if cycle == Cycle.AMBUSH else target_center(2) + Vector2.RIGHT * 58 * index
			draw_line(origin, Vector2(origin.x, 870), Color("#edbd85"), 2)
			draw_string(ThemeDB.fallback_font, Vector2(origin.x + 8, 765), str(index + 1) if cycle == Cycle.LINK else "EXIT")


func _draw_rc2_flagship()->void:
	draw_texture_rect(_ceramic_hull,Rect2(Vector2(205.0+rc2_offset,174.0),Vector2(310.0,226.0)),false)
	var link:=target_center(2)+Vector2.RIGHT*58
	draw_line(target_center(2),link,Color("435a70"),3,true)
	const Projectors := preload("res://combat/world_projector.gd")
	var battery := Projectors.new(&"command_bastion/link_outboard_mount", link, Projectors.Kind.ARMADA_BATTERY)
	battery.draw(self, threat_visual().get("High contrast", false), Color("ffe399") if hp[2] > 0 and cycle == Cycle.LINK and elapsed < SECOND else Color.TRANSPARENT)
