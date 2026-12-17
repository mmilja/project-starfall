extends RefCounted

## Gear presentation only. The actual fitting contract and runtime still
## own admission, earned rank, compatible gear and every mechanical effect.
const Fit := preload("res://profile/core_fit_contract.gd")
const LABELS := {
	"standard_shield":"Pickup reach", "engine_accelerator":"Steering",
	"reflection_lens":"Projectile spread", "vector_lens":"Motion aim",
	"warden_shield_core":"Shield pickup reach", "induction_coil":"Secondary travel",
	"flux_regulator":"Weapon pickup fall", "quick_charge_cell":"Ammo pickup fall",
}

static func preview_id(draft: Dictionary) -> String:
	var gear: Dictionary = draft.get("gear",{})
	var id: String = gear.get("utility","")
	var path: String = draft.get("utility_path","Stock")
	if not LABELS.has(id) or path=="Stock" or path not in Fit.UTILITY_PATHS.get(id,[]): return ""
	if id==Fit.Utility.Focus.ID and not Fit.Utility.Focus.supports(gear.get("primary","")): return ""
	if id==Fit.Utility.Vector.ID and not Fit.Utility.Vector.supports(gear.get("primary","")): return ""
	if id==Fit.Utility.Induction.ID and (draft.get("secondary_path","Stock")!="Stock" or not Fit.Utility.Induction.supports(gear.get("secondary",""))): return ""
	return id

static func glyph(canvas: CanvasItem, at: Vector2, id: String, path: String, ink: Color) -> void:
	var a := path=="A"
	match id:
		"standard_shield":
			var w := 7.0 if a else 5.0
			canvas.draw_polyline(PackedVector2Array([at+Vector2(-w,1),at+Vector2(-w,-4),at+Vector2(-3,-4)]),ink,1.3,true)
			canvas.draw_polyline(PackedVector2Array([at+Vector2(w,-1),at+Vector2(w,4),at+Vector2(3,4)]),ink,1.3,true)
			canvas.draw_circle(at,1.8,ink)
		"engine_accelerator":
			canvas.draw_polyline(PackedVector2Array([at+Vector2(-5,0),at+Vector2(0,-5),at+Vector2(5,0)]),ink,1.5,true)
			canvas.draw_polyline(PackedVector2Array([at+Vector2(-5,4),at+Vector2(0,0),at+Vector2(5,4)]),ink,1.5,true)
		"reflection_lens":
			var spread := 3.0 if a else 6.0
			for dx in [-spread,0.0,spread]:canvas.draw_line(at+Vector2(0,5),at+Vector2(dx,-5),ink,1.1,true)
		"vector_lens":
			var x := 6.0 if a else -6.0
			canvas.draw_polyline(PackedVector2Array([at+Vector2(-x,5),at,at+Vector2(x,-5),at+Vector2(x,-2)]),ink,1.4,true)
		"warden_shield_core":
			canvas.draw_polyline(PackedVector2Array([at+Vector2(-5,-4),at+Vector2(5,-4),at+Vector2(4,2),at+Vector2(0,6),at+Vector2(-4,2),at+Vector2(-5,-4)]),ink,1.3,true)
		"induction_coil":
			canvas.draw_arc(at,6,0.2,5.6,18,ink,1.3,true)
			canvas.draw_arc(at,3.2,0.2,5.6,14,ink,1.1,true)
		"flux_regulator":
			canvas.draw_polyline(PackedVector2Array([at+Vector2(0,-5),at+Vector2(5,0),at+Vector2(0,5),at+Vector2(-5,0),at+Vector2(0,-5)]),ink,1.3,true)
			canvas.draw_line(at+Vector2(-7,0),at+Vector2(7,0),ink,1.1,true)
		"quick_charge_cell":
			canvas.draw_rect(Rect2(at-Vector2(6,4),Vector2(5,8)),ink,false,1.1)
			canvas.draw_rect(Rect2(at+Vector2(1,-4),Vector2(5,8)),ink,false,1.1)
