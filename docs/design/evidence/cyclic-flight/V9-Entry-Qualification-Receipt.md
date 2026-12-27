# RC7 cyclic flight qualification receipt

Frozen gameplay tree d603a0e65cd82a32db172c6b3661321ed42fdd5b; original source 88a868e18fd22a53807346025f04858ea6fa0343, run 52042380767; test-only successor e2b7d791ebb6532cac674890ebe73417c4f8083a, run 52094182174. Source preflight 52023409088 proved all 216 actual contexts. 18 unique shards, 1,296 actual flights, 432 per mode, 72 per primary/mode at the authored sector entry tier, matching L42 control. The original source provided 16 shards and the accelerated source provided groups 15 and 17. First source-valid result retained; no selective substitution. Group 4's 72 complete raw result objects and 12 source context objects are exactly identical between original and memoized jobs; duplicate group12 independently matched all 72 and 12 objects. Archived overlap and duplicate logs are not counted in the denominator. The mixed report verified exact gameplay tree, proof hashes, source identity, 18-tick physical input FIFO, 60 memo receipts per accelerated shard, zero errors and full matched plan. Source artifacts remain in the named GitHub Actions runs.

| Mode | Clear | Genuine defeat | Alive unfinished | Control → cyclic emitted projectiles | Control → cyclic unshielded hits |
|---|---:|---:|---:|---:|---:|
| Normal | 419 | 7 | 6 | 2613 → 8179 | 71 → 178 |
| Bullet Hell | 421 | 9 | 2 | 4254 → 15935 | 96 → 265 |
| Bullet Hell ×2 | 414 | 16 | 2 | 7214 → 28714 | 139 → 360 |

All original 18-shard context/flight checks passed and no errors. Balance acceptance remains unmet: normal/BH not all-clear and ×2 isolated failure rate below 50–60% goal per primary. Unfinished runs are not counted as either defeat or clear. Final additional unfinished cases were two mirrored Crimson Nebula r20_1_2 Plasma Spreader entry-rank-8 flights each in Normal and ×2, alive at 300 seconds. Distinct from the independent full-sector ×2 repeat results: cyclic eight defeats in twelve, finite four; original Hive lock retest cleared with bounded-risk pilot. See V9-Completed-x2-repeat-summary.md. All seven Normal defeats have a demonstrated aim-only counter without additional shields, documented in V9-Normal-Formation-Counters.md.

Owner explicitly authorized technical merge and standalone RC7 playtest candidate after verification, not balance sign-off. Freeze tuning and retain current cyclic rules; preserve ordinary production defaults and separate later RC package identity. The merged integration with current main and the new exported profile have their own technical gates. Human playtest remains necessary.

Evidence hashes:
f6a53123de2bc1ce933db3b36647a8e0c0cbfc989922557e4fb820134e53ab1a  V9-Completed-entry-rows.jsonl.gz
2b3820a714abfc319a521c90d615cb6a55478904da6491aa4018c270bc47238a  V9-Completed-entry-contexts.jsonl.gz
8602d40b2779c8ec6e3a974300007dbcac1ff1b43118f3b259dafa0ac27e4a8c  V9-Completed-entry-summary.md
c8af709c01c29716490f135925f8df388bbaa69153e955c7da3941c1ff3deead  V9-Completed-entry-provenance.json
ee2ac36dc9853c992783aead834e25dba1e1e155cc6f775d58325fdf22c0643a  V9-Completed-memo-overlap-group4.log.gz
ed2309980877aac5364380c4e1d56776329b8900f0bf3c240f69a99b9dec2317  V9-Completed-memo-duplicate-group12.log.gz
