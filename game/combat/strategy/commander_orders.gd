extends RefCounted
const Policy:=preload("res://combat/strategy/commander_policy.gd")
const Pacing:=preload("res://combat/pressure/hardening_pacing.gd")
const Field:=preload("res://combat/combat_field.gd")
const EPS:=0.00001
var valid:=true
var events:Array[Dictionary]=[]
var _selected:={}
var _active:={}
var _states:={}
var _warned_at:={}
var _wave:StringName
var _start:=0.0
var _owner_serial:=-1
var _owner_cycle:=0
var _tells:Array=[]

func _init(encounter:CombatEncounter,selected:Dictionary)->void:
	for wave in encounter.waves:
		if not selected.has(wave.id):continue
		if not selected[wave.id] is Dictionary:
			valid=false;return
		var admitted:=Policy.admit(encounter,wave,selected[wave.id])
		if admitted.is_empty():
			valid=false;return
		_selected[wave.id]=admitted
	valid=not _selected.is_empty() and _selected.size()==selected.size()

func begin(wave:WaveDefinition,start:float)->void:
	close()
	_wave=wave.id
	_start=start
	_active=_selected.get(wave.id,{})
	for order in _active.get("orders",[]):_states[order.id]=&"queued"

func close()->void:
	_clear_tells()
	_active={}
	_states.clear()
	_warned_at.clear()
	_owner_serial=-1
	_owner_cycle=0

func reset()->void:
	close()
	events.clear()

func _clear_tells()->void:
	for live in _tells:live.commander_tell=false
	_tells.clear()

func _member(live:Array,id:StringName):
	for actor in live:
		if actor.spawn.id==id and actor.health>0 and actor.visibility>=1.0 and not actor.withdrawing() and not actor.returning() and Field.CLASSIC.has_point(actor.position):return actor
	return null

func _fact(order:Dictionary,state:StringName,at:float,source:int,serials:Array=[])->void:
	_states[order.id]=state
	var recorded:=serials.duplicate()
	recorded.make_read_only()
	var event:={"wave":_wave,"id":order.id,"kind":order.kind,"state":state,"time":at,"owner_serial":source,"recipients":recorded}
	if _owner_cycle>0:event["cycle"]=_owner_cycle
	event.make_read_only()
	events.append(event)

func advance(live:Array,time:float)->void:
	if _active.is_empty():return
	_clear_tells()
	var owner=_member(live,_active.owner.id)
	if owner!=null and owner.spawn==_active.owner:
		if _owner_serial>=0 and owner.serial==_owner_serial and owner.cyclic and owner.cycle_index>_owner_cycle:
			# Same living commander, next physical circuit. Preserve old
			# immutable witnesses, and re-use only its exact authored orders.
			_owner_cycle=owner.cycle_index
			_start=owner.started_at-owner.spawn.at_seconds
			_warned_at.clear()
			for order in _active.orders:_states[order.id]=&"queued"
		_owner_serial=owner.serial
	var age:=time-_start
	for order in _active.orders:
		var state:StringName=_states[order.id]
		if state in [&"committed",&"cancelled"]:continue
		if age+EPS<order.warning:continue
		var actors:Array=[]
		var serials:Array=[]
		var missing:bool=owner==null or (owner!=null and owner.spawn!=_active.owner)
		var verify_source:bool=state==&"queued" or age+EPS>=order.commit
		if verify_source and not missing:
			missing=Pacing.signature(_active.wave)!=_active.wave_signature or Pacing.signature(owner.route)!=_active.owner_route_signature or Pacing.signature(owner.definition)!=_active.owner_definition_signature
		for target in order.targets:
			var actor=_member(live,target.id)
			if actor==null or actor.spawn!=target.spawn or actor.route!=target.route or actor.class_plan_selected or actor.support_plan_selected:
				missing=true;break
			if _owner_cycle>0 and absf(actor.started_at-(_start+target.spawn.at_seconds))>1.0/60.0+EPS:
				# Independent circuits need not remain synchronized. Refuse
				# to retime an actor whose actual current beat no longer matches.
				missing=true;break
			if verify_source and (Pacing.signature(actor.route)!=target.route_signature or Pacing.signature(actor.definition)!=target.definition_signature):
				missing=true;break
			if order.kind in [&"sync",&"alternate",&"call"] and (not is_equal_approx(actor.next_attack_at,_start+target.original) or actor.lane_locked or actor.spent):
				missing=true;break
			if order.kind==&"protect":
				for id in target.recipients:
					var recipient=_member(live,id)
					if recipient==null or recipient.spawn!=_active.slots[id]:missing=true
					elif _owner_cycle>0 and absf(recipient.started_at-(_start+recipient.spawn.at_seconds))>1.0/60.0+EPS:missing=true
			actors.append(actor)
			serials.append(actor.serial)
		if missing or age>order.expiry+EPS:
			_fact(order,&"cancelled",time,_owner_serial,serials)
			continue
		if state==&"queued":
			_warned_at[order.id]=time
			_fact(order,&"warning",time,owner.serial,serials)
		if age+EPS<order.commit:
			owner.commander_tell=true
			_tells.append(owner)
			for actor in actors:
				actor.commander_tell=true
				_tells.append(actor)
			continue
		if time-_warned_at[order.id]+EPS<0.25:
			_fact(order,&"cancelled",time,owner.serial,serials)
			continue
		# Commit once, atomically, on actual registered recipients. No stats,
		# damage, extra spawns, or already emitted projectile modifications.
		for i in actors.size():
			var actor=actors[i]
			var target:Dictionary=order.targets[i]
			match order.kind:
				&"sync",&"alternate":
					actor.next_attack_at=_start+target.at
					actor.command_first_at=actor.next_attack_at
					actor.command_resume_at=_start+target.resume
				&"pincer":
					actor.command_route=target.alternative
					actor.command_junction_at=_start+target.junction_at
				&"protect":
					actor.command_protected_ids.assign(target.recipients)
				&"call":
					actor.next_attack_at=_start+target.at
					actor.command_first_at=actor.next_attack_at
		_fact(order,&"committed",time,owner.serial,serials)

func removed(actor,time:float,live:Array)->void:
	if _active.is_empty():return
	var owner=_member(live,_active.owner.id)
	if owner!=null and owner.spawn==_active.owner:_owner_serial=owner.serial
	for order in _active.orders:
		if _states[order.id] not in [&"queued",&"warning"]:continue
		if actor.spawn==_active.owner or order.targets.any(func(t):return t.spawn==actor.spawn or actor.spawn.id in t.get("recipients",[])):
			_clear_tells()
			_fact(order,&"cancelled",time,_owner_serial)
