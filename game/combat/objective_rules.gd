extends RefCounted

const Behavior := EnemyDefinition.Behavior
const BY_ROUTE := {
	"dead_colony_remix": {"id": "disarmed", "version": 1, "label": "Disarmed", "goal": "Stop the Tender before the rail locks.",
		"wave": &"switchyard", "source": &"switchyard_tender", "event": &"rail_cancel",
		"behavior": Behavior.RAIL_TENDER, "threshold": 1, "attack": &"switchyard_rail"},
	"crimson_nebula_remix": {"id": "clean_approach", "version": 1, "label": "Clean Approach", "goal": "Destroy the Mender before its repair.",
		"wave": &"repair_beacon", "source": &"beacon_mender", "event": &"before_repair",
		"behavior": Behavior.MENDER, "threshold": 1},
	"the_hive_remix": {"id": "clear_floor", "version": 1, "label": "Clear Floor", "goal": "Shoot the mine before it arms.",
		"wave": &"sporefield", "source": &"spore", "event": &"mine_defused",
		"behavior": Behavior.MINE_LAYER, "threshold": 1},
	"event_horizon_remix": {"id": "return_path", "version": 1, "label": "Return Path", "goal": "Reflect the first assisted curve.",
		"wave": &"bend_and_brake", "source": &"bend_and_brake_pylon", "event": &"curve_reflected",
		"behavior": Behavior.DRIFT_PYLON, "threshold": 1, "attack": &"bend_and_brake_curve",
		"emitter": &"bend_and_brake_rook", "bolt": 0},
	"orbital_defense_remix": {"id": "cut_the_signal", "version": 1, "label": "Cut the Signal", "goal": "Destroy the Courier before its call.",
		"wave": &"defense_relay", "source": &"defense_relay_courier", "event": &"before_call",
		"behavior": Behavior.REINFORCEMENT_COURIER, "threshold": 1},
	"final_armada_remix": {"id": "clear_passage", "version": 1, "label": "Clear Passage", "goal": "Hit the Guard in two separate openings.",
		"wave": &"command_screen", "source": &"command_screen_guard", "event": &"opening_damage",
		"behavior": Behavior.SCREEN_GUARD, "threshold": 2},
}


static func select(encounter: CombatEncounter, id: String) -> Dictionary:
	var rule: Dictionary = BY_ROUTE.get(String(encounter.id), {})
	if rule.get("id") != id:
		return {}
	for wave in encounter.waves:
		if wave.id != rule.wave:
			continue
		for spawn in wave.spawns:
			if spawn.id != rule.source or spawn.controlled_attack_id != rule.get("attack", &""):
				continue
			for enemy in encounter.enemies:
				if enemy.id == spawn.enemy_id and enemy.behavior == rule.behavior:
					if compatible(rule, spawn, wave):
						return rule
	return {}


static func compatible(rule: Dictionary, spawn: SpawnEvent, wave: WaveDefinition) -> bool:
	match rule.event:
		&"rail_cancel":
			for rail in wave.rails:
				if rail.attack_id == rule.attack:
					return true
		&"curve_reflected":
			for curve in wave.curves:
				if curve.attack_id == rule.attack and spawn.escort_id == rule.emitter and rule.bolt <= curve.additional_mirrors.size():
					return true
		&"before_repair":
			return not spawn.escort_id.is_empty()
		&"mine_defused":
			return spawn.mine_fuse > 0
		&"before_call":
			return not spawn.reinforcement_ids.is_empty()
		&"opening_damage":
			return not spawn.plate_normals.is_empty() and spawn.plate_recovery_seconds > 0
	return false
