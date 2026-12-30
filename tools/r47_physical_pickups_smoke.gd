extends SceneTree

const Dynamic := preload("res://combat/pressure/rc2_dynamic_library.gd")
const Bullet := preload("res://combat/pressure/bullet_campaign_library.gd")
const Rewards := preload("res://combat/pressure/rc2_physical_rewards.gd")
const Pacing := preload("res://combat/pressure/hardening_pacing.gd")

const Director := preload("res://combat/wave_director.gd")
const Pickups := preload("res://combat/pickup_presentation.gd")
const Modules := preload("res://profile/module_catalog.gd")
const WeaponRange := preload("res://combat/weapon_range.gd")
const State := preload("res://combat/run_state.gd")
const Feedback := preload("res://combat/combat_feedback_visual.gd")

func _initialize() -> void:
	if not _art() or not _gear_art():
		printerr("R47 four pickup art cells must load with distinct transparent silhouettes")
		quit(1)
		return
	if not _runtime():
		printerr("R47 real actor provenance mismatch")
		quit(1)
		return
	print("R47 lethal source, timed/clear suppression and no duplicate passed")
	if not _feedback():
		printerr("R47 actual combat feedback event mismatch")
		quit(1)
		return
	if "--runtime-only" in OS.get_cmdline_user_args():
		quit()
		return
	var seed_limit := 64
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seeds="): seed_limit = clampi(int(arg.trim_prefix("--seeds=")), 1, 64)
	var checked := 0
	var failures: Array[String] = []
	for index in seed_limit:
		var seed := "%016x" % index
		for route: String in Dynamic.NormalRecipes:
			for expert in [false, true]:
				var normal := Dynamic.compile(route, seed, "r38_expert" if expert else Dynamic.NormalRecipes[route])
				var bullet := Bullet.compile(route, seed, expert, expert)
				if not normal.ok or not bullet.ok:
					failures.append("compile: %s %s %s" % [route, seed, expert])
					continue
				for variant: Dictionary in [normal, bullet]:
					var enc: CombatEncounter = variant.encounter
					var signature := Pacing.signature(enc)
					var result := Rewards.bind(enc, route, normal.wave_map)
					if not result.ok:
						failures.append("%s %s %s: %s" % [route, seed, expert, result.error])
						continue
					var declared := 0
					var bound := 0
					for wave in enc.waves:
						declared += wave.drops.size() + int(not wave.clear_reward_id.is_empty())
						for ids: Array in result.rows.get(wave.id, {}).values():
							bound += ids.size()
					if declared != bound or signature != Pacing.signature(enc):
						failures.append("cardinality or signature drift: %s %s %s" % [route, seed, expert])
					checked += 1
	for failure in failures.slice(0, 20): printerr(failure)
	print("R47 source authoring: ", checked, " variants; ", failures.size(), " failures")
	quit(0 if failures.is_empty() and checked == seed_limit * Dynamic.NormalRecipes.size() * 4 else 1)

func _art() -> bool:
	var texture := Pickups.drop_atlas()
	if texture == null or texture.get_size()!=Vector2(384,96): return false
	var image := texture.get_image()
	var distinct: Dictionary = {}
	for kind in 4:
		var region := Pickups.sprite_source(kind)
		var art := image.get_region(region)
		var bounds := art.get_used_rect()
		if not bounds.has_area() or not Rect2i(3,3,90,90).encloses(bounds): return false
		if distinct.has(bounds.size): return false
		distinct[bounds.size]=true
		if kind == 0 and bounds.size.y<=bounds.size.x: return false
		if kind == 2 and bounds.size.x<=bounds.size.y*1.45: return false
	print("R47 Ceramic drop artwork: four distinct, centered silhouettes")
	return distinct.size()==4

