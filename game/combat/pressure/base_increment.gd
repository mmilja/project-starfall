extends RefCounted
## Private L29: same shared source as L28 with a small durability/tempo step.
const HEALTH_FACTOR:=1.05
const INTERVAL_FACTOR:=.9
const FULL_CLOCK_EXCEPTIONS:=[&"r20_2_1",&"r21_2_4",&"r23_2_7"]
const WING_CLOCK_EXCEPTIONS:=[&"r20_2_1",&"r21_2_3",&"r21_3_2",&"r21_4_1",&"r21_4_4",&"r21_4_5",&"r21_5_2",&"r21_5_5",&"r23_3_5"]
const CADENCE_RELIEF:=[&"r18_entry_sweep",&"r18_entry_patrol",&"r18_last_sweep",&"r19_approach_rail",&"r19_loading_rail",&"r19_furnace_rail",&"r20_2_4",&"r20_4_2",&"r21_1_4",&"r21_5_1",&"r22_1_5",&"r22_3_4",&"r22_5_4",&"r23_1_5",&"r23_2_3",&"r23_3_7"]
const SECOND_CLOCK_EXCEPTIONS:=[&"r18_relay_patrol",&"r20_3_1",&"r20_5_1",&"r22_4_2",&"r23_1_2",&"r23_1_7",&"r23_2_1",&"r23_3_2",&"r23_3_4",&"r23_3_8"]
const SECOND_GROUP_EXCEPTIONS:=[]
const THIRD_CLOCK_EXCEPTIONS:=[&"split_brood",&"r20_1_4",&"r21_5_3"]
const THIRD_GROUP_EXCEPTIONS:=[]
const FOURTH_CLOCK_EXCEPTIONS:=[&"r22_1_4"]
const FOURTH_GROUP_EXCEPTIONS:=[]
const FIFTH_CLOCK_EXCEPTIONS:=[&"r21_3_3",&"r22_5_3",&"r20_4_4",&"r20_1_1",&"r20_1_3",&"r23_3_3",&"r18_protected_flank",&"r18_dive_screen",&"r21_4_3",&"r20_5_4",&"r19_salvage_link",&"r21_1_2",&"r19_approach_patrol",&"r18_patrol_relief"]
const FIFTH_GROUP_EXCEPTIONS:=[]
const SIXTH_CLOCK_EXCEPTIONS:=[&"r20_2_2",&"r18_crossfire",&"r21_5_4",&"r20_4_3",&"r23_3_7"]
const SIXTH_GROUP_EXCEPTIONS:=[]
const SEVENTH_CLOCK_EXCEPTIONS:=[]
const SEVENTH_GROUP_EXCEPTIONS:=[]
const EIGHTH_CLOCK_EXCEPTIONS:=[]
const Enemy:=preload("res://combat/encounters/enemy_definition.gd")

static func hp(value:int,key:StringName=&"",revision:=9)->int:
	# Full uniform +5% from the prior nominal step. The new sector
	# ledger no longer rejects the resulting correctly priced hulls.
	# Revision 20: a uniform integer-health increment on the actual prior
	# hull baseline. Odd points round up inside the previously paid two-HP
	# bracket; even values are already at its top. The same rule applies
	# to every actor and leaves exact variant debit invariant. Across the
	# archived 300 ms cohort this adds approximately 5% actual hull HP.
	if revision==20:
		var prior:=hp(value,key,19)
		return prior+(prior%2)
	var factor:=1.551328215978515625 if revision==19 else (1.4774554437890625 if revision>=17 else (1.40710042265625 if revision>=16 else (1.340095640625 if revision>=15 else (1.2762815625 if revision>=14 else (1.21550625 if revision>=12 else (1.157625 if revision>=11 else (HEALTH_FACTOR*HEALTH_FACTOR if revision>=10 else HEALTH_FACTOR)))))))
	var bucket:=((value+1) >> 1)
	var scaled_bucket:=roundi(bucket*factor)
	var rounded:=roundi(value*factor)
	# Deterministic sub-integer allocation: some odd low-HP hulls can
	# receive a single extra point without crossing the existing price
	# bucket. Use a permanent source slot, not the seed or pilot.
	if value<10 and value%2==1 and not key.is_empty():
		var roll:=float(String(key).sha256_text().left(6).hex_to_int())/16777216.0
		if roll<float(value)*(factor-1.0):rounded=value+1
	return clampi(rounded,maxi(value,2*scaled_bucket-1),2*scaled_bucket)

