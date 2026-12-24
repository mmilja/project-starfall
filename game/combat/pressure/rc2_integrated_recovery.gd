extends "res://combat/pressure/manifest_recovery.gd"

## One exact source-derived evaluator for the longer private routes.
## Original keyed tokens remain present, but their expected progress is
## recalibrated to the actual extended receipt coordinates. A bounded
## subset of real added enemy kills offers new chances, never free tiers.
const Orbital:=preload("res://combat/orbital_recovery_pilot.gd")
const ExpertOrbital:=preload("res://combat/expert_orbital_recovery.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")

static func from_source(candidate:Dictionary,orbital:Orbital,prior:RefCounted,loot:int,supported_cap:=0,strict_origins:=false)->RefCounted:
	if not Dynamic.verify(candidate) or (orbital==null)==(prior==null):return null
	var old_rows:Array=[]
	var evaluator:Drop
	if orbital!=null:
		evaluator=orbital._evaluator
		var slots:Array=orbital._all_slots if orbital is ExpertOrbital else Orbital.SLOTS
		for row in slots:old_rows.append([row[0],row[1],row[2],row[3],row[4],&"clear" if row[5] else &"kill"])
	else:
		evaluator=prior._drop
		old_rows=prior._slots.duplicate(true)
	var old_profile:Profile=evaluator._profile
	var anchors:Array[Vector2i]=[]
	var old_end:int=old_profile._anchors.back().x
	for point in old_profile._anchors:
		var progress:=roundi(float(point.x)*candidate.total_q/old_end)
		if not anchors.is_empty() and progress<=anchors.back().x:return null
		anchors.append(Vector2i(progress,point.y))
	var rows:Array=[]
	var opportunities:Array[Dictionary]=[]
	var encounter:CombatEncounter=candidate.encounter
	for old in old_rows:
		var index:int=candidate.old_to_new.get(old[1],-1)
		if index<0 or index>=encounter.waves.size()-1:return null
		var receipt:Dictionary=candidate.receipts[index]
		var base:Dictionary=candidate.base.receipts[old[1]]
		var relative:=clampf(float(old[3]-base.start_q)/maxf(1,base.debit_q),0,1)
		var q:=clampi(receipt.start_q+roundi(relative*receipt.debit_q),receipt.start_q,receipt.end_q-1)
		var actor: StringName = old[2]
		if strict_origins:
			if old[0] == &"horizon.flyby.timed":
				actor = &"flyby_rook"
			elif old[0] == &"horizon.rim.clear":
				index = -1
				for wave_index in encounter.waves.size():
					if encounter.waves[wave_index].id == &"r22_1_2":
						index = wave_index
						break
				if index < 0: return null
				actor = &"r22_1_2_lens1"
				receipt = candidate.receipts[index]
				q = receipt.start_q + int(receipt.debit_q / 2.0)
			var sources := 0
			for spawn in encounter.waves[index].spawns:
				if spawn.id == actor: sources += 1
			if sources != 1:
				push_error("Physical recovery actor missing: %s / %s / %s" % [encounter.waves[index].id, old[0], actor])
				return null
		var row:Array=[old[0],index,actor,q,old[4],&"kill" if strict_origins else old[5]]
		rows.append(row)
		opportunities.append({"id":row[0],"source":row[2],"branch":&"rc2_integrated_original","progress_quarters":q})
	var catalog:=Catalog.new(encounter,Dynamic.Field.CLASSIC)
	if not catalog.errors.is_empty():return null
	var names:Array=candidate.added.keys()
	# StringName's native ordering follows intern identity, not lexical ID.
	# Keep every-other opportunity selection invariant across code/imports.
	names.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for n in range(0,names.size(),2):
		var id:StringName=names[n]
		var index:=0
		while index<encounter.waves.size() and encounter.waves[index].id!=id:index+=1
		if index>=encounter.waves.size()-1:return null
		var wave:=encounter.waves[index]
		var conditional:Array[StringName]=[]
		for actor in wave.spawns:conditional.append_array(actor.reinforcement_ids)
		var source:SpawnEvent
		for actor in wave.spawns:
			var route:FlightRoute=catalog.routes[actor.route_id]
			if actor.id not in conditional and actor.reward_id.is_empty() and route.exits_on_completion:
				source=actor;break
		if source==null:return null
		var receipt:Dictionary=candidate.receipts[index]
		var q:int=receipt.start_q+int(receipt.debit_q/2.0)
		var token:=StringName("rc2.new:"+String(id)+":"+String(source.id))
		var row:Array=[token,index,source.id,q,360.0,&"kill"]
		rows.append(row)
		opportunities.append({"id":token,"source":source.id,"branch":&"rc2_integrated_physical_kill","progress_quarters":q})
	var cap:int=old_profile.rank_cap() if supported_cap==0 else supported_cap
	if supported_cap!=0 and supported_cap not in [20,30]:return null
	var profile:=Profile.create(Profile.VERSION,cap,anchors,opportunities) as Profile
	if profile==null:return null
	var pilot:=new()
	pilot._slots=rows
	pilot._drop=Drop.new(profile,loot,evaluator._base)
	pilot._encounter=encounter
	pilot._terminal_index=encounter.waves.size()-1
	pilot.strict_origins_enabled=strict_origins
	pilot.physical_drop_origins=true
	return pilot

