extends RefCounted

## Actual non-banking Core Thread v2 diagnostic only.
const Source := preload("res://combat/encounters/thread_core_fixture.tres")


static func build(id: String) -> CombatEncounter:
	match id:
		"thread_the_gap":
			var result := Source.duplicate_deep(Resource.DEEP_DUPLICATE_ALL) as CombatEncounter
			result.id=StringName(id)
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
	return null
