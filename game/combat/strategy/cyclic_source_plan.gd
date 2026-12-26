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
const VERSION:=1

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
	if manifest.get("commanders",{}).has(wave_id) or manifest.get("cells",{}).has(wave_id):
		return _bad("Compound command/volatile alternative coverage required")
	var w:WaveDefinition=matches[0]
	var catalog:=Catalog.new(encounter)
	if not catalog.errors.is_empty():return _bad("Invalid exact wave source")
	var clear:WaveClear=catalog.clears[w.clear_id]
	var minima:={}
	var physical_rewards:Array[StringName]=[]
	for spawn in w.spawns:
		var route:FlightRoute=catalog.routes[spawn.route_id]
		var enemy:EnemyDefinition=catalog.enemies[spawn.enemy_id]
		if not route.exits_on_completion:return _bad("Held/persistent stationary source coverage required")
		if not spawn.reward_id.is_empty():physical_rewards.append(spawn.id)
		var nonretiring:=spawn.id in clear.required_carriers or recovery.has(spawn.id)
		if Cycle.completion(w,spawn,nonretiring)!=Cycle.Completion.REPEAT:continue
		var cycle_seconds:=Cycle.circuit_seconds(w,spawn,enemy,route)
		if cycle_seconds<=0.0:return _bad("Independent source lacks real cycle")
		var delay:=0.6 if enemy.behavior==EnemyDefinition.Behavior.MENDER else 0.0
		for ambush in w.ambushes:
			if ambush.spawn_id==spawn.id:delay+=ambush.reveal_start
		var outbound_ticks:=ceili((cycle_seconds+delay)*60.0)
		var return_ticks:=roundi(Cycle.return_seconds(Cycle.return_path(route,enemy.radius))*60.0)
		minima[spawn.id]={"minimum":outbound_ticks+return_ticks,"first_completed":ceili(spawn.at_seconds*60.0)+outbound_ticks}
	if minima.is_empty():return _bad("No independent cyclic source")
	for group in w.groups:
		if minima.has(group.coordinator) or group.escorts.any(func(id):return minima.has(id)):return _bad("Persistent required formation source needs explicit branch coverage")
	var options:={"tail_margin":RangeTool.PICKUP_RADIUS,"physical_reward":physical_rewards}
	var original:=Dynamic.legality(w,catalog,options)
	if not original.ok and w.rails.is_empty() and w.tethers.is_empty() and String(original.get("reason","")).begins_with("Unreachable safe corridor"):
		for safe:float in [72.0,648.0,216.0,504.0,144.0,576.0]:
			options.safe_x=safe
			var trial:=Dynamic.legality(w,catalog,options)
			if trial.ok:
				original=trial
				break
	if not original.ok:return _bad("Exact original finite geometry not reconstructed: "+str(original.get("reason","")))
	var hazards:Array=[]
	for h in original.geometry.hazards:
		var source:=_source(w,h)
		if source.is_empty() and not String(h.id).begins_with("rail:") and not String(h.id).begins_with("curve:"):
			return _bad("Unmapped actual physical hazard "+String(h.id))
		var envelope:Dictionary=h.duplicate(true)
		envelope.channel=h.get("channel",h.id)
		envelope.source=source if minima.has(source) else &""
		hazards.append(envelope)
	var result:=Proof.choose(hazards,minima)
	if not result.ok:return result
	var certificate:={"ok":true,"version":VERSION,"source_signature":manifest.source_signature,
		"wave":wave_id,"minimums":minima,"proof":result,"geometry_signature":Pacing.signature(hazards)}
	certificate.make_read_only()
	return certificate
