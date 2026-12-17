extends RefCounted

## One temporary recovery offer from an actual terminal component. Terminal
## salvage, ordinary loot/pity, and career ownership stay separate.
const Terminal := preload("res://combat/terminal_encounter.gd")
const Drop := preload("res://combat/adaptive_recovery.gd")
const PickupRange := preload("res://combat/weapon_range.gd")
const State := preload("res://combat/run_state.gd")
const PREFIX := "terminal-part-recovery/v1/"

var _boss: Terminal
var _source_space: Node2D
var _loot_seed: int
var _expected_centi: int
var _seen := {}
var _pending := {}
var _offer_id: StringName
var _offered := false
var _finished := false
var trace: Array[Dictionary] = []


func _init(boss: Terminal, source_space: Node2D, loot_seed: int, expected_centi: int) -> void:
	_boss = boss
	_source_space = source_space
	_loot_seed = loot_seed
	_expected_centi = expected_centi
	boss.actual_part_damage.connect(_part_damage)


func _part_damage(part: int, destroyed: bool) -> void:
	if _finished or not destroyed or part<=0 or part>=_boss.hp.size() or _seen.has(part):
		return
	if _boss.outcome!=Terminal.Outcome.FIGHTING or _boss.hp[part]!=0 or _boss.scene_file_path.is_empty():
		return
	var position:=_source_space.to_local(_boss.to_global(_boss.target_center(part)))
	if not _boss.field_rect.has_point(position):
		return
	_seen[part]=true
	_pending[part]=position


func owns(id: StringName) -> bool:
	return id==_offer_id and not id.is_empty()


func removed(id: StringName, reason: StringName) -> void:
	if owns(id):
		trace.append({"id":id,"removed":reason})


func finish(pickup_range: PickupRange, reason: StringName) -> void:
	if _finished:return
	_finished=true
	_pending.clear()
	if is_instance_valid(_boss) and _boss.actual_part_damage.is_connected(_part_damage):
		_boss.actual_part_damage.disconnect(_part_damage)
	if pickup_range!=null and not _offer_id.is_empty():
		pickup_range.expire_adaptive_offer(_offer_id,reason)


func settle(run: State, pickup_range: PickupRange, wave: int) -> void:
	if _finished:return
	if not run.is_alive() or not is_instance_valid(_boss) or _boss.outcome!=Terminal.Outcome.FIGHTING:
		finish(pickup_range,&"fatal" if not run.is_alive() else &"victory")
		return
	var parts:=_pending.keys()
	parts.sort()
	for part: int in parts:
		var at:Vector2=_pending[part]
		# No payout for a forged/late opportunity and no simultaneous
		# second offer. A rejected slot cannot be replayed.
		if _offered or pickup_range.has_adaptive_offer() or _boss.hp[part]!=0:
			continue
		var token:=StringName("%s%s/%d" % [PREFIX,_boss.scene_file_path.get_file().get_basename(),part])
		var chance:=Drop.base_chance(_expected_centi,run.primary_tier,run.primary_tier_cap) if run.primary_tier*100<_expected_centi else 0
		var sampled:=Drop.sample_uint32(_loot_seed,token)
		var accepted:=chance>0 and sampled*Drop.SCALE<chance*Drop.UINT32_RANGE
		trace.append({"id":token,"part":part,"source_position":at,"chance":chance,"offered":accepted})
		if accepted:
			_offered=true
			_offer_id=token
			pickup_range.add_adaptive_offer(token,at,wave,&"terminal_part_destroyed",token)
	_pending.clear()
