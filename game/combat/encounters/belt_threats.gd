extends RefCounted

const Tether := preload("res://combat/encounters/tether_sweep.gd")
const EscortRelease := preload("res://combat/encounters/escort_release.gd")
const RunState := preload("res://combat/run_state.gd")
const Spawn := preload("res://combat/encounters/spawn_event.gd")
const Enemy := preload("res://combat/encounters/enemy_definition.gd")
const Intent := preload("res://combat/intent_presentation.gd")
const Field := preload("res://combat/combat_field.gd")

signal resolved(id: StringName, committed: bool, at: float)

var tethers: Array[Dictionary] = []
var releases: Array[Dictionary] = []
var wave_started := 0.0
var scene_spawns := {}


func begin(wave: Resource, at: float) -> void:
	wave_started = at
	tethers.clear()
	releases.clear()
	scene_spawns.clear()
	for spawn in wave.spawns:
		scene_spawns[spawn.id] = spawn
	for event in wave.tethers:
		tethers.append({"event": event, "resolved": false, "committed": false})
	for event in wave.escort_releases:
		releases.append({"event": event, "resolved": false, "committed": false, "origin": Vector2.ZERO})


func repeat_tether(template:Tether,offset:float,serial:int,cycle:int)->void:
	var event:=template.duplicate(false) as Tether
	event.id=StringName("%s__cycle_%d"%[template.id,cycle])
	event.warning_at+=offset
	tethers.append({"event":event,"resolved":false,"committed":false,"cycle":cycle,
		"serial":serial,"template_id":template.id,"warning_seen":-INF,"blocked":false})


func _resolve_repeat_tether(state:Dictionary,age:float,time:float,member:Callable,permit:Callable)->void:
	var event:Tether=state.event
	var owner=member.call(event.owner_id)
	if owner==null or owner.serial!=state.serial or owner.cycle_index!=state.cycle:
		state.resolved=true
		resolved.emit(event.id,false,time)
		return
	if age+RunState.TIME_EPSILON<event.warning_at:return
	var anchor=member.call(event.anchor_id)
	var present:bool=owner.visibility>=1.0 and Field.CLASSIC.has_point(owner.position) and anchor!=null and anchor.visibility>=1.0 and Field.CLASSIC.has_point(anchor.position)
	if present and owner.definition.model_key()==&"grappler":
		present=absf(owner.position.x-event.from_x)<=.01 and absf(anchor.position.x-event.to_x)<=.01
	if not present:state.blocked=true
	if not state.blocked and state.warning_seen==-INF:state.warning_seen=age
	if age+RunState.TIME_EPSILON<event.active_at():return
	var complete_warning:bool=not state.blocked and age-float(state.warning_seen)>=event.warning_seconds-1.0/60.0-RunState.TIME_EPSILON
	var accepted:=complete_warning and present and (not permit.is_valid() or bool(permit.call(event.owner_id,state.template_id,&"tether",wave_started+event.active_at())))
	state.resolved=true
	state.committed=accepted
	resolved.emit(event.id,accepted,wave_started+event.active_at() if accepted else time)


func clear() -> void:
	tethers.clear()
	releases.clear()
	scene_spawns.clear()


func _missing(id: StringName, age: float, member: Callable) -> bool:
	return age + RunState.TIME_EPSILON >= scene_spawns[id].at_seconds and member.call(id) == null


func resolve(time: float, member: Callable, release: Callable, permit:Callable=Callable()) -> void:
	var age := time - wave_started
	for index in range(tethers.size()-1,-1,-1):
		var old:Dictionary=tethers[index]
		if old.get("cycle",0)>0 and old.resolved and (not old.committed or age>old.event.ends_at()+1.0/60.0+RunState.TIME_EPSILON):tethers.remove_at(index)
	for state in tethers:
		if state.resolved:
			continue
		var event: Tether = state.event
		if state.get("cycle",0)>0:
			_resolve_repeat_tether(state,age,time,member,permit)
			continue
		var canceled := _missing(event.owner_id, age, member) or _missing(event.anchor_id, age, member)
		if not canceled and age + RunState.TIME_EPSILON < event.active_at():
			continue
		if not canceled and permit.is_valid():canceled=not bool(permit.call(event.owner_id,event.id,&"tether",wave_started+event.active_at()))
		state.resolved = true
		state.committed = not canceled
		resolved.emit(event.id, state.committed, time if canceled else wave_started + event.active_at())
	for state in releases:
		if state.resolved:
			continue
		var event: EscortRelease = state.event
		var canceled := _missing(event.owner_id, age, member)
		if not canceled and age + RunState.TIME_EPSILON < event.release_at:
			continue
		if not canceled and permit.is_valid():canceled=not bool(permit.call(event.owner_id,event.id,&"carry",wave_started+event.release_at))
		state.resolved = true
		state.committed = not canceled
		if state.committed:
			state.origin = member.call(event.owner_id).position
			state.physical_pod=member.call(event.owner_id).definition.model_id==&"barge"
			release.call(scene_spawns[event.escort_id])
		resolved.emit(event.id, state.committed, time if canceled else wave_started + event.release_at)


