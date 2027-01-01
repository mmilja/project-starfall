# Starfall measured cycle 01 — actual group policy and progression

Exact merged baseline #600 `7d24f3198091d33ac2bf52a216ce34d3aef891d2`, tree `1fcbe728854f6f4e8df2082144ed15d3f44aca88`, game tree `0ba1c5b3c4428f7b998afe2826e43b7a17f193f1`, matching Godot `4.7.2.stable.official.ed1daf0bf`. This is the independent optional gameplay evidence stream, not a balance change, CI bypass or Windows release. No files under `game/` or required CI workflows are changed.

## Why this scope

The previous matched reaction study deliberately picked two historically fragile mixed-enemy packets. This cycle expands actual formal conductor-group coverage to Hive `split_brood` (two groups, T8, Pulse/Crossline, Normal and Bullet Hell ×2 diagnostic) and Final Armada `relay_wall` (one group, T14, Warden Plasma/Threadbeam, Expert and Expert Bullet Hell). Each source is admitted through the actual private nonbanking L42 cyclic Lab scene and its actual certificate; zero starting shields and Stock support are fixed, and each primary is flown with real commander-first and escort-first priority. All ordinary decisions retain the approved 300 ms (18 ticks) latency. The four mode IDs include the opt-in ×2 diagnostic, not full coverage of every playable difficulty or every encounter.

The new observer independently pairs actual linked announcement with the same live escort and coordinator instance, checks the authored lead, pairs every linked-fire signal with exactly one real hostile bolt with the identical threat object, source time and physical launch anchor, and records actual defeated/exited group members. It never treats a cue as a damage projectile. Unmatched cues are not automatically defects or inferred cancellations; only an observed member departure in the cue-to-fire interval is identified separately. Original accepted-contact receipt and reaction-timing validators remain in force. Matched policies cannot change certified source/roster/tuning, authored start tier, profile, or group membership. The 180-second simulated packet ceiling is an observation/censor, never a defeat or wall-clock verification timeout. Live damageable-target no-progress windows and actual pressure are observed, not changed.

## Reproduction

Use the pinned editor and exact committed checkout with a fresh imported project and fresh isolated HOME/XDG directories for every case. The four ordinary shell invocations vary `--cohort` from 0 to 3; the separately named opening observation uses cohort 3 only.

```bash
# Linux shell, exact committed checkout; no ordinary user profile access.
GODOT=/absolute/path/to/Godot_v4.7.2-stable_linux.x86_64
OUT=$(mktemp -d)
run_isolated() {
  local d="$1"; shift
  mkdir -p "$d"/{home,data,config,cache}
  HOME="$d/home" XDG_DATA_HOME="$d/data" XDG_CONFIG_HOME="$d/config" XDG_CACHE_HOME="$d/cache" "$@"
}
git diff --exit-code HEAD -- game
run_isolated "$OUT/import" "$GODOT" --headless --editor --path game --import --quit
for i in 0 1 2 3; do
  mkdir -p "$OUT/run$i"
  run_isolated "$OUT/run$i" "$GODOT" --headless --path game --script "$PWD/tools/measured_cycle01_group_policy_probe.gd" res://rc/private_core_entry.tscn -- "--cohort=$i" > "$OUT/run$i/flight.log" 2>&1 || exit 1
done
mkdir -p "$OUT/hold3"
run_isolated "$OUT/hold3" "$GODOT" --headless --path game --script "$PWD/tools/measured_cycle01_group_hold_probe.gd" res://rc/private_core_entry.tscn -- --cohort=3 > "$OUT/hold3/flight.log" 2>&1 || exit 1
git rev-parse HEAD > "$OUT/source.txt"
git rev-parse HEAD:game > "$OUT/game-tree.txt"
"$GODOT" --version > "$OUT/engine.txt"
python tools/measured_cycle01_group_policy_report.py --logs "$OUT" --hold-log "$OUT/hold3/flight.log" --out "$OUT/summary.md" \
  --source "$(git rev-parse HEAD)" --game-tree "$(git rev-parse HEAD:game)"
python -m unittest discover -s tools -p test_measured_cycle01_group_policy_report.py -v
```

