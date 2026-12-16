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

static func bind(route: String, encounter: CombatEncounter, owned: Array, strategy_sweep:=false, strategy_dart:=false) -> Dictionary:
	if not SOURCES.has(route) or encounter == null:
		return {"ok": false}
	var rows := {}
	var sources:Array=SOURCES[route]
	if strategy_sweep:
		if route!="dead_colony":return {"ok":false}
		var intro:=encounter.waves.filter(func(w):return w.id==&"r19_salvage_dive" and w.spawns.any(func(a):return a.id==&"r19_salvage_dive_relief" and a.demonstration_module==&"sweep_disc"))
		if intro.size()!=1:return {"ok":false}
		sources=sources.duplicate(true)
		# The old first-wave recovery precedes the real demonstration.
		# Move only this entitlement to the existing later right gantry Rook.
		var carriers:=encounter.waves.filter(func(w):return String(w.id).begins_with("p04_relay_gantry") and w.spawns.any(func(a):return a.id==&"p04_gantry_right" and a.reward_id.is_empty()))
		if carriers.size()!=1:return {"ok":false}
		sources[0]=[carriers[0].id,&"p04_gantry_right",&"sweep_disc","Sweep Disc"]
	if strategy_dart:
		if route!="final_armada":return {"ok":false}
		var intro:=encounter.waves.filter(func(w):return w.id==&"r23_1_2" and w.spawns.any(func(a):return a.id==&"r23_1_2_relief" and a.demonstration_module==&"signal_dart"))
		var carriers:=encounter.waves.filter(func(w):return w.id==&"r23_2_3" and w.spawns.any(func(a):return a.id==&"r23_2_3_relief" and a.reward_id.is_empty()))
		if intro.size()!=1 or carriers.size()!=1:return {"ok":false}
		sources=sources.duplicate(true)
		# The original picket drops before either signature; move its single entitlement to the next stratum.
		sources[0]=[&"r23_2_3",&"r23_2_3_relief",&"signal_dart","Signal Dart"]
	for source in sources:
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
