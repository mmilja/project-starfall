extends "res://combat/terminal_encounter.gd"

const FoundryFittings := preload("res://rc/foundry_fittings.gd")
const WorldProjector := preload("res://combat/world_projector.gd")
enum Part { CORE, CONTROLLER, COIL }
enum Phase { WARNING, PULSE, BOLTS, OPEN }
const BAYS := [360.0, 306.0, 414.0]
const BAY_NAMES := ["center", "left", "right"]
const TIMES := [1.5, 0.45, 1.0, 2.3]
const COIL := Vector2(415, 266)
const CONTROLLER := Vector2(305, 266)
const HALF_LANE := 32.0

var phase := Phase.WARNING
var bay := 0
var elapsed := 0.0
var contacted := false
var bolts_fired := 0
var rc2_gantry_x:=360.0
const RC2_GANTRY_SPEED:=90.0


## Acquire the same original legacy parts only with the actual terminal.
@onready var _legacy_part_art: Array[Texture2D] = [load("res://art/dead_colony/closed.svg"), load("res://art/dead_colony/controller.svg"), load("res://art/dead_colony/coil.svg")]
@onready var _legacy_chassis := load("res://art/dead_colony/chassis.svg") as Texture2D
@onready var _legacy_open := load("res://art/dead_colony/open.svg") as Texture2D


func _ready() -> void:
	$RailWarning.play()


func _init() -> void:
	hp = [24, 6, 6]


func target_center(part: int) -> Vector2:
	if rc2_redesign:
		var x:=rc2_gantry_x-360.0
		if part==Part.CONTROLLER:return CONTROLLER+Vector2(x,0)
		if part==Part.COIL:return COIL+Vector2(x,0)
		return Vector2(rc2_gantry_x,365)
	match part:
		Part.CONTROLLER:
			return CONTROLLER
		Part.COIL:
			return COIL
	return Vector2(BAYS[bay], 365)


func target_radius(part: int) -> float:
	return 20.0 if part == Part.CORE else 16.0


func exposed(part: int) -> bool:
	return hp[part] > 0 and (part != Part.CORE or phase == Phase.OPEN)


func salvage_names() -> Dictionary:
	return {Part.COIL: "Induction Coil"}


func salvage_ids() -> Dictionary:
	return {Part.COIL: &"induction_coil"}


var core_open_seconds := 2.3

func phase_duration() -> float:
	return core_open_seconds if phase==Phase.OPEN else TIMES[phase]

func configure_core_campaign_timing(source:Dictionary)->void:
	if outcome==Outcome.FIGHTING and source.get("ok",false) and source.get("route","")=="dead_colony" and source.get("mode") in [&"normal",&"bullet"]:
		core_open_seconds=1.4


func advance_pattern(delta: float) -> void:
	# Open vent/gantry transit is the actual moving vulnerability. The
	# next bay is reached before warning starts, with no teleport.
	if rc2_redesign and phase==Phase.OPEN:
		var next:float=BAYS[(bay+1)%BAYS.size()]
		rc2_gantry_x=move_toward(rc2_gantry_x,next,RC2_GANTRY_SPEED*minf(delta,maxf(0.0,phase_duration()-elapsed)))
	elapsed += delta
	if elapsed >= phase_duration():
		elapsed -= phase_duration()
		phase = (phase + 1) % Phase.size() as Phase
		if phase == Phase.OPEN:
			$CoreOpen.play()
		if phase == Phase.WARNING:
			if hp[Part.CONTROLLER] > 0:
				$RailWarning.play()
			bay = (bay + 1) % BAYS.size()
			contacted = false
			bolts_fired = 0
	if phase == Phase.PULSE and hp[Part.CONTROLLER] > 0 and not contacted:
		if absf(ship.position.x - BAYS[bay]) <= HALF_LANE + Vanguard.CONTACT_RADIUS:
			contacts += 1
			contacted = true
	if phase == Phase.BOLTS and hp[Part.COIL] > 0 and bolts_fired < 2*firing_rate_multiplier and elapsed >= bolts_fired * 0.4*firing_interval_scale/float(firing_rate_multiplier):
		$CoilBolt.play()
		bolts_fired += 1
		var origin:=target_center(Part.COIL)
		emit_sourced_bolt(origin,origin.direction_to(ship.position), &"coil")
	queue_redraw()


