# Starfall post-C25 automated gameplay validation

This is the optional gameplay track, independent of production changes and the existing consolidated 25-cycle qualification. Source checkout `f9228b82edb94f5be9869e4607e6629eab85b38a`, exact unchanged game tree `5897e2180acefe8c4491aa557a865d309faa361f`, pinned Godot `4.7.2.stable.official.ed1daf0bf`. The optional diagnostic tooling was independently published on the uniquely scoped branch at `f0273c86e686fc6e2e0fc4d2b3a3a27a8223e110`, with the same game tree. No hosted CI or release was triggered. No production code, generated assets, required assertions, difficulty thresholds, starting-tier ladder, approved 300 ms baseline, or balance settings were changed.

## Why this test

The prior L40 comparison predates the current cyclic source, while the existing L22 cyclic option explicitly limits reaction comparison to 300 ms. The two deliberately selected historical weakness packets (`r18_dive_screen` with Flare at Orbital entry tier 3; `r21_4_3` with Plasma Spreader at Hive entry tier 8) receive two exact roots, each shared across Normal, Bullet Hell, and Bullet Hell ×2 with 0/150/300 ms decisions. They use actual compiled and admitted L42 cyclic Lab scenes, real fixed-step physics, Stock support, zero carried-in shields, the established threat pilot and geometry-aware primary aiming. Every delayed input follows the existing FIFO. The diagnostic emits exact packet signatures, actual actor and tuning census, hazard census, admission certificates, accepted contact receipts, observed pressure, and time with a live damageable target but no accepted hit or kill. The report rejects incomplete/duplicate triplets, mismatched source or fit, bad derived-mode lineage, reaction inconsistencies and impossible physical contact receipts. A finite 180-second simulated packet observation horizon classifies an unfinished result, never a defeat or a process timeout.

Run the optional tooling after checking out a committed version of these files (fresh output folder; one or up to four independent workers, no shared user profile):

```bash
python tools/post_c25_matched_latency_run.py --godot /path/to/Godot_v4.7.2-stable --out /fresh/output
python tools/post_c25_matched_latency_report.py --logs /fresh/output --out /fresh/summary.md \
  --source "$(git rev-parse HEAD)" --game-tree "$(git rev-parse HEAD:game)"
python -m unittest discover -s tools -p test_post_c25_matched_latency_report.py -v
```

A single triplet may be requested with `--case 0 0 0`; report it using `--partial` and do not claim matrix completion. The default serial runner was exercised on that exact case in a fresh staged archive of committed game and tooling; all three emitted JSON row lines were byte-for-byte identical to the earlier independently run sample. Parallel worker throughput was not measured. The five Python tests passed (including 11 receipt mutations, missing/duplicate delays, early censor and four derived-parent mutations). The actual 36-flight study used the same pinned source and committed probe bytes, isolated profile locations and a sequential shell loop. The raw archived matrix and source metadata reproduce the report with its original source identity.

## Observed matrix

All rows use the same certified packet, source roster, initial sector tier and Stock support within each triplet. Only the diagnostic command delay differs (0 ms direct branch, 150/300 ms FIFO). No injected damage/shields, no banking or retuning.

Clear/defeat/unfinished are separate outcomes. A clear at another delay is evidence for the existence of a successful automated execution for that cell; a contact difference is sensitivity, not proof about an individual contact or an unavoidable hazard. Unfinished runs are censored at 180 simulated seconds. The no-progress interval observes consecutive ticks with visible damageable targets and no accepted enemy hit or kill; it is not, on its own, evidence of a game lock.

| Cohort / root / mode | 0 ms outcome / hits / seconds / bolts | 150 ms | 300 ms | Maximum live no-progress seconds (0/150/300) |
|---|---|---|---|---|
|orbital_defense / 240001 / Normal|clear / 0 / 31.900 / 8|clear / 0 / 55.367 / 11|defeat / 3 / 23.150 / 7|1.517/1.450/1.500|
|orbital_defense / 240001 / Bullet Hell|clear / 0 / 39.917 / 15|clear / 0 / 69.950 / 19|defeat / 3 / 38.650 / 21|1.367/1.467/2.333|
|orbital_defense / 240001 / Bullet Hell ×2|clear / 0 / 39.917 / 23|clear / 0 / 69.950 / 27|defeat / 3 / 38.650 / 33|1.367/1.467/2.333|
|orbital_defense / 250001 / Normal|clear / 0 / 31.900 / 8|clear / 0 / 55.367 / 11|defeat / 3 / 23.150 / 7|1.517/1.450/1.500|
|orbital_defense / 250001 / Bullet Hell|clear / 0 / 39.917 / 17|clear / 0 / 63.167 / 20|defeat / 3 / 38.650 / 21|2.033/2.033/2.333|
|orbital_defense / 250001 / Bullet Hell ×2|clear / 0 / 39.917 / 25|clear / 0 / 63.167 / 30|defeat / 3 / 38.650 / 33|2.033/2.033/2.333|
|the_hive / 240004 / Normal|clear / 0 / 102.317 / 45|clear / 0 / 172.050 / 74|defeat / 8 / 69.450 / 35|2.083/2.550/2.533|
|the_hive / 240004 / Bullet Hell|clear / 0 / 93.833 / 59|clear / 0 / 163.533 / 84|defeat / 8 / 77.200 / 55|2.083/2.533/2.533|
|the_hive / 240004 / Bullet Hell ×2|clear / 0 / 93.833 / 75|clear / 0 / 171.633 / 99|defeat / 8 / 61.700 / 61|2.083/2.533/2.533|
|the_hive / 250004 / Normal|clear / 0 / 94.233 / 46|clear / 0 / 163.883 / 73|defeat / 8 / 69.450 / 37|2.083/2.533/2.533|
|the_hive / 250004 / Bullet Hell|clear / 0 / 93.833 / 59|clear / 1 / 156.067 / 81|defeat / 8 / 84.950 / 56|2.083/2.550/2.533|
|the_hive / 250004 / Bullet Hell ×2|clear / 0 / 94.567 / 71|clear / 0 / 171.633 / 97|defeat / 9 / 69.450 / 60|2.083/2.533/2.533|

