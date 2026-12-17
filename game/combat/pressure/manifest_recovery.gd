extends RefCounted

## Fixed opportunity identity/count by priced packet, never number of spawned
## enemies or speed of clear. Exact C22 flank changes keep the same actor IDs.
const Profile := preload("res://combat/recovery_profile.gd")
const Drop := preload("res://combat/adaptive_recovery.gd")
const State := preload("res://combat/run_state.gd")
const PickupRange := preload("res://combat/weapon_range.gd")
const TOP := 635.0
const SLOTS := [
	[&"colony.approach.lead", 0, &"p00_first_rook", 4, 480.0, &"exit"],
	[&"colony.approach.tail", 0, &"p00_last_rook", 36, 480.0, &"clear"],
	[&"colony.salvage.carrier", 1, &"p01_rook_carrier", 55, 360.0, &""],
	[&"colony.salvage.tail", 1, &"p01_tail_escort", 88, 360.0, &"clear"],
	[&"colony.conveyor.lead", 2, &"p02_left_needle", 103, 480.0, &"exit"],
	[&"colony.conveyor.tail", 2, &"p02_last_needle", 130, 220.0, &"clear"],
	[&"colony.loading.bastion", 3, &"p03_loading_bastion", 150, 360.0, &""],
	[&"colony.gantry.relay", 4, &"p04_gantry_relay", 173, 570.0, &""],
	[&"colony.gantry.tail", 4, &"p04_gantry_tail", 216, 570.0, &"clear"],
	[&"colony.furnace.rook", 5, &"p05_furnace_rook", 235, 570.0, &"exit"],
	[&"colony.furnace.pass", 5, &"p05_furnace_pass", 255, 570.0, &"exit"],
]
const ANCHORS := [Vector2i(0, 300), Vector2i(98, 450), Vector2i(156, 600), Vector2i(266, 800)]
const BASELINE_PROFILE := "colony_c23_candidate_v1"
const CARRYOVER_PROFILE := "colony_c26r_carryover_candidate_v1"
# C25 actual eight ordinary-entry guided finish ranks 5,5,5,6,6,6,7,7
# yield median T6. Preserve C23's relative 0/30/60/100% rise to T8.
const CARRYOVER_ANCHORS := [Vector2i(0, 600), Vector2i(98, 660), Vector2i(156, 720), Vector2i(266, 800)]

