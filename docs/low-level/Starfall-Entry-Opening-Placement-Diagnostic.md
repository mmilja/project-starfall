# Entry opening and fan placement: eight matched Normal flights

This follow-up to the [damage continuity diagnostic](Starfall-Entry-Damage-Continuity-Diagnostic.md) compares actual nonbanking Test Lab runs on main `0dfbf59ec8b7037d8f66730980c31403334da1d8`, game tree `cd61174c55ad7ab57bf351478308c6edb995bebe`, Godot 4.7.2. The game and balance are unchanged.

## Controls

Orbital Defense r18_entry_patrol root 2201 starts T3; Dead Colony r19_salvage_dive root 2202 starts T6. Each cohort uses matching source, certificate, pressure revision 20, physical actor IDs, the existing actual 18-tick (300 ms) decision FIFO, held fire, Stock Standard Shield and Missile Burst, paid secondary, existing safety/pickup override and nonbanking isolation. There are four arms: stock Crossline, 24-tick lane commitment at forecasted feasible openings, stock Spreader, and targeted fan placement against the previously unresolved lead or relief actor.

The opening observer estimates projectile travel and actor center, queued lateral movement and the possible lateral envelope. Its geometric reach classification is **a forecast**, not proof of a safe route, guaranteed hit, or impossibility. Actual accepted HP losses and swept contacts are separately recorded and matched to command timing. A choice can fail when future geometry, rank, cadence or safety overrides differ from the forecast.

## Results

| Packet | Arm | Actual outcome | Simulated seconds | Player contacts | Median longest HP-gap, killed actors (s) | Designated actor final observed HP |
| --- | --- | --- | ---: | ---: | ---: | ---: |
| Orbital | Stock Crossline | Clear | 38.783 | 0 | 6.475 | 0 |
| Orbital | Committed lane | Clear | 44.850 | 1 | 7.600 | 0 |
| Orbital | Stock Spreader | Alive censor | 180.000 | 1 | 5.583 | 11 |
| Orbital | Fan placement | Clear | 82.650 | 1 | 6.492 | 0 |
| Colony | Stock Crossline | Clear | 101.700 | 0 | 6.567 | 0 |
| Colony | Committed lane | Clear | 102.967 | 2 | 6.358 | 0 |
| Colony | Stock Spreader | Alive censor | 180.000 | 0 | 2.333 | 14 |
| Colony | Fan placement | Alive censor | 180.000 | 0 | 2.333 | 14 |

Five clear, three alive censors, zero genuine defeats. Stock controls reproduce the prior clear/censor times. Crossline lane commitment selected 1,374/1,695 forecast openings in Orbital/Colony and produced 57/29 actual selected-actor same-side primary HP-loss contacts. It still performed worse in total elapsed time and contact count; do not promote this policy. The 24-tick commitment is an aim policy rather than a weapon modification.

Spreader's Orbital targeting changed a censored run into a real clear, eliminating the designated lead (11 HP remaining in the stock control). The fan policy recorded 313 chosen predictions and 15 actual corresponding primary HP-loss contacts. Colony's targeted relief remained at 14 HP in both arms. All 2,833 observed Colony fan decisions were classified outside this specific forecast's field/range envelope; none chose a lane. These are sampled decisions (not 2,833 separate enemies or shots), and the approximation does not establish an unavoidable miss. It is evidence to inspect actual range, actor flight geometry, safe positioning and near/far fan options on the Colony case before considering a retune.

No global failure-rate or rank-power conclusion is supported by these two Normal packets. Keep the existing game behavior, damage, cadence, tiers and derived modes. Human playtest should assess whether players can identify the useful aim windows without sacrificing avoidance. The broader Bullet Hell ×2 defeat target remains open.

## Reproduction and evidence

From the repository root with the pinned editor and separately isolated HOME/XDG directories, import the project and run each cohort (0 and 3):

```sh
"$GODOT" --headless --path "$PWD/game" \
  --script "$PWD/tools/entry_opening_lane_probe.gd" \
  res://rc/private_core_entry.tscn -- --cohort=0
```

[Raw compressed logs and machine-readable summary](../design/evidence/entry-opening-placement) retain source identities, targetable windows, raw actor serials, physical shots and contacts, actual loss/censor state and completion receipts. Both logs completed with four rows and zero harness failures; Lab UI verified fixed Repeat, loss and profile isolation. The report replay regenerated all eight rows, the three new tests and four existing diagnostic tests passed, and the original 44-flight summary replayed byte for byte with the updated tools. The prior default policy and game tree are unchanged.

```sh
e=docs/design/evidence/entry-opening-placement
python tools/entry_opening_lane_report.py "$e/orbital.log.gz" "$e/colony.log.gz"
python -m unittest discover -s tools -p 'test_entry_opening_lane_report.py' -v
```
