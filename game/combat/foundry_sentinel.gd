extends "res://combat/terminal_encounter.gd"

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


const PART_ART := [preload("res://art/dead_colony/closed.svg"), preload("res://art/dead_colony/controller.svg"), preload("res://art/dead_colony/coil.svg")]


func _ready() -> void:
	$RailWarning.play()


func _init() -> void:
	hp = [24, 6, 6]


func target_center(part: int) -> Vector2:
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


func advance_pattern(delta: float) -> void:
	elapsed += delta
	if elapsed >= TIMES[phase]:
		elapsed -= TIMES[phase]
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
	if phase == Phase.BOLTS and hp[Part.COIL] > 0 and bolts_fired < 2 and elapsed >= bolts_fired * 0.4:
		$CoilBolt.play()
		bolts_fired += 1
		bolt_launched.emit(COIL, COIL.direction_to(ship.position))
	queue_redraw()


func _draw() -> void:
	var core := target_center(Part.CORE)
	var warning := phase == Phase.WARNING
	if hp[Part.CONTROLLER] > 0 and (warning or phase == Phase.PULSE):
		var lane := Rect2(core.x - HALF_LANE, 390, 2 * HALF_LANE, 550)
		draw_rect(lane, Color("#ffcf6740") if warning else Color("#ff9867aa"))
		draw_rect(lane, Color.WHEAT, false, 2)
		for y in range(400, 914, 24):
			draw_line(Vector2(lane.position.x, y + 18), Vector2(lane.end.x, y), Color.WHEAT, 2)
	draw_texture(preload("res://art/dead_colony/chassis.svg"), Vector2(260, 245))
	for part in hp.size():
		var center := target_center(part)
		var radius := Vector2.ONE * target_radius(part)
		var texture: Texture2D = PART_ART[part]
		if part == Part.CORE and exposed(part):
			texture = preload("res://art/dead_colony/open.svg")
		draw_texture_rect(texture, Rect2(center - radius, radius * 2), false,
				Color.WHITE if hp[part] > 0 else Color.DIM_GRAY)
		draw_string(ThemeDB.fallback_font, center + Vector2(-55, -22),
				"%s %d" % [["Core", "Controller", "Coil"][part], hp[part]], HORIZONTAL_ALIGNMENT_CENTER, 110, 15)
	var cue: String = ["Rail warning", "Rail pulse", "Bolt volley", "Core open"][phase]
	if (phase in [Phase.WARNING, Phase.PULSE] and hp[Part.CONTROLLER] == 0) or (phase == Phase.BOLTS and hp[Part.COIL] == 0):
		cue = "Lane clear"
	draw_string(ThemeDB.fallback_font, Vector2(20, 425), "%s   •   Core bay: %s" % [cue, BAY_NAMES[bay]])
