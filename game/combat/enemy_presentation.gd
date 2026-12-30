extends RefCounted
## Pure private Core presentation derived from actual actor/route data.
const Enemy := preload("res://combat/encounters/enemy_definition.gd")
const Wave := preload("res://combat/wave_director.gd")
const ARRIVAL_LEAD := 0.65
const ARRIVAL_RING := 0.5
const ROLE_KEYS := ["scout","needle","rook","relay","bastion","wraith","mender","mine","broadside","rail","pylon","guard","courier","grappler","barge"]
static func role_key(definition: Enemy) -> String:
	return String(definition.model_key())

# All role fittings stay inside the existing authored sprite footprint; no
# body scale or target-size edits. Paths are intentionally asymmetric between
# behaviors so shape, not just color, carries the role distinction.
static func fitting(key: String) -> PackedVector2Array:
	var points: Array
	match key:
		"needle": points=[Vector2(-.18,-.34),Vector2(.18,-.34),Vector2(.28,.02),Vector2(0,.42),Vector2(-.28,.02)]
		"rook": points=[Vector2(-.38,-.2),Vector2(-.17,-.28),Vector2(-.17,.29),Vector2(.17,.29),Vector2(.17,-.28),Vector2(.38,-.2),Vector2(.38,.34),Vector2(-.38,.34)]
		"relay": points=[Vector2(-.32,0),Vector2(-.19,-.29),Vector2(.19,-.29),Vector2(.32,0),Vector2(.19,.29),Vector2(-.19,.29)]
		"bastion": points=[Vector2(-.4,-.17),Vector2(-.26,-.34),Vector2(.26,-.34),Vector2(.4,-.17),Vector2(.4,.25),Vector2(.24,.38),Vector2(-.24,.38),Vector2(-.4,.25)]
		"wraith": points=[Vector2(-.42,-.22),Vector2(0,-.08),Vector2(.42,-.22),Vector2(.24,.09),Vector2(0,.32),Vector2(-.24,.09)]
		"mender": points=[Vector2(-.27,-.32),Vector2(.27,-.32),Vector2(.27,-.11),Vector2(.12,-.11),Vector2(.12,.32),Vector2(-.12,.32),Vector2(-.12,-.11),Vector2(-.27,-.11)]
		"mine": points=[Vector2(-.31,-.27),Vector2(.31,-.27),Vector2(.31,.1),Vector2(.16,.29),Vector2(-.16,.29),Vector2(-.31,.1)]
		"broadside": points=[Vector2(-.4,-.11),Vector2(.4,-.11),Vector2(.4,.22),Vector2(.13,.22),Vector2(0,.37),Vector2(-.13,.22),Vector2(-.4,.22)]
		"rail": points=[Vector2(-.22,-.37),Vector2(.22,-.37),Vector2(.22,.37),Vector2(.07,.37),Vector2(.07,-.12),Vector2(-.07,-.12),Vector2(-.07,.37),Vector2(-.22,.37)]
		"pylon": points=[Vector2(0,-.4),Vector2(.28,-.04),Vector2(.16,.31),Vector2(-.16,.31),Vector2(-.28,-.04)]
		"guard": points=[Vector2(-.39,-.27),Vector2(.39,-.27),Vector2(.3,.02),Vector2(0,.39),Vector2(-.3,.02)]
		"courier": points=[Vector2(-.35,-.3),Vector2(.35,-.3),Vector2(.18,.12),Vector2(0,.35),Vector2(-.18,.12)]
		"grappler": points=[Vector2(-.39,.27),Vector2(-.39,-.22),Vector2(-.15,-.35),Vector2(0,-.14),Vector2(.15,-.35),Vector2(.39,-.22),Vector2(.39,.27),Vector2(.2,.07),Vector2(-.2,.07)]
		"barge": points=[Vector2(-.36,-.33),Vector2(.36,-.33),Vector2(.36,.33),Vector2(-.36,.33)]
		"coordinator": points=[Vector2(0,-.38),Vector2(.33,-.14),Vector2(.23,.18),Vector2(0,.3),Vector2(-.23,.18),Vector2(-.33,-.14)]
		"escort": points=[Vector2(-.3,-.25),Vector2(0,-.12),Vector2(.3,-.25),Vector2(.3,.12),Vector2(0,.32),Vector2(-.3,.12)]
		"lens": points=[Vector2(0,-.31),Vector2(.32,0),Vector2(0,.31),Vector2(-.32,0)]
		_: points=[Vector2(-.3,-.18),Vector2(.3,-.18),Vector2(0,.36)]
	return PackedVector2Array(points)

