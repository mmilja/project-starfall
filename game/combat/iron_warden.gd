extends "res://combat/terminal_encounter.gd"

const Cannon = preload("res://shared/pulse_cannon.gd")
enum Part { CORE, PLASMA, MISSILE, SHIELD }
enum Beat { PLASMA_WARNING, SWEEP, REST_ONE, MISSILE_WARNING, VOLLEY, REST_TWO, PROTECT, OPEN }

const PLASMA_MOUNT := preload("res://art/orbital/sprites/boss/plasma_cannon.png")
const WRECK := preload("res://art/orbital/sprites/boss/mount_wreck.svg")
const NAMES := ["Core", "Plasma", "Missile", "Shield"]
const CENTERS := [Vector2(360, 362), Vector2(302, 305), Vector2(418, 305), Vector2(405, 231)]
const RADII := [23.0, 23.0, 20.0, 14.0]
const MAX_HP := [20, 8, 8, 8]
const DURATIONS := [1.3, 1.0, 1.4, 1.2, 0.65, 1.4, 1.0, 1.1]
const FIELD := Rect2(0, 0, 720, 960)
const LANE_HALF_WIDTH := 34.0
const WARN := Color("#ffcc77")
const LIVE := Color("#ff7971")
const EXPOSED := Color("#9ce4db")

@onready var standalone := ship == null
var muzzle: Marker2D
var cannon := Cannon.new()
var beat := Beat.PLASMA_WARNING
var elapsed := 0.0
var missile_lane := 360.0
var contacted := false
const RC2_REST_SHIFT:=84.0
const RC2_REST_SPEED:=180.0
var rc2_offset:=0.0


func _ready() -> void:
	if standalone:
		ship = $Vanguard
	muzzle = ship.get_node("Muzzle")


func losses() -> int:
	return int(hp[Part.PLASMA] == 0) + int(hp[Part.MISSILE] == 0) + int(hp[Part.SHIELD] == 0)


func accelerated() -> bool:
	return losses() > 0 or hp[Part.CORE] * 2 < MAX_HP[Part.CORE]


func duration() -> float:
	if beat == Beat.OPEN:
		return DURATIONS[beat] + 0.55 * losses()
	if accelerated() and beat in [Beat.REST_ONE, Beat.REST_TWO]:
		return 0.65
	return DURATIONS[beat]


func exposed(part: int) -> bool:
	if hp[part] == 0:
		return false
	match part:
		Part.CORE:
			return beat == Beat.OPEN
		Part.PLASMA:
			return beat not in [Beat.PLASMA_WARNING, Beat.SWEEP] and not protected_pods()
		Part.MISSILE:
			return beat == Beat.MISSILE_WARNING
	return true


func protected_pods() -> bool:
	return beat == Beat.PROTECT and hp[Part.SHIELD] > 0


func target_center(part: int) -> Vector2:
	return CENTERS[part]+Vector2(rc2_offset,0.0) if rc2_redesign else CENTERS[part]


func target_radius(part: int) -> float:
	return RADII[part]


func _init() -> void:
	hp = MAX_HP.duplicate()


func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed(&"drill_restart"):
		get_tree().reload_current_scene()
		return
	if hp[Part.CORE] == 0:
		return
	advance_combat(delta)


func advance_combat(delta: float) -> void:
	advance_pattern(delta)
	cannon.advance(delta, muzzle.global_transform, FIELD, hit_target)


func advance_pattern(delta: float) -> void:
	# Bounded real relocation only in existing rest windows. Never move the
	# committed hazard or change original HP, opening, or beat duration.
	if rc2_redesign and beat in [Beat.REST_ONE,Beat.REST_TWO]:
		var target:=-RC2_REST_SHIFT if beat==Beat.REST_ONE else RC2_REST_SHIFT
		rc2_offset=move_toward(rc2_offset,target,RC2_REST_SPEED*minf(delta,maxf(0.0,duration()-elapsed)))
	elapsed += delta
	if elapsed >= duration():
		elapsed -= duration()
		beat = (beat + 1) % Beat.size() as Beat
		contacted = false
		if beat == Beat.MISSILE_WARNING:
			missile_lane = ship.position.x
	if not contacted and in_hazard(ship.position.x):
		contacts += 1
		contacted = true
	queue_redraw()


func sweep_x() -> float:
	return lerpf(72, 525, clampf(elapsed / DURATIONS[Beat.SWEEP], 0, 1))


func volley_firing() -> bool:
	return fmod(elapsed, 0.22) < 0.12


func in_hazard(x: float) -> bool:
	var clearance := LANE_HALF_WIDTH + Vanguard.CONTACT_RADIUS
	if beat == Beat.SWEEP and hp[Part.PLASMA] > 0:
		return absf(x - sweep_x()) <= clearance
	if beat == Beat.VOLLEY and hp[Part.MISSILE] > 0 and volley_firing():
		return absf(x - missile_lane) <= clearance
	return false