func _gear_art() -> bool:
	var texture := Pickups.gear_atlas()
	if texture == null or texture.get_size()!=Vector2(384,144): return false
	var image := texture.get_image()
	var distinct: Dictionary = {}
	var colors: Array[Color] = []
	for slot in Pickups.GEAR_SLOTS.size():
		var ids: Array = Modules.SLOT_MODULES[Pickups.GEAR_SLOTS[slot]]
		var category := Pickups.gear_ink(StringName(ids[0]),false)
		if colors.has(category): return false
		colors.append(category)
		for item: String in ids:
			var id := StringName(item)
			var region := Pickups.gear_symbol_source(id)
			if not region.has_area() or Pickups.gear_slot(id)!=slot or Pickups.gear_ink(id,false)!=category: return false
			if Pickups.gear_ink(id,true)!=Color.WHITE: return false
			var art := image.get_region(region)
			var bounds := art.get_used_rect()
			if not bounds.has_area() or not Rect2i(1,1,46,46).encloses(bounds): return false
			var signature := hash(art.get_data())
			if distinct.has(signature): return false
			distinct[signature]=true
	for item: String in Modules.RECOVERIES:
		if not Pickups.gear_symbol_source(StringName(item)).has_area(): return false
	if Pickups.gear_symbol_source(&"unknown").has_area() or Pickups.gear_slot(&"unknown")!=-1: return false
	print("R47 Ceramic gear capsules: ",distinct.size()," unique symbols; ",colors.size()," category colors")
	return distinct.size()==22

func _runtime() -> bool:
	var original: CombatEncounter = load("res://combat/encounters/opening_waves.tres")
	var bound := Rewards.bind(original, "orbital_defense", {})
	if not bound.ok: return false
	var director := Director.new(original)
	director.strict_physical_rewards = true
	director.physical_equipment_recovery = true
	director.physical_reward_plan = bound.rows
	var events: Array[Dictionary] = []
	director.pickup_spawned.connect(func(_kind: int, _at: Vector2):
		events.append(director.pickup_origin_context.duplicate(true)))
	director.reset()
	var carrier: Director.LiveEnemy
	for step in range(1, 1200):
		director.advance(step / 60.0)
		for enemy in director.live_enemies:
			if enemy.spawn.id == &"second_right" and director.can_damage(enemy):
				carrier = enemy
				break
		if carrier != null: break
	if carrier == null or not events.is_empty():
		for row in director.pickup_spawned.get_connections(): director.pickup_spawned.disconnect(row.callable)
		return false
	var location := carrier.position
	director._award_reward(&"opening_weapon", Vector2(360, 500), &"timed")
	director._award_reward(&"opening_weapon", Vector2(360, 500), &"clear", &"scout_entries")
	director.damage(carrier, carrier.health)
	director.damage(carrier, 1)
	for row in director.pickup_spawned.get_connections(): director.pickup_spawned.disconnect(row.callable)
	return events.size() == 1 and events[0] == {"proof":&"kill", "source":&"second_right", "position":location, "wave_id":&"scout_entries"}