static func tint(key: String) -> Color:
	if key in ["rook","broadside","bastion","rail","guard","picket","bulwark","dreadnought"]:return Color("ffac77")
	if key in ["needle","wraith","grappler","ghostwing"]:return Color("f6a0d8")
	if key in ["relay","mender","coordinator","pylon","lens"]:return Color("a6d9fc")
	if key in ["barge","courier","mine","brood_carrier"]:return Color("e6c46c")
	return Color("c2d0e0")

const FITTING_FALLBACKS := {
	"scout": preload("res://art/enemies/needle.png"),
	"needle": preload("res://art/enemies/needle.png"),
	"rook": preload("res://art/enemies/rook.png"),
	"relay": preload("res://art/enemies/relay.png"),
	"bastion": preload("res://art/enemies/bastion.png"),
	"wraith": preload("res://art/enemies/wraith.png"),
	"mender": preload("res://art/remix/mender.svg"),
	"mine": preload("res://art/remix/layer.svg"),
	"broadside": preload("res://art/remix/broadside.svg"),
	"rail": preload("res://art/enemies/rook.png"),
	"pylon": preload("res://art/enemies/relay.png"),
	"guard": preload("res://art/enemies/bastion.png"),
	"courier": preload("res://art/enemies/wraith.png"),
	"grappler": preload("res://art/derelict_belt/grappler.svg"),
	"barge": preload("res://art/derelict_belt/salvage_barge.svg"),
	"coordinator": preload("res://art/enemies/relay.png"),
	"escort": preload("res://art/enemies/needle.png"),
	"lens": preload("res://art/event_horizon/emitter.svg"),
}

const NEW_MODEL_KEYS := ["picket","bulwark","ghostwing","brood_carrier","dreadnought","wellwright"]
const PRIMARY_ROLE_KEYS := ["scout","needle","rook","wraith","bastion","relay","broadside","guard"]
const SUPPORT_ROLE_KEYS := ["mender","mine","rail","pylon","courier","grappler","barge","coordinator","escort","lens"]
static var _role_texture_cache: Dictionary = {}

static func role_hull_by_key(key: String) -> Texture2D:
	if key not in PRIMARY_ROLE_KEYS and key not in SUPPORT_ROLE_KEYS and key not in NEW_MODEL_KEYS: return null
	if not _role_texture_cache.has(key):
		# Lazy-load imported art once per role. The draw rectangle and actor
		# state remain owned by the existing renderer and encounter.
		_role_texture_cache[key] = load("res://rc/art/enemy_roles/ceramic/" + key + ".png") as Texture2D
	return _role_texture_cache[key]

static func role_hull(definition: Enemy) -> Texture2D:
	return role_hull_by_key(role_key(definition))

# Source-only role definitions have transparent standalone artwork and an
# explicit sprite_size, but no legacy sprite object. Fit that art to the
# unchanged collision radius, not to the transparent canvas itself.
static var _hull_half_extent_cache:Dictionary={}
static func hull_draw_size(definition:Enemy,texture:Texture2D=null)->float:
	if definition.sprite!=null:return definition.sprite_size
	var diameter:=definition.radius*2.0
	if texture==null or definition.model_id.is_empty() or definition.sprite_size<=diameter:return diameter
	var path:=texture.resource_path
	if not _hull_half_extent_cache.has(path):
		var image:=texture.get_image()
		if image==null or image.get_width()!=image.get_height():return diameter
		var used:=image.get_used_rect()
		if not used.has_area():return diameter
		var center:=Vector2(image.get_size())*.5
		var extent:=maxf(maxf(absf(used.position.x-center.x),absf(used.end.x-center.x)),maxf(absf(used.position.y-center.y),absf(used.end.y-center.y)))
		_hull_half_extent_cache[path]=extent/float(image.get_width())
	var fraction:float=_hull_half_extent_cache[path]
	if fraction<=0.0:return diameter
	return maxf(diameter,minf(definition.sprite_size,definition.radius/fraction))


static func draw_fitting(canvas: Node2D, enemy: Wave.LiveEnemy, size: float, visual: Dictionary, use_fallback := true) -> void:
	var key := role_key(enemy.definition)
	if enemy.definition.sprite==null and use_fallback:
		var texture:Texture2D = role_hull_by_key(key) if key in NEW_MODEL_KEYS else FITTING_FALLBACKS[key]
		canvas.draw_texture_rect(texture,Rect2(-Vector2.ONE*size*.5,Vector2.ONE*size),false)
	var ink := Color.WHITE if visual.get("High contrast", false) else tint(key)
	# Install the role tell as a compact light/muzzle, not a second hull.
	# In particular the Rook's real twin-bolt origin remains where it was.
	if key in ["rook","broadside"]:
		for side in [-1,1]:
			var muzzle := Vector2(side*9.0,enemy.radius)
			canvas.draw_line(muzzle-Vector2(0,6),muzzle,ink,2.0,true)
	elif key in ["coordinator","relay","lens","pylon","mender"]:
		var port := Vector2(0,-size*.12)
		canvas.draw_line(port-Vector2(size*.05,0),port+Vector2(size*.05,0),ink,2.0,true)

