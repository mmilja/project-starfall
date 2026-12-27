extends RefCounted
const Factory:=preload("res://combat/strategy/support_role_plan.gd")
const Registry:=preload("res://combat/strategy/wave_plan_registry.gd")
const Director:=preload("res://combat/wave_director.gd")
const Catalog:=preload("res://combat/encounters/encounter_catalog.gd")
const Seed:=preload("res://combat/core_attempt_seed.gd")
const Plan:=preload("res://combat/strategy/class_action_plan.gd")

var valid:=false
var _source:CombatEncounter
var _route:StringName
var _seed:Dictionary
var _specs:={}
var _active:Registry
var _wave:StringName
var _wave_start:=0.0
var events:Array[Dictionary]=[]

func _init(source:CombatEncounter,route:StringName,seed:Dictionary,selected:Dictionary,admitted_source_signature:="")->void:
	if source==null or not Plan.valid_id(route) or Seed.reproduce(seed).is_empty() or selected.is_empty():return
	# Existing fixture keeps source.id==route. The separately verified
	# grammar carries the exact materialized encounter signature, preserving
	# canonical source ID and actual route-specific action RNG namespace.
	if source.id!=route and (admitted_source_signature.is_empty() or preload("res://combat/pressure/hardening_pacing.gd").signature(source)!=admitted_source_signature):return
	_source=source;_route=route;_seed=seed.duplicate(true);_seed.make_read_only()
	var catalog:=Catalog.new(source)
	if not catalog.errors.is_empty():return
	for wave_id in selected:
		var matches:=source.waves.filter(func(w):return w.id==wave_id)
		if matches.size()!=1 or not selected[wave_id] is Array or selected[wave_id].is_empty():return
		var wave:WaveDefinition=matches[0]
		var by_id:={}
		for id in selected[wave_id]:
			var actors:=wave.spawns.filter(func(s):return s.id==id)
			if actors.size()!=1 or by_id.has(id) or wave.ambushes.any(func(a):return a.spawn_id==id):return
			var actor:SpawnEvent=actors[0]
			var spec:=Factory.compile(wave,actor,catalog.enemies[actor.enemy_id],catalog.routes[actor.route_id])
			if spec.is_empty():return
			by_id[id]=spec
		_specs[wave.id]=by_id
	valid=true

func begin(wave:WaveDefinition,time:float)->void:
	close()
	_wave=wave.id;_wave_start=time
	_active=Registry.new(_route,wave,_seed)

func attach(actor:Director.LiveEnemy)->void:
	var spec:Dictionary=_specs.get(_wave,{}).get(actor.spawn.id,{})
	if spec.is_empty():return
	actor.support_plan_selected=true
	actor.support_plan=_active.restart(spec.plan,actor) if actor.cycle_index>0 else _active.attach(spec.plan,actor)
	if actor.support_plan==null:return
	actor.support_plan.phase_entered.connect(func(e):events.append(e))
	actor.support_plan.committed.connect(func(e):events.append(e))
	actor.support_plan.canceled.connect(func(e):events.append(e))

func _advance_to(actor:Director.LiveEnemy,time:float)->void:
	var instance=actor.support_plan
	if instance==null or instance.is_finished():return
	var tick:=roundi((time-actor.started_at)*60.0)
	if instance._tick==-1 and tick==1:instance.tick(0,actor)
	if tick>instance._tick:instance.tick(tick,actor)

func _event_time(actor:Director.LiveEnemy,event:Dictionary)->float:
	# The original absolute wave schedule is untouched. Repeated local
	# effects share the same source-relative beat, now from re-entry.
	return _wave_start+event.at if actor.cycle_index==0 else actor.started_at+event.at-actor.spawn.at_seconds

func repeatable(actor:Director.LiveEnemy)->bool:
	var spec:Dictionary=_specs.get(_wave,{}).get(actor.spawn.id,{})
	return not spec.is_empty() and spec.events.all(func(e):return e.effect in [&"protect",&"repair",&"mine",&"guard",&"rail",&"curve",&"tether"])

