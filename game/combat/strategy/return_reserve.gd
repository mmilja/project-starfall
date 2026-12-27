extends RefCounted
## S09a candidate-only finite escape/re-entry ledger. Actual later actors
## already exist in the source and are charged at the maximum legal branch.
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Dynamic:=preload("res://combat/pressure/rc2_dynamic_library.gd")
const Compiler:=preload("res://combat/strategy/strategy_packet_compiler.gd")
const Pacing:=preload("res://combat/pressure/hardening_pacing.gd")
const Field:=preload("res://combat/combat_field.gd")
const RangeTool:=preload("res://combat/weapon_range.gd")
const VERSION:=1
const MAX_PER_TRANCHE:=2

var valid:=false
var _rules:Array[Dictionary]=[]
var _states:={}
var _source_serials:={}
var _registered_serials:={}
var _seen_sources:={}
var _expected_sources:={}
var _expected_targets:={}
var _expected_signatures:={}
var _return_serials:={}
var events:Array[Dictionary]=[]
var _wave:StringName
var _certificate_signature:=""

static func _bad(reason:String)->Dictionary:return {"ok":false,"reason":reason}

static func _member(wave:WaveDefinition,id:StringName)->SpawnEvent:
	for s in wave.spawns:
		if s.id==id:return s
	return null

static func _conditional(wave:WaveDefinition,id:StringName)->bool:
	return wave.spawns.any(func(a):return id in a.reinforcement_ids) or wave.escort_releases.any(func(e):return e.escort_id==id or e.owner_id==id)

static func _source_eligible(wave:WaveDefinition,spawn:SpawnEvent,catalog:Catalog)->bool:
	if spawn==null or not spawn.reward_id.is_empty() or spawn.jammed_intent or not spawn.controlled_attack_id.is_empty() or _conditional(wave,spawn.id) or wave.ambushes.any(func(a):return a.spawn_id==spawn.id):return false
	var clear:WaveClear=catalog.clears[wave.clear_id]
	if spawn.id in clear.required_carriers:return false
	var route:FlightRoute=catalog.routes[spawn.route_id]
	if not Array(route.points).any(func(p):return Field.CLASSIC.has_point(p)):return false
	var exits:=route.exits_on_completion and not Field.CLASSIC.has_point(route.points[-1])
	var withdraws:=wave.groups.any(func(g):return spawn.id in g.withdraw_on_coordinator_loss)
	# Reward-bearing/required units never disappear into the return ledger.
	return exits or withdraws

static func _target_eligible(wave:WaveDefinition,spawn:SpawnEvent,catalog:Catalog)->bool:
	if spawn==null or not spawn.reward_id.is_empty() or spawn.jammed_intent or not spawn.controlled_attack_id.is_empty() or not spawn.reinforcement_ids.is_empty() or _conditional(wave,spawn.id) or not spawn.jammer_source_id.is_empty() or wave.ambushes.any(func(a):return a.spawn_id==spawn.id):return false
	var clear:WaveClear=catalog.clears[wave.clear_id]
	if spawn.id in clear.required_carriers:return false
	var route:FlightRoute=catalog.routes[spawn.route_id]
	return route.exits_on_completion and not Field.CLASSIC.has_point(route.points[0]) and not Field.CLASSIC.has_point(route.points[-1])

# A complete conditional group comes and goes as one finite branch. A
# partially conditional formation/relay or hazard link is not admissible.
static func _whole_links(wave:WaveDefinition,ids:Array)->bool:
	for group in wave.groups:
		var members:Array=[group.coordinator];members.append_array(group.escorts)
		var count:=0
		for id in members:
			if id in ids:count+=1
		if count>0 and count!=members.size():return false
	for spawn in wave.spawns:
		var selected:bool=spawn.id in ids
		for target in spawn.protected_spawn_ids:
			if selected!=(target in ids):return false
		if not spawn.escort_id.is_empty() and selected!=(spawn.escort_id in ids):return false
	for curve in wave.curves:
		if curve.emitter in ids:return false
	for tether in wave.tethers:
		if tether.owner_id in ids or tether.anchor_id in ids:return false
	return true

