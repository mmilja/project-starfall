extends RefCounted
## S09: candidate-only composition over authentic four-mode RC2 source.
## The source-specific campaign recipes arrive in S10-S18.
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Bullet:=preload("res://combat/pressure/bullet_campaign_library.gd")
const Compiler:=preload("res://combat/strategy/strategy_packet_compiler.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
const Pacing:=preload("res://combat/pressure/hardening_pacing.gd")
const Price:=preload("res://combat/pressure/quarter_pricing.gd")
const Enemy:=preload("res://combat/encounters/enemy_definition.gd")
const Existing:=preload("res://combat/strategy/existing_role_registry.gd")
const Support:=preload("res://combat/strategy/support_role_registry.gd")
const Command:=preload("res://combat/strategy/commander_orders.gd")
const Volatile:=preload("res://combat/strategy/volatile_death.gd")
const Returns:=preload("res://combat/strategy/return_reserve.gd")
const Ramp:=preload("res://combat/strategy/normal_pressure_ramp.gd")
const VERSION:=1
const KINDS:=[&"evasive",&"commander_sync",&"commander_alternate",&"volatile_target",&"support_control",&"hive_delivery",&"lens_control",&"fleet_control",&"expert_defense",&"expert_defense_tight",&"expert_rook",&"bullet_cadence",&"bullet_cadence3",&"bullet_volatile_late",&"bullet_volatile_tail",&"hive_support"]
const HIVE:=preload("res://combat/encounters/hive.tres")

static func _bad(reason:String)->Dictionary:return {"ok":false,"reason":reason}

static func _mode(base:Dictionary,seed:Dictionary,lab_seed:bool)->StringName:
	if Seed.reproduce(seed).is_empty() or base.get("seed")!="%016x"%seed.enemy:return &""
	if lab_seed and base.has("mode"):
		if not Bullet.verify(base):return &""
		if seed.director in [Seed.NORMAL,Seed.BULLET_CAMPAIGN] and base.mode=="bullet_campaign":return &"bullet"
		if seed.director in [Seed.EXPERT,Seed.EXPERT_BULLET_CAMPAIGN] and base.mode=="expert_bullet_campaign":return &"expert_bullet"
		return &""
	match seed.director:
		Seed.NORMAL:
			if base.get("recipe")!=Dynamic.NormalRecipes.get(base.get("route")) or not Dynamic.verify(base):return &""
			return &"normal"
		Seed.EXPERT:
			if base.get("recipe")!="r38_expert" or not Dynamic.verify(base):return &""
			return &"expert"
		Seed.BULLET_CAMPAIGN,Seed.EXPERT_BULLET_CAMPAIGN:
			if not Bullet.verify(base):return &""
			if seed.director==Seed.BULLET_CAMPAIGN and base.mode=="bullet_campaign":return &"bullet"
			if seed.director==Seed.EXPERT_BULLET_CAMPAIGN and base.mode=="expert_bullet_campaign":return &"expert_bullet"
	return &""

static func _copy(enc:CombatEncounter)->CombatEncounter:
	var out:=enc.duplicate(false) as CombatEncounter
	out.waves=enc.waves.duplicate()
	out.enemies=enc.enemies.duplicate()
	out.routes=enc.routes.duplicate()
	return out

static func _wave_index(enc:CombatEncounter,id:StringName)->int:
	for i in enc.waves.size():
		if enc.waves[i].id==id:return i
	return -1

static func _source_actor(wave:WaveDefinition,id:StringName)->SpawnEvent:
	for actor in wave.spawns:
		if actor.id==id:return actor
	return null

static func _role_asset(enc:CombatEncounter,id:StringName,pressure_revision:=0)->EnemyDefinition:
	var original:EnemyDefinition
	for e in HIVE.enemies:
		if e.id==id:original=e;break
	if original==null:return null
	if pressure_revision>=12:
		# Verify the exact same authored model with the revision-authorized HP.
		var calibrated:=original.duplicate(false) as EnemyDefinition
		calibrated.health=Dynamic.Calibration.hp(original.health,id,pressure_revision)
		original=calibrated
	for e in enc.enemies:
		if e.id==id:
			return e if Pacing.signature(e)==Pacing.signature(original) else null
	enc.enemies.append(original)
	return original

static func _prepare(enc:CombatEncounter,wave_id:StringName,kind:StringName,right:bool,pressure_revision:=0)->Dictionary:
	var copy:=_copy(enc)
	var index:=_wave_index(copy,wave_id)
	if index<0:return _bad("Unknown packet")
	var w:=copy.waves[index].duplicate(false) as WaveDefinition
	w.spawns=copy.waves[index].spawns.duplicate()
	copy.waves[index]=w
	var spec:={}
	var existing:Array[StringName]=[]
	var support:Array[StringName]=[]
	var reserved:Array[StringName]=[]
	match kind:
		&"evasive":
			var id:=StringName(String(w.id)+"_needle")
			if _source_actor(w,id)==null:return _bad("Evasion not a declared actual Needle slot")
			spec.evasive=id
			existing.append(id)
		&"expert_rook":
			var id:=StringName(String(w.id)+"_lead")
			if _source_actor(w,id)==null:return _bad("Expert lateral source needs an actual Rook")
			spec.evasive=id
			existing.append(id)
		&"expert_defense",&"expert_defense_tight":
			var tight:=kind==&"expert_defense_tight"
			if tight and wave_id not in [&"r21_4_3",&"r22_2_3"]:return _bad("Tighter defense needs a named later Expert opening")
			var owner:=StringName(String(w.id)+"_relief")
			var replacement:=_warden_demo_role(copy,w.id,owner)
			if replacement==null:return _bad("Actual finite expert armored slot required")
			copy=replacement
			w=copy.waves[index]
			var actor:=_source_actor(w,owner)
			var original:FlightRoute
			for r in copy.routes:
				if r.id==actor.route_id:original=r;break
			if original==null:return _bad("Expert armored route unavailable")
			var path:=original.duplicate(false) as FlightRoute
			var hold:=Vector2(original.points[0].x,245.0)
			path.points=PackedVector2Array([original.points[0],hold,hold,hold,original.points[-1]])
			path.travel_seconds=7.6
			copy.routes[copy.routes.find(original)]=path
			var adjusted:=actor.duplicate(false) as SpawnEvent
			adjusted.attack_at_seconds=2.7;adjusted.attack_interval_seconds=2.4;adjusted.core_open_seconds=1.0 if tight else 1.2;adjusted.expert_defense_cycles=2
			w.spawns[w.spawns.find(actor)]=adjusted
			spec.expert_defense=owner
			if wave_id==&"r21_4_3":
				var lateral:=StringName(String(w.id)+"_lead")
				spec.evasive=lateral
				existing.append(lateral)
		&"bullet_cadence",&"bullet_cadence3":
			var owner:=StringName(String(w.id)+"_relief")
			var actor:=_source_actor(w,owner)
			if actor==null:return _bad("Actual finite Bullet relief required")
			var adjusted:=actor.duplicate(false) as SpawnEvent
			adjusted.rook_cadence_multiplier=3 if kind==&"bullet_cadence3" else 2
			w.spawns[w.spawns.find(actor)]=adjusted
		&"commander_sync",&"commander_alternate":
			var lead:=StringName(String(w.id)+"_lead")
			var flank:=StringName(String(w.id)+"_flank")
			if _source_actor(w,lead)==null or _source_actor(w,flank)==null:return _bad("Commander requires actual finite Rook pair")
			# The fast Colony patrol's first lead would fire before both
			# ships are visible. Its authored ordered alternative uses the
			# stock first-shot clock, with no change to travel or cadence.
			if wave_id==&"r19_approach_patrol":
				var slot:=_source_actor(w,lead)
				var adjusted:=slot.duplicate(false) as SpawnEvent
				adjusted.attack_at_seconds=2.65
				w.spawns[w.spawns.find(slot)]=adjusted
			var def:=_role_asset(copy,&"signal",pressure_revision)
			if def==null:return _bad("Physical Signal asset mismatch")
			var route:=FlightRoute.new();route.id=StringName(String(w.id)+"_commander_path")
			var owner:=SpawnEvent.new();owner.id=StringName(String(w.id)+"_commander")
			if _source_actor(w,owner.id)!=null or copy.routes.any(func(r):return r.id==route.id):return _bad("Duplicate commander source")
			route.points=PackedVector2Array([Vector2(350,-55),Vector2(350,180),Vector2(350,210),Vector2(350,210),Vector2(350,-60)])
			route.travel_seconds=8.0;route.exits_on_completion=true
			copy.routes.append(route)
			owner.enemy_id=def.id;owner.route_id=route.id;w.spawns.append(owner)
			var together:=kind==&"commander_sync"
			var orders:=[{"id":&"first","kind":&"sync" if together else &"alternate","warning":1.65,"commit":1.95,"expiry":4.0,
				"targets":[{"id":lead,"at":2.8 if together else 2.7},{"id":flank,"at":2.8 if together else 3.2}]}]
			spec.commander={"owner":owner.id,"members":[lead,flank],"orders":orders}
			reserved.assign([owner.id,lead,flank])
			# A disjoint Rook keeps its ordinary finite class plan.
			var relief:=StringName(String(w.id)+"_relief")
			if _source_actor(w,relief)!=null:existing.append(relief)
		&"support_control":
			# A declared, unchanged finite Relay plan uses the existing
			# source cost/clock and actual support registry, not a new hazard.
			var id:=StringName(String(w.id)+"_relay")
			var relay:=_source_actor(w,id)
			if relay==null or relay.protection_seconds<=0.0:return _bad("No actual protection source")
			support.append(id)
		&"lens_control":
			var originals:=w.curves.filter(func(c):return not c.cadence_repeat)
			if originals.size()!=2 or w.curves.size() not in [2,4]:return _bad("Physical lens pair required")
			for curve in originals:
				var actor:=_source_actor(w,curve.emitter)
				if actor==null or not curve.physical_origin or actor.reward_id!=&"":return _bad("Actual owned lens required")
				var route:FlightRoute
				for r in copy.routes:
					if r.id==actor.route_id:route=r;break
				if route==null or not route.exits_on_completion:return _bad("Finite moving lens required")
				var moved:=route.duplicate(false) as FlightRoute
				# Enter over the first eighth of the finite route, then
				# hold the exact original origin through warning/commit.
				var hold:=route.points[0]
				moved.points=PackedVector2Array([Vector2(hold.x,-55.0),hold,hold,hold,hold,hold,route.points[-2],route.points[-2],route.points[-1]])
				copy.routes[copy.routes.find(route)]=moved
				var shielded:=actor.duplicate(false) as SpawnEvent;shielded.field_shield_seconds=1.65
				w.spawns[w.spawns.find(actor)]=shielded
				support.append(shielded.id)
		&"fleet_control":
			var guard:=_source_actor(w,StringName(String(w.id)+"_guard"))
			var courier:=_source_actor(w,StringName(String(w.id)+"_courier"))
			if guard==null or courier==null or courier.reinforcement_ids.size()!=2 or guard.plate_normals.size()!=2:return _bad("Physical fleet pair and owned arrivals required")
			var adjusted:=guard.duplicate(false) as SpawnEvent
			adjusted.plate_hold_seconds=1.8;adjusted.plate_recovery_seconds=.9
			w.spawns[w.spawns.find(guard)]=adjusted
			var route:FlightRoute
			for r in copy.routes:
				if r.id==courier.route_id:route=r;break
			if route==null or route.points.size()!=5:return _bad("Finite moving Courier required")
			var moved:=route.duplicate(false) as FlightRoute
			moved.points=route.points.duplicate()
			moved.points[2].x+=(-35.0 if right else 35.0)
			copy.routes[copy.routes.find(route)]=moved
			support.assign([adjusted.id,courier.id])
		&"hive_support":
			if w.groups.size()!=1:return _bad("Actual dense group required")
			var group:WaveDefinition.Group=w.groups[0]
			for id in [group.coordinator]+group.escorts:
				if _source_actor(w,id)==null:return _bad("Missing dense group actor")
				support.append(id)
		&"hive_delivery":
			if w.groups.size()!=1:return _bad("Physical delivery needs one existing formation")
			var group:=w.groups[0].duplicate(false) as WaveDefinition.Group
			if group.escorts.size()!=2:return _bad("No existing two escort formation")
			w.groups=[group]
			var leader:=_source_actor(w,group.coordinator)
			if leader==null:return _bad("Missing physical carrier")
			var protected:=leader.duplicate(false) as SpawnEvent
			protected.at_seconds=0.0;protected.field_shield_seconds=2.2
			w.spawns[w.spawns.find(leader)]=protected
			# The carrier enters first. Two visible side escorts assemble
			# after it, before the registered alternating shot sequence.
			for i in group.escorts.size():
				var actor:=_source_actor(w,group.escorts[i])
				if actor==null:return _bad("Missing assembly escort")
				var delivered:=actor.duplicate(false) as SpawnEvent
				delivered.at_seconds=1.0+.3*i;delivered.field_shield_seconds=.75
				w.spawns[w.spawns.find(actor)]=delivered
				support.append(delivered.id)
			group.first_cue=2.45
			support.append(protected.id)
		&"volatile_target",&"bullet_volatile_late",&"bullet_volatile_tail":
			var def:=_role_asset(copy,&"escort",pressure_revision)
			if def==null:return _bad("Physical cell chassis mismatch")
			var route:=FlightRoute.new();route.id=StringName(String(w.id)+"_cell_path")
			var cell:=SpawnEvent.new();cell.id=StringName(String(w.id)+"_cell")
			if _source_actor(w,cell.id)!=null or copy.routes.any(func(r):return r.id==route.id):return _bad("Duplicate cell source")
			var x:=620.0 if right else 100.0
			route.points=PackedVector2Array([Vector2(x,-45),Vector2(x,160),Vector2(x,220),Vector2(x,220),Vector2(x,-45)])
			route.travel_seconds=5.6;route.exits_on_completion=true
			copy.routes.append(route)
			cell.enemy_id=def.id;cell.route_id=route.id
			if kind==&"bullet_volatile_late":cell.at_seconds=5.0
			if kind==&"bullet_volatile_tail":cell.at_seconds=6.8
			w.spawns.append(cell)
			spec.volatile=cell.id
		_:return _bad("Unknown strategic family")
	return {"ok":true,"encounter":copy,"spec":spec,"existing":existing,"support":support,"reserved":reserved}

static func _prove(packet:Dictionary,route:StringName,wave:StringName,seed:Dictionary,available:int,early:bool)->Dictionary:
	if not packet.spec.is_empty():return Compiler.compile(packet.encounter,route,wave,seed,packet.spec,available,early)
	var enc:CombatEncounter=packet.encounter
	var idx:=_wave_index(enc,wave)
	var catalog:=Catalog.new(enc)
	if idx<0 or not catalog.errors.is_empty():return _bad("Invalid unchanged support source")
	var proof:=Dynamic.legality(enc.waves[idx],catalog,{"early":early})
	var price:=Dynamic.new_price(enc.waves[idx],catalog)
	if not proof.ok or not price.ok or price.total>available:return _bad("Unchanged support source is not legal or paid: "+str(proof.get("reason",price.get("reason","price"))))
	return {"ok":true,"debit_q":price.total,"rows":[],"spec_signature":Pacing.signature(packet.spec),"encounter":enc}

# Non-acquisition combat reprises: the ordinary cadence is replaced by the
# already-authored special pattern on that exact actor only, and the full
# compound strategy compiler still proves every volatile/evasive branch.
static func _plain_packet(enc:CombatEncounter)->Dictionary:
	return {"ok":true,"encounter":enc,"spec":{},"existing":{},"support":[],"reserved":[]}

static func _reprise_prove(packet:Dictionary,route:StringName,wave:StringName,seed:Dictionary,available:int,early:bool,reprise:Dictionary)->Dictionary:
	if reprise.is_empty():return _prove(packet,route,wave,seed,available,early)
	var physical:=preload("res://combat/strategy/physical_source_variants.gd")
	var selected:=physical._packet(packet.encounter,wave)
	if selected.is_empty():return _bad("Missing combat reprise packet")
	var owner:=physical._actor(selected.wave,reprise.owner)
	if owner==null:return _bad("Missing combat reprise owner")
	owner=physical._clone_actor(selected.wave,owner)
	owner.firing_rate_multiplier=1;owner.rook_cadence_multiplier=1
	var source:CombatEncounter=selected.encounter
	if reprise.module==&"warden_plasma_cannon":
		source=_warden_demo_role(source,wave,reprise.owner)
		if source==null:return _bad("Missing exact armored reprise role")
	if packet.spec.is_empty():
		var actual:=physical.equipment_demo(source,wave,reprise.owner,reprise.module,available)
		if not actual.ok or not _demo_proof(actual.encounter,wave,actual,early):return _bad("Unpaid or unsafe combat reprise "+String(wave))
		return {"ok":true,"debit_q":actual.debit_q,"rows":[],"spec_signature":Pacing.signature(reprise),"encounter":actual.encounter}
	var generated:=physical.equipment_demo_source(source,wave,reprise.owner,reprise.module)
	if not generated.ok:return generated
	var compound:=packet.duplicate()
	compound.encounter=generated.encounter
	var proof:=_prove(compound,route,wave,seed,available,early)
	if proof.ok:return proof
	# The original physical demo independently certifies either opposite
	# side or center. Re-run every actual compound branch on that corridor.
	var point:Vector2=generated.point
	for safe:float in [648.0 if point.x<360.0 else 72.0,360.0]:
		var alternate:=Compiler.compile(compound.encounter,route,wave,seed,compound.spec,available,early,safe)
		if alternate.ok:return alternate
	return proof

static func _pool(base:Dictionary,root:Dictionary,wave_id:StringName,rule:Dictionary,seed:Dictionary,reprise:Dictionary={})->Dictionary:
	var meta:Dictionary=root.added.get(wave_id,{})
	if meta.is_empty():return _bad("Only actual dynamic source packet can be transformed")
	var variants:Array=root.pools[wave_id].prices.keys() if root.pools.has(wave_id) else [meta.variant]
	var maximum:=0;var evidence:Array[Dictionary]=[]
	var bullet:=base.has("mode")
	var density:={}
	if bullet and base.evidence.has(wave_id):
		var key:=Bullet.group_key(meta.template,variants)
		density={"wings":base.evidence[wave_id].wings} if base.has("pressure_revision") else Bullet.profile_for(key,base.mode=="expert_bullet_campaign",wave_id,base.version==2)
		if density.is_empty():return _bad("Missing priced source density pool")
	for v in variants:
		for right in [false,true]:
			var enc:=CombatEncounter.new();enc.id=&"rc3_pool"
			var w:=Dynamic.add_packet(enc,String(wave_id),meta.template,v,right)
			if w==null:return _bad("Invalid actual alternative packet")
			enc.waves.append(w)
			if root.has("pressure_revision"):
				var applied:=Dynamic.apply_pressure_revision(enc,w,root.route,root.pressure_revision,right)
				if not applied.ok:return _bad(applied.reason)
			if not density.is_empty():
				for i in density.wings.size():Bullet.add_wing(enc,w,String(w.id)+"_bh_"+str(i),right,density.wings[i],root.route,root.get("pressure_revision",0))
			if base.get("rate_profile",0)==2:Bullet.apply_double_rate(enc,w)
			var before:=Catalog.new(enc)
			if not before.errors.is_empty():return _bad("Malformed pool source")
			var original:=Dynamic.new_price(w,before)
			if not original.ok:return _bad("Missing base source cost")
			var candidate:=_plain_packet(enc) if rule.kind==&"" else _prepare(enc,wave_id,rule.kind,right,root.get("pressure_revision",0))
			if not candidate.ok:return candidate
			if String(rule.kind).begins_with("bullet_cadence"):
				var old_legal:=Dynamic.legality(w,before)
				var newer:CombatEncounter=candidate.encounter
				var new_legal:=Dynamic.legality(newer.waves[0],Catalog.new(newer))
				if not old_legal.ok or not new_legal.ok or old_legal.geometry.duration!=new_legal.geometry.duration:return _bad("No matched finite Bullet cadence")
			var proof:=_reprise_prove(candidate,StringName(base.route),wave_id,seed,Price.MAX_Q,rule.early,reprise)
			if not proof.ok:return _bad("Pool variant "+String(v)+" "+str(right)+": "+proof.reason)
			maximum=maxi(maximum,maxi(original.total,proof.debit_q))
			evidence.append({"variant":v,"right":right,"debit":proof.debit_q,"base":original.total})
	return {"ok":true,"maximum":maximum,"evidence":evidence}

# Reinforce a distinct existing reserved hull, not a duplicate actor.
# Generated definitions must belong to exactly this actual target slot.
static func _strengthen_return(enc:CombatEncounter,w:WaveDefinition,id:StringName)->bool:
	var spawn:=_source_actor(w,id)
	if spawn==null:return false
	var index:=-1
	for i in enc.enemies.size():
		if enc.enemies[i].id==spawn.enemy_id:index=i;break
	if index<0:return false
	var linked_hive:=enc.enemies[index].behavior==Enemy.Behavior.TARGET and w.groups.any(func(g):return g.coordinator==id or id in g.escorts)
	if enc.enemies[index].behavior!=Enemy.Behavior.ROOK and not linked_hive:return false
	var users:=0
	for wave in enc.waves:
		for a in wave.spawns:
			if a.enemy_id==spawn.enemy_id:users+=1
	if users!=1:return false
	var stronger:=enc.enemies[index].duplicate(false) as EnemyDefinition
	stronger.health+=2
	enc.enemies[index]=stronger
	return true

# Keep the ordinary relief active even when the whole optional
# returned formation is absent. This clock is part of both priced branches.
static func _group_return_relief(wave:WaveDefinition)->WaveDefinition:
	var copy:=wave.duplicate(false) as WaveDefinition
	copy.spawns=wave.spawns.duplicate()
	var stock:=_source_actor(copy,StringName(String(wave.id)+"_relief"))
	if stock==null:return null
	var relief:=stock.duplicate(false) as SpawnEvent;relief.at_seconds=.3
	copy.spawns[copy.spawns.find(stock)]=relief
	return copy

static func _return_pool(root:Dictionary,wave_id:StringName,ids:Array,mode_source:Dictionary={})->Dictionary:
	var meta:Dictionary=root.added.get(wave_id,{})
	if meta.is_empty():return _bad("Return needs actual packet pool")
	var variants:Array=root.pools[wave_id].prices.keys() if root.pools.has(wave_id) else [meta.variant]
	var maximum:=0;var evidence:Array[Dictionary]=[]
	for v in variants:
		for right in [false,true]:
			var enc:=CombatEncounter.new();enc.id=&"rc3_return_pool"
			var w:=Dynamic.add_packet(enc,String(wave_id),meta.template,v,right)
			if w==null:return _bad("Missing return pool source")
			if root.has("pressure_revision"):
				var applied:=Dynamic.apply_pressure_revision(enc,w,root.route,root.pressure_revision,right)
				if not applied.ok:return _bad(applied.reason)
			if mode_source.has("mode") and mode_source.get("evidence",{}).has(wave_id):
				var density:Dictionary={"wings":mode_source.evidence[wave_id].wings} if mode_source.has("pressure_revision") else Bullet.profile_for(Bullet.group_key(meta.template,variants),mode_source.mode=="expert_bullet_campaign",wave_id,mode_source.version==2)
				if density.is_empty():return _bad("Missing actual dense return reserve")
				for i in density.wings.size():Bullet.add_wing(enc,w,String(w.id)+"_bh_"+str(i),right,density.wings[i],root.route,root.get("pressure_revision",0))
			if ids.size()==3:w=_group_return_relief(w)
			if w==null:return _bad("Missing always-present relief")
			enc.waves.append(w)
			if mode_source.get("rate_profile",0)==2:Bullet.apply_double_rate(enc,w)
			for id in ids:
				if not _strengthen_return(enc,w,id):return _bad("Invalid reserve hull")
			var absent:=Returns._branch(enc,w,ids)
			var full:=Returns._branch(enc,w,[])
			if not absent.ok or not full.ok or full.q<=absent.q:return _bad("Illegal returned/absent pool variant")
			maximum=maxi(maximum,full.q)
			evidence.append({"variant":v,"right":right,"debit":full.q,"absent":absent.q})
	return {"ok":true,"maximum":maximum,"evidence":evidence}

static func _demo_proof(enc:CombatEncounter,wave_id:StringName,result:Dictionary,early:bool)->bool:
	var index:=_wave_index(enc,wave_id)
	if index<0 or not result.get("ok",false):return false
	var catalog:=Catalog.new(enc)
	if not catalog.errors.is_empty():return false
	# Revalidate the actual chosen safe corridor with the early independent
	# channel cap and the same physical projectile/collection tail.
	var options:={"early":early,"safe_x":result.proof.witnesses[0].end_band.x,"tail_margin":preload("res://combat/weapon_range.gd").PICKUP_RADIUS}
	var proof:=Dynamic.legality(enc.waves[index],catalog,options)
	return proof.ok

# A Warden Cannon introduction needs its actual armored hull. Replace
# one eligible finite anonymous Rook slot by the existing authored
# Bastion asset, with the original slot ID, ingress and clock preserved.
static func _warden_demo_role(enc:CombatEncounter,id:StringName,owner:StringName)->CombatEncounter:
	var out:=_copy(enc)
	var index:=_wave_index(out,id)
	if index<0:return null
	var w:=out.waves[index].duplicate(false) as WaveDefinition
	w.spawns=out.waves[index].spawns.duplicate();out.waves[index]=w
	var original:=_source_actor(w,owner)
	var catalog:=Catalog.new(enc)
	if original==null or not catalog.errors.is_empty() or catalog.enemies[original.enemy_id].behavior!=Enemy.Behavior.ROOK or not original.reward_id.is_empty() or original.id in (catalog.clears[w.clear_id] as WaveClear).required_carriers or not original.demonstration_module.is_empty():return null
	var stock:EnemyDefinition=preload("res://combat/encounters/opening_waves.tres").enemies.filter(func(e):return e.id==&"bastion")[0]
	var definition:=stock.duplicate(false) as EnemyDefinition
	definition.model_id=stock.model_key()
	definition.id=StringName(String(owner)+"_demo_bastion")
	if out.enemies.any(func(e):return e.id==definition.id):return null
	out.enemies.append(definition)
	var actor:=original.duplicate(false) as SpawnEvent
	actor.enemy_id=definition.id;actor.attack_interval_seconds=4.5;actor.core_open_seconds=2.8
	w.spawns[w.spawns.find(original)]=actor
	return out

static func _demo_pool(root:Dictionary,rule:Dictionary,strategic:Dictionary)->Dictionary:
	var meta:Dictionary=root.added.get(rule.wave,{})
	if meta.is_empty():return _bad("Demo requires an exact dynamic packet")
	var variants:Array=root.pools[rule.wave].prices.keys() if root.pools.has(rule.wave) else [meta.variant]
	var maximum:=0;var evidence:Array[Dictionary]=[]
	var physical:=preload("res://combat/strategy/physical_source_variants.gd")
	var evasion:=preload("res://combat/strategy/evasive_family.gd")
	for v in variants:
		for right in [false,true]:
			var enc:=CombatEncounter.new();enc.id=&"rc3_demo_pool"
			var w:=Dynamic.add_packet(enc,String(rule.wave),meta.template,v,right)
			if w==null:return _bad("Missing actual demo pool source")
			enc.waves.append(w)
			if root.has("pressure_revision"):
				var applied:=Dynamic.apply_pressure_revision(enc,w,root.route,root.pressure_revision,right)
				if not applied.ok:return _bad(applied.reason)
			var options:Array=[enc]
			if strategic.get("kind")==&"evasive":
				var actor:=_source_actor(w,StringName(String(w.id)+"_needle"))
				if actor==null or actor.id==rule.owner:return _bad("Conflicting demo evasion")
				var original:FlightRoute=enc.routes.filter(func(r):return r.id==actor.route_id)[0]
				var routes:=evasion.options(original)
				if routes.size()!=3:return _bad("Missing complete evasive branch set")
				options.clear()
				for route in routes:
					var branch:=_copy(enc)
					branch.routes[branch.routes.find(original)]=route
					options.append(branch)
			for branch in options:
				if rule.module==&"warden_plasma_cannon":
					branch=_warden_demo_role(branch,rule.wave,rule.owner)
					if branch==null:return _bad("Missing actual armored demo role")
				var result:=physical.equipment_demo(branch,rule.wave,rule.owner,rule.module,Price.MAX_Q)
				if not result.ok or not _demo_proof(result.encounter,rule.wave,result,rule.early):return _bad("Unpaid or unsafe actual demo pool branch "+String(rule.wave))
				maximum=maxi(maximum,result.debit_q)
				evidence.append({"variant":v,"right":right,"debit":result.debit_q,"duration":result.proof.duration,"alternative":Pacing.signature(branch.routes)})
	return {"ok":true,"maximum":maximum,"evidence":evidence}

static func compile(base:Dictionary,seed:Dictionary,rules:Dictionary,lab_seed:=false,return_rules:Array=[],demo_rules:Array=[],normal_ramp:=false)->Dictionary:
	var mode:=_mode(base,seed,lab_seed)
	if mode.is_empty() or rules.is_empty():return _bad("No authentic mode source or declared recipe")
	var root:Dictionary=base.base if base.has("mode") else base
	var source:CombatEncounter=base.encounter
	var runtime:=_copy(source)
	var proofs:={}
	var existing:={}
	var support:={}
	var commanders:={}
	var cells:={}
	var processed:={}
	var reprises:={}
	var reprise_receipts:={}
	# L41 isolated campaign retains the same special attacks as its Lab receipt.
	if (lab_seed or root.get("pressure_revision",0) in [19,20]) and root.get("pressure_revision",0)>=13 and mode==&"bullet":
		var recipe:=load("res://combat/strategy/campaign_strategy_recipe.gd")
		for special in recipe.demo_rules(base.route,Seed.NORMAL):reprises[special.wave]=special
	for wave in source.waves:
		if not rules.has(wave.id) and not reprises.has(wave.id):continue
		var reprise:Dictionary=reprises.get(wave.id,{})
		var rule:Variant=rules.get(wave.id,{"kind":&"","early":reprise.get("early",false)})
		if not rule is Dictionary or rule.size()!=2 or not rule.has_all(["kind","early"]) or (rule.kind not in KINDS and (rule.kind!=&"" or reprise.is_empty() or rules.has(wave.id))) or not rule.early is bool:return _bad("Malformed strategy rule")
		if String(rule.kind).begins_with("expert_") and mode not in [&"expert",&"expert_bullet"]:return _bad("Expert strategy outside Expert mode")
		if rule.kind==&"expert_defense_tight" and mode not in [&"expert",&"expert_bullet"]:return _bad("Tighter shield cycle belongs to Expert modes")
		if String(rule.kind).begins_with("bullet_") and mode not in [&"bullet",&"expert_bullet"]:return _bad("Bullet cadence outside Bullet mode")
		var meta:Dictionary=root.added.get(wave.id,{})
		if meta.is_empty() or wave.terminal_encounter!=null:return _bad("No gate or terminal replacement")
		var pool:=_pool(base,root,wave.id,rule,seed,reprise)
		if not pool.ok:return pool
		var packet:=_plain_packet(runtime) if rule.kind==&"" else _prepare(runtime,wave.id,rule.kind,meta.right,root.get("pressure_revision",0))
		if not packet.ok:return packet
		var actual:=_reprise_prove(packet,StringName(base.route),wave.id,seed,pool.maximum,rule.early,reprise)
		if not actual.ok:return _bad("Actual selected packet disagrees with pool: "+actual.reason)
		runtime=actual.encounter
		proofs[wave.id]={"debit":pool.maximum,"selected":actual.debit_q,"pool":pool.evidence,"rows":actual.rows,"spec_signature":actual.spec_signature}
		if not packet.existing.is_empty():existing[wave.id]=packet.existing
		if not packet.support.is_empty():support[wave.id]=packet.support
		if packet.spec.has("commander"):commanders[wave.id]=packet.spec.commander
		if packet.spec.has("volatile"):cells[wave.id]=[packet.spec.volatile]
		if rules.has(wave.id):processed[wave.id]=true
		if not reprise.is_empty():reprise_receipts[wave.id]=reprise
	if reprise_receipts.size()!=reprises.size():return _bad("Foreign reprise recipe")
	if processed.size()!=rules.size():return _bad("Foreign recipe wave")
	# S10b explicit one-route normal candidate; no changes to gate
	# identities, mandatory reward slots, or already planned actors.
	if not return_rules.is_empty():
		if mode not in [&"normal",&"expert",&"bullet",&"expert_bullet"] or return_rules.size()!=1 or return_rules[0] is not Dictionary:return _bad("Unadmitted finite return recipe")
		var rule:Dictionary=return_rules[0]
		if rule.size()!=4 or not rule.has_all(["from_wave","actor","to_wave","return_ids"]) or rule.return_ids is not Array or rule.return_ids.is_empty() or rule.to_wave in rules or rule.from_wave in rules:return _bad("Conflicting return recipe")
		var index:=_wave_index(runtime,rule.to_wave)
		if index<0:return _bad("Unknown return packet")
		var pool:=_return_pool(root,rule.to_wave,rule.return_ids,base)
		if not pool.ok:return pool
		# Orbital's two actual packets can reverse order on the run seed.
		# Reserve the larger increment exactly once on the selected later
		# slot, so a change of legal ordering cannot change tranche total.
		var earlier:=_wave_index(runtime,rule.from_wave)
		if earlier<0:return _bad("Unadmitted paired return reserve")
		var group_return:bool=mode in [&"normal",&"expert"] and base.route=="the_hive" and rule.from_wave in [&"r21_3_1",&"r21_3_4"] and rule.to_wave in [&"r21_3_1",&"r21_3_4"]
		var suffixes:Array=["_leader","_left","_right"] if group_return else ["_relief"]
		var expected:=suffixes.map(func(s):return StringName(String(rule.to_wave)+s))
		var reverse_ids:=suffixes.map(func(s):return StringName(String(rule.from_wave)+s))
		if rule.return_ids!=expected:return _bad("Unadmitted paired return reserve")
		var reverse_pool:=_return_pool(root,rule.from_wave,reverse_ids,base)
		if not reverse_pool.ok:return reverse_pool
		var extra:=maxi(0,maxi(pool.maximum-base.receipts[index].debit_q,reverse_pool.maximum-base.receipts[earlier].debit_q))
		var reserved:int=base.receipts[index].debit_q+extra
		if group_return:
			runtime.waves[index]=_group_return_relief(runtime.waves[index])
			if runtime.waves[index]==null:return _bad("Missing actual always-present relief")
		for id in rule.return_ids:
			if not _strengthen_return(runtime,runtime.waves[index],id):return _bad("Invalid actual reserve hull")
		var branch:=Returns._branch(runtime,runtime.waves[index],[])
		if not branch.ok or branch.q>pool.maximum:return _bad("Actual return reserve outside pool")
		proofs[rule.to_wave]={"debit":reserved,"selected":branch.q,"pool":pool.evidence,"reverse_pool":reverse_pool.evidence,"rows":[],"spec_signature":Pacing.signature(rule)}
	var ramp_receipt:Dictionary={}
	if normal_ramp:
		if root.has("pressure_revision"):return _bad("Shared base cannot be ramped twice")
		if mode!=&"normal":return _bad("Pressure ramp requires authentic Normal source")
		var forbidden:=proofs.duplicate()
		for reserve in return_rules:
			forbidden[reserve.from_wave]=true
			forbidden[reserve.to_wave]=true
		for demo in demo_rules:
			if not demo is Dictionary or not demo.has("wave"):return _bad("Malformed demo rule")
			forbidden[demo.wave]=true
		var candidate:=Ramp.apply(runtime,base.route,forbidden)
		if not candidate.ok:return _bad(candidate.reason)
		ramp_receipt=candidate.changes
		for id in ramp_receipt:
			proofs[id]={"debit":ramp_receipt[id].new,"selected":ramp_receipt[id].new,"rows":[],"spec_signature":ramp_receipt[id].source}
	var demo_base:CombatEncounter
	var demo_specs:Array[Dictionary]=[]
	if not demo_rules.is_empty():
		if mode!=&"normal" or demo_rules.size()>4:return _bad("Unadmitted equipment demo route")
		# Establish the actual armored source role before reconstructing
		# the ordered independent signature substitutions.
		for rule in demo_rules:
			if rule is Dictionary and rule.get("module")==&"warden_plasma_cannon":
				runtime=_warden_demo_role(runtime,rule.wave,rule.owner)
				if runtime==null:return _bad("Missing exact armored demo slot")
		demo_base=runtime
		var physical:=preload("res://combat/strategy/physical_source_variants.gd")
		var seen_waves:={}
		var seen_modules:={}
		for rule in demo_rules:
			if rule is not Dictionary or rule.size()!=4 or not rule.has_all(["wave","owner","module","early"]) or rule.wave is not StringName or rule.owner is not StringName or rule.module is not StringName or rule.early is not bool or seen_waves.has(rule.wave) or seen_modules.has(rule.module):return _bad("Invalid distinct demo rule")
			if rules.has(rule.wave) and rules[rule.wave].kind not in [&"support_control",&"evasive"]:return _bad("Conflicting demo role plan")
			for reserve in return_rules:
				if rule.wave in [reserve.from_wave,reserve.to_wave]:return _bad("Conflicting demo reserve")
			var pool:=_demo_pool(root,rule,rules.get(rule.wave,{}))
			if not pool.ok:return pool
			var result:=physical.equipment_demo(runtime,rule.wave,rule.owner,rule.module,pool.maximum)
			if not result.ok or not _demo_proof(result.encounter,rule.wave,result,rule.early):return _bad("Actual selected demo outside legal pool")
			runtime=result.encounter
			proofs[rule.wave]={"debit":pool.maximum,"selected":result.debit_q,"pool":pool.evidence,"rows":[],"spec_signature":Pacing.signature(rule)}
			demo_specs.append({"wave":rule.wave,"owner":rule.owner,"module":rule.module,"available":pool.maximum,"reference":base})
			seen_waves[rule.wave]=true;seen_modules[rule.module]=true
	# Instantiate actual class/admitted support/controller policies against
	# the final materialized source before any runtime budget is accepted.
	if not existing.is_empty() and not Existing.new(runtime,StringName(base.route),seed,existing).valid:
		for wave_id in existing:
			for actor_id in existing[wave_id]:
				if not Existing.new(runtime,StringName(base.route),seed,{wave_id:[actor_id]}).valid:
					return _bad("Class policy incompatible with admitted source %s/%s"%[wave_id,actor_id])
		return _bad("Class policy incompatible with admitted source")
	if not support.is_empty() and not Support.new(runtime,StringName(base.route),seed,support,Pacing.signature(runtime)).valid:return _bad("Support policy incompatible")
	if not commanders.is_empty() and not Command.new(runtime,commanders).valid:return _bad("Scoped command mismatch")
	if not cells.is_empty() and not Volatile.new(runtime,cells,func():return false).valid:return _bad("Volatile source mismatch")
	var receipts:Array[Dictionary]=[]
	var gates:={}
	var total:=0
	for i in source.waves.size():
		var w:WaveDefinition=runtime.waves[i]
		var old:Dictionary=base.receipts[i]
		if w.id!=source.waves[i].id or old.wave!=w.id:return _bad("Source order changed")
		var row:=old.duplicate()
		var cost:int=old.debit_q
		if proofs.has(w.id):
			if row.kind!="packet":return _bad("Gate debit changed directly")
			cost=maxi(cost,proofs[w.id].debit)
		row.start_q=total;total+=cost;row.end_q=total;row.debit_q=cost
		if row.kind=="gate":gates[w.id]=row.start_q
		row.make_read_only();receipts.append(row)
	if gates.keys()!=base.gates.keys() or receipts.back().kind!="terminal" or not Dynamic.sector_q_fits(root.get("pressure_revision",0),total):return _bad("Gate identity, terminal or bounded budget mismatch")
	receipts.make_read_only()
	var manifest:={"ok":true,"version":VERSION,"base":base,"mode":mode,"route":base.route,"seed":seed,"lab_seed":lab_seed,"rules":rules.duplicate(true),"encounter":runtime,"base_signature":Pacing.signature(source),"source_signature":Pacing.signature(runtime),"receipts":receipts,"total_q":total,"gates":gates,"proofs":proofs,"existing":existing,"support":support,"commanders":commanders,"cells":cells}
	if not return_rules.is_empty():
		var certificate:=Returns.compile(runtime,receipts,return_rules,Dynamic.sector_q_limit(root.get("pressure_revision",0)))
		if not certificate.ok:return certificate
		manifest.return_rules=return_rules.duplicate(true)
		manifest.return_certificate=certificate
	if not demo_rules.is_empty():
		manifest.demo_rules=demo_rules.duplicate(true)
		manifest.demo_specs=demo_specs
		manifest.demo_base=demo_base
		manifest.demo_base_signature=Pacing.signature(demo_base)
	if not reprise_receipts.is_empty():manifest.reprise_rules=reprise_receipts
	if normal_ramp:manifest.normal_ramp=ramp_receipt
	manifest.make_read_only()
	return manifest

# Independently reconstructed reference, restricted to the fixed RC7 bank.
static var _reference_cache := preload("res://shared/verification_reference_cache.gd").new()

static func verify(candidate:Dictionary)->bool:
	if not candidate.is_read_only() or not candidate.get("ok",false) or not candidate.get("encounter") is CombatEncounter:return false
	var eligible:bool=load("res://rc/private_scope.gd").cyclic_active() and not candidate.get("lab_seed",true) and candidate.get("base") is Dictionary and candidate.base.get("pressure_revision",0)==20
	var expected:Dictionary={}
	# Approved fixed-bank build certification supplies detached expectations
	# only for the exact active scene/attempt and candidate object. Existing
	# source signatures, receipts, base checks and fallback all remain.
	if eligible and OS.has_feature("starfall_rc7_certified_sources"):
		expected=load("res://rc/certified_source_registry.gd").certified_reference(candidate,"strategy")
	if expected.is_empty() and eligible:expected=_reference_cache.get_reference(candidate)
	if expected.is_empty():
		expected=compile(candidate.base,candidate.seed,candidate.rules,candidate.get("lab_seed",false),candidate.get("return_rules",[]),candidate.get("demo_rules",[]),candidate.has("normal_ramp"))
		if eligible and expected.get("ok",false):
			var snapshot:=expected.duplicate()
			if expected.has("demo_specs"):
				# Every reconstructed spec references the exact verified base;
				# store only its independent scalar facts in the reference cache.
				var specs:Array[Dictionary]=[]
				for spec in expected.demo_specs:
					var plain:Dictionary=spec.duplicate()
					plain.erase("reference")
					specs.append(plain)
				snapshot.demo_specs=specs
			_reference_cache.remember(candidate,snapshot,["base","encounter","demo_base"])
	else:
		if _mode(candidate.base,candidate.seed,candidate.get("lab_seed",false)).is_empty():return false
		if expected.has("demo_specs"):
			# Recreate the same reference comparison after base revalidation.
			var restored:=expected.duplicate()
			var specs:Array[Dictionary]=[]
			for spec in expected.demo_specs:
				var bound:Dictionary=spec.duplicate()
				bound.reference=candidate.base
				specs.append(bound)
			restored.demo_specs=specs
			expected=restored
	if not expected.ok or expected.size()!=candidate.size():return false
	for key in expected:
		if key not in ["base","encounter","demo_base"] and candidate.get(key)!=expected[key]:return false
	if expected.has("demo_base") and (not candidate.get("demo_base") is CombatEncounter or Pacing.signature(candidate.demo_base)!=expected.demo_base_signature):return false
	return Pacing.signature(candidate.encounter)==expected.source_signature