const CRIMSON_PROFILE := "crimson_c27r_carryover_candidate_v1"
# Source intervals: [0,16), [16,51), [51,74), [74,90), [90,106).
# One actual named opportunity per distinct packet. The Red Inlet existing
# weapon clear reward is the only authored weapon pickup replaced.
const CRIMSON_SLOTS := [
	[&"crimson.inlet.lead", 0, &"inlet_lead", 8, 320.0, &"clear"],
	[&"crimson.signal.needle", 1, &"signal_needle", 40, 325.0, &""],
	[&"crimson.escort.relay", 2, &"escort_relay", 58, 390.0, &""],
	[&"crimson.crosswind.rook", 3, &"crosswind_rook", 84, 410.0, &""],
	[&"crimson.beacon.bastion", 4, &"beacon_bastion", 100, 398.0, &""],
]
const CRIMSON_ANCHORS := [Vector2i(0,800), Vector2i(51,840), Vector2i(90,880), Vector2i(106,900)]
const HIVE_PROFILE := "hive_c28r_carryover_candidate_v1"
# C27 ordinary matched median T8; no arbitrary carryover gain. The six
# distinct named source targets, with only Split Brood's mapped clear
# fallback, never award an additional token for withdrawn escorts.
const HIVE_SLOTS := [
	[&"hive.outer.signal", 0, &"outer_signal", 12, 360.0, &""],
	[&"hive.split.signal", 1, &"left_signal", 45, 212.0, &"clear"],
	[&"hive.feeding.signal", 2, &"feeding_signal", 108, 360.0, &""],
	[&"hive.shedding.diver", 3, &"diver", 151, 265.0, &""],
	[&"hive.corridor.guard", 4, &"guard", 190, 272.0, &""],
	[&"hive.corridor.heavy", 4, &"heavy", 224, 360.0, &""],
]
const HIVE_ANCHORS := [Vector2i(0,800), Vector2i(89,840), Vector2i(170,880), Vector2i(235,900)]
const HORIZON_PROFILE := "horizon_c29r_carryover_candidate_v1"
# C28 ordinary measured median T9. One timed Flyby replacement uses
# the actual original packet reward signal, not a fictional Rook kill.
const HORIZON_SLOTS := [
	[&"horizon.rim.clear", 0, &"gate_rim", 11, 360.0, &"clear"],
	[&"horizon.flyby.timed", 1, &"flyby", 15, 360.0, &"timed"],
	[&"horizon.pocket.rook", 2, &"pocket_rook", 48, 275.0, &"exit"],
	[&"horizon.lens.west", 3, &"west_lens", 70, 216.0, &"exit"],
]
const HORIZON_ANCHORS := [Vector2i(0,900), Vector2i(39,930), Vector2i(89,970), Vector2i(106,1000)]
const ARMADA_PROFILE := "armada_c30r_carryover_candidate_v1"
# C29 ordinary median T9; the final source has three ordinary packets,
# with no authored weapon reward. No GF06 floor or automatic credit.
const ARMADA_SLOTS := [
	[&"armada.picket.rook",0,&"signal_rook",12,540.0,&"exit"],
	[&"armada.relay.signal",1,&"outer_signal",31,360.0,&""],
	[&"armada.fleet.lens",2,&"west_lens",77,216.0,&"exit"],
]
const ARMADA_ANCHORS := [Vector2i(0,900),Vector2i(19,930),Vector2i(62,970),Vector2i(93,1000)]
const EXPERT_COLONY_PROFILE := "expert_colony_x09_recovery_v1"
const EXPERT_COLONY_ENTRY := 11
const EXPERT_COLONY_EXPECTED := 12
const EXPERT_COLONY_ANCHORS := [Vector2i(0,1100),Vector2i(98,1140),Vector2i(156,1170),Vector2i(266,1190),Vector2i(324,1200)]
const EXPERT_COLONY_EXTRA := [
	[&"expert.colony.forge.carrier",6,&"x09_forge_carrier",286,600.0,&""],
	[&"expert.colony.forge.pass",7,&"x09_forge_sweep_far",318,120.0,&"exit"],
]
const EXPERT_CRIMSON_PROFILE := "expert_crimson_x10_recovery_v1"
const EXPERT_CRIMSON_ENTRY := 13
const EXPERT_CRIMSON_EXPECTED := 14
const EXPERT_CRIMSON_ANCHORS := [Vector2i(0,1300),Vector2i(51,1320),Vector2i(90,1350),Vector2i(106,1370),Vector2i(160,1400)]
const EXPERT_CRIMSON_EXTRA := [
	[&"expert.crimson.jammer",5,&"x10_jammer",118,120.0,&"exit"],
	[&"expert.crimson.split",6,&"x10_split_second",145,500.0,&"exit"],
]
const EXPERT_HIVE_PROFILE := "expert_hive_x11_recovery_v1"
const EXPERT_HIVE_ENTRY := 14
const EXPERT_HIVE_EXPECTED := 15
const EXPERT_HIVE_ANCHORS := [Vector2i(0,1400),Vector2i(89,1420),Vector2i(170,1450),Vector2i(235,1470),Vector2i(315,1500)]
const EXPERT_HIVE_EXTRA := [
	[&"expert.hive.required.brood",5,&"x11_required_brood",254,295.0,&""],
	[&"expert.hive.stagger.signal",6,&"x11_stagger_signal",294,360.0,&""],
]
const EXPERT_HORIZON_PROFILE := "expert_horizon_x12_recovery_v1"
const EXPERT_HORIZON_ENTRY := 14
const EXPERT_HORIZON_EXPECTED := 15
const EXPERT_HORIZON_ANCHORS := [Vector2i(0,1400),Vector2i(39,1430),Vector2i(89,1460),Vector2i(106,1470),Vector2i(174,1500)]
const EXPERT_HORIZON_EXTRA := [
	[&"expert.horizon.support.lens",5,&"x12_support_lens",125,216.0,&"exit"],
	[&"expert.horizon.shift.lens",6,&"x12_shift_lens",160,365.0,&"exit"],
]
const EXPERT_ARMADA_PROFILE := "expert_armada_x13_recovery_v1"
const EXPERT_ARMADA_ENTRY := 14
const EXPERT_ARMADA_EXPECTED := 15
const EXPERT_ARMADA_ANCHORS := [Vector2i(0,1400),Vector2i(19,1410),Vector2i(62,1440),Vector2i(93,1460),Vector2i(180,1500)]
const EXPERT_ARMADA_EXTRA := [
	[&"expert.armada.guard.cargo",3,&"x13_guard_cargo",118,360.0,&""],
	[&"expert.armada.pivot.first",4,&"x13_pivot_first",160,225.0,&"exit"],
]
var _expert_armada_mirror:=false
var _expert_horizon_mirror:=false
var _expert_hive_mirror:=false
var _expert_crimson_mirror:=false
var _expert_colony_mirror:=false
var _slots: Array = SLOTS
var _terminal_index := 6
var _horizon_timed := false
var _armada_mirror_picket := false
var _mirror_packet_three := false
var _drop: Drop
var _queue := {}
var physical_drop_origins := false
var _encounter: CombatEncounter
var trace: Array[Dictionary] = []


