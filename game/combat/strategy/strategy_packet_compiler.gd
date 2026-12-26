extends RefCounted
## S08 source-derived finite reserve compiler. No campaign caller until S09.
## Converts admitted branches to actual resource/clock geometry, then pays
## the worst branch once. No player state/performance enters compilation.
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Reference:=preload("res://combat/pressure/authored_reference.gd")
const Price:=preload("res://combat/pressure/quarter_pricing.gd")
const Policy:=preload("res://combat/strategy/commander_policy.gd")
const Evasion:=preload("res://combat/strategy/evasive_family.gd")
const Volatile:=preload("res://combat/strategy/volatile_death.gd")
const Pacing:=preload("res://combat/pressure/hardening_pacing.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
const Field:=preload("res://combat/combat_field.gd")
const Enemy:=preload("res://combat/encounters/enemy_definition.gd")
const Sortie:=preload("res://combat/sortie.gd")
const RangeTool:=preload("res://combat/weapon_range.gd")
const Ship:=preload("res://prototype/vanguard.gd")
const VERSION:=1
const DEATH_BIN_TICKS:=15

static func _bad(reason:String)->Dictionary:return {"ok":false,"reason":reason}

static func _copy(enc:CombatEncounter,wave:WaveDefinition)->Dictionary:
	# Keep stable source IDs; clone only the wave/slot rows and route resources
	# that can be changed by an admitted branch. Never edit original assets.
	var copy:=enc.duplicate(false) as CombatEncounter
	var w:=wave.duplicate(false) as WaveDefinition
	var spawns:Array[SpawnEvent]=[]
	for spawn in wave.spawns:spawns.append(spawn.duplicate())
	w.spawns=spawns
	copy.waves=[w];copy.requires_terminal=false
	copy.routes=enc.routes.duplicate()
	return {"encounter":copy,"wave":w}

static func _actor(w:WaveDefinition,id:StringName)->SpawnEvent:
	for s in w.spawns:
		if s.id==id:return s
	return null

static func _route(enc:CombatEncounter,id:StringName)->FlightRoute:
	for r in enc.routes:
		if r.id==id:return r
	return null

static func _replace(enc:CombatEncounter,route:FlightRoute)->bool:
	for i in enc.routes.size():
		if enc.routes[i].id==route.id:
			enc.routes[i]=route
			return true
	return false

static func _unique_route(enc:CombatEncounter,id:StringName)->bool:
	var count:=0
	for wave in enc.waves:
		for s in wave.spawns:
			if s.route_id==id:count+=1
	return count==1

static func _price(w:WaveDefinition,catalog:Catalog,geometry:Dictionary,command:Dictionary,mask:int,death:Dictionary)->Dictionary:
	var facts:=Dynamic.source_price_facts(w,catalog)
	# Actor base debit includes its role. Extend only the same source row
	# through its actual emitted tail, rather than charge every pellet again.
	for row in facts.rows:
		for hazard in geometry.hazards:
			if String(hazard.id).begins_with(String(row.id)+":"):
				row.spans.append(hazard.span)
		if command.get("owner")!=null and row.id==command.owner.id:
			row.independent=false # physical target, no standalone contact channel
		if not death.is_empty() and row.id==death.source:
			for spawn in w.spawns:
				if spawn.id==death.source and catalog.enemies[spawn.enemy_id].behavior==Enemy.Behavior.TARGET:row.independent=false
	if not command.is_empty():
		for i in command.orders.size():
			if (mask & (1<<i))==0:continue
			for t in command.orders[i].targets:
				facts.links.append({"a":command.owner.id,"b":t.id,"kind":&"firing_order"})
	if not death.is_empty() and death.has("hazard"):
		# Three rays emitted by one cell are one distinct paid source event.
		# Existing aimed Rook pair weight supplies the per-ray reference.
		var q:=ceili(float(Reference.QUARTERS[Enemy.Behavior.ROOK])*3.0/2.0)
		facts.rows.append({"id":death.hazard.id,"q":q,"spans":[death.tail]})
		facts.links.append({"a":death.source,"b":death.hazard.id,"kind":&"owned_attack"})
	return Price.price(facts.rows,facts.links)

# Bounded proof covers the complete interval of possible accepted death
# positions at fixed 60 Hz. Each bin overapproximates every route point and
# emission/contact time; not just a single sample or favorable player route.
static func _death_bins(spawn:SpawnEvent,route:FlightRoute,radius:float)->Array[Dictionary]:
	var proof:=Volatile.certify(route,radius)
	if proof.is_empty():return []
	var first:=floori(spawn.at_seconds*60.0)
	var last:=ceili((spawn.at_seconds+route.travel_seconds)*60.0)
	var out:Array[Dictionary]=[{"source":spawn.id}]
	var hit:=Ship.CONTACT_RADIUS+Sortie.BOLT_RADIUS
	var min_vy:=Sortie.BOLT_SPEED/sqrt(1.0+Volatile.FAN_SLOPE*Volatile.FAN_SLOPE)
	for tick in range(first,last,DEATH_BIN_TICKS):
		var end:=mini(last,tick+DEATH_BIN_TICKS)
		var points:Array[Vector2]=[route.position_at(tick/60.0-spawn.at_seconds),route.position_at(end/60.0-spawn.at_seconds)]
		for i in range(1,route.points.size()-1):
			var t:=spawn.at_seconds+route.travel_seconds*float(i)/float(route.points.size()-1)
			if t*60.0>tick and t*60.0<end:points.append(route.points[i])
		var low:=Vector2(INF,INF);var high:=Vector2(-INF,-INF)
		for p in points:low=low.min(p);high=high.max(p)
		# If no visible field intersection is possible, no accepted lethal
		# event can occur in the bin. Straddling bins stay conservative.
		if high.x<0 or high.y<0 or low.x>=Field.CLASSIC.end.x or low.y>=Field.CLASSIC.end.y:continue
		var fuse:=roundi(Volatile.FUSE_SECONDS*60.0)
		var lo:=tick+fuse+floori(maxf(0.0,Field.SHIP_Y_OFFSET-hit-high.y)/Sortie.BOLT_SPEED*60.0)
		var hi:=end+fuse+ceili(maxf(0.0,Field.SHIP_Y_OFFSET+hit-low.y)/min_vy*60.0)+1
		var tail_end:=end+fuse+ceili(maxf(0.0,Field.CLASSIC.end.y+RangeTool.PICKUP_RADIUS-low.y)/min_vy*60.0)+1
		var spread:=Volatile.FAN_SLOPE*maxf(0.0,Field.SHIP_Y_OFFSET+hit-low.y)
		var hazard:={"id":StringName("volatile:"+String(spawn.id)),"kind":&"projectile","span":Vector2i(lo,hi),"band":Vector2(low.x-spread-Sortie.BOLT_RADIUS,high.x+spread+Sortie.BOLT_RADIUS),"cue":tick,"independent":true,"closure":false}
		out.append({"source":spawn.id,"hazard":hazard,"tail":Vector2i(tick,tail_end),"bin":Vector2i(tick,end),"safe_x":proof.safe_x})
	return out

static func compile(source:CombatEncounter,route_id:StringName,wave_id:StringName,seed:Dictionary,spec:Dictionary,available_q:int,early:=false,compound_demo_safe_x:=-1.0)->Dictionary:
	if source==null or route_id.is_empty() or Seed.reproduce(seed).is_empty() or available_q<1 or available_q>Price.MAX_Q:return _bad("Invalid packet source, seed or remaining budget")
	for key in spec:
		if key not in ["evasive","volatile","commander","expert_defense"]:return _bad("Unsupported strategy option")
	if spec.is_empty():return _bad("No strategic branch")
	var original:=Catalog.new(source)
	if not original.errors.is_empty():return _bad("Invalid encounter catalog")
	var wave:WaveDefinition
	for w in source.waves:
		if w.id==wave_id:wave=w;break
	if wave==null or wave.terminal_encounter!=null:return _bad("Invalid nonterminal wave")
	var commander:Dictionary={}
	if spec.has("commander"):
		if not spec.commander is Dictionary:return _bad("Malformed commander")
		commander=Policy.admit(source,wave,spec.commander)
		if commander.is_empty() or commander.orders.size()>3:return _bad("No finite commander order admission")
	var passives:Array[StringName]=[]
	var occupied:={}
	if not commander.is_empty():
		passives.append(commander.owner.id);occupied[commander.owner.id]=true
		for member in commander.members:occupied[member]=true
	if spec.has("expert_defense"):
		if not Evasion.expert_seed(seed) or not spec.expert_defense is StringName or occupied.has(spec.expert_defense):return _bad("Foreign or conflicting Expert defense")
		var armored:=_actor(wave,spec.expert_defense)
		if armored==null or armored.expert_defense_cycles not in [2,3] or original.enemies[armored.enemy_id].behavior!=Enemy.Behavior.BASTION or not armored.reward_id.is_empty() or not armored.demonstration_module.is_empty():return _bad("Invalid actual finite Expert defense")
		occupied[armored.id]=true
	var evasion_id:StringName=&""
	var choices:Array[FlightRoute]=[]
	var selected:=0
	if spec.has("evasive"):
		if not spec.evasive is StringName or occupied.has(spec.evasive):return _bad("Conflicting evasive source")
		evasion_id=spec.evasive
		var actor:=_actor(wave,evasion_id)
		if actor==null or not _unique_route(source,actor.route_id) or not actor.reward_id.is_empty() or actor.jammed_intent:return _bad("Invalid evasive source")
		var def:EnemyDefinition=original.enemies[actor.enemy_id]
		var clear:WaveClear=original.clears[wave.clear_id]
		if (def.behavior!=Enemy.Behavior.NEEDLE and (def.behavior!=Enemy.Behavior.ROOK or not Evasion.expert_seed(seed))) or actor.id in clear.required_carriers or (def.behavior==Enemy.Behavior.ROOK and (not actor.demonstration_module.is_empty() or actor.field_shield_seconds>0.0)) or wave.ambushes.any(func(a):return a.spawn_id==actor.id) or wave.groups.any(func(g):return g.coordinator==actor.id or actor.id in g.escorts):return _bad("Unsupported evasive source")
		choices.assign(Evasion.rook_options(original.routes[actor.route_id]) if def.behavior==Enemy.Behavior.ROOK else Evasion.options(original.routes[actor.route_id]))
		if choices.size()!=3:return _bad("Missing complete evasive path family")
		selected=Evasion.select_index(seed,route_id,wave_id,evasion_id,roundi(actor.at_seconds*60.0))
		if selected<0:return _bad("Invalid evasive decision seed")
		occupied[evasion_id]=true
	else:choices.append(null)
	var deaths:Array[Dictionary]=[{}]
	if spec.has("volatile"):
		if not spec.volatile is StringName or occupied.has(spec.volatile):return _bad("Conflicting volatile source")
		var actor:=_actor(wave,spec.volatile)
		if actor==null:return _bad("Missing volatile slot")
		var def:EnemyDefinition=original.enemies[actor.enemy_id]
		# Include the ordinary mine or heavy contact even when an early
		# death would cancel it; this conservatively proves every death bin.
		if def.behavior not in Volatile.ROLES or actor.jammed_intent or actor.id in (original.clears[wave.clear_id] as WaveClear).required_carriers or wave.ambushes.any(func(a):return a.spawn_id==actor.id) or wave.groups.any(func(g):return g.coordinator==actor.id or actor.id in g.escorts):return _bad("Unsupported volatile compound role")
		if not actor.reward_id.is_empty() and not (original.rewards[actor.reward_id] as EncounterReward).unlock_id.is_empty():return _bad("Volatile source cannot carry permanent unlock")
		deaths=_death_bins(actor,original.routes[actor.route_id],def.radius)
		if deaths.size()<2:return _bad("Missing all-position death envelope")
		if def.behavior==Enemy.Behavior.TARGET:passives.append(actor.id)
	var count:=1 << (commander.get("orders",[]) as Array).size()
	if choices.size()*count*deaths.size()>512:return _bad("Excessive finite strategy branch set")
	var maximum:=0;var base_q:=0
	var rows:Array[Dictionary]=[]
	var volatile_roles:Array[StringName]=[]
	if spec.has("expert_defense"):volatile_roles.append(spec.expert_defense)
	var physical_reward:Array[StringName]=[]
	if spec.has("volatile"):
		volatile_roles.append(spec.volatile)
		var v:=_actor(wave,spec.volatile)
		if not v.reward_id.is_empty():physical_reward.append(v.id)
	for choice in choices.size():
		for mask in count:
			var branch:=_copy(source,wave)
			var enc:CombatEncounter=branch.encounter
			var w:WaveDefinition=branch.wave
			if choices[choice]!=null and not _replace(enc,choices[choice]):return _bad("Evasive route disappeared")
			var first_shots:={}
			if not commander.is_empty():
				for i in commander.orders.size():
					if (mask&(1<<i))==0:continue
					var order:Dictionary=commander.orders[i]
					for t in order.targets:
						var actor:=_actor(w,t.id)
						match order.kind:
							&"sync",&"alternate":first_shots[t.id]=t.at-actor.at_seconds
							&"pincer":
								if not _replace(enc,t.alternative):return _bad("Commander route disappeared")
							&"protect":actor.protected_spawn_ids.assign(t.recipients)
							&"call":actor.attack_at_seconds=t.at-actor.at_seconds
			var catalog:=Catalog.new(enc)
			if not catalog.errors.is_empty():return _bad("Branch catalog: "+str(catalog.errors))
			for death in deaths:
				var extra:Array=[]
				if death.has("hazard"):extra.append(death.hazard)
				var params:={"paid_passive":passives,"rook_first":first_shots,"extra_hazards":extra,"extra_tails":[death.tail] if death.has("tail") else [],"early":early,"volatile_roles":volatile_roles,"physical_reward":physical_reward,"tail_margin":RangeTool.PICKUP_RADIUS}
				var proof:=Dynamic.legality(w,catalog,params)
				if not proof.ok and death.has("safe_x"):
					params.safe_x=death.safe_x
					proof=Dynamic.legality(w,catalog,params)
				# A compound demo may certify an alternative ingress corridor,
				# without changing its safety proof, timing, price or branches.
				if not proof.ok and compound_demo_safe_x>=72.0 and compound_demo_safe_x<=648.0:
					params.safe_x=compound_demo_safe_x
					proof=Dynamic.legality(w,catalog,params)
				if not proof.ok:return _bad("Illegal branch %d/%d/%s: %s"%[choice,mask,str(death.get("bin",&"none")),proof.reason])
				var price:=_price(w,catalog,proof.geometry,commander,mask,death)
				if not price.ok:return _bad("Source debit: "+str(price.reason))
				maximum=maxi(maximum,price.total)
				if choice==selected and mask==0 and not death.has("hazard"):base_q=price.total
				var row:={"choice":choice,"mask":mask,"death":death.get("bin",Vector2i(-1,-1)),"q":price.total,"geometry_signature":Pacing.signature(proof.geometry),"duration":proof.geometry.duration}
				if death.has("hazard"):
					row.contact=death.hazard.span
					row.band=death.hazard.band
					row.tail=death.tail
				rows.append(row)
	if maximum<1 or base_q<1 or maximum>available_q:return _bad("Insufficient bounded strategy reserve: %d > %d"%[maximum,available_q])
	# Runtime always gets the original clocks, with only the deterministic
	# selected evasive route materialized; the commander registry owns actual
	# commitment/cancellation and the volatile registry owns actual death.
	var runtime:=source.duplicate(false) as CombatEncounter
	runtime.routes=source.routes.duplicate()
	if choices[selected]!=null and not _replace(runtime,choices[selected]):return _bad("Runtime selected route missing")
	return {"ok":true,"version":VERSION,"wave":wave_id,"route":route_id,"seed":seed.root,"seed_signature":Pacing.signature(seed),"base_q":base_q,"reserve_q":maximum-base_q,"debit_q":maximum,"rows":rows,"selected":selected,"encounter":runtime,"source_signature":Pacing.signature(source),"runtime_signature":Pacing.signature(runtime),"spec_signature":Pacing.signature(spec)}

static func verify(candidate:Dictionary,source:CombatEncounter,route_id:StringName,wave_id:StringName,seed:Dictionary,spec:Dictionary,available_q:int,early:=false)->bool:
	var expected:=compile(source,route_id,wave_id,seed,spec,available_q,early)
	if not expected.ok or not candidate.get("ok",false) or not candidate.get("encounter") is CombatEncounter or candidate.size()!=expected.size():return false
	for key in expected:
		if key!="encounter" and candidate.get(key)!=expected[key]:return false
	return Pacing.signature(candidate.encounter)==expected.runtime_signature

# Expert-specific declared chain. Every distinct earlier/later command
# survives or cancels according to the same actual commander instance;
# the existing branch compiler prices every combination of commitments.
static func expert_order_chain(source:CombatEncounter,route_id:StringName,wave_id:StringName,seed:Dictionary,policy:Dictionary,available_q:int)->Dictionary:
	if not Evasion.expert_seed(seed) or policy.get("orders") is not Array or policy.orders.size()<2 or policy.orders.size()>3:return _bad("Expert chain needs two or three authored orders")
	var kinds:={}
	for order in policy.orders:
		if order is not Dictionary or order.get("kind") not in Policy.KINDS:return _bad("Invalid actual order kind")
		kinds[order.kind]=true
	if kinds.size()<2:return _bad("Expert chain needs distinct order behaviors")
	return compile(source,route_id,wave_id,seed,{"commander":policy},available_q)

static func verify_expert_order_chain(candidate:Dictionary,source:CombatEncounter,route_id:StringName,wave_id:StringName,seed:Dictionary,policy:Dictionary,available_q:int)->bool:
	return expert_order_chain(source,route_id,wave_id,seed,policy,available_q).get("ok",false) and verify(candidate,source,route_id,wave_id,seed,{"commander":policy},available_q)
