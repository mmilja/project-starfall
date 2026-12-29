# Cycle 1 performance and UI evidence

Cycle one completed on both tracks at main `e3808dd0fa2490856bc3ddd585aecf499d031903` (tree `c349f26ad742be75df298edb5a4b511ae65a70f1`). This is not a Windows release or a claim about a player's own hardware. No game rules, balance, media or release constraints changed.

## Matched baseline and provisional comparison

Published RC7 L42 cyclic commit ce59c95793b1e68ed25870a6572e30959dd8ca00. ZIP SHA-256 b73f51841bb8866d486579fd8d903c3868c482139110fe54f0a77e290f3dd6aa; embedded and independently verified PCK SHA-256 31fc76d10647a2cd118f5e4d0fdb8b91ccbd4c88d4db2bf6ed81ff277f83bbad. The initial local full-cycle prototype assembled #485–493 including corrected tab sizing (PCK SHA-256 02f5b9cdd46d99534dfa8d9506cdba853386b327bd9e893462940310809fed35). It is not the final merged tree. The following headless Linux/Godot 4.7.2 pairs matched actual fixed source and Retry signatures, expected entry rank and unchanged generated history. 120 FPS cap; one observed pair each, not physical input-to-display latency.

| Mode/route | Start tier | Launch before → prototype | Retry before → prototype |
| --- | ---: | ---: | ---: |
| Normal Orbital Defense | 3 | 17.7 → 6.1 s | 18.2 → 5.3 s |
| Normal Final Armada | 9 | 33.9 → 10.5 s | 36.1 → 11.1 s |
| Expert Orbital Defense | 8 | 19.7 → 7.3 s | 18.6 → 5.7 s |
| Expert Final Armada | 14 | 47.7 → 16.1 s | 46.6 → 15.5 s |
| Bullet Hell Orbital Defense | 3 | 117.8 → 32.5 s | 119.1 → 28.9 s |

Additional component results: title menu callback 496→18 ms and 240 price lookups 1,118.6→30.4 ms with the same checksum; Test Lab selected request 2,218.716→0.041 ms (cold compile not improved); settings drag 60 saved changes→1 with live preview retained; repeated HUD 240 updates produced 240→1 draw events, no claimed FPS change. The batch-one exact source integrity matrix passed all 48 roots and 644 integrity assertions; actual UI/settings checks 2,485 assertions and zero settings drag failures. Full integrated checkpoint pending at this writing. Capped early-sector frame p95 unchanged broadly; no FPS gain claimed. After-return memory increased modestly in provisional samples, with 2 orphan nodes both before and after; use repeated transitions to test plateau rather than claim leakage.

## Hosted graphical Windows baseline and price-only step

All four native matrix shards in run 52528860090 passed actual paired signatures, retries and generated profile isolation. The candidate commit 3e1736ac63698f2c6336f50d5ca4b27e480d53b8 contains merged #485 price-only change and diagnostic tooling, **not all pending cycle-one improvements**. Same runner per pair, Windows ANGLE Microsoft Basic Render Driver software, not the player's hardware. Actual graphics and captures are available; no user GPU/FPS claim.

| Mode/route | Published launch (s) | Price-only launch (s) | Published campaign callback (ms) | Price-only campaign callback (ms) |
| --- | ---: | ---: | ---: | ---: |
| Normal Orbital | 23.8 | 24.1 | 879 | 30 |
| Normal Armada | 46.9 | 42.4 | 880 | 29 |
| Expert Orbital | 21.7 | 21.4 | 762 | 29 |
| Expert Armada | 56.5 | 55.9 | 757 | 30 |
| Bullet Hell Orbital | 84.7 | 83.6 | 489 | 18 |
| Bullet Hell Armada | 263.5 | 262.9 | 531 | 18 |
| Expert Bullet Hell Orbital | 67.2 | 67.2 | 500 | 19 |
| Expert Bullet Hell Armada | 198.2 | 198.6 | 521 | 18 |

The high launch cost is not corrected by price lookup alone. Normal fresh process-to-observed-ready log median 5.937→5.938 s (no gain); populated 6.437→6.078 s. Keep the environment and measurement definitions consistent. Complete the same matrix on the exact final cycle-one tree and use that result for the next cycle baseline.

## Remaining compiler bottleneck (temporary diagnostic only)

Actual batch-one head a19cc6f0ef4e9ab462dd31e4eeb78274bf4e491f with temporary timing wrappers only, no committed profiling code. Bullet Hell Orbital launch observed 30.740 s, Retry 26.302 s; two density compiles cumulatively 25.039 s, 5,602 geometry validations cumulatively 23.909 s (inclusive of ingress and validator checks), 5,602 ingress checks 9.465 s, 6,078 static witness validations 8.261 s, 697 source signatures about 1.974 s. Nested totals overlap and must not be added as independent wall time. Expert Bullet Hell Armada actual launch 65.478 s, Retry 66.161 s, 8,488 geometry validations 50.756 s including ingress 29.577 s and 13,778 static validations 16.228 s. These diagnostics exclude rendering startup as a major cause; they retain actual source authority and verify the resulting root.

Temporary experiment on Bullet Hell Orbital only: same-call path sample/visibility reuse, same ordered hull pair and integer ticks, unchanged rejection threshold, witness fixed grid-neighbor geometry, per-tick envelope list and min/max reuse. Exact actual entry and Retry source signatures matched; launch observed 25.651 s, Retry 21.348 s; ingress 4.988 s vs 9.465 s. Not committed, not a complete proof, and still too slow. Further inspect recursive prior pressure revision search in Bullet density derivation: current L42 starts by reconstructing revision 19, then 18 down to 8, on every independent compile; explore an offline exact parent-layout record keyed to the shipped inputs, keeping current-revision search, all variants/mirrors and full source checks intact, with original exhaustive derivation independently verified offline and fallback for unknowns. Never cache approval or skip current source validation. Require exact artifacts across all 48 certified roots, historical cases, nested tamper rejection and novel inputs. Repeat memory plateau test beyond cache capacity. This is investigation for the next sequential cycle, not an implemented change or authorization to revise source rules.

