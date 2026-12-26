extends RefCounted
## Source-bound recurring proof for an actual admitted finite packet.
## The existing grammar remains the first-circuit authority. Do not silently
## turn unsupported historical/held or compound branches into a certificate.
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Pacing:=preload("res://combat/pressure/hardening_pacing.gd")
const Cycle:=preload("res://combat/strategy/cyclic_flight.gd")
const Proof:=preload("res://combat/strategy/cyclic_pressure_proof.gd")
const RangeTool:=preload("res://combat/weapon_range.gd")
const Commander:=preload("res://combat/strategy/commander_policy.gd")
const Compiler:=preload("res://combat/strategy/strategy_packet_compiler.gd")
const Volatile:=preload("res://combat/strategy/volatile_death.gd")
const Historical:=preload("res://combat/strategy/cyclic_legacy_geometry.gd")
const VERSION:=8

static func _bad(reason:String)->Dictionary:return {"ok":false,"reason":reason}

static func _source(w:WaveDefinition,h:Dictionary)->StringName:
	var id:=String(h.id)
	if id.begins_with("rail:"):
		var rail:=w.rails[int(id.get_slice(":",1))]
		for spawn in w.spawns:
			if rail.owned_by(spawn.controlled_attack_id):return spawn.id
		return &""
	if id.begins_with("curve:"):
		var event:=w.curves[int(id.get_slice(":",1))]
		for spawn in w.spawns:
			if event.owned_by(spawn.controlled_attack_id):return spawn.id
		return event.emitter
	if id.begins_with("tether:"):
		for tether in w.tethers:
			if String(tether.id)==id.trim_prefix("tether:"):return tether.owner_id
		return &""
	var best:=""
	for actor in w.spawns:
		var name:=String(actor.id)
		if (id==name or id.begins_with(name+":")) and name.length()>best.length():best=name
	return StringName(best)

