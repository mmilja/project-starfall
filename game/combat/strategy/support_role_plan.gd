extends RefCounted
## Existing authored support/control source schedules. No new effect, reserve
## or recipient is generated here. Later S07 can coordinate only admitted slots.
const Plan:=preload("res://combat/strategy/class_action_plan.gd")
const Enemy:=preload("res://combat/encounters/enemy_definition.gd")
const Director:=preload("res://combat/wave_director.gd")
const Gravity:=preload("res://combat/encounters/gravity_curve.gd")
const Sortie:=preload("res://combat/sortie.gd")
const RangeTool:=preload("res://combat/weapon_range.gd")
const Field:=preload("res://combat/combat_field.gd")

static func event(id:StringName,effect:StringName,at:float,lead:float,recipients:Array=[],tail:float=0.0)->Dictionary:
	return {"id":id,"effect":effect,"at":at,"lead":lead,"recipients":recipients,"tail":tail}

static func compile(wave:WaveDefinition,spawn:SpawnEvent,enemy:EnemyDefinition,route:FlightRoute)->Dictionary:
	var actions:Array[Dictionary]=[]
	var events:Array[Dictionary]=[]
	var role:=enemy.behavior
	var linked_tail:float=(Field.CLASSIC.size.y+RangeTool.PICKUP_RADIUS*2.0)/Sortie.BOLT_SPEED+1.0/60.0
	match role:
		Enemy.Behavior.RELAY:
			if spawn.protection_seconds>0:events.append(event(&"protect",&"protect",spawn.at_seconds+spawn.protection_starts_at_seconds,.25,spawn.protected_spawn_ids,spawn.protection_seconds))
		Enemy.Behavior.MENDER:
			events.append(event(&"repair",&"repair",spawn.at_seconds+spawn.attack_at_seconds,Director.SPECIAL_WARNING,[spawn.escort_id]))
		Enemy.Behavior.MINE_LAYER:
			events.append(event(&"mine",&"mine",spawn.at_seconds+spawn.attack_at_seconds,Director.SPECIAL_WARNING,[],spawn.mine_fuse+spawn.mine_duration))
			if spawn.firing_rate_multiplier==2:events.append(event(&"mine_2",&"mine",spawn.at_seconds+spawn.second_mine_clock(),Director.SPECIAL_WARNING,[],spawn.mine_fuse+spawn.mine_duration))
		Enemy.Behavior.RAIL_TENDER:
			for rail in wave.rails:
				if rail.owned_by(spawn.controlled_attack_id):events.append(event(rail.attack_id,&"rail",rail.warning_at,rail.warning_at-spawn.at_seconds-spawn.attack_at_seconds if rail.cadence_parent_id.is_empty() else rail.cadence_charge_seconds,[],rail.ends_at()-rail.warning_at))
		Enemy.Behavior.DRIFT_PYLON,Enemy.Behavior.TARGET:
			for curve in wave.curves:
				if role==Enemy.Behavior.DRIFT_PYLON and curve.owned_by(spawn.controlled_attack_id):
					events.append(event(curve.attack_id,&"curve",curve.warning_at+curve.lead,curve.lead,[spawn.escort_id],Gravity.DURATION))
				elif curve.emitter==spawn.id and curve.physical_origin:
					events.append(event(StringName("curve_%d"%wave.curves.find(curve)),&"curve",curve.warning_at+curve.lead,curve.lead,[],Gravity.DURATION))
			if role==Enemy.Behavior.TARGET:
				for group in wave.groups:
					if group.coordinator!=spawn.id and spawn.id not in group.escorts:continue
					var due:=group.first_cue
					# One complete existing ordered round for held fixtures.
					# Later source-admitted finite formations can declare more
					# rounds; the unchanged base source is fallback outside this.
					for i in group.escorts.size():
						var recipient:StringName=group.escorts[i]
						due+=group.lead
						if group.coordinator==spawn.id:
							events.append(event(StringName("group_%s_%d"%[group.coordinator,i]),&"signal",due,group.lead,[recipient],linked_tail))
						elif recipient==spawn.id:
							events.append(event(StringName("group_%s_%d"%[group.coordinator,i]),&"formation",due,group.lead,[group.coordinator],linked_tail))
		Enemy.Behavior.SCREEN_GUARD:
			var cycle:=spawn.plate_hold_seconds+spawn.plate_recovery_seconds
			var at:=fposmod(spawn.plate_hold_seconds-spawn.plate_phase_seconds,cycle)
			if at>0.0:events.append(event(&"guard_open",&"guard",spawn.at_seconds+at,minf(.25,at/2.0),[],spawn.plate_recovery_seconds))
		Enemy.Behavior.REINFORCEMENT_COURIER:
			var at:=spawn.at_seconds+spawn.attack_at_seconds
			var last:=at
			for member in wave.spawns:
				if member.id in spawn.reinforcement_ids:last=maxf(last,member.at_seconds)
			events.append(event(&"call",&"call",at,.6,spawn.reinforcement_ids,last-at))
		Enemy.Behavior.GRAPPLER:
			for tether in wave.tethers:
				if tether.owner_id==spawn.id:events.append(event(tether.id,&"tether",tether.active_at(),tether.active_at()-tether.warning_at,[tether.anchor_id],tether.ends_at()-tether.active_at()))
		Enemy.Behavior.SALVAGE_BARGE:
			for release in wave.escort_releases:
				if release.owner_id!=spawn.id:continue
				var escorts:=wave.spawns.filter(func(s):return s.id==release.escort_id)
				if escorts.size()!=1:return {}
				events.append(event(release.id,&"carry",release.release_at,release.release_at-release.warning_at,[release.escort_id],escorts[0].at_seconds-release.release_at))
		_:return {}
	if events.is_empty():return {}
	events.sort_custom(func(a,b):return a.at<b.at)
	var start:=0
	var admitted:Array[Dictionary]=[]
	for e in events:
		if not is_finite(e.at) or not is_finite(e.lead) or not is_finite(e.tail) or e.at<spawn.at_seconds or e.lead<0.0 or e.tail<0.0:return {}
		var due:=floori((e.at-spawn.at_seconds)*60.0+0.00001)
		var warning:=maxi(1,floori(e.lead*60.0+0.00001))
		# Existing cues are not retimed; only the plan's clock may begin
		# later than an earlier visible source warning.
		warning=mini(warning,due-start-3)
		if warning<1 or due-start-warning-2<1:return {}
		var lengths:=[1,1,due-start-warning-2,warning,2,1,1]
		actions.append({"id":e.id,"effect":e.effect,"tell":StringName("existing_%s"%e.effect),"ticks":lengths,"recipients":e.recipients,"tail_ticks":ceili(e.tail*60.0)})
		admitted.append(e)
		start=due+4
	var plan:=Plan.new()
	plan.id=&"existing_support_v1";plan.behavior=role
	plan.branches=[{"id":&"authored","actions":actions}]
	var members:Array[StringName]=[]
	for member in wave.spawns:members.append(member.id)
	if plan.admit(spawn.id,members).is_empty():return {}
	return {"plan":plan,"events":admitted}
