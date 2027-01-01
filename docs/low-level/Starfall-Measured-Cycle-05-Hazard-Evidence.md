# Measured cycle 05 — physical hazard and paid defense receipts

## Scope and method

Optional gameplay observations, not a balance change, CI replacement or new public candidate. Exact cumulative unqualified C3+C4 source `73d1172ca4f851538d19bbb73a4e47bf7a8ac92c`, tree `b0708e68208f88a4ad618b0b43317c5d286eede0`, game tree `9603c620880fcefcf998a6c32e22f8cbf8f869f4`. Linux, official matching Godot 4.7.2 `ed1daf0bf`, isolated private Core Lab editor launch. All observations originate in authenticated revision-20 Lab packet selection/mount and actual cyclic certificate, ordinary sector starting tier, actual Pulse Cannon/Interceptor Pod B/Standard Shield Stock, and unchanged 18-tick (300 ms) decision FIFO. No injected actor, projectile, damage, HP, tier, charge, shield or pickup. No career banking; exact profile and isolated file checks. Ordinary and controlled cases are deliberately nonrepresentative examples, not estimates of mode win rate.

The probe samples real actor arrivals, valid physical projectile sources and commit geometry, rail/tether windows, Wellwright tell and field pulse, Mine Layer authored recurring events, controller resolution and curve-physical bolt identity. It observes actual accepted contact IDs, rank/shield/resource values, paid Interceptor receipts and actual source budget settlement. It does not infer a player's shot accuracy or reconstruct every projectile's intersection from samples. The 180 simulated-second **observation cap** is not a game timeout or a failure; report censor separately. Existing ordinary reference pilot and production rules remain unchanged.

## Ordinary cases

Five authenticated packet families are visited once in Normal and once in BH×2.

| Context; entry rank | Normal clear time / contacts / bolt commits | BH×2 clear time / contacts / bolt commits |
|---|---:|---:|
| Colony `r19_salvage_dive`, root 1902; T6 | 18.500s / 0 / 4 | 33.217s / 1 / 36 |
| Horizon `r22_1_4`, root 1905; T9 | 15.883s / 1 / 10 | 23.900s / 0 / 58 |
| Horizon `r22_2_4`, same root; T9 | 14.017s / 1 / 6 | 23.050s / 2 / 32 |
| Horizon `r22_2_1`, same root; T9 | 12.583s / 0 / 4 | 21.583s / 1 / 30 |
| Colony `r19_gantry_rail`, root 1902; T6 | 16.550s / 0 / 8 | 29.783s / 0 / 82 |

All ten ordinary packets clear, 270 physical bolt commits, six accepted contacts (four incoming bolts and two actual Tether sweeps), no defeat or censor. Both ordinary Tether sweeps have the exact physical committed source, warning and active geometry; two ordinary Wellwright tell observations cancel without a physical pulse; ordinary Mine Layer/Pylon/Rail special objects do not commit before their sources are removed. This is a useful **counterplay** contrast, not universal protection. All ten actual Interceptor B activations each consume one charge with correct receipt profile and finite cap, but remove zero bolts. This does **not** show the module fails: the current reference pilot chooses a target at decision time from distance only and executes 300 ms later; actual cone occupancy at execution may differ. No cone/contact bypass or automatic rank change proposed. Existing targeted paid-intercept fixture tests are unaffected; this live sample does not furnish a genuine successful intercept activation and should not be represented as one.

## Separate stationary threat-observation controls

Five BH×2 packet-identical controls hold the center with the same FIFO, withholding primary fire during the initial 300 submitted ticks (5s) by the existing reference option, then hold center and fire. This deliberate restricted policy does not spend secondary. Controls are not ordinary play results and are excluded from ordinary success metrics.

| Context (as above) | Terminal observation | Bolts | Contacts | Physical special objects |
|---|---|---:|---:|---|
| Colony mine | 180s censored alive | 756 | 0 | 46 recurring mine deployments |
| Horizon Wellwright | 180s censored alive | 762 | 0 | 36 independent tell/physical pulse pairs |
| Horizon tether | 40.283s defeat | 108 | 9 | 9 tether windows |
| Horizon Pylon/Lens | 180s censored alive | 520 | 0 | 40 physical curve/bolt commits |
| Colony Rail | 19.650s defeat | 56 | 6 | 5 physical rail windows |