static func build(manifest:Dictionary,wave_id:StringName,recovery:Dictionary)->Dictionary:
	if not manifest.get("ok",false) or not manifest.has("encounter") or Pacing.signature(manifest.encounter)!=manifest.get("source_signature",""):
		return _bad("Exact previously admitted source required")
	var encounter:CombatEncounter=manifest.encounter
	var matches:=encounter.waves.filter(func(w):return w.id==wave_id)
	if matches.size()!=1 or matches[0].terminal_encounter!=null:return _bad("Expected one ordinary actual wave")
	var volatile_slots:Array=manifest.get("cells",{}).get(wave_id,[])
	if volatile_slots.size()>1:return _bad("Multiple volatile death reserves")
	var w:WaveDefinition=matches[0]
	var catalog:=Catalog.new(encounter)
	if not catalog.errors.is_empty():return _bad("Invalid exact wave source")
	var clear:WaveClear=catalog.clears[w.clear_id]
	var raw:Dictionary=manifest.base.base if manifest.base.has("mode") else manifest.base
	var is_historical:bool=not raw.get("added",{}).has(wave_id) and not manifest.get("proofs",{}).has(wave_id)
	var held_source:bool=w.spawns.any(func(a):return not catalog.routes[a.route_id].exits_on_completion)
	var historical:=is_historical and held_source
	var minima:={}
	var physical_rewards:Array[StringName]=[]
	var death_bins:Array[Dictionary]=[{}]
	var death_reserve:Dictionary={}
	for spawn in w.spawns:
		var route:FlightRoute=catalog.routes[spawn.route_id]
		var enemy:EnemyDefinition=catalog.enemies[spawn.enemy_id]
		if not route.exits_on_completion and not historical:return _bad("Held/persistent stationary source coverage required")
		if not spawn.reward_id.is_empty():physical_rewards.append(spawn.id)
		var nonretiring:=spawn.id in clear.required_carriers or recovery.has(spawn.id)
		if Cycle.completion(w,spawn,nonretiring)!=Cycle.Completion.REPEAT:continue
		var cycle_seconds:=Cycle.circuit_seconds(w,spawn,enemy,route)
		if cycle_seconds<=0.0:
			if historical and not route.exits_on_completion and enemy.behavior in [EnemyDefinition.Behavior.TARGET,EnemyDefinition.Behavior.RELAY,EnemyDefinition.Behavior.ROOK,EnemyDefinition.Behavior.BASTION]:continue
			return _bad("Independent source lacks real cycle")
		var delay:=0.6 if enemy.behavior==EnemyDefinition.Behavior.MENDER else 0.0
		for ambush in w.ambushes:
			if ambush.spawn_id==spawn.id:delay+=ambush.reveal_start
		var outbound_ticks:=ceili((cycle_seconds+delay)*60.0)
		var return_path:=Cycle.certified_return_path(route) if spawn.id in volatile_slots else Cycle.actor_return_path(route,enemy)
		var return_ticks:=roundi(Cycle.return_seconds(return_path)*60.0)
		if spawn.id in volatile_slots:
			death_bins=Compiler._death_bins(spawn,route,enemy.radius)
			if death_bins.size()<2 or not Volatile.ROLES.has(enemy.behavior):return _bad("Unadmitted volatile return source")
			# Reverse return retraces the exact finite outward path.
			# Reserve the union of ALL accepted death positions from the
			# earliest possible contact onward, forever. This is intentionally
			# stricter than a single actual lethal pulse at any later phase.
			for death in death_bins:
				if not death.has("hazard"):continue
				var h:Dictionary=death.hazard
				if death_reserve.is_empty():death_reserve=h.duplicate(true)
				else:
					death_reserve.span=Vector2i(mini(death_reserve.span.x,h.span.x),maxi(death_reserve.span.y,h.span.y))
					death_reserve.band=Vector2(minf(death_reserve.band.x,h.band.x),maxf(death_reserve.band.y,h.band.y))
					death_reserve.cue=mini(death_reserve.cue,h.cue)
			if death_reserve.is_empty():return _bad("No physical volatile death reserve")
			death_reserve.source=&"";death_reserve.channel=death_reserve.id;death_reserve.persistent_reserve=true
		minima[spawn.id]={"minimum":outbound_ticks+return_ticks,"first_completed":ceili(spawn.at_seconds*60.0)+outbound_ticks}
	if minima.is_empty():return _bad("No independent cyclic source")
	if not volatile_slots.is_empty() and death_reserve.is_empty():return _bad("Volatile source not bound to recurring actor")
	for group in w.groups:
		if minima.has(group.coordinator) or group.escorts.any(func(id):return minima.has(id)):return _bad("Persistent required formation source needs explicit branch coverage")
	# Every legal commander subset can commit or cancel independently on
	# each circuit. Conservatively union the corresponding source-owned
	# contact intervals/bands; never count a favorable subset only.
	var commander:Dictionary={}
	if manifest.get("commanders",{}).has(wave_id):
		commander=Commander.admit(encounter,w,manifest.commanders[wave_id])
		if commander.is_empty():return _bad("Unadmitted exact commander source")
	var count:=1 << (commander.get("orders",[]) as Array).size()
	var union:={}
	var historical_peak:=-1
	if historical:
		var history:=Historical.build(w,catalog)
		if not history.ok:return history
		historical_peak=history.initial_peak
		for h in history.hazards:
			var envelope:Dictionary=h.duplicate(true)
			envelope.source=h.owner if minima.has(h.owner) else &""
			envelope.erase("owner")
			union[h.id]=envelope
	for mask in (0 if historical else count):
		var branch:=Compiler._copy(encounter,w)
		var benc:CombatEncounter=branch.encounter
		var bw:WaveDefinition=branch.wave
		# Use the same finite geometry authority that admitted this exact
		# packet. Ordinary source/density packets were priced and proved
		# with the visible field tail (Dynamic.compile/Bullet.compile).
		# Directed compiler, reprise/demo and return variants explicitly
		# reserve the larger collection tail. Do not apply a different
		# three-channel gate to an otherwise untouched original packet.
		var authored_proof:Dictionary=manifest.get("proofs",{}).get(wave_id,{})
		var reserve_tail:bool=not authored_proof.get("rows",[]).is_empty() or manifest.get("reprise_rules",{}).has(wave_id) or manifest.get("demo_specs",[]).any(func(d):return d.wave==wave_id) or manifest.get("return_rules",[]).any(func(d):return d.to_wave==wave_id)
		# Match StrategyGrammar.compile: an explicit strategy rule's early
		# flag takes precedence over a repertoire/reprise default. The real
		# standalone demo override uses the separately admitted demo rule.
		var effective_rule:Dictionary=manifest.get("rules",{}).get(wave_id,manifest.get("reprise_rules",{}).get(wave_id,{}))
		var early:bool=effective_rule.get("early",false)
		for demo in manifest.get("demo_rules",[]):
			if demo.wave==wave_id:early=demo.early
		var options:={"tail_margin":RangeTool.PICKUP_RADIUS if reserve_tail else 0.0,"physical_reward":physical_rewards,"paid_passive":[],"rook_first":{},"early":early}
		if not commander.is_empty():options.paid_passive.append(commander.owner.id)
		for index in commander.get("orders",[]).size():
			if (mask&(1<<index))==0:continue
			var order:Dictionary=commander.orders[index]
			for target in order.targets:
				var actor:=Compiler._actor(bw,target.id)
				match order.kind:
					&"sync",&"alternate":options.rook_first[target.id]=target.at-actor.at_seconds
					&"pincer":
						if not Compiler._replace(benc,target.alternative):return _bad("Commander alternate source absent")
					&"protect":actor.protected_spawn_ids.assign(target.recipients)
					&"call":actor.attack_at_seconds=target.at-actor.at_seconds
		var bc:=Catalog.new(benc)
		if not bc.errors.is_empty():return _bad("Invalid exact commander branch")
		# This is the actual already selected Expert armor contract, not
		# a blanket license for arbitrary heavy actors in the dynamic gate.
		var defense:Array[StringName]=[]
		defense.assign(volatile_slots)
		for id in volatile_slots:
			if bc.enemies[Compiler._actor(bw,id).enemy_id].behavior==EnemyDefinition.Behavior.TARGET:options.paid_passive.append(id)
		for actor in bw.spawns:
			if actor.expert_defense_cycles in [2,3] and bc.enemies[actor.enemy_id].behavior==EnemyDefinition.Behavior.BASTION:
				defense.append(actor.id)
		options.volatile_roles=defense
		# Recheck the exact finite original branch for every accepted death
		# bin; only the union reserve enters the subsequent recurring proof.
		for death in death_bins:
			if not death.has("hazard"):continue
			var death_options:=options.duplicate(true)
			death_options.extra_hazards=[death.hazard];death_options.extra_tails=[death.tail]
			var admitted:=_finite_geometry(bw,bc,death_options)
			if not admitted.ok:
				death_options.safe_x=death.safe_x
				admitted=_finite_geometry(bw,bc,death_options)
			if not admitted.ok:return _bad("Original volatile branch rejected: "+str(admitted.get("reason","")))
		var original:=_finite_geometry(bw,bc,options)
		if not original.ok and is_historical and commander.is_empty() and volatile_slots.is_empty():
			# Authored legacy sweep sources never used the dynamic fixed
			# endpoint witness. Reconstruct their exact physical contact
			# envelopes independently, preserving the original authored
			# source and proving BOTH ingress paths using the approved
			# staged allowance. Generated finite checks remain unchanged.
			var history:=Historical.build(w,catalog)
			if history.ok:
				historical=true;historical_peak=history.initial_peak
				for h in history.hazards:
					var env:Dictionary=h.duplicate(true)
					env.source=h.owner if minima.has(h.owner) else &""
					env.erase("owner");union[h.id]=env
				break
		if not original.ok:return _bad("Exact original finite geometry not reconstructed (branch %d): %s"%[mask,original.get("reason","")])
		for h in original.geometry.hazards:
			var source:=_source(bw,h)
			if source.is_empty() and not String(h.id).begins_with("rail:") and not String(h.id).begins_with("curve:"):
				return _bad("Unmapped actual physical hazard "+String(h.id))
			var envelope:Dictionary=h.duplicate(true)
			envelope.channel=h.get("channel",h.id)
			envelope.source=source if minima.has(source) else &""
			if not union.has(h.id):union[h.id]=envelope
			else:
				var old:Dictionary=union[h.id]
				if old.source!=envelope.source or old.channel!=envelope.channel or old.independent!=envelope.independent or old.closure!=envelope.closure:return _bad("Branch changes hazard owner or channel")
				old.span=Vector2i(mini(old.span.x,envelope.span.x),maxi(old.span.y,envelope.span.y))
				old.band=Vector2(minf(old.band.x,envelope.band.x),maxf(old.band.y,envelope.band.y))
				old.cue=mini(old.cue,envelope.cue)
	var hazards:Array=union.values()
	if not death_reserve.is_empty():hazards.append(death_reserve)
	var result:=Proof.choose(hazards,minima)
	if not result.ok:return result
	var certificate:={"ok":true,"version":VERSION,"source_signature":manifest.source_signature,
		"wave":wave_id,"minimums":minima,"proof":result,"command_branches":count,"death_bins":death_bins.size(),"historical":historical,"historical_initial_peak":historical_peak,"volatile_reserve":death_reserve,"geometry_signature":Pacing.signature(hazards)}
	certificate.make_read_only()
	return certificate