static func create(encounter: CombatEncounter, receipts: Array[Dictionary], loot_seed: int, profile_mode := BASELINE_PROFILE, paced:Dictionary={}) -> RefCounted:
	var revised:=not paced.is_empty()
	if revised and (not preload("res://combat/pressure/dead_colony_trial_library.gd").verify_live(paced) or paced.get("pacing_version")!=1 or paced.encounter!=encounter or paced.receipts!=receipts):return null
	if receipts.size() != 7 or encounter.waves.size() != 7 or receipts[2].start_q != (116 if revised else 98) or receipts[4].start_q != (174 if revised else 156) or receipts[-1].start_q != (291 if revised else 266):
		return null
	var opportunities: Array[Dictionary] = []
	for row: Array in SLOTS:
		var q:int=preload("res://combat/pressure/hardening_pacing.gd").map_progress(row[3],paced.base_receipts,receipts) if revised else row[3]
		if q < receipts[row[1]].start_q or q >= receipts[row[1]].end_q:
			return null
		if not encounter.waves[row[1]].spawns.any(func(spawn) -> bool: return spawn.id == row[2]):
			return null
		opportunities.append({"id": row[0], "source": row[2], "branch": &"colony_equivalent_v1", "progress_quarters": row[3]})
	if profile_mode not in [BASELINE_PROFILE, CARRYOVER_PROFILE]: return null
	# The repriced receipt validates the actual actor/packet position;
	# the recovery curve stays in the original authored coordinates so
	# the expected target and chance for each named token remain exact.
	var profile := Profile.create(Profile.VERSION, 10, CARRYOVER_ANCHORS if profile_mode == CARRYOVER_PROFILE else ANCHORS, opportunities) as Profile
	if profile == null:
		return null
	var pilot := new()
	pilot._drop = Drop.new(profile, loot_seed)
	pilot._encounter = encounter
	return pilot


static func expert_colony_profile(candidate:Dictionary)->RefCounted:
	var lib:=preload("res://combat/pressure/expert_colony_library.gd")
	if not lib.verify(candidate) or candidate.total_q!=324 or candidate.receipts[6].start_q!=266 or candidate.receipts[7].start_q!=306 or candidate.receipts[-1].start_q!=324:return null
	var opportunities:Array[Dictionary]=[]
	for row in SLOTS+EXPERT_COLONY_EXTRA:
		if row[3]<candidate.receipts[row[1]].start_q or row[3]>=candidate.receipts[row[1]].end_q or not candidate.encounter.waves[row[1]].spawns.any(func(spawn):return spawn.id==row[2]):return null
		opportunities.append({"id":row[0],"source":row[2],"branch":&"expert_colony_fixed","progress_quarters":row[3]})
	return Profile.create(Profile.VERSION,15,EXPERT_COLONY_ANCHORS,opportunities)