func _draw() -> void:
	var core := target_center(Part.CORE)
	var warning := phase == Phase.WARNING
	if rc2_redesign:
		var high: bool = threat_visual().get("High contrast", false)
		for index in BAYS.size():
			var projector := WorldProjector.new(StringName("foundry/bay_%d" % index), Vector2(BAYS[index], 390), WorldProjector.Kind.RAIL)
			var charging: bool = index == bay and hp[Part.CONTROLLER] > 0 and (warning or phase == Phase.PULSE)
			projector.draw(self, high, Color("ffe399") if charging and warning else Color("ff956f") if charging else Color.TRANSPARENT)
	if hp[Part.CONTROLLER] > 0 and (warning or phase == Phase.PULSE):
		var lane := Rect2(BAYS[bay] - HALF_LANE if rc2_redesign else core.x - HALF_LANE, 390, 2 * HALF_LANE, 550)
		draw_rect(lane, Color("#ffcf6740") if warning else Color("#ff9867aa"))
		draw_rect(lane, Color.WHEAT, false, 2)
		for y in range(400, 914, 24):
			draw_line(Vector2(lane.position.x, y + 18), Vector2(lane.end.x, y), Color.WHEAT, 2)
	if rc2_redesign:
		_draw_rc2_rig()
		if hp[Part.CONTROLLER]>0 and phase in [Phase.WARNING,Phase.PULSE]:
			draw_line(target_center(Part.CONTROLLER),Vector2(BAYS[bay],390),Color.WHEAT,3,true)
	else:draw_texture(_legacy_chassis, Vector2(260, 245))
	for part in hp.size():
		var center := target_center(part)
		var radius := Vector2.ONE * target_radius(part)
		if rc2_redesign:
			var roles: Array[StringName] = [&"vent",&"rail",&"coil"]
			FoundryFittings.draw_mount(self,center,radius.x,roles[part],hp[part]>0,exposed(part),threat_visual().get("High contrast",false))
		else:
			var texture: Texture2D = _legacy_part_art[part]
			if part == Part.CORE and exposed(part):
				texture = _legacy_open
			draw_texture_rect(texture, Rect2(center - radius, radius * 2), false,
					Color.WHITE if hp[part] > 0 else Color.DIM_GRAY)
			draw_string(ThemeDB.fallback_font, center + Vector2(-55, -22),
					"%s %d" % [["Core", "Controller", "Coil"][part], hp[part]], HORIZONTAL_ALIGNMENT_CENTER, 110, 15)
	var cue: String = ["Rail warning", "Rail pulse", "Bolt volley", "Core open"][phase]
	if (phase in [Phase.WARNING, Phase.PULSE] and hp[Part.CONTROLLER] == 0) or (phase == Phase.BOLTS and hp[Part.COIL] == 0):
		cue = "Lane clear"
	draw_string(ThemeDB.fallback_font, Vector2(20, 425), "%s   •   Core bay: %s" % [cue, BAY_NAMES[bay]])


func _draw_rc2_rig()->void:
	# The fixed rail stays put; the moving chassis and its physical parts
	# use the same authored gantry position as the collision targets.
	FoundryFittings.draw_hull(self,"gantry_crossrail",Rect2(210,205,300,18))
	for x in [220,500]:
		FoundryFittings.draw_hull(self,"gantry_upright",Rect2(x-8,207,16,185))
	FoundryFittings.draw_hull(self,"sentinel",Rect2(rc2_gantry_x-113.0,235.0,226.0,162.0))
