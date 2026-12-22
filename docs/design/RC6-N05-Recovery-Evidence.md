# RC6 N05: source census and conditional recovery model

Game baseline RC5 0225e01, pinned Godot 4.7.2. Actual census: **384 authoritative current Lab sources**, 16 fixed roots × four modes × six original sectors. 48 independent eight-row receipts completed with zero failures, exact expected IDs, unique lethal actor/token identities, source signature, rank target grid and no profile banking. Each row emits actual source-calculated basis-point odds per tier; this is not a simulation of player skill.

| Sector | Normal q | Expert q | Bullet Hell q | Expert Bullet q | Rank opportunities Normal / Expert family |
|---|---:|---:|---:|---:|---:|
| Orbital | 720 | 765 | 875 | 1090 | 19 / 21 |
| Colony | 841 | 862 | 1033 | 1338 | 17 / 19 |
| Crimson | 831 | 871 | 1180 | 1644 | 15 / 17 |
| Hive | 1128 | 1196 | 1542 | 2114 | 17 / 19 |
| Horizon | 1356 | 1428 | 1891 | 2566 | 17 / 19 |
| Armada | 1477 | 1560 | 1896 | 2444 | 15 / 17 |

Each listed q and opportunity count was constant across these 16 roots; source manifests and token positions still vary. This updates the historical Normal Q03 q values in the initial audit. Bullet Hell changes paid pressure, not the finite corresponding rank token count. Expert Bullet Armada's q plateau below Horizon is source-derived, not proof of weaker human difficulty.

## Explicit hypothetical scenario model

23,040 probability rows (384 × 3 collection assumptions × 5 contact schedules × 2 offer resolution policies × 2 entry scopes) completed with probability conservation and deterministic unit cases including pending suppression, pity, cap and fatal tier one. Treat independent loot rolls as Bernoulli at source basis-point thresholds; every nominated lethal source is assumed eligible/reached. Collection assumed 50/75/100%. Hits are **hypothetical accepted unshielded contacts**, not measured incidence. Immediate vs one-token-pending resolution (the next source suppressed and then offer collected/missed) isolates a timing sensitivity, not a real pickup lifetime. Boss component recovery and shields omitted. Uncollected offered pickups reset pity, exact source cap and floor/carry authority modeled. No live drop parameter changes. Counts and percentages below average probability distributions equally over the 16 source roots; rank percentiles conditional on survival. Do not treat them as empirical success rates.

### Illustrative campaign, 75% collection, one middle contact per sector

| Sector | Normal immediate P10/50/90 | Normal one-token pending P10/50/90 | Expert immediate P10/50/90 | Expert one-token pending P10/50/90 |
|---|---|---|---|---|
| Orbital | 6/7/9 | 5/7/8 | 10/11/12 | 10/11/12 |
| Colony | 8/9/10 | 7/8/9 | 12/13/15 | 12/13/14 |
| Crimson | 9/10/11 | 8/10/11 | 14/15/16 | 14/15/16 |
| Hive | 9/11/12 | 9/10/12 | 15/16/18 | 15/16/17 |
| Horizon | 10/12/13 | 10/11/12 | 16/17/18 | 16/17/18 |
| Armada | 11/12/13 | 10/12/13 | 16/17/19 | 16/17/18 |

The corresponding Bullet distributions were nearly identical in this scenario because token quantities match; real projectile density and collection/contact rates may differ. Normal Orbital below its expected target T8: 53.5% immediate and 87.4% one-token pending under this exact scenario. That is a potential early recovery timing question, not proof of starvation; this model excludes the actual below-target boss recovery and only represents the declared hypothetical contact schedule. Actual scripted prior/Q14 low-entry controls clear. A 50% collection, three early unshielded-contact stress case in Normal Orbital yields ~55.9% immediate and ~80.9% pending fatal probability in the simplified model: this is an intentional extreme sensitivity, not measured odds of a player dying. No protected floor or extra life.

### Final Armada, contiguous campaign sensitivity

| Scenario | Normal P10/50/90 | Normal below target | Expert P10/50/90 | Expert below target |
|---|---|---:|---|---:|
| 100%, no contacts, immediate | 13/14/16 | 0.0% | 18/20/21 | 0.0% |
| 75%, one middle, immediate | 11/12/13 | 0.6% | 16/17/19 | 0.1% |
| 75%, one middle, one pending | 10/12/13 | 1.6% | 16/17/18 | 0.3% |
| 50%, two clustered, one pending | 8/9/10 | 61.3% | 13/15/16 | 45.0% |

Near-perfect theoretical final cap chance Normal T20 ≈0.000535% in the 100%-collection/no-contact scenario (rounded); Expert T30 numerically negligible. Keep rare high-tier ceilings. The model supports a strong late carry incentive and situational early loss/recovery, not a blanket 25% curve change. For N13, compare actual attained rank, paid source schedule, offers, and contact time from N04 after final tuned mechanics; only adjust early source timing or curve if starvation/saturation is reproduced under actual controlled cases. No difficulty-adaptive manifests, no automatic nonphysical grants, no changes to permanent equipment or campaign authority.

## Reproduce

From the exact RC5 source/game tree, import using Godot 4.7.2. Each optional source run uses `tools/rc6_evidence.py run --card N05 --script tools/n05_recovery_census.gd` with private entry scene and `-- --n05-case=mode:sector:root_start:root_count`. Enumerate 4 modes, 6 sectors, starts 0 and 8 with count 8. The direct full script (no selector) also emits 384 rows but can take much longer and is not required CI. Combine complete receipts against the explicit 384 IDs `source/<mode>/<sector>/<101..116>` (not partial logs). Serialize the verified combined rows back to N05 row JSON lines and completion marker for the offline `tools/n05_recovery_model.py`; that model rejects incomplete/duplicate census and keeps its output explicitly separate from actual source rows. Do not place all optional shards into required per-PR CI.