static func create_expert_colony(candidate:Dictionary,loot_seed:int)->RefCounted:
	var profile:=expert_colony_profile(candidate) as Profile
	if profile==null:return null
	var pilot:=new()
	pilot._slots=SLOTS+EXPERT_COLONY_EXTRA
	pilot._terminal_index=8
	pilot._expert_colony_mirror=candidate.choice=="right_first"
	pilot._drop=Drop.new(profile,loot_seed,Drop.BASE)
	pilot._encounter=candidate.encounter
	return pilot


static func create_expert_crimson(candidate:Dictionary,loot_seed:int)->RefCounted:
	var lib:=preload("res://combat/pressure/expert_crimson_library.gd")
	if not lib.verify(candidate) or candidate.total_q!=160 or candidate.receipts[5].start_q!=106 or candidate.receipts[6].start_q!=129 or candidate.receipts[-1].start_q!=160:return null
	var opportunities:Array[Dictionary]=[]
	for row in CRIMSON_SLOTS+EXPERT_CRIMSON_EXTRA:
		if row[3]<candidate.receipts[row[1]].start_q or row[3]>=candidate.receipts[row[1]].end_q or not candidate.encounter.waves[row[1]].spawns.any(func(spawn):return spawn.id==row[2]):return null
		opportunities.append({"id":row[0],"source":row[2],"branch":&"expert_crimson_fixed","progress_quarters":row[3]})
	if candidate.encounter.waves[0].clear_reward_id!=&"weapon":return null
	for i in candidate.encounter.waves.size():
		var wave:WaveDefinition=candidate.encounter.waves[i]
		if i!=0 and wave.clear_reward_id==&"weapon":return null
		for timed in wave.drops:
			if timed.reward_id==&"weapon":return null
		for actor in wave.spawns:
			if actor.reward_id==&"weapon":return null
	var profile:=Profile.create(Profile.VERSION,15,EXPERT_CRIMSON_ANCHORS,opportunities) as Profile
	if profile==null:return null
	var pilot:=new()
	pilot._slots=CRIMSON_SLOTS+EXPERT_CRIMSON_EXTRA
	pilot._terminal_index=7
	pilot._mirror_packet_three=candidate.base.choice=="mirror"
	pilot._expert_crimson_mirror=candidate.choice=="right_first"
	pilot._drop=Drop.new(profile,loot_seed,Drop.BASE)
	pilot._encounter=candidate.encounter
	return pilot


static func create_crimson(candidate: Dictionary, loot_seed: int) -> RefCounted:
	var lib := preload("res://combat/pressure/crimson_trial_library.gd")
	if not lib.verify(candidate): return null
	var encounter: CombatEncounter = candidate.encounter
	var opportunities: Array[Dictionary] = []
	for row in CRIMSON_SLOTS:
		if row[3] < candidate.receipts[row[1]].start_q or row[3] >= candidate.receipts[row[1]].end_q or not encounter.waves[row[1]].spawns.any(func(spawn) -> bool: return spawn.id == row[2]): return null
		opportunities.append({"id": row[0], "source": row[2], "branch": &"crimson_equivalent_v1", "progress_quarters": row[3]})
	if encounter.waves[0].clear_reward_id != &"weapon": return null
	# Suppression is admitted only when it replaces the one mapped
	# authored weapon payout. Other actual finite rewards remain unchanged.
	for i in encounter.waves.size():
		if i != 0 and encounter.waves[i].clear_reward_id == &"weapon": return null
		for timed in encounter.waves[i].drops:
			if timed.reward_id == &"weapon": return null
		for actor in encounter.waves[i].spawns:
			if actor.reward_id == &"weapon": return null
	var profile := Profile.create(Profile.VERSION, 10, CRIMSON_ANCHORS, opportunities) as Profile
	if profile == null: return null
	var pilot := new()
	pilot._slots = CRIMSON_SLOTS
	pilot._terminal_index = 5
	pilot._mirror_packet_three = candidate.choice == "mirror"
	pilot._drop = Drop.new(profile, loot_seed)
	pilot._encounter = encounter
	return pilot


