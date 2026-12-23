extends RefCounted
## First-clear candidates: exact prior-sector ownership, one Orbital salvage
## choice per row, no item required for its own recovery. These are isolated
## test fittings, not fabricated player unlocks. Expert may have more owned.
const STARTER:=["pulse_cannon","missile_burst","standard_shield"]
const BASE:=["pulse_cannon","missile_burst","standard_shield","Stock","Stock",[]]
const CANDIDATES:=[
	[["pulse_cannon","missile_burst","standard_shield","A","A",[]],["pulse_cannon","missile_burst","standard_shield","B","B",[]]],
	[["plasma_spreader","missile_burst","engine_accelerator","B","A",[]],["pulse_cannon","warden_missile_rack","reflection_lens","A","A",[]]],
	[["crossline_cannon","sweep_disc","reflection_lens","B","B",[]],["warden_plasma_cannon","rail_capacitor","induction_coil","Stock","A",[]]],
	[["threadbeam","anchor_shot","engine_accelerator","A","B",[]],["flare_cannon","sweep_disc","reflection_lens","A","B",[]]],
	[["pulse_cannon","interceptor_pod","warden_shield_core","B","B",[]],["plasma_spreader","relay_pod","standard_shield","B","B",["quick_charge_cell"]]],
	[["threadbeam","rail_capacitor","standard_shield","A","A",["flux_regulator"]],["crossline_cannon","interceptor_pod","vector_lens","A","B",[]]],
]
const REPLAY:=["pulse_cannon","signal_dart","induction_coil","Stock","B",[]]
static func row(sector:int,variant:int)->Array:
	return BASE if variant==0 else (REPLAY if variant==3 else CANDIDATES[sector][variant-1])
static func owned_for(fit:Array)->Array:
	var owned:=STARTER.duplicate()
	for id in [fit[0],fit[1],fit[2]]+fit[5]:
		if id not in owned:owned.append(id)
	return owned
static func draft(store:Node,fit:Array)->Dictionary:
	var out:=preload("res://profile/core_fit_contract.gd").current_draft(store)
	out.gear={"primary":fit[0],"secondary":fit[1],"utility":fit[2]};out.secondary_path=fit[3];out.utility_path=fit[4]
	return out
