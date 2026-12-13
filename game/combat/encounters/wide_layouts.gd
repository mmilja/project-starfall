extends RefCounted

const Encounter := preload("res://combat/encounters/combat_encounter.gd")
# Only routes passing the M06 starter and applicable mastery pilots are published.
const VERIFIED := ["orbital_defense", "dead_colony", "crimson_nebula", "the_hive", "event_horizon", "final_armada",
	"derelict_belt", "orbital_defense_remix", "dead_colony_remix", "crimson_nebula_remix", "the_hive_remix", "event_horizon_remix", "final_armada_remix"]
# Explicit authored approach / departure changes; interior formations and
# encounter clocks remain unchanged. Candidate routes not on VERIFIED are not
# offered in the public selector.
const APPROACHES := {
	"orbital_defense": {"left_sweep": [-132.0, -132.0, 852.0], "right_sweep": [852.0, 852.0, -132.0]},
	"dead_colony": {"left_sweep": [-132.0, -132.0, 852.0], "right_sweep": [852.0, 852.0, -132.0]},
	"crimson_nebula": {"signal_rook": [675.0, 540.0, 822.0], "signal_wing": [792.0, 590.0, 822.0], "signal_scout": [-72.0, 190.0, 350.0],
		"crosswind_wraith": [-40.0, -40.0, 820.0], "beacon_scout": [750.0, 552.0, 827.0]},
	"final_armada": {"signal_rook": [675.0, 540.0, 822.0], "signal_wing": [792.0, 590.0, 822.0]},
	"orbital_defense_remix": {"signal_intercept_port_route": [-52.0, 300.0, -112.0], "signal_intercept_starboard_route": [772.0, 450.0, 832.0],
		"defense_relay_courier_route": [510.0, 493.0, 832.0], "defense_relay_port_route": [-52.0, 300.0, -112.0], "defense_relay_starboard_route": [772.0, 450.0, 832.0]},
	"crimson_nebula_remix": {"beacon_route": [-37.0, 220.0, -102.0], "relay_exit_route": [757.0, 500.0, 822.0], "first_exit_route": [-37.0, 220.0, -102.0], "second_exit_route": [757.0, 500.0, 822.0]},
	"final_armada_remix": {"running_orders_courier_route": [510.0, 493.0, 832.0], "split_escort_courier_route": [510.0, 493.0, 832.0], "command_screen_courier_route": [510.0, 493.0, 832.0],
		"running_orders_port_route": [-52.0, 300.0, -112.0], "running_orders_starboard_route": [772.0, 450.0, 832.0], "split_escort_port_route": [-52.0, 300.0, -112.0], "split_escort_starboard_route": [772.0, 450.0, 832.0], "command_screen_port_route": [-52.0, 300.0, -112.0], "command_screen_starboard_route": [772.0, 450.0, 832.0]},
}
const EXIT_ONLY := {
	"dead_colony_remix": {"switchyard_tender_pass": -132.0},
	"event_horizon_remix": {"bend_and_brake_pylon_pass": -132.0, "bend_and_brake_rook_pass": -132.0}
}


static func available(id: String) -> bool:
	return id in VERIFIED


static func authored(id: String, source: Encounter) -> Encounter:
	var result := source.duplicate() as Encounter
	result.routes = source.routes.duplicate()
	for index in source.routes.size():
		var route = source.routes[index]
		var approach: Array = APPROACHES.get(id, {}).get(String(route.id), [])
		var exit_x: Variant = EXIT_ONLY.get(id, {}).get(String(route.id), null)
		if approach.is_empty() and exit_x == null:
			continue
		var copy = route.duplicate()
		var points: PackedVector2Array = route.points.duplicate()
		if not approach.is_empty():
			points[0].x = approach[0]
			points[1].x = approach[1]
			if route.id == &"crosswind_wraith":
				points[2].x = approach[0]
			points[-1].x = approach[2]
		else:
			# Preserve commitment and departure time; do not extend cleanup.
			points[-1].x = exit_x
		copy.points = points
		result.routes[index] = copy
	result.waves = source.waves.duplicate()
	for index in source.waves.size():
		var wave = source.waves[index]
		var copy = wave.duplicate()
		copy.rails = wave.rails.duplicate()
		for rail_index in wave.rails.size():
			var rail = wave.rails[rail_index]
			var authored_rail = rail.duplicate()
			# Extend only the wall-side authored boundaries, never the gap.
			if rail.left == 0.0:
				authored_rail.left = -72.0
			if rail.right == 720.0:
				authored_rail.right = 792.0
			copy.rails[rail_index] = authored_rail
		result.waves[index] = copy
	return result