func blocks_clear(time: float) -> bool:
	var age := time - wave_started
	for state in tethers:
		if not state.resolved or (state.committed and age + RunState.TIME_EPSILON < state.event.ends_at()):
			return true
	for state in releases:
		if not state.resolved:
			return true
	return false


func contact(from: Vector2, to: Vector2, earlier: float, now: float, radius: float) -> bool:
	for state in tethers:
		if state.committed and state.event.contact(from, to, earlier - wave_started, now - wave_started, radius):
			return true
	return false


func contact_sources(from: Vector2, to: Vector2, earlier: float, now: float, radius: float) -> Array[StringName]:
	var ids: Array[StringName] = []
	for state in tethers:
		if state.committed and state.event.contact(from, to, earlier - wave_started, now - wave_started, radius):
			ids.append(state.event.id)
	return ids


func draw(canvas: CanvasItem, time: float, member: Callable, route_for: Callable, visual: Dictionary) -> void:
	var age := time - wave_started
	for state in tethers:
		var event: Tether = state.event
		if age < event.warning_at or age >= event.ends_at() or (state.resolved and not state.committed) or state.get("blocked",false):
			continue
		event.draw(canvas, age, state.committed, visual)
		if not state.committed:
			for id in [event.owner_id, event.anchor_id]:
				var source = member.call(id)
				if source != null:
					var ink := Color.WHITE if visual.get("High contrast", false) else Color("f6c56e")
					canvas.draw_circle(source.position, source.radius + 6, ink, false, 3)
					var owner=member.call(event.owner_id)
					if owner!=null and owner.definition.model_id==&"grappler":
						var x:float=event.from_x if id==event.owner_id else event.to_x
						canvas.draw_line(source.position,Vector2(x,event.top),Color(ink,.55),2.0,true)
	for state in releases:
		var event: EscortRelease = state.event
		var escort: Spawn = scene_spawns[event.escort_id]
		if age >= escort.at_seconds or (state.resolved and not state.committed):
			continue
		var owner = member.call(event.owner_id)
		if owner == null and not state.committed:
			continue
		var origin: Vector2 = state.origin if state.committed else owner.position
		var entry: Vector2 = route_for.call(escort.route_id).points[0]
		var side := -1.0 if entry.x < origin.x else 1.0
		var socket := origin + Vector2(side * 22, 0)
		var pod := socket
		if state.committed:
			pod = socket.lerp(entry, clampf(inverse_lerp(event.release_at, escort.at_seconds, age), 0.0, 1.0))
		# Physical mounted/ejected pod is always visible, even with jamming.
		var ink := Color.WHITE if visual.get("High contrast", false) else Color("83e1df")
		var physical:bool=state.get("physical_pod",false) or (owner!=null and owner.definition.model_id==&"barge")
		if physical:
			var presentation=load("res://combat/enemy_presentation.gd")
			var texture:Texture2D=presentation.role_hull_by_key("rook")
			if texture!=null:canvas.draw_texture_rect(texture,Rect2(pod-Vector2(12,12),Vector2(24,24)),false)
		else:canvas.draw_colored_polygon(PackedVector2Array([pod + Vector2.UP * 7, pod + Vector2.RIGHT * 7, pod + Vector2.DOWN * 7, pod + Vector2.LEFT * 7]), ink)
		if age >= event.warning_at:
			var tagged: bool = scene_spawns[event.owner_id].jammed_intent
			event.draw(canvas, origin, entry, state.committed, visual, not Intent.hides(Enemy.Behavior.SALVAGE_BARGE, tagged, &"barge_connector"))
