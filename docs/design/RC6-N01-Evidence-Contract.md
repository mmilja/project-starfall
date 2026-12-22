# RC6 N01 numerical evidence contract

Optional local diagnostics, not a required CI expansion. A source arithmetic table, an actual scripted fixture, and a model with hypothetical player behavior are different evidence classes. None establishes human difficulty or comfort.

Run using the pinned Godot 4.7.2 import, a clean committed game tree and isolated disposable user data. The helper tolerates generated untracked import and UID sidecars only for tracked sources; it rejects other game-tree differences. Individual diagnostic scripts remain responsible for actual source, rank, mode, fit, gate, seed, nonbanking and receipt checks. Shard logs must contain one completion marker with actual row count and zero failures. Every row must have a unique ID and finite metrics. Existing Q14 rows receive an ID derived from mode, route and rank band and retain paid, nonbanking, time and rank evidence.

```sh
python tools/rc6_evidence.py self-test
python tools/rc6_evidence.py run --godot /path/to/godot --card Q14 \
  --script tools/q14_rc4_sector_calibration_matrix.gd --output /tmp/rc6-a.json \
  -- res://rc/private_core_entry.tscn -- --q14-sector=0 --q14-mode=0
# Repeat with /tmp/rc6-b.json, then:
python tools/rc6_evidence.py compare /tmp/rc6-a.json /tmp/rc6-b.json
```

Receipts include exact game commit/tree, engine, probe path and SHA256, command arguments, captured rows and raw log SHA256. A successful child exit by itself is insufficient. For other cards, print `N02 row {json}` (or N03/N04/N05) followed by `N02 complete rows=150 failures=0` with that shard's actual count. Evidence uses the actual fixture row ID, never row-number auto-generation. To combine, provide a plain file containing the full expected ID list (one per line). Mixed source/card/engine, duplicate rows, missing or unexpected IDs, parsed rows not matching raw logs, and nonfinite numbers are rejected. Keep raw logs with receipts; do not dump thousands of diagnostic rows into required CI.

## Actual repeatability receipt

Baseline RC5 `0225e0172e02ad55fd7d80a6d2338b7a4711b11c`: two separate isolated Godot 4.7.2 processes, Normal Orbital Q14 shard, exact seed and same three bands. Three clear outcomes in each, exact identical whole JSON rows, 0 accepted contacts, 720q settled, no banking. This establishes determinism for this controlled fixture only. It does not establish a human challenge level. Additional modes and roots are N04.

| Band | Entry | End | Seconds | Boss seconds | Quiet seconds | Contacts | Settled q |
|---|---:|---:|---:|---:|---:|---:|---:|
| low | 1 | 8 | 155.533 | 16.233 | 2.917 | 0 | 720 |
| expected | 3 | 8 | 152.283 | 16.233 | 2.967 | 0 | 720 |
| high | 10 | 12 | 150.883 | 16.133 | 2.9 | 0 | 720 |

Source signature: `360dc829140f85574fb4e33c8277d46e307d004aa7e8073c3658de826c926671`. Raw log digests: `41f9256844efcdf5d526052e59b3b8ba25d0ab482d96e52253dd0ae61a03fde4`, `41f9256844efcdf5d526052e59b3b8ba25d0ab482d96e52253dd0ae61a03fde4`.

The final streaming-log runner also reproduced all three exact JSON rows in a third isolated process.
