extends Node2D

const DEFAULT_STYLE := "orbital_standard"
const STYLE_ROOTS := {DEFAULT_STYLE: "res://art/vanguard/orbital_standard/"}
const PRIMARY_SIZES := [Vector2(14, 17), Vector2(16, 19), Vector2(18, 21)]

var _gear := {}
var _tier := 0
var _timers := {}


func fit(style: String, gear: Dictionary, tier: int) -> void:
	var style_root: String = STYLE_ROOTS.get(style, STYLE_ROOTS[DEFAULT_STYLE])
	if _gear == gear and _tier == tier:
		return
	_gear = gear.duplicate()
	_tier = tier
	for slot in gear:
		var part: Sprite2D = get_node(str(slot).capitalize())
		var stem: String = gear[slot]
		var size := Vector2(16, 16)
		var suffix := "_signature"
		if slot == "primary":
			stem += "_t%d" % tier
			size = PRIMARY_SIZES[tier - 1]
			suffix = "_muzzle"
		elif slot == "secondary":
			size = Vector2(17, 17)
			suffix = "_launch"
		part.texture = load(style_root + "parts/" + stem + ".svg")
		part.scale = size / part.texture.get_size()
		part.get_node("Cue").texture = load(style_root + "effects/" + stem + suffix + ".svg")


func pulse(slot: String) -> void:
	var cue: Sprite2D = get_node(slot + "/Cue")
	cue.show()
	_timers[slot] = 0.08


func clear_cues() -> void:
	_timers.clear()
	for slot in ["Primary", "Secondary", "Utility"]:
		get_node(slot + "/Cue").hide()


func _process(delta: float) -> void:
	for slot in _timers.keys():
		_timers[slot] -= delta
		if _timers[slot] <= 0.0:
			get_node(slot + "/Cue").hide()
			_timers.erase(slot)