static func apply_new_actor(actor:SpawnEvent,hull:EnemyDefinition,revision:=9)->void:
	hull.health=hp(hull.health,actor.id,revision)
	apply_actor(actor,hull.behavior,revision)

static func apply_actor(actor:SpawnEvent,behavior:int,revision:=9,wave_id:StringName=&"")->void:
	if actor.firing_interval_scale!=1.0 or not actor.demonstration_module.is_empty():return
	if behavior not in [Enemy.Behavior.ROOK,Enemy.Behavior.BASTION,Enemy.Behavior.BROADSIDE,Enemy.Behavior.DREADNOUGHT,Enemy.Behavior.PICKET,Enemy.Behavior.GHOSTWING,Enemy.Behavior.WELLWRIGHT]:return
	# Keep a complete physical tell for short finite special volleys.
	var scale:=INTERVAL_FACTOR
	if revision>=10 and behavior not in [Enemy.Behavior.DREADNOUGHT,Enemy.Behavior.GHOSTWING] and wave_id not in SECOND_CLOCK_EXCEPTIONS:
		scale=.81
	if revision>=11 and scale==.81 and behavior!=Enemy.Behavior.PICKET and wave_id not in THIRD_CLOCK_EXCEPTIONS:
		scale=.729
	if revision>=12 and scale==.729 and wave_id not in FOURTH_CLOCK_EXCEPTIONS:
		scale=.6561
	if revision>=14 and scale==.6561 and wave_id not in FIFTH_CLOCK_EXCEPTIONS:
		scale=.59049
	if revision>=15 and scale==.59049 and wave_id not in SIXTH_CLOCK_EXCEPTIONS:
		scale=.531441
	# Rook/Broadside have a 0.6s physical tell and a 2.4s stock
	# period: .4782969 would overlap the next doubled-mode tell.
	if revision>=16 and scale==.531441 and behavior not in [Enemy.Behavior.ROOK,Enemy.Behavior.BROADSIDE] and wave_id not in SEVENTH_CLOCK_EXCEPTIONS:
		scale=.4782969
	if revision>=17 and scale==.4782969 and wave_id not in EIGHTH_CLOCK_EXCEPTIONS:
		scale=.43046721
	if revision>=19 and scale==.43046721:scale=.387420489
	if revision==20 and scale==.387420489:scale=.3486784401
	if behavior==Enemy.Behavior.BASTION and scale==.3486784401 and (actor.core_open_seconds>=actor.attack_interval_seconds*scale or actor.attack_interval_seconds*scale*.5<=.95):scale=.387420489
	if behavior==Enemy.Behavior.BASTION and scale==.387420489 and (actor.core_open_seconds>=actor.attack_interval_seconds*scale or actor.attack_interval_seconds*scale*.5<=.95):scale=.43046721
	if behavior==Enemy.Behavior.BASTION and scale==.43046721 and (actor.core_open_seconds>=actor.attack_interval_seconds*scale or actor.attack_interval_seconds*scale*.5<=.95):scale=.4782969
	if behavior==Enemy.Behavior.BASTION and scale==.4782969 and (actor.core_open_seconds>=actor.attack_interval_seconds*scale or actor.attack_interval_seconds*scale*.5<=.95):scale=.531441
	if behavior==Enemy.Behavior.BASTION and scale==.531441 and (actor.core_open_seconds>=actor.attack_interval_seconds*scale or actor.attack_interval_seconds*scale*.5<=.95):scale=.59049
	if behavior==Enemy.Behavior.BASTION and scale==.59049 and actor.core_open_seconds>=actor.attack_interval_seconds*scale:scale=.6561
	if behavior==Enemy.Behavior.BASTION and actor.attack_interval_seconds*scale*.5<=.95:
		if scale==.59049:scale=.6561
		if scale==.6561 and actor.attack_interval_seconds*.729*.5>.95:scale=.729
		elif scale==.6561:scale=.729
		if actor.attack_interval_seconds*scale*.5<=.95:scale=.81 if scale==.729 and actor.attack_interval_seconds*.81*.5>.95 else INTERVAL_FACTOR
	actor.firing_interval_scale=scale
	if behavior==Enemy.Behavior.BASTION:actor.attack_interval_seconds*=scale

