# Combined parallel native benchmark

Status: **diagnostic result, not release qualification**. On the unchanged RC7 L42 cyclic game tree, the combined pipeline reproduced the known Hive Bullet Hell pacing failure while all five dedicated progression probes passed. No gameplay, balance, pacing limit or required release verifier changed.

## Exact evidence

- [Workflow 52193542924](https://github.com/mmilja/project-starfall/actions/runs/52193542924), test and packaging source `1e3e6f885a7ea5db32c6f7b71b0bf7142c02d967`; game tree `f88ae3b0e51aadf80b2a043db747ed433ea604e8`.
- One actual Windows package artifact 18009656436, inner ZIP SHA-256 `b240eb440bc3da2a3ba626746cb05764423398b8064619a3c77e51b98b6c37dd`; PCK SHA-256 `142208c7c145781ca3517cfd0f0220738c67f3dc4bdaec3d12faee94070c8229`. Native entry, audio checks, and generated-only review of all 1,055 shipped imports passed.
- Verified all 30 artifact ZIP digests, the exact inner package and PCK, the 24 distinct raw sector logs against the source seed bank and authored entry tiers, all 23 successful receipt JSONs by rerunning the receipt parser, and all five progression receipt JSONs against their raw logs and exact pinned reference. The failed Hive case did not produce a success receipt.

## Performance

| Measure | First sector-only benchmark | Combined sector and progression benchmark |
|---|---:|---:|
| End-to-end wall time | 17:04 | **18:56** |
| Total runner time | 101.07 min | 135.18 min |
| Actual sector cases | 24 | 24 |
| Progression cases | 0 | 5 |
| Actual exported package build and checks | Included | 3:16 |
| Longest job | Final Armada Bullet Hell, 11:18 | Bullet Hell progression, 15:18 |
| Aggregate job | Included | 0:14 |

The previous serial native campaign simulation alone took about 3:35; the combined critical path is approximately 91% shorter. This is not a like-for-like flight count: the new diagnostics independently fly the sectors at their minimum entry tiers and separately exercise four actual current transitions, rather than sequentially flying 24 stages with carried tiers. The one-time historical reference took about 109 minutes and is pinned as test-only data; it is not repeated in each run.

## Actual sector results

| Sector | Mode | Entry | Simulated s | Quiet s | Wall s | Result |
|---|---|---:|---:|---:|---:|---|
| crimson_nebula | bullet | 8 | 383.917 | 3.533 | 457.643 | Pass |
| crimson_nebula | expert | 13 | 339.117 | 3.617 | 94.788 | Pass |
| crimson_nebula | expert_bullet | 13 | 398.017 | 3.633 | 437.563 | Pass |
| crimson_nebula | normal | 8 | 369.483 | 3.533 | 59.829 | Pass |
| dead_colony | bullet | 6 | 297.400 | 2.783 | 256.927 | Pass |
| dead_colony | expert | 11 | 278.183 | 5.917 | 48.186 | Pass |
| dead_colony | expert_bullet | 11 | 295.967 | 2.750 | 222.416 | Pass |
| dead_colony | normal | 6 | 273.750 | 5.917 | 63.382 | Pass |
| event_horizon | bullet | 9 | 389.117 | 3.333 | 709.508 | Pass |
| event_horizon | expert | 14 | 373.383 | 3.533 | 61.984 | Pass |
| event_horizon | expert_bullet | 14 | 465.717 | 4.250 | 346.835 | Pass |
| event_horizon | normal | 9 | 354.783 | 3.267 | 57.477 | Pass |
| final_armada | bullet | 9 | 374.267 | 3.467 | 391.524 | Pass |
| final_armada | expert | 14 | 357.883 | 3.417 | 80.967 | Pass |
| final_armada | expert_bullet | 14 | 428.967 | 5.167 | 457.220 | Pass |
| final_armada | normal | 9 | 353.683 | 3.183 | 67.919 | Pass |
| orbital_defense | bullet | 3 | 253.700 | 3.250 | 188.041 | Pass |
| orbital_defense | expert | 8 | 211.917 | 3.067 | 27.285 | Pass |
| orbital_defense | expert_bullet | 8 | 255.850 | 2.983 | 117.811 | Pass |
| orbital_defense | normal | 3 | 230.550 | 3.250 | 26.121 | Pass |
| the_hive | bullet | 8 | 369.400 | 8.017 | 709.718 | Pacing fail; cleared |
| the_hive | expert | 14 | 334.067 | 2.417 | 89.193 | Pass |
| the_hive | expert_bullet | 14 | 366.700 | 2.017 | 534.168 | Pass |
| the_hive | normal | 8 | 355.950 | 2.417 | 76.192 | Pass |

All **24/24** cleared, with 23/24 sector checks passed. All twelve paired-mode duration differences remained within 25% (maximum 24.729%); all twelve paired density comparisons passed. 1,705 cyclic repeats and 4,008 attributable hostile bolts were recorded across six source kinds. The sole case failure exactly reproduced the first benchmark: Hive Bullet Hell at tier 8, 369.400 seconds, 8.017 seconds quiet, 72 repeats, 142 bolts, 6,211 settled source budget. The six-second requirement remains enforced. The combined aggregate correctly failed closed.

## Dedicated progression

All five current progression cases passed on the same freshly exported package, with no errors and no normal-profile changes.

| Case | Actual probe wall time | Evidence |
|---|---:|---|
| Contracts | 3.816 s | 20 historical contiguous rank links validated; unlock, cold reload, record-rejection contracts |
| Normal | 133.513 s | Actual Orbital clear; failed save and Retry Save; actual standalone Dead Colony clear cannot advance; actual Continue and Retry retain correct rank |
| Expert | 93.211 s | Actual first clear, Continue/Retry; origin, carried rank, shield reset |
| Bullet Hell | 889.200 s | Actual first clear, Continue/Retry; origin, carried rank, shield reset |
| Expert Bullet Hell | 488.221 s | Actual first clear, Continue/Retry; origin, carried rank, shield reset |

Four actual current continuation/Retry transitions are **not** twenty new actual transitions. The 20 historical links come from the separate pinned serial reference; they are validated under current production record rules and not counted as current gameplay evidence. A Normal-only probe cleanup leak from the first standalone test was resolved by entering the real standalone scene, flying it, and cleaning it up; the new Normal probe passed with no leak suppression. The historical fixture remains isolated from runtime game assets and ordinary player profiles.

## Decision

Keep the independent opt-in diagnostic available for rapid testing. Keep the existing serial release verifier required until the new independent minimum-entry pacing issue has been resolved and the replacement qualification protocol is explicitly adopted. Do not waive the six-second limit, change game balance before the owner’s playtest, or publish another package. These results establish repeatable performance and expose a genuine gameplay issue, rather than prove the old and new procedures equivalent.
