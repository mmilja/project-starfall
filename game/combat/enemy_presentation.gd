extends RefCounted
## Pure private Core presentation derived from actual actor/route data.
const Enemy := preload("res://combat/encounters/enemy_definition.gd")
const Wave := preload("res://combat/wave_director.gd")
const ARRIVAL_LEAD := 0.65
const ARRIVAL_RING := 0.5
const ROLE_KEYS := ["scout","needle","rook","relay","bastion","wraith","mender","mine","broadside","rail","pylon","guard","courier","grappler","barge"]

static func role_key(definition: Enemy) -> String:
	if definition.behavior == Enemy.Behavior.TARGET:
		match String(definition.id):
			"signal": return "coordinator"
			"escort": return "escort"
			"lens": return "lens"
	return ROLE_KEYS[definition.behavior]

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
	if key in ["rook","broadside","bastion","rail","guard"]:return Color("ffac77")
	if key in ["needle","wraith","grappler"]:return Color("f6a0d8")
	if key in ["relay","mender","coordinator","pylon","lens"]:return Color("a6d9fc")
	if key in ["barge","courier","mine"]:return Color("e6c46c")
	return Color("c2d0e0")

static func draw_fitting(canvas: Node2D, enemy: Wave.LiveEnemy, size: float, visual: Dictionary) -> void:
	var key := role_key(enemy.definition)
	var outline := fitting(key)
	for i in outline.size():outline[i] *= size
	var ink := Color.WHITE if visual.get("High contrast", false) else tint(key)
	canvas.draw_colored_polygon(outline, Color(Color("202a38"), 1.0 if enemy.definition.sprite==null else 0.48))
	outline.append(outline[0])
	canvas.draw_polyline(outline, ink, 2.0, true)
	# Size profiles retain the existing hull and role but have clearly
	# different fitting marks in addition to the actual scaled silhouette.
	var id:=String(enemy.definition.id)
	if id.ends_with("_light") or id.ends_with("_light_shape"):
		canvas.draw_polyline(PackedVector2Array([Vector2(-size*.08,-size*.22),Vector2(0,-size*.32),Vector2(size*.08,-size*.22)]),ink,2,true)
	elif id.ends_with("_heavy") or id.ends_with("_heavy_shape"):
		for side in [-1,1]:
			canvas.draw_line(Vector2(side*size*.24,-size*.17),Vector2(side*size*.24,size*.18),ink,3,true)
	# Keep the existing artwork's visible outer wings, and use a contrasting
	# hull inset / physical fittings to distinguish otherwise shared sprites.
	if key in ["rook","broadside"]:
		for side in [-1,1]:
			var muzzle := Vector2(side * 9.0, enemy.radius)
			canvas.draw_line(muzzle - Vector2(0,8),muzzle,ink,3.0,true)
	elif key in ["coordinator","relay","lens","pylon","mender"]:
		canvas.draw_arc(Vector2.ZERO,size*.11,0,TAU,20,ink,2.0,true)
	else:
		canvas.draw_circle(Vector2(0,-size*.06),maxf(2.0,size*.05),ink,true,-1,true)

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

static func draw_arrivals(canvas: Node2D, director: Wave, visual: Dictionary) -> void:
	var ink := Color.WHITE if visual.get("High contrast", false) else Color("b4c6de")
	var field := director._field
	for cue in arrivals(director):
		# Offscreen route starts are clamped only for the informational marker.
		var at:Vector2 = cue.origin.clamp(field.position+Vector2(24,30),field.end-Vector2(24,30))
		var forward:Vector2 = cue.direction
		var side := forward.orthogonal()
		var rise: float = 1.0-cue.lead/ARRIVAL_LEAD
		var offset: float = 0.0 if visual.get("Reduced flash",false) else 6.0*rise
		var tip: Vector2 = at + forward*offset
		canvas.draw_polyline(PackedVector2Array([tip-forward*12+side*9,tip,tip-forward*12-side*9]),ink,2.5,true)
		canvas.draw_arc(at,18.0,PI,TAU,16,Color(ink,.55),2.0,true)
	# An actual entrant is always fully visible immediately. This bounded
	# ring animates around its real position; it never fades the hit body.
	for enemy in director.live_enemies:
		var age := director._time-enemy.started_at
		if enemy.visibility < 1.0 or age<0.0 or age>ARRIVAL_RING or enemy.ambush!=null:continue
		var edge := maxf(enemy.definition.sprite_size*.5,enemy.radius)+5.0
		if not visual.get("Reduced flash",false):edge+=12.0*(1.0-age/ARRIVAL_RING)
		canvas.draw_arc(enemy.position,edge,0.2,2.9,18,ink,2.0,true)
		canvas.draw_arc(enemy.position,edge,3.35,6.05,18,ink,2.0,true)
	# Real group membership, never reveal an invisible member or one that
	# was killed, exited or withdrew. These quiet links identify assembly,
	# not an additional attack, shield, or warning lane.
	for sequence in director.sequences:
		var leader := director._member(sequence.group.coordinator,director._time)
		if leader==null or leader.visibility<1.0 or leader.withdrawing():continue
		for id in sequence.group.escorts:
			var escort := director._member(id,director._time)
			if escort==null or escort.visibility<1.0 or escort.withdrawing():continue
			if maxf(leader.started_at,escort.started_at)+ARRIVAL_RING >= director._time:
				canvas.draw_dashed_line(leader.position,escort.position,Color(ink,.5),1.5,7.0)
