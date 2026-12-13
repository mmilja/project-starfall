extends "res://combat/terminal_encounter.gd"

enum Part { CORE, WINCH }
enum Phase { WARNING, SWEEP, OPEN }

const Tether := preload("res://combat/encounters/tether_sweep.gd")
const CORE_CENTER := Vector2(360, 302)
const WINCH_CENTER := Vector2(484, 278)
const OPEN_SECONDS := 3.0
const EPS := 0.000001

var phase := Phase.WARNING
var elapsed := 0.0
var cycles := 0
var sweep := Tether.new()
var contacted := false
var previous_ship_position := Vector2.ZERO


func _init() -> void:
	hp = [24, 6]
	sweep.warning_at = 0.0
	sweep.warning_seconds = 2.4
	sweep.active_seconds = 0.8
	sweep.from_x = 245.0
	sweep.to_x = 475.0
	sweep.top = 740.0
	sweep.bottom = 916.0
	sweep.width = 18.0
	sweep.escape_x = 180.0


func _ready() -> void:
	previous_ship_position = ship.position


func target_center(part: int) -> Vector2:
	return CORE_CENTER if part == Part.CORE else WINCH_CENTER


func target_radius(part: int) -> float:
	return 24.0 if part == Part.CORE else 19.0


func exposed(part: int) -> bool:
	return hp[part] > 0 and (part == Part.WINCH or phase == Phase.OPEN)


func salvage_names() -> Dictionary:
	return {Part.WINCH: "Anchor Shot"}


func salvage_ids() -> Dictionary:
	return {Part.WINCH: &"anchor_shot"}


func part_name(_part: int) -> String:
	return "Winch"


func advance_pattern(delta: float) -> void:
	var earlier := elapsed
	elapsed += delta
	if phase == Phase.WARNING:
		if hp[Part.WINCH] == 0:
			# Removal before commitment exposes the core immediately.
			_open()
		elif elapsed + EPS >= sweep.active_at():
			phase = Phase.SWEEP
	if phase == Phase.SWEEP:
		# Once committed, removing the winch cannot erase the live boundary.
		if not contacted and sweep.contact(previous_ship_position, ship.position, earlier, elapsed, Vanguard.CONTACT_RADIUS):
			contacts += 1
			contacted = true
		if elapsed + EPS >= sweep.ends_at():
			_open()
	elif phase == Phase.OPEN and elapsed + EPS >= OPEN_SECONDS:
		cycles += 1
		elapsed = 0.0
		phase = Phase.WARNING
		contacted = false
		var old := sweep.from_x
		sweep.from_x = sweep.to_x
		sweep.to_x = old
		sweep.escape_x = 540.0 if sweep.from_x > sweep.to_x else 180.0
	previous_ship_position = ship.position
	queue_redraw()


func _open() -> void:
	elapsed = 0.0
	phase = Phase.OPEN


func _draw() -> void:
	var visual: Dictionary = get_node("/root/LocalProfile").profile.settings
	var ink := Color.WHITE if visual.get("High contrast", false) else Color("f6c56e")
	if phase == Phase.WARNING and hp[Part.WINCH] > 0:
		sweep.draw(self, elapsed, false, visual)
	elif phase == Phase.SWEEP:
		sweep.draw(self, elapsed, true, visual)
	# Original geometric salvage rig; physical gate and winding drum are distinct silhouettes.
	var chassis := PackedVector2Array([Vector2(238, 262), Vector2(288, 228), Vector2(425, 228), Vector2(517, 255), Vector2(517, 304), Vector2(426, 345), Vector2(288, 345), Vector2(238, 311)])
	draw_colored_polygon(chassis, Color("344850"))
	draw_polyline(PackedVector2Array([Vector2(238, 262), Vector2(288, 228), Vector2(425, 228), Vector2(517, 255), Vector2(517, 304), Vector2(426, 345), Vector2(288, 345), Vector2(238, 311), Vector2(238, 262)]), Color("9bb2b6"), 3)
	draw_rect(Rect2(286, 263, 143, 75), Color("17252e"))
	var core_ink := Color("87e5eb") if exposed(Part.CORE) else Color("7a8890")
	draw_circle(CORE_CENTER, target_radius(Part.CORE), core_ink, exposed(Part.CORE), 4, true)
	if not exposed(Part.CORE):
		for offset in [-14, 0, 14]:
			draw_line(CORE_CENTER + Vector2(-20, offset), CORE_CENTER + Vector2(20, offset), core_ink, 4)
	var winch_ink := ink if hp[Part.WINCH] > 0 else Color.DIM_GRAY
	draw_circle(WINCH_CENTER, target_radius(Part.WINCH), winch_ink, false, 4, true)
	draw_line(WINCH_CENTER + Vector2(-13, -13), WINCH_CENTER + Vector2(13, 13), winch_ink, 3)
	draw_line(WINCH_CENTER + Vector2(-13, 13), WINCH_CENTER + Vector2(13, -13), winch_ink, 3)
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(304, 371), "CORE %d" % hp[Part.CORE], HORIZONTAL_ALIGNMENT_CENTER, 112, 16, core_ink)
	draw_string(font, Vector2(443, 245), "WINCH %d" % hp[Part.WINCH], HORIZONTAL_ALIGNMENT_CENTER, 82, 16, winch_ink)
	var label := "TETHER WARNING · leave the marked band"
	if phase == Phase.SWEEP:
		label = "TETHER LIVE · committed"
	elif phase == Phase.OPEN:
		label = "CORE OPEN"
	elif hp[Part.WINCH] == 0:
		label = "WINCH LOST · core opening"
	draw_string(font, Vector2(96, 404), label, HORIZONTAL_ALIGNMENT_CENTER, 528, 18, ink)
