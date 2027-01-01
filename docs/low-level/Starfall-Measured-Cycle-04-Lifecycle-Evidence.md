# Measured cycle 04 — natural actor persistence, retreat, and return ancestry

## Scope

Optional diagnostic evidence, not a balance change or new release gate. Exact cumulative **unqualified** C3 candidate `cac2dd6bdae824bb4031c7fc158d66c645e9683d`, tree `a91ba1c3049339a33c0151352a8608098f8e6726`, game tree `51f8d24cda88cee140f92db1a1adc21fe2ca9d77`. Matching Godot 4.7.2 stable official `ed1daf0bf`, Linux headless private Core Lab source path; no native Windows/export claim. Actual authored starting tiers, natural physical spawns and recovery, existing certified full cyclic route revision 20. The existing primary/steering reference retains the approved 18-tick (300 ms) decision FIFO. All cases stop at actual boss entry (or would distinguish genuine defeat/censor before entry), not a full-sector clear. No injected actor, kill, HP, tier, shield, recovery or career reward. The 1,200 simulated-second ceiling is an observation bound, not a kill or game timeout.

## Four ordinary actual prefix flights

| Mode/route; root; pilot style | Entry→end tier | Boss-entry time | Arrivals | Kills / formation withdrawals / formation path exits | Return legs / completed repeat | Accepted hits during return | Physical bolt commits / player contacts |
|---|---|---:|---:|---|---|---:|---|
| Normal Hive 1801 priority | 8→8 | 341.950s | 212 | 188 / 19 / 5 | 64 / 56 | 119 | 81 / 1 |
| Normal Hive 1801 careful | 8→9 | 358.833s | 212 | 190 / 17 / 5 | 64 / 55 | 126 | 85 / 1 |
| Bullet Hell Event Horizon 1802 priority | 9→7 | 456.867s | 213 | 213 / 0 / 0 | 139 / 126 | 179 | 367 / 10 |
| Expert Final Armada 1803 priority | 14→15 | 461.617s | 196 | 188 / 5 / 3 | 109 / 104 | 95 | 221 / 2 |

4/4 reach boss entry; 833 actual actor arrivals, 779 kills, 41 formation withdrawals and 13 formation path exits. All actual actors have one disposition before their wave clears; no independent cyclic actor exited as a reserve retreat. All observed returns preserve serial identity, authored entry endpoint and HP ledger: 376 return legs, 341 complete repeats, 35 killed during return, 519 accepted hit events during return. Every observed return's ending HP equals its last real return hit's resulting HP (or start HP if no return hit). The selected sample observed no return HP healing/reset; this is not a universal prohibition on authored repair outside the sample. `end_position` is meaningful for physical exit/withdrawal; the kill/panel entry uses a placeholder because the defeat signal itself only supplies serial. No claim of actual kill coordinates from that field.