func _draw() -> void:
	var message := "Reposition"
	if hp[Part.CORE] == 0:
		message = "Core destroyed"
	elif beat in [Beat.PLASMA_WARNING, Beat.SWEEP] and hp[Part.PLASMA] > 0:
		message = "Plasma sweep →   Right flank clear"
		if beat == Beat.PLASMA_WARNING:
			_draw_band(72 - LANE_HALF_WIDTH, 525 + LANE_HALF_WIDTH, WARN)
		else:
			_draw_band(sweep_x() - LANE_HALF_WIDTH, sweep_x() + LANE_HALF_WIDTH, LIVE)
	elif beat in [Beat.MISSILE_WARNING, Beat.VOLLEY] and hp[Part.MISSILE] > 0:
		message = "Missile lane marked" if beat == Beat.MISSILE_WARNING else "Missile volley"
		var color := LIVE if beat == Beat.VOLLEY and volley_firing() else WARN
		_draw_band(missile_lane - LANE_HALF_WIDTH, missile_lane + LANE_HALF_WIDTH, color)
	elif protected_pods():
		message = "Outer pods shielded"
	elif beat == Beat.OPEN:
		message = "Core open"
	if rc2_redesign:
		_draw_rc2_flagship()
		if beat in [Beat.PLASMA_WARNING,Beat.SWEEP] and hp[Part.PLASMA]>0:
			var lane:=72.0 if beat==Beat.PLASMA_WARNING else sweep_x()
			draw_line(target_center(Part.PLASMA),Vector2(lane,400),WARN if beat==Beat.PLASMA_WARNING else LIVE,3,true)
		elif beat in [Beat.MISSILE_WARNING,Beat.VOLLEY] and hp[Part.MISSILE]>0:
			draw_line(target_center(Part.MISSILE),Vector2(missile_lane,400),WARN if beat==Beat.MISSILE_WARNING else LIVE,3,true)
	else:
		draw_colored_polygon(PackedVector2Array([Vector2(260, 282), Vector2(360, 210),
			Vector2(460, 282), Vector2(446, 326), Vector2(360, 392), Vector2(274, 326)]), Color("#405165"))
	for part in NAMES.size():
		var center: Vector2 = target_center(part)
		var radius: float = RADII[part]
		var color := EXPOSED if exposed(part) else Color("#99a4b3")
		if hp[part] == 0:
			color = Color("#586070")
		match part:
			Part.PLASMA:
				var bounds := Rect2(center - Vector2.ONE * radius, Vector2.ONE * 2 * radius)
				draw_texture_rect(WRECK if hp[part] == 0 else PLASMA_MOUNT, bounds, false, color)
				if exposed(part):
					draw_arc(center, radius, 0, TAU, 32, color, 2, true)
			Part.MISSILE:
				draw_colored_polygon(PackedVector2Array([center + Vector2.UP * radius,
						center + Vector2(18, 12), center + Vector2(-18, 12)]), color)
			_:
				draw_circle(center, radius, color, part == Part.CORE, -1.0 if part == Part.CORE else 3.0)
		draw_string(ThemeDB.fallback_font, center + Vector2(-54, -radius - 6),
				"%s %d" % [NAMES[part], hp[part]], HORIZONTAL_ALIGNMENT_CENTER, 108, 16)
	draw_string(ThemeDB.fallback_font, Vector2(20, 38 if standalone else 425), "Iron Warden   Phase %d   •   %s" % [
			2 if accelerated() else 1, message])
	if not standalone:
		return
	draw_string(ThemeDB.fallback_font, Vector2(20, 68), "Contacts %d   •   R to restart" % contacts)
	cannon.draw(self)


func _draw_rc2_flagship()->void:
	var o:=Vector2(rc2_offset,0)
	var hull:=PackedVector2Array([Vector2(360,192),Vector2(409,219),Vector2(432,256),Vector2(490,279),Vector2(476,348),Vector2(411,368),Vector2(360,405),Vector2(309,368),Vector2(244,348),Vector2(230,279),Vector2(288,256),Vector2(311,219)])
	for i in hull.size():hull[i]+=o
	draw_colored_polygon(hull,Color("26384b"))
	var border:=hull.duplicate();border.append(hull[0]);draw_polyline(border,Color("a7cdd3"),3,true)
	for side in [-1,1]:
		var wing:=PackedVector2Array([Vector2(360+side*35,237),Vector2(360+side*110,291),Vector2(360+side*94,338),Vector2(360+side*42,350)])
		for i in wing.size():wing[i]+=o
		draw_colored_polygon(wing,Color("536a80"))
		draw_line(o+Vector2(360+side*59,270),o+Vector2(360+side*99,299),Color("8da5b3"),3,true)
		draw_line(o+Vector2(360+side*18,215),o+Vector2(360+side*24,323),Color("7ed2dc"),4,true)
	var nose:=PackedVector2Array([o+Vector2(360,220),o+Vector2(390,258),o+Vector2(360,337),o+Vector2(330,258)])
	draw_colored_polygon(nose,Color("354d64"))
	draw_arc(target_center(Part.CORE),target_radius(Part.CORE)+8,0,TAU,32,WARN if exposed(Part.CORE) else Color("60798c"),3,true)


func _draw_band(left: float, right: float, color: Color) -> void:
	draw_rect(Rect2(left, 400, right - left, 540), Color(color, 0.2))
	draw_line(Vector2(left, 400), Vector2(left, 940), color, 2)
	draw_line(Vector2(right, 400), Vector2(right, 940), color, 2)
