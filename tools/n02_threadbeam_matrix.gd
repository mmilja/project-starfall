extends "q03c_threadbeam_cadence_probe.gd"
## Optional RC6 diagnostic. Existing real sortie fixture, not projectile emulation.
func verify() -> void:
	root.size = Vector2i(720,960)
	var scene := Fixture.instantiate() as Sortie
	root.add_child(scene)
	scene.set_physics_process(false)
	scene._ship.set_physics_process(false)
	scene._expert_threadbeam_enabled = true
	scene._extended_threadbeam_enabled = true
	scene.run.primary_tier_cap = 30
	var rows := 0
	var tap_wins := 0
	for rank in range(1,31):
		var held: int = measure(scene, rank, 1, 0)
		check(held > 0, "N02 actual held Beam contact")
		var taps: Array[Dictionary] = []
		for spec in TAPS:
			var tapped: int = measure(scene, rank, spec[0], spec[1])
			check(tapped >= 0, "N02 actual Beam damage nonnegative")
			if tapped > held: tap_wins += 1
			taps.append({"on_ticks":spec[0], "off_ticks":spec[1], "damage":tapped, "delta_from_held":tapped-held})
		rows += 1
		print("N02 row ", JSON.stringify({"id":"threadbeam:T%02d"%rank, "family":"threadbeam", "rank":rank, "mode_eligible_normal":rank<=20, "mode_eligible_expert":true, "measurement_seconds":24.0, "warmup_seconds":2.0, "radius_px":24.0, "cases":[{"fixture":"actual_sortie_center_target_150px", "held_damage":held, "held_damage_per_second":held/24.0, "taps":taps}]}))
	scene.queue_free()
	await process_frame
	check(rows == 30, "N02 Threadbeam matrix row count")
	print("N02 threadbeam tap_wins=%d"%tap_wins)
	print("N02 complete rows=%d failures=%d"%[rows, failures])
	quit(0 if failures == 0 else 1)
