# Starfall measured cycle 02 — live route resources and natural milestones

This optional gameplay diagnostic is based on the exact prepared cumulative **not-yet-qualified** cycle 1 integration candidate `c9bbfba273de0a6d246beeffec163c80386bb7d9`, tree `fe4c5caa0bff625b323b970417bddeb89f2c39f1`, game tree `1e70518d0776b8d5fac5f7d94f263caa7a9589a8`, matching Godot `4.7.2.stable.official.ed1daf0bf`. It is not a new qualified release or a substitute for the full verification. No files under `game/`, no required CI workflows, authored balance, thresholds, or 300 ms calibration were changed.

## Why this scope

Previous utility/secondary tests exercised controlled pickups and replayed authored rank facts in bounded fixtures. This cycle observes the actual certified cyclic route prefix with no injected pickups, shields, ammo, synthetic enemy kills or fabricated milestone credit. Three Normal Orbital fits at the real T3 entry and one Bullet Hell Dead Colony fit at T6 use the current private nonbanking Lab scene and its actual complete 18-packet certificate. Orbital's Missile Burst B / Standard Rig Stock versus B is an exact matched utility-path comparison; the Interceptor/Shield Carrier and Colony Rail/Supply Cell fits broaden the sample rather than imply a single-variable change. Each uses the existing priority reference movement/primary strategy at 300 ms plus an explicitly separate 18-tick secondary-decision FIFO. The secondary rule requests a real paid input at an eligible visible aligned target, or a nearby shieldable bolt for Interceptor, with the established 180-tick decision spacing. No production input behavior was changed.

Actual `loadout_changed`, `pickup_applied`, and `core_damage_accepted` events must reconcile every primary, shield and missile delta. Secondary input receipts match exactly one paid direct spend or the next physical step for Interceptor; no value is inferred from net end-of-frame ammo. Natural secondary/utility rank facts are independently observed and must match the admitted source's authored rule in the actual combat step. Actual paid packet settlement cannot continue after defeat. Boss entry ends observation before any boss fight; a 1200-second simulated observation boundary is a censor, never a defeat or process timeout.

**A useful distinction exposed by the first observer:** secondary “priority” is any authored defeat of the nominated actor (`authored_enemy_defeated`), whereas utility “priority” requires the nominated actor's defeat before its first attack (`priority_defeated`). The first independent observer only captured the early event, so the actual Colony gantry relay token rejected the incorrect shared assertion. Production `e01_missile_specialization_fixture.gd` and `utility_progression.gd` confirm that the contracts are intentionally distinct. Both signals are now recorded separately; all four actual routes were rerun with only this telemetry correction. Every outcome, source, resource/contact/pickup/command/rank/budget row is identical to its first run; the first proof-fact list exactly equals the corrected list without the newly observed defeat events. No production change or weaker assertion was needed. The corrected report requires actual authored defeat for secondary priority and actual before-first-attack for utility priority.

All 12 validator unit tests pass; 11 distinct mutations of actual recorded rows (rank, source, paid command, delay, duplicate/wrong pickup, missing contact, final shields, missing actual late defeat, paid receipt identity, and defeat classification) were rejected. The initial incomplete observer is archived only to demonstrate the correction; it is not part of the final receipt denominator.

## Reproduction

Use the exact committed checkout and pinned engine, isolated fresh profile per process. Example Linux shell:

```bash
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
  run_isolated "$OUT/run$i" "$GODOT" --headless --path game --script "$PWD/tools/measured_cycle02_route_resource_probe.gd" res://rc/private_core_entry.tscn -- "--cohort=$i" > "$OUT/run$i/flight.log" 2>&1 || exit 1
done
for lead in 0 0.15; do
  mkdir -p "$OUT/counter-$lead"
  run_isolated "$OUT/counter-$lead" "$GODOT" --headless --path game --script "$PWD/tools/measured_cycle02_supply_counter_probe.gd" res://rc/private_core_entry.tscn -- --cohort=3 --forecast-lead=$lead > "$OUT/counter-$lead/flight.log" 2>&1 || exit 1
done
git rev-parse HEAD > "$OUT/source.txt"
git rev-parse HEAD:game > "$OUT/game-tree.txt"
"$GODOT" --version > "$OUT/engine.txt"
python tools/measured_cycle02_route_resource_report.py --logs "$OUT" --counter-logs "$OUT/counter-0/flight.log" "$OUT/counter-0.15/flight.log" --out "$OUT/summary.md" \
  --source "$(git rev-parse HEAD)" --game-tree "$(git rev-parse HEAD:game)"
python -m unittest discover -s tools -p test_measured_cycle02_route_resource_report.py -v
```

The actual study used independent isolated user-data directories and concurrently launched ordinary fit processes, followed by the two separate counter processes. No hosted CI or release was triggered.

## Actual verified results

All cases retain real certified Lab sources and the sector's actual entry primary rank. The full route is observed only to boss entry, defeat or the explicit 1200-second simulated censor; there is no boss-clear claim. The movement/primary reference pilot and independently delayed paid-secondary decisions both retain exact 300 ms reaction. Pickup and contact signals are reconciled one-to-one with actual resource changes; rank tokens are checked against real same-step authored source facts.

