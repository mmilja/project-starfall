extends RefCounted

const Enemy := preload("res://combat/encounters/enemy_definition.gd")

# Optional prediction is scoped to the owning tagged ship. All other cues
# stay visible, including those which are the only readable danger geometry.
const OPTIONAL := {
	Enemy.Behavior.ROOK: [&"rook_lane"],
	Enemy.Behavior.REINFORCEMENT_COURIER: [&"courier_connector"],
	Enemy.Behavior.SALVAGE_BARGE: [&"barge_connector"]
}
const REQUIRED := {
	Enemy.Behavior.TARGET: [&"body", &"carrier", &"formation_turn"],
	Enemy.Behavior.NEEDLE: [&"dive_path", &"wing_windup"],
	Enemy.Behavior.ROOK: [&"barrel_charge"],
	Enemy.Behavior.RELAY: [&"protection_link", &"protected_ring"],
	Enemy.Behavior.BASTION: [&"unblockable_lane", &"armor_core"],
	Enemy.Behavior.WRAITH: [&"entry_arrow", &"ambush_exit"],
	Enemy.Behavior.MENDER: [&"repair_charge", &"repair_target"],
	Enemy.Behavior.MINE_LAYER: [&"placement", &"mine_fuse", &"active_column"],
	Enemy.Behavior.BROADSIDE: [&"locked_barrel", &"locked_lane"],
	Enemy.Behavior.RAIL_TENDER: [&"switch_charge", &"rail_boundary", &"gap"],
	Enemy.Behavior.DRIFT_PYLON: [&"charge_link", &"curve_path", &"landing"],
	Enemy.Behavior.SCREEN_GUARD: [&"plate", &"exposed_opening"],
	Enemy.Behavior.REINFORCEMENT_COURIER: [&"signal_charge", &"signal_beacon", &"warned_escorts"],
	Enemy.Behavior.GRAPPLER: [&"anchor", &"tether_sweep_envelope", &"safe_gap", &"committed_tether"],
	Enemy.Behavior.SALVAGE_BARGE: [&"release_diamond", &"physical_pod", &"escort_barrel"]
}


static func hides(behavior: int, jammed: bool, cue: StringName) -> bool:
	return jammed and cue in OPTIONAL.get(behavior, [])


static func marker(canvas: CanvasItem, at: Vector2, edge: float, visual: Dictionary) -> void:
	var ink := Color.WHITE if visual.get("High contrast", false) else Color("96d9ff")
	var thickness := 3.0 if visual.get("Warning outlines", false) else 2.0
	# Antenna silhouette plus a broken signal circle/slash; steady for
	# Reduced Flash, Low effects, and default alike. Never reveal hidden ships.
	var tip := at + Vector2(0, -edge - 11)
	canvas.draw_line(at + Vector2(0, -edge + 1), tip, ink, thickness, true)
	canvas.draw_polyline(PackedVector2Array([tip + Vector2(-7, -4), tip, tip + Vector2(7, -4)]), ink, thickness, true)
	var icon := tip + Vector2(edge + 10, 0)
	canvas.draw_arc(icon, 8, 0.3, 2.5, 14, ink, thickness, true)
	canvas.draw_arc(icon, 8, 3.44, 5.64, 14, ink, thickness, true)
	canvas.draw_line(icon + Vector2(-6, 6), icon + Vector2(6, -6), ink, thickness, true)


static func rook_barrels(canvas: CanvasItem, at: Vector2, radius: float, visual: Dictionary) -> void:
	var ink := Color.WHITE if visual.get("High contrast", false) else Color("ff926b")
	var thickness := 4.0 if visual.get("Warning outlines", false) else 3.0
	# The two visible barrel tells line up with the actual paired bolt origins.
	for x in [-9.0, 9.0]:
		var origin := at + Vector2(x, radius)
		canvas.draw_line(origin, origin + Vector2.DOWN * 12, ink, thickness, true)
		canvas.draw_polyline(PackedVector2Array([origin + Vector2(-5, 6), origin + Vector2(0, 12), origin + Vector2(5, 6)]), ink, thickness, true)


static func signal_charge(canvas: CanvasItem, at: Vector2, radius: float, visual: Dictionary) -> void:
	var ink := Color.WHITE if visual.get("High contrast", false) else Color("f6c56e")
	canvas.draw_arc(at, radius + 5, 0.0, TAU, 28, ink, 3.0, true)
	for x in [-1, 1]:
		canvas.draw_line(at + Vector2(x * (radius + 7), -8), at + Vector2(x * (radius + 12), 0), ink, 2.0, true)

# Small steady hull-local engine streak aligned with actual next route
# segment. No screen-length line, extra danger marker or debug path.
static func evasive_turn(canvas:CanvasItem, at:Vector2, radius:float, direction:Vector2, visual:Dictionary)->void:
	var ink:=Color.WHITE if visual.get("High contrast",false) else Color("96d9ff")
	var thickness:=3.0 if visual.get("Warning outlines",false) else 2.0
	var along:=direction.normalized()
	var across:=Vector2(-along.y,along.x)
	for side in [-1.0,1.0]:
		var origin:Vector2=at-along*(radius*.68)+across*radius*.32*side
		canvas.draw_line(origin,origin-along*12.0,Color("22172a"),thickness+2.0,true)
		canvas.draw_line(origin,origin-along*12.0,ink,thickness,true)


# Shared original physical cargo art only loads for explicitly opted-in
# arcade source variants, never per actor or frame on ordinary routes.
static var _volatile_texture:Texture2D
static func volatile_cell_texture()->Texture2D:
	if _volatile_texture==null:_volatile_texture=load("res://art/enemies/volatile_cell.svg")
	return _volatile_texture


# Hull-local paired amber lights, no permanent link geometry or flashing.
static func command_lights(canvas:CanvasItem,at:Vector2,radius:float,visual:Dictionary)->void:
	var ink:=Color.WHITE if visual.get("High contrast",false) else Color("f6c56e")
	for side in [-1,1]:
		var origin:=at+Vector2(side*radius*.65,-radius*.35)
		canvas.draw_circle(origin,5.0,Color("22172a"))
		canvas.draw_circle(origin,3.0,ink)


# Persistent hull-local reinforcement mark, paired with the physical
# finite ingress and distinct paid reinforced hull. No screen geometry.
static func reinforcement_lights(canvas:CanvasItem,at:Vector2,radius:float,visual:Dictionary)->void:
	var ink:=Color.WHITE if visual.get("High contrast",false) else Color("96d9ff")
	for side in [-1,1]:
		var origin:=at+Vector2(side*radius*.55,radius*.35)
		canvas.draw_line(origin,origin+Vector2.DOWN*8.0,Color("22172a"),5.0,true)
		canvas.draw_line(origin,origin+Vector2.DOWN*8.0,ink,2.0,true)
