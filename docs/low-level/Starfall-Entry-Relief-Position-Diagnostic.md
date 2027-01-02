# Dead Colony relief: matched visible-position comparison

This follow-up to the [entry-opening placement diagnostic](Starfall-Entry-Opening-Placement-Diagnostic.md) investigates the synthetic pilot's Spreader time-limit censor, not a balance change. It uses exact main `37fcefba8b6ef891a8c2343c89e9689ba71ae193`, game tree `1e94fd7d82a1e0a4b7695fb815df704c81e7773f`, and Godot 4.7.2.

## Controls

Four actual nonbanking Test Lab flights use Normal Dead Colony `r19_salvage_dive`, root 2202, pressure revision 20, T6 at entry, stock Missile Burst and Standard Shield, and the same 18-tick (300 ms) decision FIFO. The held-fire, paid-secondary, pickup and avoidance paths remain the existing pilot paths; the specialized arms change only the requested lateral position when the designated relief is currently targetable. They do not predict its future position. They request its current screen center or a fixed 100-pixel offset toward the field center. When not targetable, both fall back to the original policy. This is a bounded proof-of-playability comparison, not a prescription for the best player strategy.

All four rows share source signature `7bfad1529e86c11e4d606a64bfa91edb3465deccb2e5f36d491eb496d6d66175` and certificate hash `5ef39b66719d53c42cf7d23a6f0191f38bd2c3c35b354bf25cb739e8473bb6c0`. The two stock rows decode identically to the corresponding #618 rows after removing the new per-tick observation field.

## Results

| Arm | Outcome | Seconds | Accepted player contacts | Final tier | Relief HP | Actual primary HP-loss contacts on relief | Targetable samples |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Stock Crossline | Clear | 101.700 | 0 | 6 | 0 | 32 | 1,525 |
| Stock Spreader | Alive censor | 180.000 | 0 | 6 | 14 | 18 | 2,833 |
| Spreader visible center | Clear | 63.000 | 1 | 5 | 0 | 32 | 898 |
| Spreader fixed inward placement | Clear | 55.417 | 1 | 5 | 0 | 32 | 782 |

Three successful clears, one live time-limit censor, no genuine defeats. Each relief actor started with 32 HP; the new arms produced all 32 primary HP-loss contacts through ordinary collision processing. A targetable sample is an observed decision tick, not an independent encounter or hit. Total targetable samples differ because the arms terminate at different times.

The stock relief's actual targetable positions fell within x=191.589–237.667 and y=3.596–329.000. Those bounds were also observed in both new trials. The previous #618 fan forecast's 2,833 evaluated candidates all projected to the same off-field point (184, -50) with 1.85625-second forecast travel, and hence none chose a lane. That is evidence about the approximation, not physical range. The actual T6 Spreader trace additionally includes forked outer segments that the previous simplified candidate representation did not model.

The two simple placement choices now clear the entire same packet, including the relief. This establishes that an ordinary T6 stock Spreader can clear this packet under the tested delayed policy, and that the previous censor is sensitive to the pilot's position/target choices. It does not isolate a universal optimal position: target priority, later pickup timing, accepted contact and resulting T5 rank may all differ. Crossline's previous lane-commitment comparator still performed worse (102.967 seconds with two contacts); this new test did not change its policy. Do not infer either weapon's global performance or adjust damage, cadence, tiers or base difficulty from one packet.

## Reproduce

Use the pinned editor, with isolated HOME and XDG directories, after importing the project. Run:

```sh
"$GODOT" --headless --path "$PWD/game" \
  --script "$PWD/tools/entry_relief_position_probe.gd" \
  res://rc/private_core_entry.tscn -- --cohort=3
```

The diagnostic outputs four `DAMAGE_TRACE` rows and `DAMAGE_TRACE_COMPLETE cohort=3 rows=4 failures=0`. Its new relief samples contain observed position, targetability, health, returning status and selected state, not inferred impact locations. Raw local evidence SHA-256: `a6ca881b6b94a5193ffc8fe4fe2b4e2a76c20f0ab029202085d7ba499e82b372`. The large raw run is not included in this change. Seven existing entry-opening and continuity report tests passed; the old probes and production game files are unchanged.

Human playtest remains necessary to determine how legible, comfortable and enjoyable these opportunities are under real avoidance pressure.