static func apply_groups(wave:WaveDefinition,revision:=9)->void:
	wave.groups=wave.groups.duplicate()
	for i in wave.groups.size():
		var group:ConductorGroup=wave.groups[i]
		if group.firing_interval_scale!=1.0 or wave.id in [&"r21_2_1",&"r21_4_2"] or wave.id in FULL_CLOCK_EXCEPTIONS or wave.id in WING_CLOCK_EXCEPTIONS:continue
		var copy:=group.duplicate(false) as ConductorGroup
		var scale:=.81 if revision>=10 and wave.id not in SECOND_CLOCK_EXCEPTIONS and wave.id not in SECOND_GROUP_EXCEPTIONS else INTERVAL_FACTOR
		if revision>=11 and scale==.81 and wave.id not in THIRD_CLOCK_EXCEPTIONS and wave.id not in THIRD_GROUP_EXCEPTIONS:
			if float(copy.escorts.size())*copy.lead+copy.rest>3.001 and (float(copy.escorts.size())*copy.lead+copy.rest)*.729>float(copy.escorts.size())*copy.lead:scale=.729
		if revision>=12 and scale==.729 and wave.id not in FOURTH_CLOCK_EXCEPTIONS and wave.id not in FOURTH_GROUP_EXCEPTIONS:
			if (float(copy.escorts.size())*copy.lead+copy.rest)*.6561>float(copy.escorts.size())*copy.lead:scale=.6561
		if revision>=14 and scale==.6561 and wave.id not in FIFTH_CLOCK_EXCEPTIONS and wave.id not in FIFTH_GROUP_EXCEPTIONS:
			if (float(copy.escorts.size())*copy.lead+copy.rest)*.59049>float(copy.escorts.size())*copy.lead:scale=.59049
		if revision>=15 and scale==.59049 and wave.id not in SIXTH_CLOCK_EXCEPTIONS and wave.id not in SIXTH_GROUP_EXCEPTIONS:
			if (float(copy.escorts.size())*copy.lead+copy.rest)*.531441>float(copy.escorts.size())*copy.lead:scale=.531441
		# Preserve the sixth-step conductor recurrence: the seventh step
		# exposes an offscreen cue on the exact doubled Hive-cross fixture.
		# No shorter group cadence is admitted without a new physical proof.
		if (float(copy.escorts.size())*copy.lead+copy.rest)*scale<=float(copy.escorts.size())*copy.lead:scale=INTERVAL_FACTOR
		copy.firing_interval_scale=scale
		# Scale the complete recurrence, not the physical warning lead.
		copy.rest=(float(copy.escorts.size())*copy.lead+copy.rest)*scale-float(copy.escorts.size())*copy.lead
		wave.groups[i]=copy

static func apply_packet(enc:CombatEncounter,wave:WaveDefinition,revision:=9)->void:
	var ids:={}
	for a in wave.spawns:ids[a.enemy_id]=true
	for i in enc.enemies.size():
		var d:EnemyDefinition=enc.enemies[i]
		if not ids.has(d.id):continue
		var copy:=d.duplicate(false) as EnemyDefinition
		var member:SpawnEvent=wave.spawns.filter(func(a):return a.enemy_id==d.id)[0]
		copy.health=hp(copy.health,member.id,revision)
		enc.enemies[i]=copy
		for a in wave.spawns:
			if a.enemy_id==copy.id and wave.id not in FULL_CLOCK_EXCEPTIONS and not (wave.id==&"r21_4_2" and copy.behavior==Enemy.Behavior.ROOK) and not (wave.id in CADENCE_RELIEF and String(a.id).ends_with("_relief")):apply_actor(a,copy.behavior,revision,wave.id)
	apply_groups(wave,revision)

static func original_wave(wave:WaveDefinition,enc:CombatEncounter,revision:=9)->WaveDefinition:
	var result:=wave.duplicate(false) as WaveDefinition
	var types:={}
	for hull in enc.enemies:types[hull.id]=hull.behavior
	result.spawns=wave.spawns.duplicate()
	for i in result.spawns.size():
		var old:SpawnEvent=result.spawns[i]
		var copy:=old.duplicate(false) as SpawnEvent
		apply_actor(copy,types.get(copy.enemy_id,-1),revision,wave.id)
		result.spawns[i]=copy
	apply_groups(result,revision)
	return result

static func apply_original_hulls(enc:CombatEncounter,base:CombatEncounter,revision:=9)->void:
	var ids:={}
	for d in base.enemies:ids[d.id]=true
	for i in enc.enemies.size():
		var d:EnemyDefinition=enc.enemies[i]
		if not ids.has(d.id):continue
		var copy:=d.duplicate(false) as EnemyDefinition
		copy.health=hp(copy.health,copy.id,revision)
		enc.enemies[i]=copy