## UI observations and next-cycle backlog

Actual RC7 title has clear four navigation rows but substantial blank lower area; use existing static Ceramic ship art rather than new media. Campaign originally mixes modes and replay lists, corrected in #486. Actual legacy native package initially showed blank tabs despite preceding bounds tests; corrected proof artifact 18147621069 showed all four full captions, verified 21/21 full CI and merged. The legacy RC5 label is correct for that particular historical test artifact. Original actual Hangar has overly long detached path stack and buried launch; grouped actual equipment cards and prominent launch await integrated native capture. Original display settings show current resolution and proposed safe window sizes; groupings and captions first, clarify current/proposed labels without altering safe sizing or Keep/Revert. Practice uses plain dense briefing paragraphs, heading and redundant physical keys, and inconsistent pause opener; improve canonical vocabulary, visual hierarchy and icon-led guidance while keeping actual remap, skip/back, practice and Lab isolation. Current results and pause changes retain exact save/Retry/return and recovery behavior. Review the final exact native captures before further revisions, across modes, UI scales and accessibility options.


## Final integrated qualification

The five-scope integration [#495](https://github.com/mmilja/project-starfall/pull/495) passed [21/21 Windows checks](https://github.com/mmilja/project-starfall/actions/runs/52530843749). Final integration [#496](https://github.com/mmilja/project-starfall/pull/496) passed [21/21 Windows checks](https://github.com/mmilja/project-starfall/actions/runs/52534202005) after an isolated native Godot asset import access violation was retried without changes. Focused, actual UI and exact 48-root integrity checks also passed; no gate bypass. All ten original scopes #485–494 merged through the verified integration commits.

### Integrated native evidence

Candidate: exact head `7bc1b004945510382b7b614c7e0085b1c7cf4f9e`. Baseline: published RC7 L42 cyclic `ce59c95793b1e68ed25870a6572e30959dd8ca00`. Same hosted Windows machine per pair, Godot 4.7.2, software ANGLE renderer, generated history fixture. Not a measurement on the player’s hardware. No release produced.

Native run [52534202752](https://github.com/mmilja/project-starfall/actions/runs/52534202752) passed four of four shards, matching source signatures, entry tier, retry roots and signatures, and profile isolation for all eight pairs.

| Mode / sector | Tier | Launch (s), before → after | Retry (s), before → after | Menu callback (ms), before → after | Return (ms), before → after | Early-sector frame p95 (ms) |
|---|---:|---:|---:|---:|---:|---:|
| Normal / Orbital Defense | 3 | 15.7 → 5.3 | 15.3 → 4.8 | 547.4 → 27.4 | 662.7 → 59.9 | 22.2 → 22.1 |
| Normal / Final Armada | 9 | 28.4 → 8.4 | 28.4 → 8.0 | 545.6 → 30.3 | 585.9 → 75.1 | 21.1 → 21.6 |
| Expert / Orbital Defense | 8 | 16.1 → 5.5 | 15.0 → 4.8 | 599.3 → 27.5 | 649.5 → 84.4 | 22.8 → 23.5 |
| Expert / Final Armada | 14 | 42.7 → 12.0 | 41.2 → 11.6 | 599.8 → 27.9 | 658.2 → 78.4 | 22.4 → 23.1 |
| Bullet Hell / Orbital Defense | 3 | 149.3 → 42.4 | 142.3 → 40.3 | 776.9 → 37.8 | 815.3 → 86.1 | 21.1 → 21.1 |
| Bullet Hell / Final Armada | 9 | 465.5 → 119.8 | 462.4 → 118.6 | 862.7 → 37.6 | 806.0 → 90.3 | 25.3 → 25.7 |
| Expert Bullet Hell / Orbital Defense | 8 | 81.6 → 23.2 | 79.8 → 20.9 | 592.2 → 27.2 | 645.6 → 66.0 | 23.9 → 24.0 |
| Expert Bullet Hell / Final Armada | 14 | 241.8 → 63.3 | 240.3 → 62.1 | 596.6 → 27.2 | 654.9 → 69.1 | 23.3 → 23.1 |

The launch gain is real, but the worst Bullet Hell Final Armada pair is still nearly two minutes. Frame p95 is broadly unchanged in the early capped sample; no FPS improvement or leak conclusion. Startup is not substantially improved. Investigate actual source preparation, not display settings or decreasing gameplay complexity.

## Native presentation review

Campaign tabs and actionable captions are visible, and the equipment cards, settings grouping, practice HUD and pause actions are readable. The alternative-mode Hangar still floats over the previous Campaign screen, with a large scroll column and visible background controls at the edges. This is a cycle-two defect, not a fully polished UI. The title and pause screens have excess empty space; the practice key label still exposes the physical-key suffix. All four mode screens require better consistent shell/layout and scale/focus review.

## Next cycle performance direction

Historical recursive predecessor layout reconstruction is the next major bottleneck. Offline prototype used exact original historical layout data, preserved current revision search/proofs, and cut local Bullet Hell Orbital launch to roughly 9s and Expert Bullet Hell Final Armada to roughly 21.4s. These are exploratory Linux results, not merged or qualified. Recompute the table independently, verify duplicate keys across roots, compare all 48 original source and receipt manifests, preserve live validation and fallback. Optimize geometry only with identical witness ordering/thresholds. No changes to gameplay, safety checks, qualification limits, or asset provenance.
