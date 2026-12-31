extends RefCounted

const Session := preload("res://profile/normal_campaign_session.gd")
const Catalog := preload("res://profile/sector_catalog.gd")
const Terminal := preload("res://combat/terminal_encounter.gd")
const Modules := preload("res://profile/module_catalog.gd")
const Compatibility := preload("res://combat/core_compatibility.gd")
const CHAIN := [Catalog.ORBITAL.id, Catalog.DEAD_COLONY.id, Catalog.CRIMSON.id, Catalog.HIVE.id, Catalog.HORIZON.id, Catalog.ARMADA.id]
const BASE_SORTIE := "res://combat/c02_passive_shield_fixture.tscn"
const SELECTOR := "res://ui/sector_select.tscn"


static func banked(profile: Dictionary, route: String) -> bool:
	return profile.get("sector_records", {}).has(route) or profile.get("core_records", {}).get("routes", {}).has(route)


static func available(store: Node, route: String) -> bool:
	var entry: Dictionary = store.catalog.sectors.get(route, {})
	if entry.is_empty() or entry.get("internal_only", false):
		return false
	for prerequisite: String in entry.prerequisites:
		if not banked(store.profile, prerequisite):
			return false
	return true


static func next_original(route: String) -> String:
	var index := CHAIN.find(route)
	return CHAIN[index + 1] if index >= 0 and index + 1 < CHAIN.size() else ""


## Derive fixed recovery anchors from actual authored spawn/reward IDs and
## terminal part IDs. This is not a claim that generated seeds retain them.
static func opportunities(entry: Dictionary) -> Dictionary:
	var authored: CombatEncounter = entry.encounter
	var rewards := {}
	for reward in authored.rewards:
		if not reward.unlock_id.is_empty() and String(reward.unlock_id) in Modules.RECOVERIES:
			rewards[reward.id] = String(reward.unlock_id)
	var result := {}
	for wave in authored.waves:
		for spawn in wave.spawns:
			if rewards.has(spawn.reward_id):
				var id: String = rewards[spawn.reward_id]
				result[id] = {"kind": "carrier", "wave": wave.id, "source": spawn.id,
					"condition": "Defeat the marked carrier in %s, then win." % String(wave.id).capitalize()}
		if wave.terminal_encounter != null:
			var boss := wave.terminal_encounter.instantiate() as Terminal
			for part in boss.salvage_ids():
				var id := String(boss.salvage_ids()[part])
				if id in Modules.RECOVERIES:
					result[id] = {"kind": "salvage", "wave": wave.id, "part": part,
						"source": wave.terminal_encounter.resource_path,
						"condition": "Leave %s intact, then select it after victory." % String(boss.part_name(part)).to_lower()}
			boss.free()
	for id in result:
		result[id].make_read_only()
	result.make_read_only()
	return result


static func role_note(id: String) -> String:
	if id in Modules.SLOT_MODULES.utility and Compatibility.utility_role(id) == &"legacy_only_pending_review":
		return " · current utility role is Legacy only"
	return ""


static func target_fact(id: String, opportunity: Dictionary, snapshot: Dictionary, boss: Terminal, original_owned: Array) -> String:
	if id.is_empty():
		return ""
	var name := id.capitalize()
	if id in original_owned:
		return name + " · already owned"
	if id in snapshot.rewards:
		return name + " · recovered"
	if opportunity.get("kind") == "salvage":
		var part: int = opportunity.part
		if part < boss.final_hp.size() and boss.salvage_ids().get(part) == StringName(id):
			return name + (" · part destroyed" if boss.final_hp[part] <= 0 else " · another part selected")
	return name + " · recovery missed"


static func open_normal_title(tree: SceneTree, store: Node) -> void:
	if not Session.isolated(store):
		return
	var old := tree.current_scene
	# Require the actual cyclic Sortie type, not a title or a similarly named
	# node. Avoid bringing combat scripts into fresh startup just to clean up.
	var departed: WeakRef
	if preload("res://rc/private_scope.gd").cyclic_active() and old is Node2D and ResourceLoader.has_cached("res://combat/sortie.gd") and is_instance_of(old,load("res://combat/sortie.gd")):
		departed = weakref(old)
	var title := (load("res://ui/title.tscn") as PackedScene).instantiate()
	title.configure_normal_campaign_title(store)
	if tree.change_scene_to_node(title)==OK and departed!=null:
		_release_departed_verification_references(tree,title,departed)


static func _release_departed_verification_references(tree:SceneTree,title:Node,departed:WeakRef)->void:
	# Only after the old scene has actually been deleted and the requested
	# title is current. Do not clear any in-flight, Retry, live certified
	# registry or geometry cache. Fallback verifiers independently reconstruct
	# whenever their identical-candidate reference is absent.
	await tree.scene_changed
	if not is_instance_valid(title) or tree.current_scene!=title or is_instance_valid(departed.get_ref()):return
	for path in ["res://combat/pressure/rc2_dynamic_library.gd","res://combat/pressure/bullet_campaign_library.gd","res://combat/strategy/strategy_grammar.gd"]:
		if ResourceLoader.has_cached(path):
			var library:Script=load(path)
			library._reference_cache.clear()


static func open_briefing(tree: SceneTree, store: Node, route: String, session: Session = null) -> void:
	if session != null and not session.can_brief(store, route):
		return
	var briefing := (load(SELECTOR) as PackedScene).instantiate()
	briefing.configure_core_campaign_probe(store, route, session)
	tree.change_scene_to_node(briefing)