func timed_weapon(wave:int,source_position:=Vector2.ZERO)->void:
	if strict_origins_enabled: return
	for row in _slots:
		if row[1]==wave and row[5]==&"timed":
			_offer(row,&"timed",source_position)

## S09 candidate-only migration of existing real opportunity tokens over the
## newly priced source. Called before a run; never invents or duplicates a
## recovery token. Independently authored new sources are later cards.
static func _strategy_progress(old_receipts:Array,new_receipts:Array,q:int)->int:
	if old_receipts.size()!=new_receipts.size() or old_receipts.is_empty() or q<0:return -1
	for i in old_receipts.size():
		var a:Dictionary=old_receipts[i]
		var b:Dictionary=new_receipts[i]
		if a.wave!=b.wave:return -1
		if a.debit_q>0 and q>=a.start_q and q<a.end_q:
			return b.start_q+clampi(roundi(float(q-a.start_q)*b.debit_q/a.debit_q),0,b.debit_q-1)
	if q==old_receipts.back().end_q:return new_receipts.back().end_q
	return -1

static func rebase_strategy(prior:RefCounted,candidate:Dictionary)->RefCounted:
	var grammar=load("res://combat/strategy/strategy_grammar.gd")
	if prior==null or prior._drop==null or not prior._queue.is_empty() or not prior._drop._seen.is_empty() or prior._drop._dry!=0 or not grammar.verify(candidate):return null
	var original:Dictionary=candidate.base.base if candidate.base.has("mode") else candidate.base
	var signature=load("res://combat/pressure/hardening_pacing.gd")
	if signature.signature(prior._encounter)!=signature.signature(original.encounter):return null
	var profile:Profile=prior._drop._profile
	var anchors:Array[Vector2i]=[]
	var opportunities:Array[Dictionary]=[]
	var rows:Array=[]
	for point in profile._anchors:
		var q:=_strategy_progress(original.receipts,candidate.receipts,point.x)
		if q<0 or (not anchors.is_empty() and q<=anchors.back().x):return null
		anchors.append(Vector2i(q,point.y))
	for row in prior._slots:
		var index:int=row[1]
		if index<0 or index>=candidate.encounter.waves.size()-1:return null
		var token:Dictionary=profile._opportunities.get(row[0],{})
		if token.is_empty() or token.source!=row[2]:return null
		if not candidate.encounter.waves[index].spawns.any(func(a):return a.id==row[2]):return null
		var q:=_strategy_progress(original.receipts,candidate.receipts,row[3])
		if q<0:return null
		var copy:Array=row.duplicate();copy[3]=q
		# A preexisting adaptive token must remain available on either
		# actual branch. The Hive's conditional complete formation may
		# disappear, so move only its single dynamic opportunity to the
		# always-present named relief in the very same paid packet.
		if candidate.route=="the_hive":
			for rule in candidate.get("return_certificate",{}).get("rules",[]):
				var wave:WaveDefinition=candidate.encounter.waves[index]
				if wave.id!=rule.to_wave or row[2] not in rule.return_ids:continue
				if token.branch!=&"rc2_integrated_physical_kill" or rule.return_ids.size()!=3:return null
				var relief:=StringName(String(wave.id)+"_relief")
				if wave.spawns.filter(func(a):return a.id==relief and a.reward_id.is_empty()).size()!=1 or prior._slots.any(func(other):return other[1]==index and other[2]==relief):return null
				copy[2]=relief
		rows.append(copy)
		opportunities.append({"id":row[0],"source":copy[2],"branch":token.branch,"progress_quarters":q})
	if rows.size()!=profile._opportunities.size():return null
	var revised:=Profile.create(Profile.VERSION,profile.rank_cap(),anchors,opportunities) as Profile
	if revised==null:return null
	var pilot:=new()
	pilot._slots=rows
	pilot._drop=Drop.new(revised,prior._drop._attempt_seed,prior._drop._base)
	pilot._encounter=candidate.encounter
	pilot._terminal_index=candidate.encounter.waves.size()-1
	pilot.strict_origins_enabled=prior.strict_origins_enabled
	pilot.physical_drop_origins=prior.physical_drop_origins
	return pilot