There are 30 arrived lower-side Needle/Wraith actors (source entry at or below y684; classification follows the current field's ship offset), 33 sampled return legs from those actors, 4,743 observed forward-targetable ticks in aggregate, shortest witnessed leg 96 ticks (1.600s). All 30 lower-side actors eventually died; 30 of those return legs ended in kills, three re-entered. `forward_targetable_ticks` means visible full hull center inside the field, currently admitted `can_damage` and above the actual player y position, not a guarantee of aim, travel time, collision or human reaction. Each sampled tick belongs to one return leg, not a count of shots or damage. There were 754 sourced physical bolt commits, 219 actual enemy-muzzle commits from a live actor whose cycle index was >0, and zero such commits while the actor was returning. Nonactor and committed tails remain separate; this does not assert every rail, mine or body's attack is a bolt. Four prefixes had 14 accepted player contacts, no repeated accepted contact ID. These counts do not prove avoidability of any individual hit.

## Physical finite return and convoy ownership

The Hive matched pair has identical source signature, certificate (24 certified packets) and paid Q4898. Both routes physically withdrew the visible original `r21_3_1_left` serial 83; the actual later `r21_3_4` reserve admitted exactly three new serials 107, 108, 110, with that original serial. No independent return leg minted a reserve actor. Each Hive route had three convoy deployments and six distinct child arrivals, born at the actual admitted child origins (including the Brood Carrier's offset bays), linked to the unique original convoy serial. All six physical deployment records and twelve child arrivals across the two runs reconcile; no fabricated reinforcements or duplicate paid slots. The Horizon BH and Armada Expert original reserved actors were killed, so the exact later reserve remained unused and its target slot never arrived. Actual paid Q settled 7339/7339 and 6799/6799 respectively (28 and 27 certified packets). An unused reserve preserves the pre-paid source budget; its absent physical actor does not imply a cheaper authored receipt.

## Separate same-source tactical counter

One additional Hive 1801 priority flight explicitly targets the nominated reserve escort with the existing exclusive-priority test option. It retains the full ordinary route source, fit, reaction and mode. It reaches the boss in 338.533s with zero accepted player contacts, but still does **not** prevent the reserve: the left escort takes zero hits, keeps 4/4 HP, commander is killed at step 7397 and escort withdraws at 7451. Three later returns remain. A repeat with the optional source-window observer produced the exact same receipt after removing only the added telemetry. It observed the escort for 124 ticks, visible/targetable/above-player for 86, 49 targetable ticks before withdrawal (0.817s), 54 withdrawing ticks and zero visible relay-blocked ticks. Thus this instance is not explained by a protected/invisible escort during those 49 ticks; source flight timing, projectile travel, targeting and the command lag may interact. A 300ms input lag consumes a substantial part of that early window; pre-aim or another equipment/priority choice is not tested, so do not equate this with unavoidable failure. Do not infer this is a design fault from one policy comparison. The independent killed/unused branches in Horizon and Armada remain different contexts, not matched controls. Counter and repeat excluded from ordinary counts. No production pilot, enemy rule, tier/HP, mode scaling or gate changed.

## Playback

Import with absolute matching engine path, use unique isolated HOME and XDG data/config/cache directories per run, retain stdout and process exit status. From repository root:

```sh
"$GODOT" --headless --editor --path game --import --quit
# i=0..3, each isolated, then repeat independently
"$GODOT" --headless --path game --script "$PWD/tools/measured_cycle04_lifecycle_probe.gd" res://rc/private_core_entry.tscn -- "--cohort=$i"
# separate tactical priority and read-only source-window repeat
"$GODOT" --headless --path game --script "$PWD/tools/measured_cycle04_lifecycle_probe.gd" res://rc/private_core_entry.tscn -- --cohort=0 --reserve-counter=kill
"$GODOT" --headless --path game --script "$PWD/tools/measured_cycle04_lifecycle_probe.gd" res://rc/private_core_entry.tscn -- --cohort=0 --reserve-counter=kill --source-window=1
```

Archived receipt set `docs/design/evidence/measured-cycle04/Lifecycle-Receipts.tar.xz`, SHA-256 `0bebe30368e16aa068130e0bf90eff585656ec727265142a07294e9e72a02b53`. Contains initial `final-0..3`, `repeat-0..3`, `counter-0`, `cause-0` logs and exit statuses only. All 10 actual processes succeeded. Initial observer closures caused shutdown resource warnings after successful completion; disconnecting all callbacks prior to teardown removed them; all four ordinary JSON rows then reproduced exactly. Initial diagnostic parse-only unsuccessful invocation was corrected before the genuine cohort and contributes no row. Extra counter switch and source-window option are opt-in only; first ordinary and repeat rows were recorded before those additions. The source-window repeat preserves every existing counter fact. JSON `timeout` from the existing reference is a generic non-clear flag, not a terminal result: this probe's explicit `status` is `boss_entry` in all four ordinary and the counter, never recorded as a defeat or full clear.

```sh
mkdir -p "$OUT"
tar -xJf docs/design/evidence/measured-cycle04/Lifecycle-Receipts.tar.xz -C "$OUT"
python tools/measured_cycle04_lifecycle_report.py --logs "$OUT"
PYTHONDONTWRITEBYTECODE=1 python -m unittest discover -s tools -p 'test_measured_cycle04_lifecycle_report.py' -v
```

17 unit checks passed, including 16 actual-receipt negative controls for actor identity, HP conservation, same-serial re-entry, completed dispositions, nested return opportunity, forbidden active-return muzzle commit, source matching, convoy child, paid reserve, false clear and command delay. This adds reproducible, authenticated natural prefix evidence, not a substitute for complete boss qualification, campaign progression, human playtest, or all-mode/weapon balancing. No source under `game/` changed, no new mandatory CI schedule, and no retry of unrelated denied fixes.
