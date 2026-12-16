extends RefCounted
## A non-targetable background installation. No physics, budget, or rewards.
const FOUNDRY_RAIL := preload("res://rc/art/world_sources/foundry_rail.webp")
const CEILING_RAIL := preload("res://rc/art/world_sources/ceiling_rail.webp")
const LENS := preload("res://rc/art/world_sources/horizon_lens.webp")
const BATTERY := preload("res://rc/art/world_sources/armada_battery.webp")
const DRONE := preload("res://rc/art/world_sources/practice_drone.webp")
const DEBRIS_HATCH := preload("res://rc/art/world_sources/debris_hatch.webp")

enum Kind { RAIL, CURVE, DEBRIS_HATCH, TRAINING, ARMADA_BATTERY }
var id: StringName
var muzzle: Vector2
var kind: Kind

func _init(source_id: StringName, anchor: Vector2, visual_kind: Kind) -> void:
	id = source_id
	muzzle = anchor
	kind = visual_kind

func draw(canvas: CanvasItem, high: bool = false, energy: Color = Color.TRANSPARENT) -> void:
	var size := Vector2(72, 48)
	var uv := Vector2(0.5, 0.85)
	var art := FOUNDRY_RAIL
	var tint := Color.WHITE
	match kind:
		Kind.CURVE:
			art = LENS
			size = Vector2(64, 48)
			uv = Vector2(0.5, 0.5)
		Kind.TRAINING:
			art = DRONE
		Kind.ARMADA_BATTERY:
			art = BATTERY
			size *= 0.5
		Kind.DEBRIS_HATCH:
			art = DEBRIS_HATCH
			if muzzle.y <= 0.0:
				# This aperture is physically flush with the ceiling. Use the
				# alternate rim housing, distinctly tinted for the debris chute.
				art = CEILING_RAIL
				size = Vector2(72, 28)
				uv = Vector2(0.5, 0.0)
				tint = Color.WHITE if high else Color("f5bd8a")
		_:
			if muzzle.y <= 0.0:
				art = CEILING_RAIL
				size = Vector2(72, 28)
				uv = Vector2(0.5, 0.0)
	canvas.draw_texture_rect(art, Rect2(muzzle - size * uv, size), false, tint)
	if energy.a > 0.0:
		canvas.draw_circle(muzzle, 4.0, Color.WHITE if high else energy)
