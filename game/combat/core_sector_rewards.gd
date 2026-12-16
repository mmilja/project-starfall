extends RefCounted

## R43a — finite recovered equipment on the actual Normal source.
## These are existing, already-paid actors, not extra enemies, adaptive
## tier rolls, or clear prerequisites. Only the exact packet/actor pair
## can produce the capsule. The director still owns lethal-hit admission.
const SOURCES := {
	"orbital_defense": [
		[&"bastion_lane", &"bastion", &"crossline_cannon", "Crossline Cannon"]],
	"dead_colony": [
		[&"p00_approach", &"p00_second_rook", &"sweep_disc", "Sweep Disc"],
		[&"p04_relay_gantry", &"p04_gantry_tail", &"anchor_shot", "Anchor Shot"]],
	"crimson_nebula": [
		[&"split_signal", &"signal_rook", &"threadbeam", "Threadbeam"]],
	"the_hive": [
		[&"feeding_lane", &"center", &"interceptor_pod", "Interceptor Pod"],
		[&"queens_corridor", &"heavy", &"quick_charge_cell", "Quick Charge Cell"]],
	"event_horizon": [
		[&"lens_array", &"west_lens", &"vector_lens", "Vector Lens"]],
	"final_armada": [
		[&"picket_line", &"signal_rook", &"signal_dart", "Signal Dart"]],
}

static func bind(route: String, encounter: CombatEncounter, owned: Array) -> Dictionary:
	if not SOURCES.has(route) or encounter == null:
		return {"ok": false}
	var rows := {}
	for source in SOURCES[route]:
		var found := 0
		for wave in encounter.waves:
			if wave.id != source[0]:continue
			for actor in wave.spawns:
				if actor.id == source[1] and actor.reward_id.is_empty():found += 1
		if found != 1:return {"ok": false, "source": source}
		if source[2] in owned or String(source[2]) in owned:continue
		if not rows.has(source[0]):rows[source[0]] = {}
		rows[source[0]][source[1]] = {"id": source[2], "label": source[3]}
	return {"ok": true, "rows": rows}
