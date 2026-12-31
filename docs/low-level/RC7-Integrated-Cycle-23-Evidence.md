# Cycle 23 — reconstructed comparison reading, missile clarity, roadmap proof and blocked-fix register

Exact clean C22 predecessor 5bd1f04012b4c8834bf76d7da8fcecd67fcedfde, game1b3337fe084822b38315d5f6d80a0caad9feec88. No balance or release change. Both separately review-blocked fixes remain excluded. See [blocked-fix register](Starfall-Blocked-Fix-Register.md) and [technical review report](GitHub-Narrow-Diff-Review-Report.md), documentation only.

## Gameplay and maintainability

Fresh actual source audit of physical tether/gravity, recurring rails, support ownership, escort departure and contact clipping found no objective new defect. Existing independent cycle, warning and immutable launched-tail controls remain unchanged. No gameplay mutation.

Actual Test Lab missile previews: clean base113 pass +24 missing or ambiguous actual details, candidate137/137. Burst center and outer speed are now distinct, using the existing immutable authored shot row: Stock center/outer680, A800/700, B720/720 px/s. Warden Rack clearly distinguishes lock angle and immediate/0.16s guidance delay, Stock travel680, alternative840 px/s, finite B turn cap360°/s, Stock/A uncapped. Existing rank-five data and physical launches unchanged. Stock/path actual keyboard selection at all four scales, admission, visibility and isolated profile/source nonmutation pass. E01 and E03 independent actual source tests exit0: existing charge/coverage, real delayed tracking, locked target and seed independence; moving delay contact offsets0,-2,+2 preserve HP100/97/100 and shots1/0/1. Exact independent scoped branch a0ca126eea77b56c5fac2ea8dc61aef3b6bb1287 treef4b3ecae8f02c0dcd406278785ce68f9b5e78bad. Existing gameplay rules remain.

## UI

Real Normal Hangar at 100/125/150/175%, keyboard and controller. Alternate owned fitting, artwork rank30; actual comparison opens then actual Settings and Back reconstructs same visible expanded comparison without its reading handler. Baseline 127 assertions, 16 intended failures: 8 missing reader and 8 actual Down skips contiguous text. Other actual settings focus, visible content, draft/gear/rank/status, pinned actions and profile bytes passed. Candidate reuses existing shared reader on a reconstructed visible comparison without revealing, moving scroll or stealing the Settings return focus. Actual 143/0: all eight newly rebuilt readers installed, complete contiguous text, real Down at end next action, real Up at beginning opener, stable fixed actions and exact profiles. Existing C3 reader and cleanup retained. Added two native high-scale captures to original lifecycle job (145 checks expected); native pending.

## CI

[Roadmap identity and fast exit contract](RC7-C23-Roadmap-and-Fast-Exit-Contract.md): exact C9 real 32 roadmap rows/4 finals pass four blocks; four duplicate substitutions preserve earlier count8 but new checker rejects all four. Corrects missing immediate PowerShell exit guard on C22 new inventory unittest. Actual old workflow rejected by static guard; all19 Python calls now individually fail closed, four negative mutations. Eight inventory unit tests, original selector 9,538/0, Results6 and seed11 failure controls pass. Exact independent scoped CI-only branch fb8f1ecc4aa3efd39a4a55dfdd5a4b3f1b562cf2 treeeabbe4c472c9ec6673a349f10e161a9f26879eb8, unchanged C22 game. Additive menu verification and existing native graphical capture only; no new required job, no removed tests and no timing claim.

## Integrated current qualification

Exact local game66fc11dae5477357e32f05b295de03a2c78dddbe, matching exported PCK 8a6b0778782f14a98f28e25b246701f6754fd9f256cfdee3597e484717e352c0, exact matching engine 4.7.2. Actual Normal entry and Retry passed without observed console warning. Exported UI7936/0, comparison143/0, missile137/0, Results77/0, typed seed7/0, no errors in focused witnesses. Native seven mandatory gates and exact independent evidence pending; no public release.

## Runtime — threaded fitting graph diagnostic (rejected)

Isolated study over exact clean C22; production candidate does not include any asynchronous code. One process-bounded immutable Script reference, asynchronous request only after actual title UI, temporary watcher drains on completion, first real Hangar claims synchronously if pending. The initial 48 instrumented observations were invalid for measuring threading: the probe's wider imports made the target already cached (24/24 candidate arms). Replaced it with a minimal Store/Scope/Route-only probe.

48 fresh actual minimal processes, four modes × 0/100/300 ms intentional idle × ABBA (two each arm), identical exact history, entry/gear status/focus/profile invariant across all runs. All 24 candidate runs truly requested and drained once, watcher absent, no script/error marker. Local cumulative median to actual Hangar readiness, excluding intentional idle, ms:

| Mode | Idle | Original | Prefetch |
| --- | ---: | ---: | ---: |
| Normal | 0 | 275.8 | 278.8 |
| Expert | 0 | 336.4 | 252.7 |
| Bullet | 0 | 1473.2 | 1292.3 |
| Expert Bullet | 0 | 1177.8 | 1346.3 |
| Normal | 100 | 242.4 | 245.9 |
| Expert | 100 | 299.0 | 262.2 |
| Bullet | 100 | 1343.7 | 1151.3 |
| Expert Bullet | 100 | 1286.0 | 1242.5 |
| Normal | 300 | 294.1 | 209.2 |
| Expert | 300 | 295.8 | 256.8 |
| Bullet | 300 | 1392.0 | 1302.8 |
| Expert Bullet | 300 | 1175.5 | 1127.5 |

Zero-idle Expert Bullet regressed 14.3% (~168.5 ms) and median maximum delivered frame gap 990.1→1191.7 ms. Normal zero-idle frame gap also increased 65.3→109.5 ms despite a shorter title phase. Extras→Back while pending correctly drains exactly one request and frees watcher; immediate abrupt exit while pending showed 351 ObjectDB/331 resources/6 RID versus matched baseline abrupt exit 350/331/6 (not a clean shutdown claim). Therefore reject the prefetch candidate by the predeclared immediate-click and frame-gap criteria, also absent native graphical parity. No production performance mutation or claimed startup gain. Original game source and native qualification remain authoritative.