# Physical fittings are separate from encounter state and never make
# the underlying shield, command, or return decision themselves.
static func draw_support_fitting(canvas: Node2D, enemy: Wave.LiveEnemy, kind: StringName, visual: Dictionary) -> void:
	var size := enemy.radius
	var ink := Color.WHITE if visual.get("High contrast", false) else Color("acdff5")
	var edge := Color("172b35")
	if kind==&"command": ink=Color.WHITE if visual.get("High contrast", false) else Color("e9be78")
	for side in [-1.0,1.0]:
		var origin := enemy.position+Vector2(side*size*.62, -size*.28 if kind==&"command" else size*.27)
		var orientation := -1.0 if kind==&"protected" else 1.0
		var housing := PackedVector2Array([origin+Vector2(-4,-5*orientation),origin+Vector2(4,-5*orientation),origin+Vector2(4,3*orientation),origin+Vector2(0,6*orientation),origin+Vector2(-4,3*orientation)])
		canvas.draw_colored_polygon(housing,edge)
		canvas.draw_line(origin+Vector2(-2,0),origin+Vector2(2,0),ink,2,true)

static func arrivals(director: Wave) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for index in range(director._next_spawn,director._spawns.size()):
		var event := director._spawns[index]
		if director._ambushes.has(event.id):continue # no hidden ambush spoiler
		var lead := director._wave_started_at + event.at_seconds - director._time
		if lead > ARRIVAL_LEAD:break
		if lead <= 0.0:continue
		var route = director._catalog.routes[event.route_id]
		var at: Vector2 = route.points[0]
		var direction := Vector2.DOWN
		if route.points.size() > 1:
			direction = at.direction_to(route.points[1])
			if direction.is_zero_approx():direction=Vector2.DOWN
		result.append({"id":event.id,"origin":at,"lead":lead,"direction":direction})
	return result

# These are local presentation points, never an authored route or collision
# path. A fixed-size arrow indicates the direction, including side entry.
static func arrival_arrow(at: Vector2, forward: Vector2) -> PackedVector2Array:
	var rear := at - forward * 7.0
	var side := forward.orthogonal() * 5.0
	return PackedVector2Array([rear + side, at, rear - side])

static func arrival_strength(lead: float, visual: Dictionary) -> float:
	if visual.get("High contrast", false): return .68
	if visual.get("Reduced flash",false) or visual.get("Gameplay Effects","Standard")=="Low": return .48
	return lerpf(.42,.53,1.0-clampf(lead/ARRIVAL_LEAD,0.0,1.0))

static func draw_arrivals(canvas: Node2D, director: Wave, visual: Dictionary) -> void:
	var high:bool = visual.get("High contrast",false)
	var reduced:bool = visual.get("Reduced flash",false) or visual.get("Gameplay Effects","Standard")=="Low"
	var ink := Color.WHITE if high else Color("b4c6de")
	var field := director._field
	for cue in arrivals(director):
		# Dim, local guide light where the actual craft will enter the frame.
		# Reduced flash keeps a still luminance, not pulsing or migrating.
		var at:Vector2 = cue.origin.clamp(field.position+Vector2(24,30),field.end-Vector2(24,30))
		var forward:Vector2 = cue.direction
		var strength := arrival_strength(cue.lead, visual)
		var tail := at-forward*17.0
		var arrow := arrival_arrow(at,forward)
		# A compact dark backing maintains readability on pale clouds;
		# all strokes stay inside the original clamped entrance margin.
		canvas.draw_line(tail,at,Color("172330"),4.0,true)
		canvas.draw_polyline(arrow,Color("172330"),4.0,true)
		canvas.draw_line(tail,at,Color(ink,strength),2.0,true)
		canvas.draw_polyline(arrow,Color(ink,strength),2.0,true)
	if reduced:return
	# Local engine traces indicate actual motion, avoiding replacement paths
	# or an unearned glimpse of a concealed enemy. No hit body is faded.
	for enemy in director.live_enemies:
		var age := director._time-enemy.started_at
		if enemy.visibility<1.0 or age<0.0 or age>ARRIVAL_RING or enemy.ambush!=null:continue
		var motion := enemy.position-enemy.previous_position
		if motion.is_zero_approx():continue
		var backward := -motion.normalized()
		var size:=hull_draw_size(enemy.definition,role_hull(enemy.definition))
		var start := enemy.position+backward*(maxf(size*.5,enemy.radius)-2.0)
		var strength := (.55 if high else .34)*(1.0-age/ARRIVAL_RING)
		canvas.draw_line(start,start+backward*15.0,Color(ink,strength),2.0,true)
