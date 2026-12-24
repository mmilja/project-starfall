# L07 — exact packet signature observation, RC7 Lab baseline

**Baseline:** PR #441 exact head `07288602a59adc4708be6fdcbd0ca37cf288d4dd`; same qualified gameplay source. No gameplay modifications. `ELab.choose` and `Lab.mount_encounter_spec` authorize actual packet receipt/seed/source; frame loop uses real player input and real engine `_physics_process`. No fake attack/health/timer/projectile state or spectator invulnerability. All cases assert paid packet receipt settlement, no terminal/bank, unchanged Lab and live profiles, and no Lab save file. These are isolated diagnosis flights, not general human player behavior or full release qualification.

## Why / what / how

The L06 careful full-sector flights destroyed several threats before their signature could commit. L07 deliberately withholds primary fire for the authored opportunity, observes real source/warning/commit or cancellation, then plays out the isolated paid packet using the existing S19-derived controller. This separates failure to observe a signature from a missing implementation. The targeted Interceptor case is an exception: ordinary primary input is aimed at the actual protected demo carrier so its real cone has actual pulses to intercept. Models/groups are selected because their mechanisms were unobserved, not to fill arbitrary sector quotas.

`L07 observation` JSON records exact seed, mode, packet, receipt, source signature, owner ID and actual entry/visibility, lane-lock draw-eligibility and timestamps, real projectile launch coordinates, actual mine/tether/rail states, production equipment events, outcome and receipt history. Headless warning eligibility is NOT framebuffer or human recognition. Existing `v25_horizon_tether_smoke.gd` applies source geometry across modes and `s13c_hive_equipment_demo_smoke.gd` checks committed interception and acquisition on actual campaign runs; this diagnostic uses the same production sources in the new isolated Lab. No separately invented simulator.

## 12 initial actual Normal cases — all passed

| Mechanism | Actual packet / numeric seed | Observed real signature | Clear / accepted contacts |
|---|---|---|---|
| Picket | r18_entry_patrol / 19001 | First visible 1.55s, locked tell 3.217s, named muzzle 3.95s, lead 0.733s; one bolt from (536,268) | 7.30s / 0 |
| Ghostwing | r20_2_1 / 19003 | Tell 2.167s, named launcher 3.0s, .833s sampled lead; three bolts, physical owner at (555,235) before launch | 8.60s / 0 |
| Dreadnought | r23_2_1 / 19006 | Tell 2.167s, named launcher 3.0s, .833s sampled lead; five bolts, physical owner at (570,235) before launch | 8.767s / 0 |
| Mine layer | r19_salvage_dive / 19002 | Real named mine deployed 2.8s, origin (184,288.8), active 3.6–4.1s | 9.417s / 1 (not attributed uniquely to mine) |
| Grappler + Scout anchor | r22_2_4 / 19005 | Both physical visible at 2.517s, owner (540,230), anchor (320,360); actual tether committed 3.7s. Ship x140 in source-designated safe lane | 8.0s / 0 |
| Rail, exact band immediately | r19_gantry_rail / 19002 + 45002 | Both mirror bands commit 2.4s, active 3.15s; starts far edge; 30 clear active ticks each | 7.5s each / 0 each |
| Rail, charge response immediately | same mirrored sources | Charge seen 1.6s, real link to projector before exact band; known safe lane reached before activation; 30 clear active ticks each | 7.5s each / 0 each |
| Rail, source canceled | r19_gantry_rail / 19002 | Ordinary primary destroys controller, actual cancellation 1.167s before charging; no imminent or active band | 6.6s / 1 (not rail contact) |
| Interceptor demo | r21_1_3 / 19004 + 45004 | Both seeds visible protected carrier, both actual activations at 6.85s and 9.25s remove four real primary projectiles per activation, one real committed equipment receipt each with `removed=4`; physical mirrored origins (237.667,328.667) and (482.333,328.667) | 9.5s each / 0 each |