| Latency | Flights | Clears | Defeats | Unfinished | Contacts | Absorbed | Bolt commits |
|---:|---:|---:|---:|---:|---:|---:|---:|
|0|12|12|0|0|0|0|451|
|150|12|12|0|0|1|0|626|
|300|12|0|12|0|67|0|426|

### Accepted unshielded damage by cause

- 0 ms: {}
- 150 ms: {'Incoming shot': 1}
- 300 ms: {'Incoming shot': 67}

12/12 triplets vary in outcome; 12/12 vary in accepted unshielded contact count; 12 cells that do not clear at 300 ms have an observed clear at lower latency.
This is a bounded diagnostic on two historical fragile formations; it is not a representative six-sector difficulty denominator or a human success rate.

## Separate strategy and grouped-enemy witnesses

Do not blend these four additional flights or the three repeated reproducibility flights into the 36-flight matrix.

| Scenario | Actual strategy | Result | Unshielded contacts | Seconds |
|---|---|---|---:|---:|
| Orbital `r18_dive_screen`, root 240001, T3 Flare, Normal, 300 ms | Aim forecast lead +0.15 s | Clear | 0 | 55.567 |
| Hive `r21_4_3`, root 240004, T8 Plasma, Normal, 300 ms | Aim forecast lead +0.15 s | Clear | 6 | 55.150 |
| Hive `queens_corridor`, root 240004, T8 Plasma, Normal, 300 ms | Commander priority | Clear | 0 | 4.533 |
| Hive `queens_corridor`, same source/fit | Escort priority | Clear | 0 | 4.550 |

The first two are independent sensitivity interventions using the existing `entry_formation_counter_diagnostic.gd` test entry (with `--lead=0.15 --carry=0 --policy=threat`; all actual delayed commands still execute at 18 ticks). Their certificates exactly equal the corresponding matched baseline source certificates. Those baseline cases died at 300 ms with 3 and 8 unshielded contacts respectively; these same-source, same-tier counter flights clear without injected shields. That proves a successful execution exists under this diagnostic policy and approved latency; it does not establish that each individual baseline contact was avoidable. The Hive counter remains narrow-margin (six accepted hits from tier 8). Do not retune the whole game to a deliberately selected weak combination.

The conductor-group control was separately verified by `post_c25_group_census_probe.gd`: the actual compiled packet has one group (`corridor_signal`, escorts `corridor_first` and `corridor_second`), five actor slots, and source signature `fc09c22c03e526ae41152447629d21b51c6d829d087eb03896b1ad691375d5ef`. Both real strategy flights used `entry_formation_counter_diagnostic.gd` with `--route=the_hive --packet=queens_corridor --root=240004 --rank=8 --primary=plasma_spreader --mode=Normal --lead=0 --carry=0`, varying only `--policy=commander`/`--policy=escort`. Both killed all five actors, with no exits, no fallback, no hits, no banking and equal source certificate. No claim is made about all group layouts or a comparative strategy advantage from a one-root 0.017-second difference. All four flights passed the existing independent 300 ms and accepted contact receipt validators.

## Progression contract on exact C25 export

The existing `package_rc7_l42_cyclic.py --pack-only` path passed the actual matching-editor local entry smoke. Exported PCK SHA-256 `b854e15d7f2da38f02e25d14b8a2e66627667582c4bc5441e6be09a072f7982e`. The pinned project-generated historical profile SHA-256 `183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b` was opened through the current `rc7_parallel_progression_smoke.gd` `contracts` entry in fresh isolated user data. All 9 receipt flags passed, including mode unlocks, exact cold reload, forged or malformed predecessor rejection, and untouched ordinary profile. All 20 historical contiguous rank links (5 each Normal, Expert, Bullet Hell and Expert Bullet Hell) validated, **not** 20 newly flown transitions. This is a local headless exported-pack result, not a native Windows or human playthrough. No new progression mutation was justified.

## Outcome and boundaries

The evidence supports keeping the original 300 ms calibration unchanged and improving diagnostic interpretation: accepted damage is conditional on the pilot's exposure/strategy; higher physical bolt pressure need not increase accepted contacts. No automatic difficulty or health change is justified by this deliberately selected sample. Use independent matched roots and alternative strategies to investigate any future outlier, and retain separate outcomes for defeat, censor and successful clear. Full campaign qualification, native performance, and human enjoyment/readability are outside this optional study.

Raw evidence: [`Matched-Latency-Receipts.tar.gz`](../design/evidence/post-c25/Matched-Latency-Receipts.tar.gz), SHA-256 `9778d7cca5fd6e6469c256901301a8a3de451fd48525190b2953da55a0381bd9`. Includes all 12 matrix logs and source/engine metadata, the independent repeated triplet, the actual group census, four additional strategy flights, and exported progression contract receipts; no player profile or runtime asset is archived. Extract and point the report at `receipts/` with the original source and game-tree SHAs above.