static func filtered_wave(wave:WaveDefinition,removed:Array)->WaveDefinition:
	if removed.is_empty():return wave
	var copy:=wave.duplicate(false) as WaveDefinition
	var spawns:Array[SpawnEvent]=[]
	for s in wave.spawns:
		if s.id not in removed:spawns.append(s)
	copy.spawns=spawns
	var groups:Array[WaveDefinition.Group]=[]
	for g in wave.groups:
		if g.coordinator not in removed:groups.append(g)
	copy.groups=groups
	return copy

static func _branch(source:CombatEncounter,wave:WaveDefinition,removed:Array)->Dictionary:
	# The certified packet owns complete actual source geometry and its
	# emitted tails. Deleted slots only represent unused pre-paid reserve.
	var c:=source.duplicate(false) as CombatEncounter
	var w:=filtered_wave(wave,removed)
	c.waves=[w];c.requires_terminal=false
	var catalog:=Catalog.new(c)
	if not catalog.errors.is_empty():return _bad("Invalid reserved branch catalog")
	var proof:=Dynamic.legality(w,catalog,{"tail_margin":RangeTool.PICKUP_RADIUS})
	if not proof.ok:return _bad("Unsafe returned/absent branch: "+String(proof.reason))
	var price:=Compiler._price(w,catalog,proof.geometry,{},0,{})
	if not price.ok:return price
	return {"ok":true,"q":price.total,"duration":proof.geometry.duration,"geometry":Pacing.signature(proof.geometry)}

static func compile(source:CombatEncounter,receipts:Array,rules:Array,budget_limit:=4096)->Dictionary:
	if budget_limit not in [4096,Dynamic.COUNT_SECTOR_LIMIT,Dynamic.BUDGET_SECTOR_LIMIT,Dynamic.UNCAPPED_SECTOR_LIMIT]:return _bad("Unknown sector count budget")
	if source==null or rules.is_empty() or rules.size()>8 or receipts.size()!=source.waves.size():return _bad("Invalid finite return source or rules")
	var catalog:=Catalog.new(source)
	if not catalog.errors.is_empty():return _bad("Invalid encounter")
	var indices:={}
	var tranches:={}
	var tranche:=0;var total:=0
	var receipt_ids:={}
	for i in receipts.size():
		var w:WaveDefinition=source.waves[i]
		var row:Variant=receipts[i]
		if not row is Dictionary or row.get("kind") not in ["packet","gate","terminal"] or row.get("wave")!=w.id or row.get("start_q")!=total or not row.get("debit_q") is int or row.debit_q<0 or row.get("end_q")!=total+row.debit_q:return _bad("Invalid actual receipt chain")
		if String(row.get("id","")).is_empty() or receipt_ids.has(row.id) or String(row.get("variant","")).is_empty():return _bad("Invalid receipt identity")
		receipt_ids[row.id]=true
		if row.kind=="gate":tranche+=1
		indices[w.id]=i;tranches[w.id]=tranche
		total=row.end_q
	if total<1 or (budget_limit!=Dynamic.UNCAPPED_SECTOR_LIMIT and total>budget_limit):return _bad("Invalid bounded sector debit")
	var source_keys:={};var target_keys:={};var tranche_count:={};var by_target:={}
	var normalized:Array[Dictionary]=[]
	for rule in rules:
		if not rule is Dictionary or rule.size()!=4 or not rule.has_all(["from_wave","actor","to_wave","return_ids"]):return _bad("Malformed return rule")
		if not rule.from_wave is StringName or not rule.actor is StringName or not rule.to_wave is StringName or not rule.return_ids is Array or rule.return_ids.is_empty() or rule.return_ids.size()>3:return _bad("Invalid return identities")
		if not indices.has(rule.from_wave) or not indices.has(rule.to_wave) or indices[rule.from_wave]>=indices[rule.to_wave] or tranches[rule.from_wave]!=tranches[rule.to_wave]:return _bad("No later same-tranche slot")
		var si:int=indices[rule.from_wave];var ti:int=indices[rule.to_wave]
		if receipts[si].kind!="packet" or receipts[ti].kind!="packet" or source.waves[ti].terminal_encounter!=null:return _bad("No conditional gate/terminal")
		var sw:WaveDefinition=source.waves[si];var tw:WaveDefinition=source.waves[ti]
		var source_key:=StringName(String(sw.id)+"/"+String(rule.actor))
		if source_keys.has(source_key):return _bad("Duplicate original return")
		source_keys[source_key]=true
		var actor:=_member(sw,rule.actor)
		if not _source_eligible(sw,actor,catalog):return _bad("Unreturnable original actor")
		var role:int=catalog.enemies[actor.enemy_id].behavior
		var targets:Array[StringName]=[]
		var same_role:=false
		for id in rule.return_ids:
			if not id is StringName or id in targets:return _bad("Duplicate or unknown return slot")
			var key:=StringName(String(tw.id)+"/"+String(id))
			if target_keys.has(key):return _bad("Return slot reserved twice")
			var t:=_member(tw,id)
			if not _target_eligible(tw,t,catalog):return _bad("Ineligible return source")
			if catalog.enemies[t.enemy_id].behavior==role:same_role=true
			target_keys[key]=true;targets.append(id)
		if not same_role or not _whole_links(tw,targets):return _bad("Return formation does not preserve source role/link ownership")
		var tr:int=tranches[sw.id]
		tranche_count[tr]=tranche_count.get(tr,0)+1
		if tranche_count[tr]>(1 if tr==0 else MAX_PER_TRANCHE):return _bad("Tranche return cap exceeded")
		var r:={"key":source_key,"from_wave":sw.id,"actor":actor.id,"to_wave":tw.id,"return_ids":targets}
		normalized.append(r)
		if not by_target.has(tw.id):by_target[tw.id]=[]
		by_target[tw.id].append(r)
	for key in source_keys:
		if target_keys.has(key):return _bad("Recursive return source")
	var bounds:={}
	for wave_id in by_target:
		var ti:int=indices[wave_id]
		var w:WaveDefinition=source.waves[ti]
		var entries:Array=by_target[wave_id]
		var count:=1<<entries.size()
		var maximum:=0;var rows:Array[Dictionary]=[]
		for mask in count:
			var removed:Array[StringName]=[]
			for i in entries.size():
				if (mask&(1<<i))==0:removed.append_array(entries[i].return_ids)
			var branch:=_branch(source,w,removed)
			if not branch.ok:return branch
			maximum=maxi(maximum,branch.q)
			rows.append({"mask":mask,"q":branch.q,"duration":branch.duration,"geometry":branch.geometry})
		if maximum<=rows[0].q:return _bad("No actual additional pressure in returned branch")
		if receipts[ti].debit_q<maximum:return _bad("Unpaid maximum escape reserve at "+String(wave_id))
		bounds[wave_id]={"maximum":maximum,"paid":receipts[ti].debit_q,"branches":rows}
	var result:={"ok":true,"version":VERSION,"source_signature":Pacing.signature(source),"receipt_signature":Pacing.signature(receipts),"rules":normalized,"bounds":bounds}
	if budget_limit!=4096:result.budget_limit=budget_limit
	return result