All eight validator unit tests pass; eight distinct mutations of an actual recorded baseline row (wrong source signature, start rank, mode, fallback, accepted contacts, fire duration, ordinary hold, linked error) were rejected. The evidence archive retains these negative-control results. The actual four ordinary cohort processes used independent isolated user-data directories; the final Armada opening observation and actual progression probe were separate processes. No runtime source, production pilot, or CI requirement was changed.

## Actual group policy results

All ordinary cases retain the exact 300 ms delay and starting-sector rank; priority or primary changes only. Actual cue-to-bolt witnesses are distinct from conservative source proof channels. Unmatched cues are not automatically defects or inferred cancellations; only an observed member departure before the scheduled fire is classified separately.

| Source / mode | Primary | Priority | Outcome | Seconds | Accepted hits | Cues | Linked physical bolts | Unmatched (departure before due) | Max visible-target no-progress seconds |
|---|---|---|---|---:|---:|---:|---:|---:|---:|
|the_hive / split_brood / Normal|pulse_cannon|commander|clear|3.967|0|1|0|1 (1)|0.867|
|the_hive / split_brood / Normal|pulse_cannon|escort|clear|5.400|0|1|0|1 (1)|0.767|
|the_hive / split_brood / Normal|crossline_cannon|commander|clear|6.417|0|4|3|1 (1)|0.800|
|the_hive / split_brood / Normal|crossline_cannon|escort|clear|11.267|0|4|4|0 (0)|1.150|
|the_hive / split_brood / Bullet Hell ×2|pulse_cannon|commander|clear|3.967|0|1|0|1 (1)|0.867|
|the_hive / split_brood / Bullet Hell ×2|pulse_cannon|escort|clear|5.400|0|1|0|1 (1)|0.767|
|the_hive / split_brood / Bullet Hell ×2|crossline_cannon|commander|clear|6.417|0|4|3|1 (1)|0.800|
|the_hive / split_brood / Bullet Hell ×2|crossline_cannon|escort|clear|11.267|0|6|5|1 (1)|1.150|
|final_armada / relay_wall / Expert|warden_plasma_cannon|commander|clear|5.150|0|0|0|0 (0)|2.217|
|final_armada / relay_wall / Expert|warden_plasma_cannon|escort|clear|4.400|0|1|0|1 (1)|1.150|
|final_armada / relay_wall / Expert|threadbeam|commander|clear|4.683|1|0|0|0 (0)|1.783|
|final_armada / relay_wall / Expert|threadbeam|escort|clear|4.400|0|0|0|0 (0)|0.650|
|final_armada / relay_wall / Expert Bullet Hell|warden_plasma_cannon|commander|clear|5.200|0|0|0|0 (0)|2.267|
|final_armada / relay_wall / Expert Bullet Hell|warden_plasma_cannon|escort|clear|4.400|0|1|0|1 (1)|1.150|
|final_armada / relay_wall / Expert Bullet Hell|threadbeam|commander|clear|4.400|0|0|0|0 (0)|1.800|
|final_armada / relay_wall / Expert Bullet Hell|threadbeam|escort|clear|4.400|0|0|0|0 (0)|0.650|

Totals: 16 actual flights, 16 clears, 0 defeats, 0 unfinished, 1 accepted unshielded contacts, 0 absorbed contacts; 24 actual linked cues, 15 linked fires with exactly one physical bolt each, 9 unmatched cues including 9 with observed member departures before the scheduled fire.
The cohorts are deliberately bounded and compare policies, not representative campaign success or human fairness.

## Separate opening observation; not part of ordinary matrix

Three simulated seconds of deliberately withheld primary/secondary firing, with the original 300 ms steering and command FIFO. This exercises the actual cues of a group normally defeated before firing.

These separate cases deliberately abstain from firing for 180 ticks; the original 300 ms command delay and starting-sector rank are retained. Actual cue-to-bolt witnesses are distinct from conservative source proof channels. Unmatched cues are not automatically defects or inferred cancellations; only an observed member departure before the scheduled fire is classified separately.

