extends "res://combat/iron_warden.gd"

const MODULES := {
	Part.PLASMA: "Warden Plasma Cannon",
	Part.MISSILE: "Warden Missile Rack",
	Part.SHIELD: "Warden Shield Core",
}
const MODULE_IDS := {
	Part.PLASMA: &"warden_plasma_cannon",
	Part.MISSILE: &"warden_missile_rack",
	Part.SHIELD: &"warden_shield_core",
}


func salvage_names() -> Dictionary:
	return MODULES


func salvage_ids() -> Dictionary:
	return MODULE_IDS


func part_name(part: int) -> String:
	return NAMES[part]


func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed(&"drill_restart"):
		get_tree().reload_current_scene()
		return
	if outcome != Outcome.FIGHTING:
		return
	run.advance(delta)
	var previous_contacts := contacts
	advance_combat(delta)
	if contacts != previous_contacts:
		run.queue_core_contact(RunState.ContactSource.BOSS, contacts, StringName("boss:%d" % contacts), &"Boss attack")
	run.settle_core_contacts(hp[Part.CORE] == 0)
	resolve_step()


func _draw() -> void:
	super()
	if standalone:
		draw_string(ThemeDB.fallback_font, Vector2(20, 98), "Tier %d" % run.primary_tier)