static func _finite_geometry(w:WaveDefinition,catalog:Catalog,options:Dictionary)->Dictionary:
	var original:=Dynamic.legality(w,catalog,options)
	if not original.ok and w.rails.is_empty() and w.tethers.is_empty() and String(original.get("reason","")).begins_with("Unreachable safe corridor"):
		for safe:float in [72.0,648.0,216.0,504.0,144.0,576.0]:
			options.safe_x=safe
			var trial:=Dynamic.legality(w,catalog,options)
			if trial.ok:return trial
	return original

## All-or-nothing actual route admission. Nonterminal packets with no
## independent recurring hull keep their admitted original behavior. A
## partial coverage report cannot enable recurrence anywhere in a route.
static func requires_recurring(wave:WaveDefinition,catalog:Catalog,recovery:Dictionary)->bool:
	var clear:WaveClear=catalog.clears[wave.clear_id]
	return wave.spawns.any(func(a):
		if Cycle.completion(wave,a,a.id in clear.required_carriers or recovery.has(a.id))!=Cycle.Completion.REPEAT:return false
		var path:FlightRoute=catalog.routes[a.route_id]
		return path.exits_on_completion or Cycle.circuit_seconds(wave,a,catalog.enemies[a.enemy_id],path)>0.0)

static func build_route(manifest:Dictionary,recoveries:Dictionary)->Dictionary:
	if not manifest.get("ok",false) or not manifest.has("encounter") or Pacing.signature(manifest.encounter)!=manifest.get("source_signature",""):
		return _bad("Exact previously admitted route source required")
	var encounter:CombatEncounter=manifest.encounter
	var catalog:=Catalog.new(encounter)
	if not catalog.errors.is_empty():return _bad("Invalid route source")
	var accepted:={}
	var unchanged:Array[StringName]=[]
	var failures:={}
	for wave in encounter.waves:
		if wave.terminal_encounter!=null:continue
		var reward_rows:Dictionary=recoveries.get(wave.id,{})
		var independent:=requires_recurring(wave,catalog,reward_rows)
		if not independent:
			# No source receives recurring attacks or flight. Any actual
			# formation retreat / world projectile remains the original
			# authored branch; its existing budget receipt is unchanged.
			unchanged.append(wave.id)
			continue
		var result:=build(manifest,wave.id,reward_rows)
		if result.ok:accepted[wave.id]=result
		else:failures[wave.id]=result.get("reason","Unknown source proof failure")
	return {"ok":failures.is_empty(),"version":VERSION,"source_signature":manifest.source_signature,
		"certified":accepted,"unchanged":unchanged,"failures":failures}
