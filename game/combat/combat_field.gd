extends RefCounted

# Keep existing authored center x=360 in both field coordinates. The Wide
# viewport must frame this world rectangle, not rescale its hazards.
const CLASSIC := Rect2(0, 0, 720, 960)
const WIDE := Rect2(-72, 0, 864, 960)
const EDGE_INSET := 72.0
const SHIP_Y_OFFSET := 864.0


static func center(field: Rect2) -> Vector2:
	return Vector2(field.get_center().x, field.position.y + SHIP_Y_OFFSET)


static func half_travel(field: Rect2) -> float:
	return field.size.x * 0.5 - EDGE_INSET


# InputEvent positions supplied by the viewport are already aspect-fit logical
# coordinates. The canvas transform alone maps them into the centered world.
static func pointer_world(parent: CanvasItem, logical: Vector2) -> Vector2:
	return parent.get_global_transform_with_canvas().affine_inverse() * logical if parent != null else logical


static func world_to_viewport(parent: CanvasItem, point: Vector2) -> Vector2:
	return parent.get_global_transform_with_canvas() * point if parent != null else point
