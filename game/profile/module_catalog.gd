extends RefCounted

const RECOVERIES := [
	"anchor_shot",
	"crossline_cannon", "signal_dart",
	"sweep_disc", "vector_lens", "threadbeam", "interceptor_pod", "quick_charge_cell",
	"flux_regulator", "flare_cannon", "relay_pod", "rail_capacitor", "induction_coil",
	"plasma_spreader", "engine_accelerator", "reflection_lens",
	"warden_plasma_cannon", "warden_missile_rack", "warden_shield_core",
]

const SLOT_MODULES := {
	"primary": ["pulse_cannon", "plasma_spreader", "warden_plasma_cannon", "flare_cannon", "threadbeam", "crossline_cannon"],
	"secondary": ["missile_burst", "sweep_disc", "warden_missile_rack", "relay_pod", "rail_capacitor", "interceptor_pod", "signal_dart", "anchor_shot"],
	"utility": ["standard_shield", "vector_lens", "engine_accelerator", "reflection_lens", "warden_shield_core", "induction_coil", "flux_regulator", "quick_charge_cell"],
}


const ACCELERATOR_EFFECT := "25% faster steering with standard shield behavior."

const ACQUISITION := {
	"anchor_shot": "Collect the marked Relay Gantry tail Rook recovery and win Dead Colony.",
	"pulse_cannon": "Starter equipment.",
	"missile_burst": "Starter equipment.",
	"standard_shield": "Starter equipment.",
	"plasma_spreader": "Collect the marked Rook's recovery and win Orbital Defense.",
	"engine_accelerator": "Collect the marked Needle's recovery and win Orbital Defense.",
	"reflection_lens": "Collect the marked Relay's recovery and win Orbital Defense.",
	"warden_plasma_cannon": "Win Orbital Defense and confirm the Iron Warden's intact plasma cannon.",
	"warden_missile_rack": "Win Orbital Defense and confirm the Iron Warden's intact missile rack.",
	"warden_shield_core": "Win Orbital Defense and confirm the Iron Warden's intact shield core.",
	"signal_dart": "Collect the marked Picket Line Rook recovery and win Final Armada.",
	"crossline_cannon": "Collect the marked Bastion recovery and win Orbital Defense.",
	"vector_lens": "Collect the marked west Lens recovery and win Event Horizon.",
	"sweep_disc": "Collect the marked Approach Rook recovery and win Dead Colony.",
	"threadbeam": "Collect the marked Split Signal Rook recovery and win Crimson Nebula.",
	"interceptor_pod": "Collect the marked Feeding Lane Rook recovery and win The Hive.",
	"quick_charge_cell": "Collect the marked Queen’s Corridor Bastion recovery and win The Hive.",
	"flux_regulator": "Recover the Gravity Custodian's intact field regulator.",
	"relay_pod": "Recover the Brood Regent's intact signal organ.",
	"flare_cannon": "Recover the Veil Frigate's intact emitter.",
	"rail_capacitor": "Collect the wave-two carrier's recovery and win Dead Colony.",
	"induction_coil": "Recover the Foundry Sentinel's intact coil.",
}

const TRADE_OFFS := {
	"anchor_shot": "Delayed stationary line: spends a charge even if no target crosses. Two charges.",
	"pulse_cannon": "Narrow firing lanes leave the flanks open.",
	"plasma_spreader": "Bolts travel slower and volleys fire half as often as Pulse.",
	"warden_plasma_cannon": "Harder hits come at half the Pulse volley rate.",
	"flare_cannon": "One bolt until the split at range.",
	"threadbeam": "Breaking contact resets the damage ramp.",
	"crossline_cannon": "Alternating angles leave the center between shots.",
	"missile_burst": "Each three-missile volley spends one of two charges.",
	"sweep_disc": "Each launch spends the only stored charge.",
	"warden_missile_rack": "One tracking missile and one stored charge.",
	"relay_pod": "One of two charges per pod, with a delay before the pulses.",
	"rail_capacitor": "One stored charge. The shot stops on a boss.",
	"interceptor_pod": "Short range and one stored charge, spent on clearing bolts.",
	"signal_dart": "Requires a follow-up hit within two seconds. Stores two charges.",
	"standard_shield": "120 ms reflect window. Absorbs cost 12 energy on top of hold drain.",
	"vector_lens": "80 ms reflect window, down from 120 ms.",
	"engine_accelerator": "Takes the utility slot. Steer around rail attacks.",
	"reflection_lens": "180 ms reflect window with faster hold drain.",
	"warden_shield_core": "Recharge starts after 1.5 seconds instead of 1.",
	"induction_coil": "18 energy per absorb and faster hold drain.",
	"flux_regulator": "The refund needs timing. Recharge starts after 1.5 seconds.",
	"quick_charge_cell": "80 energy capacity instead of 100.",
}

const EFFECTS := {
	"anchor_shot": "Places a short line ahead. Arms after 0.3 s; damages the first eligible crossing for 4.",
	"crossline_cannon": "Alternates left and right. Higher tiers widen the firing angle.",
	"signal_dart": "Spend one charge to mark a target for two seconds. Hit it with primary fire for +3 damage.",
	"sweep_disc": "One charge. Sweeps right and returns on a wider arc.",
	"vector_lens": "Shorter reflect window. Returns shots along your aim.",
	"threadbeam": "Hold contact with one target to build beam power.",
	"interceptor_pod": "Clears up to four nearby bolts in a forward cone. Stores one charge.",
	"quick_charge_cell": "Stores 80 energy. Recharge begins 0.65 seconds after release.",
	"flux_regulator": "Reflect and release for 8 energy. Recharge begins after 1.5 seconds.",
	"relay_pod": "One charge per pod. Anchors ahead, then fires three narrow pulses.",
	"flare_cannon": "Splits at 224 px. Higher tiers fire faster. Aim off-center at range to cover both flanks.",
	"rail_capacitor": "One charge. Pierces one enemy, stops on a boss.",
	"induction_coil": "Standard reflect timing. Stronger returns, costlier absorbs.",
	"pulse_cannon": "Fast, straight pulses. Power-ups add firing lanes.",
	"plasma_spreader": "Trades firing speed for a wide fan that catches off-center targets.",
	"warden_plasma_cannon": "Harder hits in narrow lanes. Slower fire rate.",
	"missile_burst": "Three missiles in a fan. Stores two charges.",
	"warden_missile_rack": "One tracking missile per shot. Stores one charge.",
	"standard_shield": "Reflect on activation, then hold to absorb.",
	"engine_accelerator": ACCELERATOR_EFFECT,
	"reflection_lens": "Longer reflection window. Holding drains energy faster.",
	"warden_shield_core": "Longer absorption. Recharge starts later.",
}
