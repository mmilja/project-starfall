extends "q03d_projectile_cadence_probe.gd"
## Optional RC6 diagnostic; inherits existing actual shot-stream fixture.
func run_probe() -> void:
	var rows := 0
	var structural_failures := 0
	var tap_wins := 0
	for module in GUNS:
		for rank in range(1, 31):
			var cases: Array[Dictionary] = []
			for group in [false, true]:
				var held: int = measure(module, rank, 1, 0, group)
				var taps: Array[Dictionary] = []
				if held < 0: structural_failures += 1
				for spec in TAPS:
					var tapped: int = measure(module, rank, spec[0], spec[1], group)
					if tapped < 0: structural_failures += 1
					if tapped > held: tap_wins += 1
					taps.append({"on_ticks":spec[0], "off_ticks":spec[1], "damage":tapped, "delta_from_held":tapped-held})
				cases.append({"fixture":"fixed_group" if group else "center_target", "held_damage":held, "held_damage_per_second":held/24.0, "taps":taps})
			rows += 1
			print("N02 row ", JSON.stringify({"id":"%s:T%02d"%[module, rank], "family":module, "rank":rank, "mode_eligible_normal":rank<=20, "mode_eligible_expert":true, "measurement_seconds":24.0, "warmup_seconds":2.0, "radius_px":24.0, "cases":cases}))
	if rows != 150: structural_failures += 1
	print("N02 projectile tap_wins=%d"%tap_wins)
	print("N02 complete rows=%d failures=%d"%[rows, structural_failures])
	quit(0 if structural_failures == 0 else 1)
