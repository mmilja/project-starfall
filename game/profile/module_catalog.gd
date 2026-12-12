extends RefCounted

const RECOVERIES := [
	"crossline_cannon", "signal_dart",
	"sweep_disc", "vector_lens", "threadbeam", "interceptor_pod", "quick_charge_cell",
	"flux_regulator", "flare_cannon", "relay_pod", "rail_capacitor", "induction_coil",
	"plasma_spreader", "engine_accelerator", "reflection_lens",
	"warden_plasma_cannon", "warden_missile_rack", "warden_shield_core",
]

const SLOT_MODULES := {
	"primary": ["pulse_cannon", "plasma_spreader", "warden_plasma_cannon", "flare_cannon", "threadbeam", "crossline_cannon"],
	"secondary": ["missile_burst", "sweep_disc", "warden_missile_rack", "relay_pod", "rail_capacitor", "interceptor_pod", "signal_dart"],
	"utility": ["standard_shield", "vector_lens", "engine_accelerator", "reflection_lens", "warden_shield_core", "induction_coil", "flux_regulator", "quick_charge_cell"],
}