# Use the actual encounter's accepted lethal signal, pickup collision and
# recovery collection paths, rather than fabricating event records.
func _feedback() -> bool:
	var original: CombatEncounter = load("res://combat/encounters/opening_waves.tres")
	var director := Director.new(original)
	var state := State.new()
	state.configure_rules(State.Rules.CORE_V1, State.TerminalTie.FATAL_CONTACT, 3)
	state.reset()
	var range_visual := WeaponRange.new(state, director)
	var legacy_range := WeaponRange.new(state, director)
	range_visual.physical_drop_origins = true
	director.reset()
	var target: Director.LiveEnemy
	for step in range(1,1200):
		state.advance(1.0/60.0)
		director.advance(state.elapsed_time)
		for actor in director.live_enemies:
			if actor.spawn.id == &"second_right" and director.can_damage(actor) and director._field.has_point(actor.position):
				target = actor
				break
		if target != null:
			break
	if target == null or not range_visual._visual_events.is_empty():
		return false
	var location := target.position
	director.damage(target, 0)
	if not range_visual._visual_events.is_empty():
		return false
	director.damage(target, target.health)
	director.damage(target, 1)
	if range_visual._visual_events.size() != 1 or not legacy_range._visual_events.is_empty():
		return false
	var lethal := range_visual._visual_events[0]
	if lethal.at != location or lethal.recovery or lethal.time != state.elapsed_time or target in director.live_enemies:
		return false
	var field := director._field
	var ship := Vector2(field.get_center().x, field.end.y-80)
	# Isolate collections from any real kill loot which remains falling.
	range_visual._pickups.clear()
	range_visual._add_pickup(State.Pickup.WEAPON, ship)
	range_visual.advance_pickups(1.0/60.0,field,ship,ship)
	if state.primary_tier != State.CORE_ENTRY_TIER+1 or range_visual._visual_events.size()!=2 or range_visual._visual_events.back().ink!=WeaponRange.PICKUP_COLORS[State.Pickup.WEAPON] or not range_visual._visual_events.back().recovery:
		return false
	# Weapon at its tier cap is actually a score benefit, not a rank-up.
	state.primary_tier = state.primary_tier_cap
	var score_before := state.score
	range_visual._add_pickup(State.Pickup.WEAPON, ship)
	range_visual.advance_pickups(1.0/60.0,field,ship,ship)
	if state.score!=score_before+State.WEAPON_CAP_POINTS or range_visual._visual_events.size()!=3 or range_visual._visual_events.back().ink!=WeaponRange.PICKUP_COLORS[State.Pickup.SCORE]:
		return false
	range_visual._add_pickup(State.Pickup.MISSILE, ship)
	range_visual.advance_pickups(1.0/60.0,field,ship,ship)
	if not range_visual._pickups.is_empty() or range_visual._visual_events.size()!=3:
		return false # already full; no benefit presentation.
	state.passive_shields=state.passive_shield_cap
	range_visual._add_pickup(State.Pickup.SHIELD, ship)
	range_visual.advance_pickups(1.0/60.0,field,ship,ship)
	if range_visual._pickups.size()!=1 or range_visual._visual_events.size()!=3:
		return false # capped shield remains falling; no false collection visual.
	range_visual._pickups.clear()
	range_visual._spawn_capsule(&"threadbeam","Threadbeam",ship,&"kill")
	range_visual.advance_pickups(1.0/60.0,field,ship,ship)
	if not state.pending_unlocks.has(&"threadbeam") or range_visual._visual_events.size()!=4 or range_visual._visual_events.back().at!=ship or not range_visual._visual_events.back().recovery:
		return false
	# Time windows are simulation-relative, bounded independently of draw
	# frequency, and reset on Retry. Out-of-field event cannot be shown.
	var now := state.elapsed_time
	if Feedback.visible_events(range_visual._visual_events,now+.1).size()!=4 or not Feedback.visible_events(range_visual._visual_events,now+.35).is_empty():
		return false
	for i in Feedback.MAX_EVENTS + 5:
		Feedback.add(range_visual._visual_events,ship,now+.4,Color.WHITE,true,field)
	if range_visual._visual_events.size()!=Feedback.MAX_EVENTS:
		return false
	Feedback.add(range_visual._visual_events,field.end+Vector2.ONE,now+.4,Color.WHITE,true,field)
	if range_visual._visual_events.back().at!=ship or Feedback.visible_events(range_visual._visual_events,now+.4).size()!=Feedback.MAX_EVENTS:
		return false
	# Low effects must use the same steady shape as reduced flash.
	if Feedback.reduced({}) or not Feedback.reduced({"Reduced flash":true}) or not Feedback.reduced({"Gameplay Effects":"Low"}):
		return false
	for high in [false,true]:
		if Feedback.draw_parameters(.05,true,high)!=Feedback.draw_parameters(.25,true,high):
			return false
	if Feedback.draw_parameters(.05,false,false)==Feedback.draw_parameters(.25,false,false):
		return false
	range_visual.reset()
	if not range_visual._visual_events.is_empty():
		return false
	for side in [-1.0,1.0]:
		var points:=Feedback.recovery_corner(ship,15.0,side)
		if not (absf(points[1].x-ship.x)<absf(points[0].x-ship.x) and points[0].x==points[2].x and is_equal_approx(absf(points[0].x-ship.x),15.0)):
			return false
	print("R47 combat feedback: actual lethal, rank, capped score, reject capped shield/ammo, capsule, lifetime, capacity, reduced, reset")
	return true
