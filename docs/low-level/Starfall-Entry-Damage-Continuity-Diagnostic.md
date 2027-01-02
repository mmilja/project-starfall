# Entry-packet damage continuity after #609

Crossline took longer than Pulse to finish every selected packet. Keeping the same actor selected reduced target switches, but it did not shorten any of the six matched packet clears. A separate pending-lane predictive pilot was genuinely defeated on both Normal packets. The data supports studying safe shot placement and target availability before changing weapon power.

## Source and controls

The diagnostic ran against qualified main `776a16476630526ebb772677288ecabb227fd420` (#609), exact game tree `cd61174c55ad7ab57bf351478308c6edb995bebe`, with Godot `4.7.2.stable.official.ed1daf0bf`. The real private Test Lab compiled, mounted and certified ordinary nonbanking encounter specs on pressure revision 20. Orbital Defense `r18_entry_patrol` used root 2201, starting T3. Dead Colony `r19_salvage_dive` used root 2202, starting T6. Normal, Bullet Hell and Bullet Hell ×2 are separate cohorts. Each cohort matches the production signatures, certificate, seeds, packet identity and paid debit across fittings. Ranks, contacts and recoveries evolve through gameplay.

All stock fits use Standard Rig and Missile Burst with the Cycle 14 target geometry and +0.3-second forecast. Every arm holds primary after the actual 18-tick FIFO fills. Safety and pickup overrides and paid secondary decisions use the common pilot. The persistence arm keeps the previous actor's exact instance serial while that actor remains visible, above the ship, inside the field and damageable. A separate phase arm adds a forecast of Crossline's pending side and, for profiled tiers, the pattern angle. It projects hold state from current cooldown and tier, so actual movement, tier changes, tick quantization and short windows may invalidate its predictions. The phase arm steers for the predicted ray through the same FIFO and can request both sides in succession. Its results describe that policy.

The optional tracing adapter delegates swept contact and damage to the existing range. It observes physical shot objects, launch direction and lane, damage/stopping contacts and shot termination or remaining-flight state. An intermediate shot can stop on geometry without applying HP loss. A stopped ray whose actor or mine was not witnessed is labeled an unattributed blocker. Flare and profiled Spreader can fork. Counts include those physical child objects, whose recorded command context belongs to child creation. Threadbeam has no projectile count. Its damage is attributed through the existing beam contact call. Missile damage is attributed independently from projectile and beam damage, and total paid stock is reconciled.

The two stock Orbital Normal controls reproduced the uninstrumented Cycle 14 probe at this source, including source and certificate, elapsed time, exact raw HP and kill IDs/ticks, player resources, FIFO, volley and hostile bolt counts. The original Cycle 14 archive is historical evidence. Fresh timings that match it are identified by the new logs. The existing L03 Extras Test Lab UI smoke also passed real packet selection and launch, fixed-seed Repeat encounter, a genuine loss, and profile isolation on the same source.

## Normal comparison

Gap is the median of the longest intervals between consecutive accepted HP losses on each killed actor. It measures continuity, and omits actors that were never killed. The machine-readable report retains HP events on unfinished actors. The two selected-time columns in the report use the actual delayed command, exclude overriding steering and count targetable decision samples inside each actor's longest gap.

| Packet | Arm | Actual outcome | Seconds | Median longest gap (s) | Target switches | Damaging / observed shots | HP hits on selected actor | Player contacts |
|---|---|---|---:|---:|---:|---:|---:|---:|
| Orbital | Pulse | Clear | 20.667 | 0.117 | 20 | 116 / 489 | 103 | 0 |
| Orbital | Crossline | Clear | 38.783 | 6.475 | 34 | 116 / 308 | 68 | 0 |
| Orbital | Crossline persistent | Clear | 43.733 | 7.842 | 18 | 116 / 348 | 53 | 1 |
| Orbital | Crossline pending lane | Defeat | 28.167 | — | 9 | 41 / 223 | 15 | 3 |
| Colony | Pulse | Clear | 18.283 | 0.592 | 9 | 108 / 693 | 92 | 0 |
| Colony | Crossline | Clear | 101.700 | 6.567 | 50 | 114 / 812 | 65 | 0 |
| Colony | Crossline persistent | Clear | 102.217 | 6.242 | 33 | 114 / 816 | 50 | 0 |
| Colony | Crossline pending lane | Defeat | 42.067 | 15.733 | 14 | 24 / 334 | 9 | 6 |

On Orbital, ordinary Crossline had 40 primary HP events on a different actor with a selected target and no override. Persistence produced 48 such events. On Colony the corresponding counts were 37 and 51. Some damage is landing away from the chosen actor. For stock Crossline the median longest gap includes 2.467 seconds of targetability on Orbital and 2.725 on Colony. Only 0.600 and 0.258 seconds respectively were both targetable and under the applied selection without an override. Selection during a gap is therefore a different constraint from whether the actor happens to be visible during it. The driver behind a gap can differ by actor. Both phase deaths have real fatal contact receipts, with no kills on Orbital and one on Colony. For those two flights the gap statistic describes zero and one killed actors, respectively.

At T3 Pulse fires three straight rays per nominal 0.125-second volley and Crossline fires one ±15° ray. At T6 Crossline alternates 17° and 12° pairs while the common aim uses a representative angle. Continuous held inputs, recorded field exits, damage on other actors and changing targetability all contribute measurable context. There is no controlled counterfactual showing whether a safe ship trajectory could have landed a lobe in each gap. The fast-changing pending-lane strategy cannot distinguish an inaccessible window from a geometrically feasible shot that the ship was too late or too far across the screen to place.

## Roster and calibration

Each cell is actual clear, defeat or alive censor, followed by simulated seconds.

| Stock primary | Orbital Normal | Orbital BH | Orbital ×2 | Colony Normal | Colony BH | Colony ×2 |
|---|---|---|---|---|---|---|
| Pulse | clear 20.667 | clear 13.667 | clear 14.483 | clear 18.283 | clear 18.500 | clear 18.483 |
| Crossline | clear 38.783 | clear 44.683 | clear 44.683 | clear 101.700 | clear 86.883 | clear 86.883 |
| Plasma Spreader | censored 180.000 | defeat 23.433 | clear 67.150 | censored 180.000 | censored 180.000 | clear 70.567 |
| Warden Plasma | clear 12.900 | clear 13.067 | clear 13.633 | clear 18.317 | clear 18.233 | clear 18.300 |
| Flare | clear 43.083 | clear 51.650 | clear 51.650 | clear 63.967 | clear 63.583 | clear 63.583 |
| Threadbeam | clear 10.333 | clear 12.900 | clear 12.967 | clear 9.883 | clear 17.667 | clear 17.667 |

Across 44 actual flights there were 38 clears, 3 fatal defeats and 3 alive censors. The persistence policy increases elapsed time in every matched Crossline pair. The four pressure-mode stock Pulse/Crossline comparisons reproduce the Cycle 14 clear times. The regular and ×2 cohorts share the certified base signature, seed and variant, with higher ×2 debit in both groups.

Spreader's alive censors retain the following unresolved actor receipts: `r18_entry_patrol_lead` (serial 0, last observed HP 11, orbital_defense Normal), `r19_salvage_dive_relief` (serial 6, last observed HP 12, dead_colony Bullet Hell), `r19_salvage_dive_relief` (serial 5, last observed HP 14, dead_colony Normal). Its stock regular Orbital Bullet Hell defeat and ×2 clear are actual outcomes under different pressure sources. The difference does not imply a monotonic weapon ranking or a faulty collision.

Per-flight timings, gap witnesses, shot lifetimes, contacted-actor distributions, and clearance or loss receipts are available in the [machine-readable summary](../design/evidence/entry-damage-continuity/summary.json) and [raw logs](../design/evidence/entry-damage-continuity).

The agreed acceptance remains successful Normal and regular Bullet Hell play, and 50–60% genuine ×2 defeats per primary at the authored entry tier. These are two selected groups and one root per group, even when all six primaries are compared. The matrix neither calibrates that denominator nor estimates human losses. The next narrow Crossline experiment should constrain the pilot to one reachable lobe at a time, with a minimum commitment through the upcoming window and the same safety override. Keep the current control and use actual swept hit geometry to quantify unreachable windows separately from commands that miss reachable windows. For Spreader, inspect the raw surviving instance in each Normal censor and test whether a deliberate near/far fan placement improves contact on that actor under the same FIFO. The evidence warrants diagnostics before any change to the shared base, fixed enemy rungs, or derived modes. A later candidate should demonstrate practical adjacent-tier growth and retain sustained hold-fire parity on matched input paths.

## Replay

From the repository root, import the project with the pinned editor. Use a separate `HOME` and XDG directories for each process.

```sh
"$GODOT" --headless --path "$PWD/game" \
  --script "$PWD/tools/entry_damage_continuity_probe.gd" \
  res://rc/private_core_entry.tscn -- --cohort=0
```

Run cohorts 0–5 for the stock roster and persistence arms. For the separate pending-lane comparator, run cohorts 0 and 3 with `--phase-aim=yes --arm=phase`. This diagnostic is optional and uses the existing Test Lab. For replay and regression tests:

```sh
evidence=docs/design/evidence/entry-damage-continuity
PYTHONDONTWRITEBYTECODE=1 python tools/entry_damage_continuity_report.py --full \
  "$evidence"/orbital-*.log.gz "$evidence"/colony-*.log.gz "$evidence"/phase-*.log.gz
PYTHONDONTWRITEBYTECODE=1 python -m unittest discover -s tools \
  -p 'test_entry_damage_continuity_report.py' -v
```

The compressed receipts retain physical authored IDs and instance serials, individual contacts, and the engine completion markers. The optional stock Orbital control log uses the unchanged `measured_cycle14_crossline_fitting_probe.gd` entry. This experiment provides no human playtest result. Human testers still need to assess readable lanes, sustainable aim while dodging, equipment choice, useful tier gains and fairness.