static func create_expert_hive(candidate:Dictionary,loot_seed:int)->RefCounted:
	var lib:=preload("res://combat/pressure/expert_hive_library.gd")
	if not lib.verify(candidate) or candidate.total_q!=315 or candidate.receipts[5].start_q!=235 or candidate.receipts[6].start_q!=277 or candidate.receipts[-1].start_q!=315:return null
	var opportunities:Array[Dictionary]=[]
	for row in HIVE_SLOTS+EXPERT_HIVE_EXTRA:
		if row[3]<candidate.receipts[row[1]].start_q or row[3]>=candidate.receipts[row[1]].end_q or not candidate.encounter.waves[row[1]].spawns.any(func(spawn):return spawn.id==row[2]):return null
		opportunities.append({"id":row[0],"source":row[2],"branch":&"expert_hive_fixed","progress_quarters":row[3]})
	if candidate.encounter.waves[1].clear_reward_id!=&"weapon":return null
	for i in candidate.encounter.waves.size():
		var wave:WaveDefinition=candidate.encounter.waves[i]
		if i!=1 and wave.clear_reward_id==&"weapon":return null
		for timed in wave.drops:
			if timed.reward_id==&"weapon":return null
		for actor in wave.spawns:
			if actor.reward_id==&"weapon":return null
	var profile:=Profile.create(Profile.VERSION,15,EXPERT_HIVE_ANCHORS,opportunities) as Profile
	if profile==null:return null
	var pilot:=new()
	pilot._slots=HIVE_SLOTS+EXPERT_HIVE_EXTRA
	pilot._terminal_index=7
	pilot._mirror_packet_three=candidate.base.choice=="mirror"
	pilot._expert_hive_mirror=candidate.choice=="right_first"
	pilot._drop=Drop.new(profile,loot_seed,Drop.BASE)
	pilot._encounter=candidate.encounter
	return pilot


static func create_hive(candidate: Dictionary, loot_seed: int) -> RefCounted:
	var lib := preload("res://combat/pressure/hive_trial_library.gd")
	if not lib.verify(candidate): return null
	var encounter: CombatEncounter = candidate.encounter
	var opportunities: Array[Dictionary] = []
	for row in HIVE_SLOTS:
		if row[3] < candidate.receipts[row[1]].start_q or row[3] >= candidate.receipts[row[1]].end_q or not encounter.waves[row[1]].spawns.any(func(spawn) -> bool: return spawn.id == row[2]): return null
		opportunities.append({"id": row[0], "source": row[2], "branch": &"hive_equivalent_v1", "progress_quarters": row[3]})
	if encounter.waves[1].clear_reward_id != &"weapon": return null
	for i in encounter.waves.size():
		if i != 1 and encounter.waves[i].clear_reward_id == &"weapon": return null
		for timed in encounter.waves[i].drops:
			if timed.reward_id == &"weapon": return null
		for actor in encounter.waves[i].spawns:
			if actor.reward_id == &"weapon": return null
	var profile := Profile.create(Profile.VERSION, 10, HIVE_ANCHORS, opportunities) as Profile
	if profile == null: return null
	var pilot := new()
	pilot._slots = HIVE_SLOTS
	pilot._terminal_index = 5
	pilot._mirror_packet_three = candidate.choice == "mirror"
	pilot._drop = Drop.new(profile, loot_seed)
	pilot._encounter = encounter
	return pilot


