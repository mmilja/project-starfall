extends "res://combat/e01_missile_specialization_fixture.gd"
## Shares E01's actual opportunities, input guards, attempt and settlement.
const DiscProfiles := preload("res://shared/sweep_disc_profile.gd")
const DISC_PATHS := [DiscProfiles.STOCK, DiscProfiles.PATH_A, DiscProfiles.PATH_B]

func _specialization_module() -> String:
	return "sweep_disc"

func _specialization_title() -> String:
	return "Sweep Disc"

func _specialization_paths() -> PackedStringArray:
	return ["Stock", "Fast near pass", "Deep flank sweep"]

func _launch_missiles() -> void:
	if _ledger == null or _secondary != _specialization_module():
		super._launch_missiles()
		return
	# Base input is the sole charge spender.
	var muzzle := global_transform.affine_inverse() * _muzzle.global_transform
	var forward := -muzzle.y.normalized()
	var profile := DiscProfiles.snapshot(DISC_PATHS[_ledger.path()], _ledger.rank())
	var captured := profile.duplicate()
	captured["seed_root"] = _ledger.launch_context().attempt.root
	captured["payload"] = MISSILE_DAMAGE
	captured["charge_cost"] = 1
	captured.make_read_only()
	var route := DiscProfiles.route(muzzle.origin, forward, profile)
	if route.is_empty():
		super._launch_missiles()
		return
	_pulse_fitting("Secondary")
	if _core_sfx!=null:_core_sfx.play(&"secondary",run.elapsed_time)
	else:$Launch.play()
	_discs.append(SweepDisc.new(muzzle.origin, forward, route, captured))
