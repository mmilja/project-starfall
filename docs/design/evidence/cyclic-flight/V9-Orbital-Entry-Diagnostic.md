# Partial V9 isolated entry diagnostic (not a balance acceptance)

The first four out of 18 exact 300-ms entry shards (288 of 1,296 matched cases) all passed technical source/geometry/command verification. Outcome counts: Normal 89 clears / 5 defeats / 2 alive unfinished; Bullet Hell 89 / 7 / 0; Bullet Hell ×2 84 / 12 / 0. Every failed/unfinished case in this partial sample is in two Orbital Defense entry packets, at the authored starting tier 3. This is not a result for the full campaign or all sectors.

## Real repeated contacts

Local diagnostic replays on the V9 gameplay source reproduced the exact recorded Normal Dive Screen Flare/Threadbeam and Bullet Hell/×2 Entry Sweep Pulse losses. All use the same fitting, physical game source, 18-tick decision FIFO, actual scene physics and original nonbanking pilot. Read-only projectile metadata identifies each physical origin:
- Normal Dive Screen Flare: same relief hull serial 2 in circuits 0, 1, 2, actual shot commits at 6.85, 14.60, 22.35 simulated seconds. Accepted hits remove tier 3→2→1→defeat at 23.15 s. This is repeated actual fire, not duplicate damage events or an invented hazard.
- Normal Dive Screen Threadbeam: first hit is physical diver contact, then same relief hull commits in circuits 0 and 1; defeat at 15.4 s.
- Bullet Hell Entry Sweep Pulse: relief hull serial 8 in circuits 0 and 2, plus a recurring dense gunner serial 1 in circuit 2; defeat at 24.2 s.
- Bullet Hell ×2 Entry Sweep Pulse: the relief/first dense gunner then another hull serial 5 in circuit 2; defeat at 16.633 s.

## Plasma Spreader alive unfinished, not defeat

Both mirrored Normal Dive Screen roots 240001/250001 reproduce 300.000 s alive unfinished, three of four hulls destroyed, one hit, tier 2. Last independent relief hull serial 2 remains 25 HP (source 28). Trace shows intermittent physical reentry and targetable windows; not a missing enemy, deadlock or infinite invulnerability. The original pilot directs continuous fire but did not make further damage. Sampled 77 targetable one-second observations per root show zero safety-target veto >20 px. The bounded 30-second/90% safety-veto risk policy never triggered, and reproduced the same outcomes; it cannot solve a moving-target lead problem.

Separate alternate aim-only planning diagnostics add 0.15 or 0.30 seconds to the existing projectile intercept horizon. All actual steering, fire and secondary command delays still pass through the original 18-tick FIFO, no stats/gameplay changes or artificial hits. Both roots cleared at 54.333 s with zero contacts in the +0.15 variant, and 62.083 s with two contacts in the +0.30 variant. These are diagnostic counterexamples demonstrating actual killability, not substitutes for the frozen reference or a justification to change its benchmark mid-run.

The complete frozen matrix must finish before selecting calibration changes. No per-packet or per-sector health/shot tuning is proposed from these partial data. Distinguish reference pilot aiming limitations from genuine recurring-enemy pressure. Raw diagnostic rows are archived separately from the benchmark.
