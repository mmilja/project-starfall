extends "res://combat/e01_missile_specialization_fixture.gd"

const Rack := preload("res://shared/warden_rack_rank_profile.gd")


func _internal_comparison_gear(gear: Dictionary) -> Dictionary:
	var loaner := gear.duplicate(true)
	loaner.secondary = Rack.MODULE
	return loaner


func _specialization_module() -> String:
	return String(Rack.MODULE)


func _specialization_title() -> String:
	return "Warden Missile Rack"


func _specialization_paths() -> PackedStringArray:
	return ["Stock", "Fast narrow lock", "Patient guidance"]


func _uses_profiled_warden_rack() -> bool:
	return _ledger != null and _ledger.path() != Ledger.Path.STOCK and _secondary == Rack.MODULE


func _launch_missiles() -> void:
	if not _uses_profiled_warden_rack():
		super._launch_missiles()
		return
	_pulse_fitting("Secondary")
	if _core_sfx!=null:_core_sfx.play(&"secondary",run.elapsed_time)
	else:$Launch.play()
	var muzzle := global_transform.affine_inverse() * _muzzle.global_transform
	var forward := -muzzle.y.normalized()
	var context := _ledger.launch_context()
	var snapshot := Rack.rank(_ledger.path(), _ledger.rank())
	var target: WaveDirector.LiveEnemy
	var part := -1
	var best := 0.0
	if _terminal != null:
		for i in _terminal.hp.size():
			var alignment := forward.dot(muzzle.origin.direction_to(_terminal.target_center(i)))
			if _terminal.exposed(i) and alignment > best and Rack.accepts(alignment, snapshot.half_angle):
				best = alignment
				part = i
	else:
		var strict := _ledger.path() == Ledger.Path.A and _ledger.rank() >= 3
		for enemy in _waves.live_enemies:
			if enemy.visibility < 1.0 or (strict and not _waves.can_damage(enemy)):
				continue
			var alignment := forward.dot(muzzle.origin.direction_to(enemy.position))
			if alignment > best and Rack.accepts(alignment, snapshot.half_angle):
				best = alignment
				target = enemy
	snapshot.merge({"rank": _ledger.rank(), "path": _ledger.path(), "seed_root": context.attempt.root,
		"origin": muzzle.origin, "direction": forward, "enemy_serial": target.serial if target != null else -1, "part": part})
	var missile := Rack.ProfileShot.new(muzzle.origin, forward, snapshot)
	missile.enemy = target
	missile.boss = _terminal if part >= 0 else null
	missile.part = part
	_missiles.append(missile)


func _advance_profiled_warden_rack(delta: float, bounds: Rect2) -> void:
	for index in range(_missiles.size() - 1, -1, -1):
		var missile := _missiles[index] as Rack.ProfileShot
		var snapshot := missile.firing()
		var straight := clampf(snapshot.guidance_delay - missile.guidance_elapsed, 0.0, delta)
		var guided := delta - straight
		var split:=straight>0.0 and guided>0.000001
		missile.guidance_elapsed += delta
		var one: Array[ProjectileStream.Shot] = [missile]
		if straight > 0.0:
			ProjectileStream.advance_profiled(one, straight, bounds, _hit_rack_slice.bind(0.0,straight/delta,delta) if split else _hit_profiled_burst)
		if not one.is_empty() and guided > 0.000001:
			var desired := Vector2.ZERO
			if missile.enemy != null and missile.enemy in _waves.live_enemies:
				desired = missile.position.direction_to(missile.enemy.position)
			elif missile.part >= 0 and is_instance_valid(missile.boss) and _terminal == missile.boss and _terminal.hp[missile.part] > 0:
				desired = missile.position.direction_to(_terminal.target_center(missile.part))
			if not desired.is_zero_approx():
				if is_inf(snapshot.turn_rate):
					missile.direction = desired
				else:
					var bound := float(snapshot.turn_rate) * guided
					missile.direction = missile.direction.rotated(clampf(missile.direction.angle_to(desired), -bound, bound))
			ProjectileStream.advance_profiled(one, guided, bounds, _hit_rack_slice.bind(straight/delta,1.0,delta) if split else _hit_profiled_burst)
		if one.is_empty():
			_missiles.remove_at(index)


func _hit_rack_slice(shot:ProjectileStream.Shot,from:Vector2,to:Vector2,t0:float,t1:float,delta:float)->bool:
	# The profiled stream may stop at its remaining range before this slice
	# ends. Preserve the actual traveled portion's time, not the full tick.
	var end_fraction:=minf(t1,t0+from.distance_to(to)/(shot.profile_speed*delta))
	return _range.hit_target(from,to,shot.profile_payload,_terminal,false,false,null,WeaponRange.MARK_SECONDS,t0,end_fraction)
