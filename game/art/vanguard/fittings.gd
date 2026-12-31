extends Node2D

const DEFAULT_STYLE := "orbital_standard"
const STYLES := [DEFAULT_STYLE, "ceramic_patrol", "foundry_fleet", "carbon_circuit", "heatbloom_titanium", "glacier_stencil", "eclipse_wing", "prism_veil", "saffron_guard", "crimson_comet"]
# The packed fittings scene already references this original texture. Keep
# profile validation and the initial title from acquiring it through this
# script dependency before an actual fitting panel or ship exists.
const STANDARD_HULL_PATH := "res://art/orbital/sprites/ships/vanguard.png"
var _style := ""
const PRIMARY_SIZES := [Vector2(14, 17), Vector2(16, 19), Vector2(18, 21)]
const CORE_HARDWARE_PATH := "res://art/vanguard/core_module_hardware.svg"
const HARDWARE_CELLS := [
	"pulse_cannon_t1", "pulse_cannon_t2", "pulse_cannon_t3",
	"plasma_spreader_t1", "plasma_spreader_t2", "plasma_spreader_t3",
	"warden_plasma_cannon_t1", "warden_plasma_cannon_t2", "warden_plasma_cannon_t3",
	"flare_cannon_t1", "flare_cannon_t2", "flare_cannon_t3",
	"threadbeam_t1", "threadbeam_t2", "threadbeam_t3",
	"crossline_cannon_t1", "crossline_cannon_t2", "crossline_cannon_t3",
	"missile_burst", "sweep_disc", "warden_missile_rack", "relay_pod", "rail_capacitor",
	"interceptor_pod", "signal_dart", "anchor_shot",
	"standard_shield", "vector_lens", "engine_accelerator", "reflection_lens",
	"warden_shield_core", "induction_coil", "flux_regulator", "quick_charge_cell",
]
static var _hardware_cache: Dictionary = {}
static var _hardware_atlas: Texture2D
var _core_hardware_active := false

const OPTIONS := {
	"wingtips": ["bulwark", "scythe", "fork"],
	"exhaust": ["bell", "slot", "iris"],
	"livery": ["patrol_bars", "chevron", "roundel", "mastery_triad", "mastery_sixfold", "belt_salvager", "trial_first", "trial_triad"],
	"lights": ["marker", "dock", "escort"],
	"trail": ["ion", "pulse", "vapor"],
}

const TRAIL_OFFSET_Y := {"": 0.0, "bell": 2.0, "slot": 3.25, "iris": 1.75}


static func resolve_choices(style: String, requested: Dictionary) -> Dictionary:
	var choices := {}
	for slot: String in OPTIONS:
		var id: Variant = requested.get(slot, "")
		if style in STYLES and id in OPTIONS[slot]:
			var path := overlay_path(style, slot, id)
			if ResourceLoader.exists(path) and load(path) is Texture2D:
				choices[slot] = id
	return choices


static func overlay_path(style: String, slot: String, id: String) -> String:
	return "res://art/vanguard/%s/%s/%s.%s" % [style, slot, id, "svg" if slot == "livery" and id in ["belt_salvager", "trial_first", "trial_triad"] else "png"]


var _choices := {}
var _gear := {}
var _tier := 0
var _timers := {}
const TierVisual := preload("res://art/vanguard/tier_visual.gd")
var _core_rank_visual: TierVisual


func fit(style: String, gear: Dictionary, tier: int, choices: Dictionary = {}) -> void:
	_fit(style, gear, tier, choices, false)


func _fit(style: String, gear: Dictionary, tier: int, choices: Dictionary, core_hardware: bool) -> void:
	$MountBed.hide()
	if is_instance_valid(_core_rank_visual):_core_rank_visual.hide()
	if style not in STYLES:
		style = DEFAULT_STYLE
	var style_root := "res://art/vanguard/" + style + "/"
	if _style == style and _gear == gear and _tier == tier and _choices == choices and _core_hardware_active == core_hardware:
		return
	var hull := _texture(STANDARD_HULL_PATH if style == DEFAULT_STYLE else style_root + "hull/vanguard.png")
	var resolved := {}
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
		var texture := _texture(style_root + "parts/" + stem + ".svg")
		var cue := _texture(style_root + "effects/" + stem + suffix + ".svg")
		if not texture or not cue or not hull:
			if style != DEFAULT_STYLE:
				_fit(DEFAULT_STYLE, gear, tier, {}, core_hardware)
			return
		if core_hardware:
			var module_texture := core_hardware_texture(stem)
			if module_texture != null: texture = module_texture
		resolved[part] = [texture, size, cue]
	_choices = choices.duplicate()
	var overlays := resolve_choices(style, choices)
	for slot: String in OPTIONS:
		var layer: Sprite2D = get_node(slot.capitalize())
		layer.texture = _texture(overlay_path(style, slot, overlays[slot])) if slot in overlays else null
	$Trail.position.y = 16.0 + TRAIL_OFFSET_Y[overlays.get("exhaust", "")]
	_style = style
	_core_hardware_active = core_hardware
	_gear = gear.duplicate()
	$Primary/Cue.flip_h = false
	$Primary/Cue.visible = gear.get("primary") == "crossline_cannon"
	_tier = tier
	$Hull.texture = hull
	for part: Sprite2D in resolved:
		part.texture = resolved[part][0]
		part.scale = resolved[part][1] / part.texture.get_size()
		part.get_node("Cue").texture = resolved[part][2]


func fit_core(style: String, gear: Dictionary, tier: int, choices: Dictionary = {}) -> void:
	_fit(style, gear, clampi(tier,1,3), choices, true)
	$MountBed.visible = not _gear.is_empty()
	if not is_instance_valid(_core_rank_visual):
		_core_rank_visual=TierVisual.new()
		_core_rank_visual.name="CoreRankVisual"
		add_child(_core_rank_visual)
	_core_rank_visual.configure(gear.get("primary","pulse_cannon"),tier)
	_core_rank_visual.show()


static func core_hardware_texture(id: String) -> AtlasTexture:
	if not _hardware_cache.has(id):
		var index := HARDWARE_CELLS.find(id)
		if index < 0: return null
		if _hardware_atlas == null:
			_hardware_atlas = load(CORE_HARDWARE_PATH) as Texture2D
		if _hardware_atlas == null: return null
		var cell := AtlasTexture.new()
		cell.atlas = _hardware_atlas
		@warning_ignore("integer_division")
		cell.region = Rect2((index % 8) * 128, (index / 8) * 128, 128, 128)
		cell.filter_clip = true
		_hardware_cache[id] = cell
	return _hardware_cache[id] as AtlasTexture


func set_crossline_side(side: int) -> void:
	_timers.erase("Primary")
	$Primary/Cue.flip_h = side > 0
	$Primary/Cue.show()


func _texture(path: String) -> Texture2D:
	return load(path) if ResourceLoader.exists(path) else null


func set_reduced_effects(reduced: bool) -> void:
	if is_instance_valid(_core_rank_visual) and _core_rank_visual.reduced!=reduced:
		_core_rank_visual.reduced=reduced
		_core_rank_visual.queue_redraw()
	$Lights.self_modulate.a = 0.32 if reduced else 0.68
	$Trail.self_modulate.a = 0.20 if reduced else 0.46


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
