# RC4 Q14: campaign balance checkpoint

The six campaign sectors now have fixed, authored durability and mode-specific terminal changes. This checkpoint does not change enemy values or tie them to the live player rank. It asserts the full initial hull and component HP arrays for all 24 actual contiguous campaign terminal instances, retaining the Orbital witness, then relies on the existing native campaign proof for cold saves, Retry, rank carry, physical threat ownership, same-mode receipts, independent unlocks, and Bullet Hell pacing.

## Local controlled-rank matrix

Seventy-two actual Test Lab route runs covered four modes and three start-rank bands (low, authored entry, high) per sector. Each mode-sector tuple uses the same authored source across ranks, with alternating inputs between tuples. All 72 cleared and settled the full authored pressure budget; all 24 low-rank cases cleared. No Lab run banked. The six accepted contacts are scripted pilot evidence, not a human hit-rate or difficulty estimate. This matrix supplements rather than replaces the native contiguous runs.

| Sector | Clears | Sector duration range (s) | Maximum preboss quiet (s) | Boss duration range (s) | Accepted contacts |
| --- | ---: | ---: | ---: | ---: | ---: |
| Orbital Defense | 12 | 144.483–168.050 | 2.967 | 15.117–16.233 | 0 |
| Dead Colony | 12 | 173.517–192.150 | 4.000 | 10.367–12.783 | 3 |
| Crimson Nebula | 12 | 163.867–199.567 | 3.783 | 8.250–19.800 | 0 |
| The Hive | 12 | 172.167–193.617 | 2.767 | 8.550–24.933 | 0 |
| Event Horizon | 12 | 222.567–262.917 | 4.000 | 9.417–16.850 | 3 |
| Final Armada | 12 | 156.083–177.950 | 2.983 | 14.233–14.733 | 0 |

Reproduce one shard with pinned Godot 4.7.2 and isolated user data:

```sh
godot --headless --path game --fixed-fps 60 \
  --script "$PWD/tools/q14_rc4_sector_calibration_matrix.gd" \
  res://rc/private_core_entry.tscn -- --q14-sector=0
```

Indices 0–5 follow the campaign order. To run just one mode, also pass `--q14-mode=0` (Normal), 1 (Expert), 2 (Bullet Hell), or 3 (Expert Bullet Hell). The matrix prints per-route evidence including pressure settlement, actual exposure windows, first part damage/destruction, hazard time, and source identity; it fails on an unpaid route, a missed clear, unexpected persistence, a sector under 120 seconds, or preboss quiet beyond 4 seconds.
