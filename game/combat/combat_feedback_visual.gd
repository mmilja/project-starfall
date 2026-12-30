extends RefCounted
## Compact local cosmetic feedback, anchored only to accepted gameplay events.
## No damage, collision, threat source, score, or reward authority lives here.
const LIFETIME := .34
const MAX_EVENTS := 24

static func reduced(visual: Dictionary) -> bool:
	return visual.get("Reduced flash", false) or visual.get("Gameplay Effects", "Standard") == "Low"

static func add(events: Array[Dictionary], at: Vector2, now: float, ink: Color, recovery: bool, field: Rect2) -> void:
	if not field.has_point(at):
		return
	# Bounded even during long simulations which never draw.
	while not events.is_empty() and (now - float(events[0].time) >= LIFETIME or events.size() >= MAX_EVENTS):
		events.pop_front()
	events.append({"at": at, "time": now, "ink": ink, "recovery": recovery})

static func event_visible(event: Dictionary, now: float) -> bool:
	var age := now - float(event.time)
	return age >= 0.0 and age < LIFETIME

# Shared renderer parameters: reduced mode uses a fixed luminance and
# fixed position throughout the event, independent of simulation phase.
static func draw_parameters(age: float, still: bool, high: bool) -> Vector2:
	var progress := clampf(age / LIFETIME, 0.0, 1.0)
	return Vector2(.85 if still or high else lerpf(.76, 0.0, progress), 15.0 if still else lerpf(11.0, 21.0, progress))

static func visible_events(events: Array[Dictionary], now: float) -> Array[Dictionary]:
	var visible: Array[Dictionary] = []
	for event in events:
		if event_visible(event, now):
			visible.append(event)
	return visible

# The two tips face the collected item's real center; retain the
# same footprint and accessibility brightness contract.
static func recovery_corner(at: Vector2, distance: float, side: float) -> PackedVector2Array:
	var edge := at + Vector2(side * (distance - 4.0), -3.0)
	return PackedVector2Array([edge + Vector2(4.0 * side, -4.0), edge, edge + Vector2(4.0 * side, 4.0)])

static func draw(canvas: Node2D, events: Array[Dictionary], now: float, visual: Dictionary) -> void:
	var still := reduced(visual)
	var high: bool = visual.get("High contrast", false)
	for event in events:
		if not event_visible(event, now):
			continue
		var at: Vector2 = event.at
		var params := draw_parameters(now - float(event.time), still, high)
		var ink: Color = Color.WHITE if high else event.ink
		ink.a = params.x
		var distance := params.y
		if event.recovery:
			# Two inward-facing latch corners confirm a real collected
			# capsule or pickup, never a new collectible.
			for side in [-1.0, 1.0]:
				var points := recovery_corner(at, distance, side)
				if high:
					canvas.draw_polyline(points, Color("172330"), 4.0, true)
				canvas.draw_polyline(points, ink, 2.0, true)
		else:
			# Small disconnected metal fragments, not a circular hazard
			# ring. No full-body flash, particle nodes, or random physics.
			for index in (3 if still else 4):
				var direction := Vector2.from_angle(0.35 + index * TAU / (3.0 if still else 4.0))
				var chip := at + direction * distance * .7
				var points := PackedVector2Array([chip, chip + direction * 3.0 + direction.orthogonal() * 1.6, chip + direction * 5.0])
				canvas.draw_colored_polygon(points, Color("232c35"))
				canvas.draw_line(chip, chip + direction * 3.0, ink, 1.6, true)