2,202 sourced bolt commits in controls; 46 physical mines and 36 physical Wellwright fields, 40 exact curve-to-bolt source commitments, 9 tether and 5 rail windows. There are 15 accepted contacts (9 tether, 5 rail, 1 enemy contact); all contact rank/shield ledgers, finite observed warning/activity and sampled overlaps reconcile. The five Rail hits belong to different actual slots (including rate-two and later-cycle windows); no repeated accepted contact ID. Mine source IDs retain actual actor serial, encounter/wave/mine provenance and rate/cycle suffix; 36 physical pulse rows match prior actual cue, lens and commitment times. Curve emissions match the committed Pylon controller, actual Lens actor serial, emission anchor, and the physical bolt one for one. The three 180s restricted-policy cases are censored alive, not defeats, nor evidence a normal player must stay that long. No changes proposed to range, timings, warning rules or difficulty.

## Optional matched tether counter

The separate opt-in subclass uses the actually visible warned tether's authored escape lane only when its pending/committed path would intersect the chosen target. It does not replace the ordinary reference policy or change production source. It retains the 18-tick decision FIFO, actual fit, sector rank and same source/physical packet certificate; no future source or hidden RNG is consulted.

Normal: the ordinary pilot cleared in 14.017s with one tether contact and 18 sampled overlap ticks. The same-source visible-warning counter cleared in 12.200s with zero accepted contacts and zero tether overlap. BH×2: the ordinary pilot cleared in 23.050s with two accepted contacts (one tether, one bolt) and five tether overlap ticks. The same-source counter cleared in 22.983s with one incoming-bolt contact, no tether contact and zero tether overlap. Both controls preserved one actual paid B activation (zero removals) and all certified source and receipt checks. These are bounded matched counterexamples to unavoidable tether contact, not a balance/timing claim for other situations.

## Reproduction and limitations

Import with official matching binary once. Each process uses a fresh dedicated HOME and XDG data/config/cache, retaining stdout and exit status; run from repo root:

```sh
"$GODOT" --headless --editor --path game --import --quit
# i=0..4, each fresh process/profile:
"$GODOT" --headless --path game --script "$PWD/tools/measured_cycle05_hazard_probe.gd" res://rc/private_core_entry.tscn -- --cohort="$i" --only-mode=Normal --study=ordinary
"$GODOT" --headless --path game --script "$PWD/tools/measured_cycle05_hazard_probe.gd" res://rc/private_core_entry.tscn -- --cohort="$i" "--only-mode=Bullet Hell ×2" --study=ordinary
# each mode in independent fresh process/profile:
"$GODOT" --headless --path game --script "$PWD/tools/measured_cycle05_tether_aware_counter.gd" res://rc/private_core_entry.tscn -- --cohort=2 --only-mode=Normal --study=tether_aware
"$GODOT" --headless --path game --script "$PWD/tools/measured_cycle05_tether_aware_counter.gd" res://rc/private_core_entry.tscn -- --cohort=2 "--only-mode=Bullet Hell ×2" --study=tether_aware
```

Archive `docs/design/evidence/measured-cycle05/Hazard-Receipts.tar.xz`, SHA256 e08cceec66853d7da97d612a4463da09dfcfa5d05123e08a284f5b272e1f4077. Final 12 completed processes ('final-0..4-normal', 'final-0..4-stress', 'final-tether-normal/stress') emit 17 actual rows; strict matching-engine markers, exit0 and clean runtime logs. Previous five Normal logs recovered from an interrupted workspace contain valid rows but did not have prior completion markers, so are archived **only as partial row comparisons**; fresh completed five rows reproduced byte-identically. Previous completed tether Normal uniquely had exit and marker; fresh counterpart reproduced exact row. These historical comparisons are not added to final counts. The previous unfinished tether stress log was not counted or archived.

```sh
mkdir -p "$OUT"
tar -xJf docs/design/evidence/measured-cycle05/Hazard-Receipts.tar.xz -C "$OUT"
python tools/measured_cycle05_hazard_report.py --logs "$OUT"
PYTHONDONTWRITEBYTECODE=1 python -m unittest discover -s tools -p 'test_measured_cycle05_hazard_report.py' -v
```

26 unit tests passed (25 actual-receipt mutation controls and complete archive replay), including false clear/censor, source identity, 300ms timing, prepayment, projectile source, accepted contact identity, physical rail/tether/pulse/curve commitment, paid charge/cone/serial identity and rank conservation. Extracted archive reproduced the exact JSON report. Findings observe actual authored hazard sources and player-counter windows at selected starting tiers; they do not prove all encounter feasibility, utility effectiveness, human response, native Windows or performance. The source remains unchanged; optional observer and verifier only. No required CI or production code change; no retry of denied changes.
