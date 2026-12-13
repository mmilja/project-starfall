extends RefCounted

const Crimson := preload("res://combat/encounters/crimson_nebula_remix.tres")
const Hive := preload("res://combat/encounters/the_hive_remix.tres")
const Guard := preload("res://combat/encounters/guarded_approach_fixture.tres")
const CurveCue := preload("res://combat/encounters/curve_event.gd")
const Rail := preload("res://combat/encounters/rail_pulse.gd")


static func build(id: String) -> CombatEncounter:
	match id:
		"hold_the_line":
			var result := _slice(Crimson, 0, id)
			var wave := result.waves[0]
			wave.id = &"hold_formation"
			var route := FlightRoute.new()
			route.id = &"staggered_flank"
			route.points = PackedVector2Array([Vector2(522, 260)])
			result.routes.append(route)
			var rook := SpawnEvent.new()
			rook.id = &"staggered_rook"
			rook.enemy_id = &"flanker"
			rook.route_id = route.id
			rook.at_seconds = 3.0
			rook.attack_at_seconds = 2.2
			wave.spawns.append(rook)
			return result
		"thread_the_gap":
			var result := _slice(Hive, 0, id)
			var wave := result.waves[0]
			wave.id = &"mine_and_side"
			wave.spawns[0].mine_duration = 0.8
			var route := FlightRoute.new()
			route.id = &"side_lane"
			route.points = PackedVector2Array([Vector2(510, 245)])
			result.routes.append(route)
			var broadside := SpawnEvent.new()
			broadside.id = &"gap_broadside"
			broadside.enemy_id = &"broadside"
			broadside.route_id = route.id
			broadside.at_seconds = 0.6
			broadside.attack_at_seconds = 1.65
			broadside.broadside_lanes = PackedVector2Array([Vector2(-48, 24), Vector2(48, 24)])
			wave.spawns.append(broadside)
			return result
		"return_fire":
			var result := _slice(Guard, 0, id)
			var wave := result.waves[0]
			wave.id = &"marked_return"
			result.routes[0].points = PackedVector2Array([Vector2(493, 320)])
			wave.spawns[0].id = &"return_guard"
			wave.spawns[0].starting_damage = 3
			wave.spawns[0].plate_hold_seconds = 2.4
			wave.spawns[0].plate_recovery_seconds = 3.4
			wave.curves = [_curve(1.0, false)]
			return result
		"shield_comparison":
			var result := CombatEncounter.new()
			result.id = &"shield_comparison"
			var clear := WaveClear.new()
			clear.id = &"survive"
			result.clear_conditions = [clear]
			var wave := WaveDefinition.new()
			wave.id = &"fixed_crossing"
			wave.clear_id = clear.id
			wave.minimum_survival_seconds = 60.0
			# First teach the left safe gap, then the right gap; use only
			# fixed emitters, not enemies which a return can destroy.
			wave.rails = [_rail(2, false), _rail(16, false), _rail(28, true), _rail(42, true)]
			wave.curves = [_curve(8, false), _curve(19, false), _curve(26, true),
				_curve(35, true), _curve(45, true), _curve(51, false)]
			result.waves = [wave]
			return result
	return null


static func _slice(source: CombatEncounter, wave_index: int, id: String) -> CombatEncounter:
	var result := source.duplicate_deep(Resource.DEEP_DUPLICATE_ALL) as CombatEncounter
	result.id = StringName(id)
	result.waves = [result.waves[wave_index]]
	result.requires_terminal = false
	result.timed_drops.clear()
	result.waves[0].clear_reward_id = &""
	result.waves[0].drops.clear()
	for spawn in result.waves[0].spawns:
		spawn.reward_id = &""
	return result


static func _curve(at: float, mirrored: bool) -> Resource:
	var cue := CurveCue.new()
	cue.warning_at = at
	cue.lead = 1.25
	cue.mirrored = mirrored
	return cue


static func _rail(at: float, right_gap: bool) -> Resource:
	var rail := Rail.new()
	rail.warning_at = at
	rail.warning_seconds = 3.0
	rail.active_seconds = 0.8
	rail.left = 0.0 if right_gap else 300.0
	rail.right = 420.0 if right_gap else 720.0
	rail.escape_x = 570.0 if right_gap else 150.0
	rail.debris_passage = true
	return rail