## Existing adaptive recovery tokens must not point at a slot that can
## vanish on a no-return branch. Later route recipes can explicitly migrate
## an original token to an always-present real actor before admission.
static func recovery_compatible(source:CombatEncounter,certificate:Dictionary,rows:Array)->bool:
	for row in rows:
		if not row is Array or row.size()<3 or not row[1] is int or row[1]<0 or row[1]>=source.waves.size():return false
		var wave:=source.waves[row[1]].id
		for rule in certificate.get("rules",[]):
			if rule.to_wave==wave and row[2] in rule.return_ids:return false
	return true

func _init(source:CombatEncounter,receipts:Array,certificate:Dictionary)->void:
	var raw:Array=[]
	for rule in certificate.get("rules",[]):
		raw.append({"from_wave":rule.from_wave,"actor":rule.actor,"to_wave":rule.to_wave,"return_ids":rule.return_ids})
	var expected:=compile(source,receipts,raw,certificate.get("budget_limit",4096))
	if not expected.ok or expected!=certificate:return
	_certificate_signature=Pacing.signature(expected)
	_rules.assign(expected.rules)
	var catalog:=Catalog.new(source)
	for w in source.waves:
		for rule in _rules:
			if w.id==rule.from_wave:
				var actor:=_member(w,rule.actor)
				_expected_sources[rule.key]=actor
				_expected_signatures[rule.key]=_slot_signature(actor,catalog.enemies[actor.enemy_id],catalog.routes[actor.route_id])
			if w.id==rule.to_wave:
				for id in rule.return_ids:
					var actor:=_member(w,id)
					var key:=StringName(String(w.id)+"/"+String(id))
					_expected_targets[key]=actor
					_expected_signatures[key]=_slot_signature(actor,catalog.enemies[actor.enemy_id],catalog.routes[actor.route_id])
	valid=true
	reset()

