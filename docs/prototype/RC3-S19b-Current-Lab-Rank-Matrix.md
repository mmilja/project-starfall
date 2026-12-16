# RC3 S19b — Actual current-strategy rank and input matrix

The full local pinned Godot 4.7.2 matrix exercised every six-sector/four-mode current Test Lab source at three entry ranks: low (two below sector baseline, never below one), expected (sector baseline), and exceptional (mode maximum), with keyboard and mouse controls. Each actual scene is sourced by the declared mode seed, checks the authentic compiled strategy, explicit rank/cap, paid return completion and exact settlement, and verifies that the real profile and Lab store never bank. A representative expected-rank run is also checked with alternating controls, one row per mode/sector.

| Mode | Rows | Clears | Low-rank rows collecting a recovery | Accepted contacts | Minimum clear (s) | Maximum quiet (s) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Normal | 36 | 36 | 12 | 6 | 139.233 | 4.000 |
| Expert | 36 | 36 | 12 | 0 | 144.683 | 3.817 |
| Bullet Hell | 36 | 36 | 12 | 5 | 131.867 | 4.000 |
| Expert Bullet Hell | 36 | 36 | 12 | 1 | 155.550 | 4.000 |
| Total | 144 | 144 | 48 | 12 | 131.867 | 4.000 |

No deaths or timeouts; no assertion failures. The 24-row representative current Lab test cleared all 24, with two accepted contacts, 136.533 s minimum and 4.000 s maximum quiet. These are actual simulated careful-policy outcomes, not human skill statistics. Every low rank had at least one collected recovery; this is engineering availability evidence, not proof the game is hard enough or fun. In particular, the low scripted contact rate reinforces the need for the owner's RC3 playtest and already-planned RC4 difficulty work.

For native checkpoints, run six representative rows per mode in four existing independent Windows route jobs. All four use isolated APPDATA, the same source/seed/rank/input selection as the 24-row run, and the same exact checks. This avoids stacking a 144-row test onto serial CI. To reproduce the complete local matrix, pass `--strategy-matrix-full` or run its four independent `--strategy-matrix-full --strategy-matrix-mode=0` through `=3` shards, each with a fresh isolated profile. No actual human results are claimed.
