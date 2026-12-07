extends RefCounted

const RECOVERIES := [
	"flare_cannon", "rail_capacitor", "induction_coil",
	"plasma_spreader", "engine_accelerator", "reflection_lens",
	"warden_plasma_cannon", "warden_missile_rack", "warden_shield_core",
]

const SLOT_MODULES := {
	"primary": ["pulse_cannon", "plasma_spreader", "warden_plasma_cannon", "flare_cannon"],
	"secondary": ["missile_burst", "warden_missile_rack", "rail_capacitor"],
	"utility": ["standard_shield", "engine_accelerator", "reflection_lens", "warden_shield_core", "induction_coil"],
}
