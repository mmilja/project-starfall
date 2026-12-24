extends RefCounted
## Source-authored, wave-local candidate only. S08 prices the admitted branches.
const Enemy := preload("res://combat/encounters/enemy_definition.gd")
const Catalog := preload("res://combat/encounters/encounter_catalog.gd")
const Pacing := preload("res://combat/pressure/hardening_pacing.gd")
const Dynamic := preload("res://combat/pressure/rc2_dynamic_library.gd")
const Field := preload("res://combat/combat_field.gd")
const KINDS := [&"sync", &"alternate", &"pincer", &"protect", &"call"]
const LEAD := 0.6
const INTERVAL := 2.4

static func admit(encounter: CombatEncounter, wave: WaveDefinition, raw: Dictionary) -> Dictionary:
	if raw.size()!=3 or not raw.has_all(["owner","members","orders"]):return {}
	if not raw.owner is StringName or not raw.members is Array or not raw.orders is Array or raw.orders.is_empty():return {}
	var catalog:=Catalog.new(encounter)
	if not catalog.errors.is_empty():return {}
	var slots:={}
	for spawn in wave.spawns:slots[spawn.id]=spawn
	var owner:SpawnEvent=slots.get(raw.owner)
	if owner==null:return {}
	var source:EnemyDefinition=catalog.enemies[owner.enemy_id]
	if not (catalog.routes[owner.route_id] as FlightRoute).exits_on_completion:return {}
	if source.behavior!=Enemy.Behavior.TARGET or (source.id!=&"signal" and not wave.groups.any(func(g):return g.coordinator==owner.id)):return {}
	var members:={}
	for id in raw.members:
		if not id is StringName or id==owner.id or not slots.has(id) or members.has(id):return {}
		members[id]=true
	if members.is_empty():return {}
	var clear:WaveClear=catalog.clears.get(wave.clear_id)
	if clear==null:return {}
	var admitted:Array[Dictionary]=[]
	var used:={}
	var ids:={}
	var spans:Array[Vector2]=[]
	for order in raw.orders:
		if not order is Dictionary or order.size()!=6 or not order.has_all(["id","kind","warning","commit","expiry","targets"]):return {}
		if not order.id is StringName or order.id.is_empty() or ids.has(order.id) or order.kind not in KINDS or not order.targets is Array:return {}
		ids[order.id]=true
		if not _number(order.warning) or not _number(order.commit) or not _number(order.expiry):return {}
		if order.warning<0.0 or order.commit-order.warning<0.25 or order.expiry<=order.commit:return {}
		if not _visible_slot(owner,catalog,wave,order.warning,order.commit):return {}
		for span in spans:
			if order.warning<span.y and order.expiry>span.x:return {}
		spans.append(Vector2(order.warning,order.expiry))
		if order.targets.size()!=(2 if order.kind in [&"sync",&"alternate"] else 1):return {}
		var targets:Array[Dictionary]=[]
		for t in order.targets:
			if not t is Dictionary or not t.has("id") or not members.has(t.id) or used.has(t.id):return {}
			var spawn:SpawnEvent=slots[t.id]
			var def:EnemyDefinition=catalog.enemies[spawn.enemy_id]
			var route:FlightRoute=catalog.routes[spawn.route_id]
			if not _visible_slot(spawn,catalog,wave,order.warning,order.commit):return {}
			var original:=spawn.at_seconds+spawn.attack_at_seconds
			var target:={"id":spawn.id,"spawn":spawn,"route":route,"original":original,"route_signature":Pacing.signature(route),"definition_signature":Pacing.signature(def)}
			match order.kind:
				&"sync",&"alternate":
					if t.size()!=2 or not t.has("at") or not _number(t.at) or def.behavior!=Enemy.Behavior.ROOK or spawn.rook_cadence_multiplier!=1:return {}
					if order.commit>original-LEAD or t.at<order.commit+LEAD or t.at>=original+INTERVAL*spawn.firing_interval_scale-LEAD or t.at>order.expiry:return {}
					if not _visible_slot(spawn,catalog,wave,t.at-LEAD,t.at):return {}
					target.at=float(t.at)
					target.resume=maxf(original+INTERVAL*spawn.firing_interval_scale/2.0,float(t.at)+INTERVAL*spawn.firing_interval_scale/2.0) if spawn.firing_rate_multiplier==2 else original+INTERVAL*spawn.firing_interval_scale
				&"pincer":
					if t.size()!=3 or not t.has_all(["junction","points"]) or not t.junction is int or not t.points is PackedVector2Array:return {}
					if def.behavior!=Enemy.Behavior.NEEDLE or not route.exits_on_completion or t.junction<1 or t.junction>=route.points.size()-2 or t.points.size()!=route.points.size():return {}
					var age:=route.travel_seconds*float(t.junction)/float(route.points.size()-1)
					if spawn.at_seconds+age<=order.commit or spawn.at_seconds+age>order.expiry:return {}
					for i in t.points.size():
						if not t.points[i].is_finite() or (i<=t.junction and t.points[i]!=route.points[i]):return {}
						if i>t.junction and i<t.points.size()-1 and not Field.CLASSIC.has_point(t.points[i]):return {}
						if i>0 and t.points[i].distance_to(t.points[i-1])>1.15*route.points[i].distance_to(route.points[i-1]):return {}
					if t.points[-1]!=route.points[-1] or t.points==route.points:return {}
					if wave.spawns.filter(func(a):return a.route_id==spawn.route_id).size()!=1:return {}
					var alt:FlightRoute=route.duplicate()
					alt.points=t.points.duplicate()
					# Verify actual existing dynamic envelope after substituting only this finite route.
					var copy:=encounter.duplicate(false) as CombatEncounter
					var candidate:=wave.duplicate(false) as WaveDefinition
					candidate.spawns=wave.spawns.duplicate()
					candidate.spawns.erase(owner)
					copy.waves=[candidate]
					copy.requires_terminal=false
					copy.routes=encounter.routes.duplicate()
					copy.routes[copy.routes.find(route)]=alt
					var changed:=Catalog.new(copy)
					if not changed.errors.is_empty() or not Dynamic.legality(candidate,changed).get("ok",false):return {}
					target.alternative=alt
					target.junction_at=spawn.at_seconds+age
				&"protect":
					if t.size()!=2 or not t.has("recipients") or not t.recipients is Array or def.behavior!=Enemy.Behavior.RELAY:return {}
					var begin:=spawn.at_seconds+spawn.protection_starts_at_seconds
					if spawn.protection_seconds<=0 or order.commit>begin-0.25 or begin>order.expiry or t.recipients.size()!=spawn.protected_spawn_ids.size():return {}
					for id in spawn.protected_spawn_ids:
						var old:SpawnEvent=slots.get(id)
						if old==null:return {}
						if (not old.reward_id.is_empty() or id in clear.required_carriers) and id not in t.recipients:return {}
					var next:Array[StringName]=[]
					for id in t.recipients:
						if not members.has(id) or id==spawn.id or id in next or not _visible_slot(slots[id],catalog,wave,order.warning,order.commit):return {}
						next.append(id)
					target.recipients=next
				&"call":
					if t.size()!=2 or not t.has("at") or not _number(t.at) or def.behavior!=Enemy.Behavior.REINFORCEMENT_COURIER or spawn.reinforcement_ids.is_empty():return {}
					if order.commit>original-LEAD or t.at<order.commit+LEAD or t.at>order.expiry or not _visible_slot(spawn,catalog,wave,t.at-LEAD,t.at):return {}
					for id in spawn.reinforcement_ids:
						if not slots.has(id) or slots[id].at_seconds<=t.at:return {}
					target.at=float(t.at)
			used[t.id]=true
			targets.append(target)
		if order.kind==&"sync" and not is_equal_approx(targets[0].at,targets[1].at):return {}
		if order.kind==&"alternate":
			if targets[1].at-targets[0].at<0.3:return {}
			var a:Vector2=targets[0].route.position_at(targets[0].at-targets[0].spawn.at_seconds)
			var b:Vector2=targets[1].route.position_at(targets[1].at-targets[1].spawn.at_seconds)
			if (a.x-Field.CLASSIC.get_center().x)*(b.x-Field.CLASSIC.get_center().x)>=0:return {}
		admitted.append({"id":order.id,"kind":order.kind,"warning":float(order.warning),"commit":float(order.commit),"expiry":float(order.expiry),"targets":targets})
	return {"owner":owner,"owner_route_signature":Pacing.signature(catalog.routes[owner.route_id]),"owner_definition_signature":Pacing.signature(source),"wave":wave,"wave_signature":Pacing.signature(wave),"slots":slots,"members":members,"orders":admitted}

static func _number(x:Variant)->bool:
	return (x is float or x is int) and is_finite(float(x))

static func _visible_slot(spawn:SpawnEvent,catalog:Catalog,wave:WaveDefinition,a:float,b:float)->bool:
	if spawn.jammed_intent or wave.ambushes.any(func(e):return e.spawn_id==spawn.id) or a<spawn.at_seconds:return false
	var route:FlightRoute=catalog.routes[spawn.route_id]
	if route.exits_on_completion and b>=spawn.at_seconds+route.travel_seconds:return false
	for i in range(floori(a*60),ceili(b*60)+1):
		if not Field.CLASSIC.has_point(route.position_at(float(i)/60-spawn.at_seconds)):return false
	return true
