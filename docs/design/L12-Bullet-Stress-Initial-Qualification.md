# L12 initial stress candidate qualification

Exact tested head d6ce70cb20ec9208725376f5f3bc18a0d4c85a6a; game tree 380afd3edb954c339a5ab9cc7d8a215e071521ad; merged main 4fb66a9f7d35cb9856f12804c91c23e463d4cdbd, same game tree. Dedicated run [51572091445](https://github.com/mmilja/project-starfall/actions/runs/51572091445) passed all 12 shards and report; focused Windows [51572082935](https://github.com/mmilja/project-starfall/actions/runs/51572082935) and full native [51572091373](https://github.com/mmilja/project-starfall/actions/runs/51572091373) passed. Independent reconstruction of all 12 raw shard logs exactly reproduced the aggregate files. No custom verification timeout.

# L12 initial Bullet Hell ×2 calibration

Exact frozen pilot, source, seed, rank, loadout and policy. Losses are genuine contacts, not timeouts. Experiment only: paired ordinary muzzle projectiles, not a campaign balancing change.

|Scope|Mode|N|Clear|Lost|Unfinished|Accepted contacts*|Median peak / p90 bolts|Median clear seconds|
|---|---|---:|---:|---:|---:|---:|---:|---:|
|Isolated, all|Bullet Hell|1056|1014|6|36|97|4.0|7.98|
|Isolated, all|Bullet Hell ×2|1056|1014|6|36|155|8.0|8.78|
|Isolated, targeted|Bullet Hell|792|774|0|18|12|3.0|7.63|
|Isolated, targeted|Bullet Hell ×2|792|774|0|18|70|6.0|8.0|
|Full sectors|Bullet Hell|24|24|0|0|2|2.0|176.87|
|Full sectors|Bullet Hell ×2|24|24|0|0|13|4.0|186.1|

* Isolated: unshielded contacts; full sector: all accepted contacts (including shield consumption).
A scripted defeat threshold is not a fairness or enjoyment proof; review exposure, duration, recovery, and viable alternative pilots before adopting tuning.

## Owner guideline and interpretation

Marko instructed that the weakest-performing weapons should be defeated in Bullet Hell ×2. The initial paired-ray implementation meets its source contract, but fails this difficulty acceptance criterion: targeted flight losses remain zero, and all 24 full-sector ×2 flights cleared. The reference stock Pulse fitting in full sectors is not enough to rank the full roster. L13 extends the matched experiment to all six primary families, distinguishes pilot aiming mismatch and true defeat, and maintains alternative counterplay. This is intentionally a nonbanking Test Lab calibration, not a public release or a change to the four existing campaign difficulties.

Raw reproducible rows: `evidence/bullet-stress/L12-encounters.jsonl.gz` and `L12-sectors.jsonl.gz`. Original source-pin logs and aggregate artifact are available from the exact run above.