static func create_expert_horizon(candidate:Dictionary,loot_seed:int)->RefCounted:
	var lib:=preload("res://combat/pressure/expert_horizon_library.gd")
	if not lib.verify(candidate) or candidate.total_q!=174 or candidate.receipts[5].start_q!=106 or candidate.receipts[6].start_q!=149 or candidate.receipts[-1].start_q!=174:return null
	var opportunities:Array[Dictionary]=[]
	for row in HORIZON_SLOTS+EXPERT_HORIZON_EXTRA:
		if row[3]<candidate.receipts[row[1]].start_q or row[3]>=candidate.receipts[row[1]].end_q:return null
		var wave:WaveDefinition=candidate.encounter.waves[row[1]]
		if row[5] in [&"clear",&"timed"]:
			if wave.id!=row[2]:return null
		elif not wave.spawns.any(func(spawn):return spawn.id==row[2]):return null
		opportunities.append({"id":row[0],"source":row[2],"branch":&"expert_horizon_fixed","progress_quarters":row[3]})
	var encounter:CombatEncounter=candidate.encounter
	if not encounter.waves[0].spawns.is_empty() or encounter.waves[0].curves.size()!=2 or encounter.waves[1].drops.size()!=1 or encounter.waves[1].drops[0].reward_id!=&"weapon" or encounter.waves[1].drops[0].at_seconds!=1.0 or encounter.waves[1].drops[0].position!=Vector2(360,700):return null
	for i in encounter.waves.size():
		if encounter.waves[i].clear_reward_id==&"weapon":return null
		for timed in encounter.waves[i].drops:
			if i!=1 and timed.reward_id==&"weapon":return null
		for actor in encounter.waves[i].spawns:
			if actor.reward_id==&"weapon":return null
	var profile:=Profile.create(Profile.VERSION,15,EXPERT_HORIZON_ANCHORS,opportunities) as Profile
	if profile==null:return null
	var pilot:=new()
	pilot._slots=HORIZON_SLOTS+EXPERT_HORIZON_EXTRA
	pilot._terminal_index=7
	pilot._horizon_timed=true
	pilot._expert_horizon_mirror=candidate.choice=="right_first"
	pilot._drop=Drop.new(profile,loot_seed,Drop.BASE)
	pilot._encounter=encounter
	return pilot


static func create_horizon(candidate: Dictionary, loot_seed: int) -> RefCounted:
	var lib := preload("res://combat/pressure/horizon_trial_library.gd")
	if not lib.verify(candidate): return null
	var encounter: CombatEncounter = candidate.encounter
	var opportunities: Array[Dictionary] = []
	for row in HORIZON_SLOTS:
		if row[3] < candidate.receipts[row[1]].start_q or row[3] >= candidate.receipts[row[1]].end_q: return null
		var wave := encounter.waves[row[1]]
		if row[5] in [&"clear",&"timed"]:
			if wave.id != row[2]: return null
		elif not wave.spawns.any(func(spawn) -> bool: return spawn.id == row[2]): return null
		opportunities.append({"id": row[0], "source": row[2], "branch": &"horizon_equivalent_v1", "progress_quarters": row[3]})
	if not encounter.waves[0].spawns.is_empty() or encounter.waves[0].curves.size()!=2 or encounter.waves[1].drops.size()!=1 or encounter.waves[1].drops[0].reward_id!=&"weapon" or encounter.waves[1].drops[0].at_seconds!=1.0 or encounter.waves[1].drops[0].position!=Vector2(360,700):return null
	for i in encounter.waves.size():
		if encounter.waves[i].clear_reward_id==&"weapon":return null
		for timed in encounter.waves[i].drops:
			if i!=1 and timed.reward_id==&"weapon":return null
		for actor in encounter.waves[i].spawns:
			if actor.reward_id==&"weapon":return null
	var profile := Profile.create(Profile.VERSION, 10, HORIZON_ANCHORS, opportunities) as Profile
	if profile==null:return null
	var pilot:=new()
	pilot._slots=HORIZON_SLOTS
	pilot._terminal_index=5
	pilot._horizon_timed=true
	pilot._drop=Drop.new(profile,loot_seed)
	pilot._encounter=encounter
	return pilot


