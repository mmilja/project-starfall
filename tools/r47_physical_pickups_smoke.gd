extends SceneTree

const Dynamic := preload("res://combat/pressure/rc2_dynamic_library.gd")
const Bullet := preload("res://combat/pressure/bullet_campaign_library.gd")
const Rewards := preload("res://combat/pressure/rc2_physical_rewards.gd")
const Pacing := preload("res://combat/pressure/hardening_pacing.gd")

const Director := preload("res://combat/wave_director.gd")
const Pickups := preload("res://combat/pickup_presentation.gd")
const Modules := preload("res://profile/module_catalog.gd")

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
