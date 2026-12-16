extends Resource
## Finite, authored arcade actor actions. This contract does not emit attacks,
## move actors, adjust budgets, or change the current RC2 gameplay.
const Enemy := preload("res://combat/encounters/enemy_definition.gd")
const Seed := preload("res://combat/core_attempt_seed.gd")
const VERSION := 1
const MAX_BRANCHES := 8
const MAX_ACTIONS := 16
const MAX_TICKS := 21600
const PHASES := [&"enter", &"orient", &"ready", &"telegraph", &"commit", &"recover", &"exit"]
# Existing role families only. New variants must explicitly declare their
# physical effect and receive source pricing/geometry before runtime use.
const EFFECTS := {
	Enemy.Behavior.TARGET: [&"patrol", &"formation", &"signal", &"curve"],
	Enemy.Behavior.NEEDLE: [&"dive"],
	Enemy.Behavior.ROOK: [&"volley"],
	Enemy.Behavior.RELAY: [&"protect"],
	Enemy.Behavior.BASTION: [&"heavy_lane"],
	Enemy.Behavior.WRAITH: [&"sweep"],
	Enemy.Behavior.MENDER: [&"repair"],
	Enemy.Behavior.MINE_LAYER: [&"mine"],
	Enemy.Behavior.BROADSIDE: [&"broadside"],
	Enemy.Behavior.RAIL_TENDER: [&"rail"],
	Enemy.Behavior.DRIFT_PYLON: [&"curve"],
	Enemy.Behavior.SCREEN_GUARD: [&"guard"],
	Enemy.Behavior.REINFORCEMENT_COURIER: [&"call"],
	Enemy.Behavior.GRAPPLER: [&"tether"],
	Enemy.Behavior.SALVAGE_BARGE: [&"carry"],
}
const LOCAL_MEMBERS := [&"formation", &"signal", &"protect", &"repair", &"call"]
const OPTIONAL_MEMBERS := [&"guard"]

@export var id: StringName
@export var behavior: Enemy.Behavior = Enemy.Behavior.TARGET
@export var branches: Array[Dictionary] = []

static func valid_id(value: Variant) -> bool:
	if not (value is String or value is StringName): return false
	var name := String(value)
	if name.is_empty() or name.length() > 96: return false
	for c in name:
		if not c in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_.-:/": return false
	return true

static func exact_keys(row: Dictionary, keys: Array) -> bool:
	return row.size() == keys.size() and keys.all(func(k): return row.has(k))

# Incoming Resources are editable authoring objects. Only a deeply copied,
# immutable successful result can enter the state machine.
func admit(actor_id: StringName, member_ids: Array) -> Dictionary:
	if not valid_id(id) or not valid_id(actor_id) or not EFFECTS.has(behavior) or branches.is_empty() or branches.size() > MAX_BRANCHES:
		return {}
	var members := {}
	for member in member_ids:
		if not valid_id(member) or members.has(StringName(member)): return {}
		members[StringName(member)] = true
	if not members.has(actor_id): return {}
	var admitted: Array[Dictionary] = []
	var branch_ids := {}
	for branch in branches:
		if not exact_keys(branch, ["id", "actions"]) or not valid_id(branch.id) or branch_ids.has(StringName(branch.id)) or not branch.actions is Array:
			return {}
		branch_ids[StringName(branch.id)] = true
		if branch.actions.is_empty() or branch.actions.size() > MAX_ACTIONS: return {}
		var actions: Array[Dictionary] = []
		var action_ids := {}
		var total := 0
		for action in branch.actions:
			if not action is Dictionary or not exact_keys(action, ["id", "effect", "tell", "ticks", "recipients", "tail_ticks"]):
				return {}
			if not valid_id(action.id) or action_ids.has(StringName(action.id)) or not valid_id(action.effect) or StringName(action.effect) not in EFFECTS[behavior] or not valid_id(action.tell):
				return {}
			if not action.ticks is Array or action.ticks.size() != PHASES.size() or not action.recipients is Array or not action.tail_ticks is int or action.tail_ticks < 0 or action.tail_ticks > MAX_TICKS:
				return {}
			var phases: Array[int] = []
			for duration in action.ticks:
				if not duration is int or duration < 1 or duration > MAX_TICKS: return {}
				total += duration
				phases.append(duration)
			var recipients: Array[StringName] = []
			var effect := StringName(action.effect)
			for recipient in action.recipients:
				if not valid_id(recipient) or not members.has(StringName(recipient)) or StringName(recipient) == actor_id or StringName(recipient) in recipients:
					return {}
				recipients.append(StringName(recipient))
			if effect in LOCAL_MEMBERS and recipients.is_empty(): return {}
			if not recipients.is_empty() and effect not in LOCAL_MEMBERS and effect not in OPTIONAL_MEMBERS: return {}
			# Tail is a physical effect's declared bound. Recovery/exit may
			# overlap it, but actual committed tail survives actor removal.
			if action.tail_ticks > phases[4] + phases[5] + phases[6]: return {}
			action_ids[StringName(action.id)] = true
			phases.make_read_only()
			recipients.make_read_only()
			var copy := {"id": StringName(action.id), "effect": effect, "tell": StringName(action.tell), "ticks": phases, "recipients": recipients, "tail_ticks": action.tail_ticks}
			copy.make_read_only()
			actions.append(copy)
		if total > MAX_TICKS: return {}
		actions.make_read_only()
		var accepted := {"id": StringName(branch.id), "ticks": total, "actions": actions}
		accepted.make_read_only()
		admitted.append(accepted)
	admitted.make_read_only()
	var out := {"version": VERSION, "id": id, "behavior": behavior, "actor": actor_id, "branches": admitted}
	out.make_read_only()
	return out

# A separate domain; never consume the loot stream or player performance.
# Seed root/director and full authored slot identity reproduce the choice.
static func select_index(seed: Dictionary, route: StringName, wave: StringName, actor: StringName, plan: StringName, count: int) -> int:
	if Seed.reproduce(seed).is_empty() or not valid_id(route) or not valid_id(wave) or not valid_id(actor) or not valid_id(plan) or count < 1 or count > MAX_BRANCHES:
		return -1
	var identity := JSON.stringify(["starfall", "class-action", VERSION, seed.root, String(seed.director), String(route), String(wave), String(actor), String(plan)])
	return identity.sha256_text().left(15).hex_to_int() % count
