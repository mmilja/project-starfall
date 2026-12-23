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


## Catalog retains historical reward IDs and receipts, but the live Hangar
## only equips six utility bodies. Two recovered parts extend the Standard Rig.
const RIG_UPGRADES := {"flux_regulator":"A","quick_charge_cell":"B"}
const ACTIVE_UTILITIES := ["standard_shield","vector_lens","engine_accelerator","reflection_lens","warden_shield_core","induction_coil"]

static func active_slot(slot:String)->Array:
	return ACTIVE_UTILITIES if slot=="utility" else SLOT_MODULES[slot]

static func rig_upgrade_label(id:String)->String:
	match id:
		"flux_regulator":return "Rig A · Flux Regulator"
		"quick_charge_cell":return "Rig B · Supply Cell"
	return ""

const ACCELERATOR_EFFECT := "25% faster steering at stock rank; earned paths tune movement."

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
	"signal_dart": "After the Signal Dart demonstration, collect the marked Rook recovery in a later Relay formation and win Final Armada.",
	"crossline_cannon": "Collect the marked Bastion recovery and win Orbital Defense.",
	"vector_lens": "Collect the marked west Lens recovery and win Event Horizon.",
	"sweep_disc": "After the Sweep Disc demonstration, collect the marked Relay Gantry right Rook recovery and win Dead Colony.",
	"threadbeam": "Collect the marked Split Signal Rook recovery and win Crimson Nebula.",
	"interceptor_pod": "Collect the marked Feeding Lane Rook recovery and win The Hive.",
	"quick_charge_cell": "Collect the marked Queen’s Corridor Bastion recovery and win The Hive.",
	"flux_regulator": "Recover the Gravity Custodian's intact field regulator.",
	"relay_pod": "Recover the Brood Regent's intact signal organ.",
	"flare_cannon": "Recover the Veil Frigate's intact emitter.",
	"rail_capacitor": "Collect the wave-two carrier's recovery and win Dead Colony.",
	"induction_coil": "Recover the Foundry Sentinel's intact coil.",
}

# Compact visible recovery cues use the same source identity as ACQUISITION.
# These describe the authored source only; they cannot authorize a reward.
const RECOVERY_CUE := {
	"pulse_cannon": "Starter equipment", "missile_burst": "Starter equipment", "standard_shield": "Starter equipment",
	"plasma_spreader": "Marked Rook", "engine_accelerator": "Marked Needle", "reflection_lens": "Marked Relay", "crossline_cannon": "Marked Bastion",
	"warden_plasma_cannon": "Iron Warden · intact cannon", "warden_missile_rack": "Iron Warden · intact rack", "warden_shield_core": "Iron Warden · intact core",
	"sweep_disc": "Relay Gantry · right Rook after demo", "anchor_shot": "Relay Gantry · tail Rook", "rail_capacitor": "Wave two · marked carrier", "induction_coil": "Foundry Sentinel · intact coil",
	"threadbeam": "Split Signal · marked Rook", "flare_cannon": "Veil Frigate · intact emitter",
	"interceptor_pod": "Feeding Lane · marked Rook", "quick_charge_cell": "Queen’s Corridor · marked Bastion", "relay_pod": "Brood Regent · intact signal organ",
	"vector_lens": "Marked west Lens", "flux_regulator": "Gravity Custodian · intact field regulator",
	"signal_dart": "Later Relay · marked Rook after demo",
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
	"standard_shield": "Improves physical pickup reach; no extra shield slots.",
	"vector_lens": "Steering-linked aim bias trades head-on consistency for motion control.",
	"engine_accelerator": "Takes the utility slot. Steer around rail attacks.",
	"reflection_lens": "Projectile fan width changes; no damage or cadence bonus.",
	"warden_shield_core": "Only improves shield pickup reach; passive shield cap stays three.",
	"induction_coil": "Changes travel behavior of eligible paid secondaries; no free charges.",
	"flux_regulator": "Changes the fall speed of new weapon-rank pickups, not drop odds.",
	"quick_charge_cell": "Changes the timing and reach of authored secondary-ammo pickups; no refill.",
}

const EFFECTS := {
	"anchor_shot": "Places a short line ahead. Arms after 0.3 s; damages the first eligible crossing for 4.",
	"crossline_cannon": "Alternating side lanes. Offset your ship to align one lane with the target.",
	"signal_dart": "Spend one charge to mark a target for two seconds. Hit it with primary fire for +3 damage.",
	"sweep_disc": "One charge. Sweeps right and returns on a wider arc.",
	"vector_lens": "Vector Lens alters heading according to actual lateral movement.",
	"threadbeam": "Hold contact with one target to build beam power.",
	"interceptor_pod": "Clears up to four nearby bolts in a forward cone. Stores one charge.",
	"quick_charge_cell": "Supply Cell adjusts new secondary-ammo pickup fall and reach.",
	"flux_regulator": "Flux Regulator adjusts the fall speed of new weapon-rank pickups.",
	"relay_pod": "One charge per pod. Anchors ahead, then fires three narrow pulses.",
	"flare_cannon": "Forks at range. Shift sideways so one branch hits the target instead of the empty center.",
	"rail_capacitor": "One charge. Pierces one enemy, stops on a boss.",
	"induction_coil": "Induction Coil adjusts eligible paid secondary projectile travel.",
	"pulse_cannon": "Fast, straight pulses. Power-ups add firing lanes.",
	"plasma_spreader": "Trades firing speed for a wide fan that catches off-center targets.",
	"warden_plasma_cannon": "Harder hits in narrow lanes. Slower fire rate.",
	"missile_burst": "Three missiles in a fan. Stores two charges.",
	"warden_missile_rack": "One tracking missile per shot. Stores one charge.",
	"standard_shield": "Standard Rig improves physical pickup reach as utility rank grows.",
	"engine_accelerator": ACCELERATOR_EFFECT,
	"reflection_lens": "Focus Lens adjusts primary spread without increasing damage or cadence.",
	"warden_shield_core": "Shield Carrier Core improves passive shield pickup reach; maximum three charges.",
}
