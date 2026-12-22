# RC6 N07: a real Engine Accelerator transit specialization

N03 measured A's R3/4/5 steering 1.30/1.32/1.35 in both firing and transit; B transit 1.28/1.30/1.32 and firing 1.20/1.15/1.10. B was never faster than A. Keep A, early ranks and firing values unchanged; B gains 1.34/1.39/1.45 transit at R3/4/5.

Transit applies when the pilot is not firing and a committed projectile cadence has recovered. This avoids releasing between still-committed volleys solely for faster motion; it does not change firing rates or introduce a new timer. The beam retains its actual held-input behavior. Actual keyboard/mouse flat movement, Hold/Toggle, current rank proof, shield cap and pickup behavior are unchanged. No weapon damage, cooldown values, drop or rank changes.

Local pinned Godot E09 proof on RC5 plus candidate:
- actual R1 unchanged, R5 A 1.35, R5 B 1.45 transit / 1.10 firing;
- actual committed volley briefly released retains 1.10 movement until recovery; then returns to 1.45;
- 24s measured after warm-up: held 192 firing events and integrated movement factor 26.4s; six tap schedules gave 180/180/180/120/144/150 events and 26.4/26.4/26.75/29.55/28.36/28.15 factor-seconds. Repeat exact test in actual Toggle yields same numbers. No equal-output faster transit in these controlled Pulse fixture cases. Factor-seconds are integrated multiplier, not distance in a finite arena.
- Existing E09 rank, pickups, straight movement and no active shield marker passed. This is not a judgment of human comfort or universal across all policies.