static func create_expert_armada(candidate:Dictionary,loot_seed:int)->RefCounted:
	var lib:=preload("res://combat/pressure/expert_armada_library.gd")
	if not lib.verify(candidate) or candidate.total_q!=180 or candidate.receipts[3].start_q!=93 or candidate.receipts[4].start_q!=145 or candidate.receipts[-1].start_q!=180:return null
	var opportunities:Array[Dictionary]=[]
	for row in ARMADA_SLOTS+EXPERT_ARMADA_EXTRA:
		if row[3]<candidate.receipts[row[1]].start_q or row[3]>=candidate.receipts[row[1]].end_q or not candidate.encounter.waves[row[1]].spawns.any(func(spawn):return spawn.id==row[2]):return null
		opportunities.append({"id":row[0],"source":row[2],"branch":&"expert_armada_fixed","progress_quarters":row[3]})
	var encounter:CombatEncounter=candidate.encounter
	if encounter.waves[1].clear_reward_id!=&"missile" or encounter.waves[1].clear_reward_position!=Vector2(360,700):return null
	for wave in encounter.waves:
		if wave.clear_reward_id==&"weapon":return null
		for timed in wave.drops:
			if timed.reward_id==&"weapon":return null
		for actor in wave.spawns:
			if actor.reward_id==&"weapon":return null
	var profile:=Profile.create(Profile.VERSION,15,EXPERT_ARMADA_ANCHORS,opportunities) as Profile
	if profile==null:return null
	var pilot:=new()
	pilot._slots=ARMADA_SLOTS+EXPERT_ARMADA_EXTRA
	pilot._terminal_index=5
	pilot._armada_mirror_picket=candidate.base.choice=="mirror"
	pilot._expert_armada_mirror=candidate.choice=="right_first"
	pilot._drop=Drop.new(profile,loot_seed,Drop.BASE)
	pilot._encounter=encounter
	return pilot


static func create_armada(candidate:Dictionary,loot_seed:int)->RefCounted:
	var lib:=preload("res://combat/pressure/armada_trial_library.gd")
	if not lib.verify(candidate):return null
	var encounter:CombatEncounter=candidate.encounter
	var opportunities:Array[Dictionary]=[]
	for row in ARMADA_SLOTS:
		if row[3]<candidate.receipts[row[1]].start_q or row[3]>=candidate.receipts[row[1]].end_q or not encounter.waves[row[1]].spawns.any(func(actor)->bool:return actor.id==row[2]):return null
		opportunities.append({"id":row[0],"source":row[2],"branch":&"armada_equivalent_v1","progress_quarters":row[3]})
	if encounter.waves[1].clear_reward_id!=&"missile" or encounter.waves[1].clear_reward_position!=Vector2(360,700):return null
	for wave in encounter.waves:
		if wave.clear_reward_id==&"weapon":return null
		for timed in wave.drops:
			if timed.reward_id==&"weapon":return null
		for actor in wave.spawns:
			if actor.reward_id==&"weapon":return null
	var profile:=Profile.create(Profile.VERSION,10,ARMADA_ANCHORS,opportunities) as Profile
	if profile==null:return null
	var pilot:=new()
	pilot._slots=ARMADA_SLOTS
	pilot._terminal_index=3
	pilot._armada_mirror_picket=candidate.choice=="mirror"
	pilot._drop=Drop.new(profile,loot_seed)
	pilot._encounter=encounter
	return pilot


## B01 controlled pressure uses exactly the original finite Armada token
## source and chance anchors. Added actual actors never add rewards.
static func create_bullet_armada(candidate:Dictionary,loot_seed:int)->RefCounted:
	var lib:=preload("res://combat/pressure/bullet_hell_pressure_library.gd")
	if not lib.verify(candidate):return null
	var pilot:=create_armada(candidate.base,loot_seed)
	if pilot==null:return null
	var enc:CombatEncounter=candidate.encounter
	for row in ARMADA_SLOTS:
		if not enc.waves[row[1]].spawns.any(func(actor):return actor.id==row[2]):return null
	for wave in enc.waves:
		for actor in wave.spawns:
			if String(actor.id).begins_with("bh_") and not actor.reward_id.is_empty():return null
	pilot._encounter=enc
	return pilot