| Source / mode | Primary | Priority | Outcome | Seconds | Accepted hits | Cues | Linked physical bolts | Unmatched (departure before due) | Max visible-target no-progress seconds |
|---|---|---|---|---:|---:|---:|---:|---:|---:|
|final_armada / relay_wall / Expert Bullet Hell|warden_plasma_cannon|commander|clear|7.767|0|3|2|1 (1)|3.700|
|final_armada / relay_wall / Expert Bullet Hell|warden_plasma_cannon|escort|clear|5.450|0|3|2|1 (1)|3.617|
|final_armada / relay_wall / Expert Bullet Hell|threadbeam|commander|clear|7.033|0|2|2|0 (0)|3.350|
|final_armada / relay_wall / Expert Bullet Hell|threadbeam|escort|clear|7.033|0|3|1|2 (2)|3.350|

Totals: 4 actual flights, 4 clears, 0 defeats, 0 unfinished, 0 accepted unshielded contacts, 0 absorbed contacts; 11 actual linked cues, 7 linked fires with exactly one physical bolt each, 4 unmatched cues including 4 with observed member departures before the scheduled fire.
The cohorts are deliberately bounded and compare policies, not representative campaign success or human fairness.

The observed Hive source groups had rate 1 in Normal, rate 2 in ×2, with the same authored 0.75-second cue lead. The Crossline escort-first flight observed 4 vs 5 linked physical bolts respectively, with the same 11.267-second clear; this is realized exposure, not a universal doubling of accepted shots or a matched regular-Bullet-Hell denominator. Commander-first Crossline cleared Hive in 6.417 seconds; escort-first Warden cleared Expert Armada in 4.400 versus commander-first 5.150 seconds, so no single targeting rule wins universally. The longest ordinary no-progress window with visible damageable targets was 2.267 seconds; the held observation intentionally includes withheld fire and must not be interpreted as a game stall. All 20 diagnostic flights cleared; the ordinary and held denominators remain separate.

## Separate actual current progression witness

The matching-editor local `package_rc7_l42_cyclic.py --pack-only` smoke passed using the exact committed game, PCK SHA-256 `2f9fed391258e4344d860be2b0c78783c57d55cd734aa08fc120b39b6fd6a8ec`. Historical generated fixture SHA-256 `183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b` was used only as prior authority, not as current flight evidence.

The existing exported `rc7_parallel_progression_smoke.gd -- expert_bullet <fixture>` entry executed a full fresh Expert Bullet Hell Orbital stage with the original technical reference pilot, not the group study's 300 ms test profile. The stage cleared in 255.033 simulated seconds: 115 actual enemy kills, 56 repeated flights, no hits or shields spent, entry T8/end T10, source and settled Q both 3209. The actual Continue mounted the second sector with the same campaign origin and the authored minimum/carried rank (T11 floor); one eligible active-stage Retry changed to another certified seed without changing the rank or origin. All five receipt flags passed: `minimum_and_carried_rank`, `ordinary_profile_untouched`, `retry_new_certified_source`, `same_origin_continuation`, `shield_reset`. One fresh transition was observed; do not call historical stage links fresh flights, local matching-editor evidence native Windows, or the successful technical pilot human difficulty evidence. No completed-stage Restart mutation was attempted.

## Assessment

These findings sharpen automated telemetry and show concrete policy/weapon tradeoffs. There is no verified group ownership, cue lead, physical bolt identity, source continuity, contact accounting or eligible progression defect in the sampled sources. No balance or gameplay mutation is justified from this bounded sample. Continue the approved 300 ms calibration and use paired actual source/fit/policy evidence for future defects; retain normal, censored and terminal outcomes separately. Do not generalize a one-root policy result to the campaign or human fairness.

Raw evidence: [`Group-Policy-Receipts.tar.gz`](../design/evidence/measured-cycle01/Group-Policy-Receipts.tar.gz), SHA-256 `a8048288ace1f16c2f5b3c1641a1696026d8d224544f37dcf8e06483dfd74ad4`. Includes all five matched cohort logs, exact source metadata, negative-control witness, and local exported progression receipts. No player save or runtime asset is archived. Extract and point the report at its root with the archived source/game-tree and `--hold-log hold3/flight.log`.
