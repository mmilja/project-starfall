extends "res://combat/iron_warden.gd"

const RunState = preload("res://combat/run_state.gd")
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
signal salvage_confirmed
enum Outcome { FIGHTING, DEFEAT, OFFER, VICTORY }

var run := RunState.new()
var outcome := Outcome.FIGHTING
var survivors: Array[int] = []
var confirmed_module := ""
@onready var results: VBoxContainer = $Results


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
		run.try_take_hit(hp[Part.CORE] == 0)
	resolve_step()


func resolve_step() -> void:
	if outcome != Outcome.FIGHTING:
		return
	if hp[Part.CORE] == 0:
		for part: int in MODULES:
			if hp[part] > 0:
				survivors.append(part)
		survivors.make_read_only()
		outcome = Outcome.VICTORY if survivors.is_empty() else Outcome.OFFER
	elif run.lives == 0:
		outcome = Outcome.DEFEAT
	else:
		return

	ship.set_physics_process(false)
	ship.set_process_input(false)
	results.show()
	var title: Label = $Results/Title
	if outcome == Outcome.DEFEAT:
		title.text = "Defeat"
	elif survivors.is_empty():
		title.text = "Victory — all subsystems destroyed. No salvage."
	else:
		title.text = "Victory — confirm one salvage module"
		for part in survivors:
			var choice := Button.new()
			choice.text = MODULES[part]
			choice.pressed.connect(confirm_salvage.bind(part))
			results.add_child(choice)
		(results.get_child(1) as Button).grab_focus()


func confirm_salvage(part: int) -> void:
	if outcome != Outcome.OFFER or not survivors.has(part):
		return
	outcome = Outcome.VICTORY
	confirmed_module = MODULES[part]
	run.record_recovery(MODULE_IDS[part], confirmed_module, true)
	$Results/Title.text = "Victory — recovered " + confirmed_module
	for child in results.get_children():
		if child is Button:
			child.hide()
	salvage_confirmed.emit()


func _draw() -> void:
	super()
	if standalone:
		draw_string(ThemeDB.fallback_font, Vector2(20, 98), "Lives %d" % run.lives)