func _has_scheduled(actor:Director.LiveEnemy,id:StringName,effect:StringName,time:float)->bool:
	for e in _specs.get(_wave,{}).get(actor.spawn.id,{}).get("events",[]):
		if e.id==id and e.effect==effect and absf(time-_event_time(actor,e))<=1.0/60.0+0.00001:return true
	return false

# Unselected/unscheduled existing effects are unchanged base behavior.
# Selected finite plan slot must have a matching open commit phase.
func permits(actor:Director.LiveEnemy,id:StringName,effect:StringName,time:float)->bool:
	if actor==null or not actor.support_plan_selected:return true
	if actor.returning():return false
	if not _has_scheduled(actor,id,effect,time):
		var matched:=false
		var last:=-INF
		for e in _specs.get(_wave,{}).get(actor.spawn.id,{}).get("events",[]):
			if e.id==id and e.effect==effect:matched=true
			last=maxf(last,_event_time(actor,e))
		# Held historical formations retain their own ordinary fallback
		# only AFTER the independently finite round admitted in S05.
		if not matched:return true
		return effect in [&"signal",&"formation"] and time>last+1.0/60.0+0.00001
	_advance_to(actor,time)
	return actor.support_plan!=null and actor.support_plan.permits_existing_support(id,effect)

func commit(actor:Director.LiveEnemy,id:StringName,effect:StringName,time:float,recipients:Array,fact:Dictionary)->void:
	if actor==null or not actor.support_plan_selected or not _has_scheduled(actor,id,effect,time):return
	_advance_to(actor,time)
	if actor.support_plan!=null:
		if not actor.support_plan.confirm_existing_support(id,effect,actor,time,recipients,fact):
			actor.support_plan.interrupt(&"source_fact_mismatch")

func skip(actor:Director.LiveEnemy,id:StringName,effect:StringName,time:float,reason:StringName)->void:
	if actor==null or not actor.support_plan_selected or not _has_scheduled(actor,id,effect,time):return
	_advance_to(actor,time)
	if actor.support_plan!=null:actor.support_plan.skip_existing_support(id,effect,reason)

func advance_actor(actor:Director.LiveEnemy,time:float,director:Director)->void:
	var instance=actor.support_plan
	if instance==null or instance.is_finished() or actor.returning():return
	# Existing continuous support/plate state is already evaluated by the
	# original director. Observe the actual active state at its plan window.
	if instance.phase()==&"commit" and instance._remaining==0 and not instance._committed:
		var a:Dictionary=instance.current_action()
		if a.effect in [&"protect",&"signal",&"formation"]:
			# Legitimate missing/dead group or protected member means no
			# fabricated effect, but other later slots retain base fallback.
			var eligible:=false
			for member in director.live_enemies:
				if member.spawn.id in a.recipients and member.health>0 and not member.withdrawing():eligible=true
			if not eligible:instance.skip_existing_support(a.id,a.effect,&"recipient_absent")
	_advance_to(actor,time)
	if instance.is_finished() or instance.phase()!=&"commit" or instance._committed or instance._skipped:return
	var action:Dictionary=instance.current_action()
	if action.effect==&"protect":
		var protected:Array[StringName]=[]
		for member in director.live_enemies:
			if member.spawn.id in action.recipients and director.protecting_relay(member)==actor:
				protected.append(member.spawn.id)
		if not protected.is_empty():
			instance.confirm_existing_support(action.id,action.effect,actor,time,protected,{"protection_seconds":actor.spawn.protection_seconds})
	elif action.effect==&"guard" and actor.plate_normal.is_zero_approx():
		instance.confirm_existing_support(action.id,action.effect,actor,time,[],{"opening":actor.opening_index,"normal":actor.plate_normal})

func close()->void:
	if _active!=null:_active.close()
	_active=null
