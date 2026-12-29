# Observed Windows checkpoint sharding and dispatch evidence

The first actual full gate with the split Core and RC2 jobs, [52569455316](https://github.com/mmilja/project-starfall/actions/runs/52569455316), completed all 24 jobs (23 mandatory Windows plus aggregate) successfully on exact source `5721fa5452ab8b53ab323c08fb92d3fb67daf24b`. This is a gate timing, not release publication.

| Full run | Jobs | First job start to last job complete | Sum of job durations |
| --- | ---: | ---: | ---: |
| [52560874164 attempt 1](https://github.com/mmilja/project-starfall/actions/runs/52560874164) | 21 | 26m30s | 9,235s |
| [52564509966](https://github.com/mmilja/project-starfall/actions/runs/52564509966) | 21 | 24m36s | 9,453s |
| [52569455316](https://github.com/mmilja/project-starfall/actions/runs/52569455316) | 24 | 16m28s | 9,842s |

The original Core job took 1,501s and 1,466s in the two old runs. New exact shards took 571s (Core), 538s (authored sources), and 382s (mode/presentation). Prior RC2 integration took 1,039s and 768s; new shards took 536s and 564s. The unchanged complete serial campaign remains 693s, the longest new single Windows job. The observed gate span improved 33–38% versus these earlier runs. Runner-seconds increased modestly because each independent shard repeats setup; queue capacity and exact source differences mean this is not a guaranteed wall-clock reduction for every future run. The old first run had a separate failed editor import and required later retry; its first-attempt span is reported without adding retry time.

The first live five-label dispatch on the same head created 175 metadata/run records: 169 skipped, exactly six eligible real workflow runs, zero cancellations in the initial observation. Historical comparable label bursts had duplicate cancellations. GitHub still creates skipped metadata records for unrelated label events; the change prevents real work/cancellation, not the creation of those records.

No tests were omitted, thresholds changed, or playable package published. A separate native lifecycle shard experienced another staged editor-import failure; exact retry and all native checks remain necessary. The narrow import-retry patch does not treat an unsuccessful import or game test as success.