func reset()->void:
	_states.clear();_source_serials.clear();_registered_serials.clear();_seen_sources.clear();_return_serials.clear();events.clear();_wave=&""
	for rule in _rules:_states[rule.key]=&"pending"

func _record(rule:Dictionary,state:StringName,at:float,source_serial:int,return_serial:=-1)->void:
	var fact:={"key":rule.key,"wave":_wave,"state":state,"time":at,"source_serial":source_serial,"return_serial":return_serial}
	fact.make_read_only();events.append(fact)

func _key(id:StringName)->StringName:return StringName(String(_wave)+"/"+String(id))

func observe(actor)->void:
	var key:=_key(actor.spawn.id)
	if _states.get(key)==&"pending" and _registered_serials.get(key,-1)==actor.serial and _expected_sources.get(key)==actor.spawn and actor.visibility>=1.0 and actor.health>0 and not actor.withdrawing() and Field.CLASSIC.has_point(actor.position):
		_seen_sources[key]=actor.serial

func track_exit(actor,at:float,retreated:bool)->void:
	# A repeated independent flight is never a reserve escape. The real
	# formation-only retirement path can still settle the original rule.
	if actor.cyclic:return
	if actor.health<=0 or actor.required or (not retreated and actor.withdrawing()) or Field.CLASSIC.has_point(actor.position):return
	var key:=_key(actor.spawn.id)
	if _states.get(key)!=&"pending" or _expected_sources.get(key)!=actor.spawn or _registered_serials.get(key,-1)!=actor.serial or _seen_sources.get(key,-1)!=actor.serial:return
	for rule in _rules:
		if rule.key!=key:continue
		_states[key]=&"escaped";_source_serials[key]=actor.serial
		_record(rule,&"retreated" if retreated else &"escaped",at,actor.serial)
		break

func track_kill(actor,at:float)->void:
	var key:=_key(actor.spawn.id)
	if _states.get(key)!=&"pending" or _expected_sources.get(key)!=actor.spawn or _registered_serials.get(key,-1)!=actor.serial:return
	for rule in _rules:
		if rule.key==key:
			_states[key]=&"killed";_record(rule,&"killed",at,actor.serial);break

func waiting_retreat(live:Array)->bool:
	for actor in live:
		if actor.withdrawing() and _states.get(_key(actor.spawn.id))==&"pending":return true
	return false

func begin(wave:WaveDefinition,at:float)->WaveDefinition:
	_wave=wave.id
	var removed:Array[StringName]=[]
	for rule in _rules:
		if rule.to_wave!=wave.id:continue
		if _states.get(rule.key)==&"escaped":
			_states[rule.key]=&"admitted"
			for id in rule.return_ids:_return_serials[_key(id)]=rule.key
			_record(rule,&"admitted",at,_source_serials[rule.key])
		else:
			_states[rule.key]=&"unused";removed.append_array(rule.return_ids)
			_record(rule,&"unused",at,-1)
	return filtered_wave(wave,removed)

static func _slot_signature(spawn,definition,route)->String:return Pacing.signature([spawn,definition,route])

func attach(actor,at:float)->bool:
	var key:=_key(actor.spawn.id)
	if _expected_signatures.has(key) and _expected_signatures[key]!=_slot_signature(actor.spawn,actor.definition,actor.route):return false
	if _states.get(key)==&"pending" and _expected_sources.get(key)==actor.spawn and not _registered_serials.has(key):_registered_serials[key]=actor.serial
	if not _return_serials.has(key):return true
	if _expected_targets.get(key)!=actor.spawn:return false
	var source:StringName=_return_serials[key]
	_return_serials.erase(key)
	actor.return_source_serial=_source_serials[source]
	for rule in _rules:
		if rule.key==source:
			_record(rule,&"returned",at,actor.return_source_serial,actor.serial)
			break
	return true


# Terminal authority must see every reserved branch resolve on the actual
# installed ledger, including actual spawn of all admitted return slots.
func completed(certificate:Dictionary)->bool:
	if not valid or Pacing.signature(certificate)!=_certificate_signature or not _return_serials.is_empty():return false
	for rule in _rules:
		if _states.get(rule.key) not in [&"unused",&"admitted"]:return false
	return true
