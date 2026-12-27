# L42 uniform next-round qualification receipt

- Exact tested commit: `fba5e4b068004223aaf7d194d9af68e3f8e0d525`; game tree: `302a7dee62364478f80c6556ee63853b47d4f62f`.
- Exact source qualification: run [51999433375](https://github.com/mmilja/project-starfall/actions/runs/51999433375), 7/7 passed; focused Windows run 51999417083 passed.
- Matched benchmark run [52001850677](https://github.com/mmilja/project-starfall/actions/runs/52001850677), 18 shards and report passed. Artifact 17940634048. All 18 raw shard reports were independently collected, source/game tree validated, and the report regenerated with `tools/l42_delayed_entry_report.py` against the archived L41 controls. Summary, rows, and context files matched byte-for-byte.
- 216 exact matched contexts, 1,296 actual flights at 18-tick/300 ms latency, all 24 enemy models, 432 flights per mode, 72 per primary per mode. All cleared, zero genuine defeats or living unfinished across every mode and primary. This is diagnostic only; the 50–60% ×2 target was not reached.
- Normal shots/contacts 2593/68→2613/71; Bullet Hell 4214/80→4254/96; ×2 7143/121→7214/139.
- Actual authored nonboss slots 942→987 (+45/+4.78%); paid quarter-point budget 25,661→27,007 (+1,346/+5.25%); old source HP 12,868→13,650 (+782/+6.08%) with 248 HP across added slots. The selected matched context-specific HP/count is documented in the summary, not interchangeable with authored route totals.
- Existing direct cadence 0.387420489→0.3486784401 where admitted (10% shorter); nominal terminal scalar 1.551328→1.628895 (+5%).
- No campaign promotion, release change or new tuning. Revision 20 is restricted to the nonbanking Lab; revision-19 isolated RC remains intact. Integration with the current main preserves revision-19 campaign admission and exact revision-20 Lab admission; combined source/Windows verification is required separately.

SHA-256 of archived compressed rows: d9803149a43586dd1295189408ed8915baba861f6e63d89c0d016344e65dbd9f
SHA-256 of archived compressed contexts: 2b3820a714abfc319a521c90d615cb6a55478904da6491aa4018c270bc47238a
SHA-256 of exact report: c4522b1a04294d4122988f7f43a48536063f0784bee4ba731b7f2931723e8216