**Conclusion:** Picket, Ghostwing, Dreadnought, Mine, Grappler and Interceptor are working via physical actual production commitments. The earlier L06 missing samples were caused by the scripted behavior (killed early/never presented a valid projectile in the cone), not proof of missing attack gameplay. Mine Layer's one accepted hit does not establish a mine collision; no source-specific loss event was recorded. No blanket HP, speed, or timing intervention justified by these observation cases.

## Gantry rail: delayed response on both mirrored exact sources

Production controller begins charging at 1.6s; source projector x505 / x215, y0, owner x505 / x215, y220. The current charge draw connects owner and projector with a dashed line; exact band first becomes visible at 2.4s when `current_rail()` returns it. The band is [290,720] or [0,430]; active starts 3.15s and lasts 0.5s. Our scripted mouse uses the actual steering speed (first immediate band response moves 392.727px over .75s, about 524px/s), not the separate conservative 400px/s legal witness speed. Immediate band-triggered movement clears, so the existing attack is not proved unavoidable. We compared the same real starting far edge and explicit .25s response delay, with only time of steering decision differing:

| Seed | Decision point | X at 3.15s activation | Actual overlapping active ticks | Clear active ticks | Accepted hit / end rank |
|---|---|---:|---:|---:|---|
| 19002 | exact band + .25s | 386.182 | 14 | 16 | 1 / 7 |
| 45002 | exact band + .25s | 333.818 | 14 | 16 | 1 / 7 |
| 19002 | charge start + .25s | 110 | 0 | 30 | 0 / 8 |
| 45002 | charge start + .25s | 610 | 0 | 30 | 0 / 8 |

Every delayed diagnostic cleared at 7.5s, zero harness failures. The ship is placed at far edge by normal steering input before the charge, NOT direct position assignment. The early response uses the exact authored escape lane as a diagnostic known destination; it is **not proof** that a player perceives the current center link or the new artwork. The 0.25s response delay is a chosen test input, not a measured human average.

**Supported narrow presentation intervention:** while an actual owned controller is charging, and its real owner/projector remain valid, show restrained dashed boundaries of the eventual exact width from the existing 1.6s charge cue, using the existing Core rail warning art (no label/rectangle-heavy redesign). Continue source link, preserve actual rail commit, active timing, hazard damage, budget, cancellation, and scope. No active fill before commitment. Clear pending preview on cancel/owner loss; never imply an absent source fired. This improves the precise cue from .75s to 1.55s before active time, without changing simulation. It addresses a real delayed-response scenario observed in both mirrored variants, but should still receive native visual/readability review. Future audit should observe the new actual preview predicate and verify no duplicate/ghost warning while active or after canceled charge, and compare the same two pinned seeds.

## Reproduction

```sh
Godot --headless --path game --editor --import --quit
Godot --headless --path game --fixed-fps 60 --script ../tools/l07_signature_observation.gd res://rc/private_core_entry.tscn
Godot --headless --path game --fixed-fps 60 --script ../tools/l07_signature_observation.gd res://rc/private_core_entry.tscn -- --l07-rail-delay
# use --l07-case=N for one exact case (0-based)
```

Pinned GDScript and compressed extracted actual JSONL accompany this report; raw process logs were retained separately. First run 12 cases; delayed run 4 cases. `l07_signature_observation.gd` now includes one additional cancellation-after-charge case, separately logged. Check explicit final status and error-free logs; outcomes alone do not prove subjective clarity, enjoyment, fair difficulty, Windows GPU rendering, accessibility, or human reactions. No gameplay change was made by this diagnostic.

Separate real cancellation-after-charge case 12 passed: input began at 0.95s; actual charging visible source at 1.6s, real primary damage destroyed the controller and emitted cancellation at 1.733s. No committed band, no active state; normal paid clear 6.6s with one unrelated accepted contact. This is important for hiding the pending width preview on source loss. All 17 observation flights including four delayed and one additional cancellation cleared with zero harness failures.