var strict_origins_enabled := false


func timed_weapon(wave: int, source_position := Vector2.ZERO) -> void:
	if not _horizon_timed or wave!=1:return
	_offer(HORIZON_SLOTS[1], &"timed", source_position)


func actor(wave: int, source: StringName, proof: StringName, source_position := Vector2.ZERO) -> void:
	for row: Array in _slots:
		if row[1] == wave and row[2] == source and (proof == &"kill" or proof == row[5]):
			_offer(row, proof, source_position)


func clear(wave: int, pickup_range: PickupRange) -> void:
	pickup_range.expire_adaptive_offers(wave, &"wave_clear")
	for row: Array in _slots:
		if row[1] == wave and row[5] == &"clear":
			_offer(row, &"clear")


func _offer(row: Array, proof: StringName, source_position := Vector2.ZERO) -> void:
	if not _queue.has(row[0]):
		_queue[row[0]] = {"row": row, "proof": proof, "source_position":source_position}


func settle(run: State, pickup_range: PickupRange, current_wave: int, rail: Resource) -> void:
	if not run.is_alive():
		pickup_range.expire_adaptive_offers(_terminal_index, &"fatal")
	var ids := _queue.keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for id: StringName in ids:
		var candidate: Dictionary = _queue[id]
		var row: Array = candidate.row
		var answer := _drop.evaluate(id, run.primary_tier, int(pickup_range.has_adaptive_offer()), run.is_alive(), row[1] < _terminal_index if physical_drop_origins else current_wave < _terminal_index)
		if answer.outcome == Drop.Outcome.DUPLICATE:
			continue
		var lane: float = row[4]
		if (_mirror_packet_three and row[1] == 3) or (_armada_mirror_picket and row[1]==0) or (_expert_colony_mirror and row[1]>=6) or (_expert_crimson_mirror and row[1]>=5) or (_expert_hive_mirror and row[1]>=5) or (_expert_horizon_mirror and row[1]>=5) or (_expert_armada_mirror and row[1]>=3): lane = 720.0 - lane
		var position := Vector2(lane, 700.0 if _horizon_timed and row[5] == &"timed" else TOP)
		if physical_drop_origins and candidate.proof in [&"kill",&"timed"]:
			# Actual authored source, never a rail-safe lane teleport.
			position=candidate.source_position
		elif physical_drop_origins and candidate.proof==&"clear" and _encounter.waves[row[1]].clear_reward_id==&"weapon":
			position=_encounter.waves[row[1]].clear_reward_position
		elif not physical_drop_origins:
			if rail != null:
				position.x = rail.escape_x
			elif current_wave == 5 and not _encounter.waves[5].rails.is_empty():
				position.x = _encounter.waves[5].rails[0].escape_x
		var event := answer.duplicate()
		event.merge({"id": id, "proof": candidate.proof, "source_wave": row[1],
			"offer_wave": current_wave, "position": position})
		if physical_drop_origins:event.merge({"placement_policy":"physical_origin_v2","source_position":position if candidate.proof==&"clear" else candidate.source_position})
		if strict_origins_enabled:
			event.merge({"source_actor":row[2], "source_wave_id":_encounter.waves[row[1]].id})
		event.make_read_only()
		trace.append(event)
		if answer.outcome == Drop.Outcome.OFFERED:
			pickup_range.add_adaptive_offer(id, position, current_wave, candidate.proof if physical_drop_origins else &"", row[2] if strict_origins_enabled else &"")
	_queue.clear()


func terminal_expected_rank_centi() -> int:
	return _drop.terminal_expected_rank_centi() if _drop!=null else -1


func removed(id: StringName, reason: StringName) -> void:
	trace.append({"id": id, "removed": reason})