| Route / mode | Secondary / utility path | Outcome | Seconds | Settled packets | Pickups W/S/M/score | Shield gain/spent | Unshielded | Ammo start/gain/spent/end | Final T/shield | Secondary/utility rank |
|---|---|---|---:|---:|---|---|---:|---|---|---|
|orbital_defense / Normal|missile_burst B / standard_shield Stock|boss_entry|289.300|18|7/2/1/1|2/1|3|2/1/3/0|7/1|5/1|
|orbital_defense / Normal|missile_burst B / standard_shield B|boss_entry|290.300|18|7/2/1/1|2/1|3|2/1/3/0|7/1|5/4|
|orbital_defense / Normal|interceptor_pod B / warden_shield_core B|boss_entry|289.300|18|7/2/1/1|2/1|3|1/1/2/0|7/1|5/4|
|dead_colony / Bullet Hell|rail_capacitor B / quick_charge_cell B|defeat|390.717|17|4/0/0/0|0/0|10|1/0/1/0|1/0|5/5|

Totals across 4 route prefixes: 3 boss entries, 1 genuine defeats, 0 censored; 37 actual pickup receipts; 9 executed secondary input commands, 9 exact paid spends, 0 zero-ammo attempts; 6 collected shields, 3 absorbed contacts, 19 unshielded contacts. Every observed resource delta reconciled and every rank token matched a real authored fact.
The Standard Rig Stock/B pair shares the same ordinary source, primary and Missile Burst B. Other fits broaden the diagnostic; do not infer a single-variable effect or representative campaign fairness.

## Separate Colony same-source counter and physical supply census

Not blended into the four-route denominator. The zero-lead repeat adds only read-only supply census and must reproduce the ordinary Colony receipts. A separate +0.15-second target forecast changes the test pilot's aim prediction only, retaining the exact 300 ms steering, primary and secondary decision timing.

| Forecast lead | Outcome | Seconds | Unshielded | Ammo paid | Authored S/M emissions | Observed S/M objects | Accepted S/M | Active rail inside ticks |
|---:|---|---:|---:|---:|---|---|---|---:|
|0.0|defeat|390.717|10|1|1/1|1/1|0/0|0|
|0.15|boss_entry|364.667|4|1|1/1|1/1|0/0|0|

Observed physical objects are sampled at step boundaries and may omit a birth/collection entirely inside one step. The authored emission signal and accepted pickup receipt are separately counted; no specific missed pickup or unavoidable contact is inferred solely from sampled distance.

## Interpretation and boundaries

The three matched Orbital fits share the exact same source/certificate, 18 settled ordinary packets and Q 2236/2236 at boss entry. The Stock/B Standard Rig pair collected the same seven primary, two shield, one missile and one score items, and spent exactly three charges; B earned three real utility tokens (R4), Stock retained R1, and both reached secondary R5. The single-root one-second duration difference does not establish a general advantage. Interceptor's stock of one initial charge and its one later actual pickup funded exactly two inputs at their physical-step settlement, with no free ammo.

The Colony regular Bullet Hell zero-lead pilot genuinely lost at T1 with 10 unshielded contacts, after 17 settled ordinary packets and a loss receipt at Q 4129/4410. Both module ledgers naturally reached R5; it collected four weapon pickups, no shield or missile, and spent its single initial Rail charge. The contact causes were seven incoming shots, two enemy contacts and one enemy secondary, with zero observed active-rail inside ticks. This is one concrete counter-sensitive failure, not a basis for a blanket increase or decrease.

The separate zero-lead repeat reproduced the ordinary result and all resource, contact, command, rank, proof, and paid receipt rows exactly. The +0.15-second target forecast retained all 18-tick input delays, source certificate, gear, starting rank, and actual physical rules; it reached boss entry at T5 in 364.667 seconds, Q 4410/4410, four unshielded contacts, and no collected shield/ammo recovery. Both flights actually emitted one shield from defeated `p02_last_needle` and one ammo item from defeated `p03_loading_pass`, each matched to its unique observed physical object with `kill` provenance and exact birth position/time. Neither was collected; the baseline minimum sampled ship-distance was 324.001 px (shield) and 176.383 px (ammo), with 324.001/173.588 px in the forecast case. These are sample observations and do not prove specific item contact impossible or individual hits avoidable. The successful same-source counter shows a viable execution to boss entry at the approved latency, not a boss clear or human fairness proof. No supply-source omission, ledger or rank defect was demonstrated. Keep the approved baseline; use this evidence to target future pickup/aim playtesting without changing balance on one route.

The four final ordinary prefixes and two separate counter flights are the reported six actual diagnostic outcomes. Four earlier telemetry-only reruns are archived solely for repeatability and proof-channel correction, not added to the outcome denominator. No new native Windows, release, or campaign-wide qualification claim is made.

Raw evidence: [`Route-Resource-Receipts.tar.gz`](../design/evidence/measured-cycle02/Route-Resource-Receipts.tar.gz), SHA-256 `7fcc419130ed5bb2f06a6aec1d1cd8f8af4f5d54bdd6f615c96055ee77cc245e`. Includes the four corrected ordinary route logs, two counter receipts, exact source metadata, four initial observer logs, actual mutation controls and unit-test receipt. No saved player profile or runtime asset is archived. Extract and point the validator at its root with the archived source/game-tree and two `counter-*/flight.log` files.
