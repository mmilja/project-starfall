# RC7 music, sound, effects and parallel UI polish

## Scope and decisions

Fifteen substantial iterative cycles, requested 30 December 2026 after the fifteen performance/UI/CI cycles. In each cycle, audit the current game across soundtrack, mix and transitions, accepted sound effects and critical warnings, visual combat feedback and accessibility. Independently audit UI usability and visual hierarchy. Implement warranted changes, then reassess the integrated result. Do not equate one small fix with a completed cycle, or invent changes to reach a quota.

- Keep gameplay, damage, difficulty, progression, encounter certification, warning timing/geometry, input authority, and saves unchanged.
- Preserve the original Starfall art language and generated-only non-engine media. Document original synthesis or generated asset provenance; no externally sourced music or samples.
- Keep effects concise, readable, appropriate to their source, and clearly separated from critical alerts. Maintain independent settings and reduced-flash/high-contrast behavior.
- Preserve every existing mandatory test and exact proof. Use focused CI on changes and exact combined verification at integration; develop independent patches while CI runs. No new public release is authorized by this polish request.
- Report each cycle's concrete changes, measured evidence, exact qualification, and remaining subjective listening or readability checks. A numerical or headless pass is not equivalent to physical-device audio/visual review.

## Cycle register

Baseline: `f6e4b51918d0fc88ca516a078d75ad530ee83645` (all prior 15 runtime/UI/CI cycles complete).

| Cycle | Audio | Effects | Parallel UI | Integration |
|---|---|---|---|---|
| 01 | [Score fades, fitted voices and cue priority](RC7-Audio-Cycle-01-Evidence.md) | [Accepted feedback and shield clarity](RC7-Effects-Polish-Cycle-01-Evidence.md) | [Menu interaction and replay status](RC7-UI-Polish-Cycle-01-Evidence.md) | Verified and merged #566 |
| 02 | [Visible-source warning cues](RC7-Audio-Cycle-02-Evidence.md), [approved fitted routing](RC7-Audio-Cycle-01-Fitted-Routing-Evidence.md) | [Arrival clarity and actual graphical witness](RC7-Effects-Polish-Cycle-02-Evidence.md) | [Test Lab path and readiness](RC7-UI-Polish-Cycle-02-Evidence.md) | Verified and merged #567 |
| 03 | [Menu phrase continuity and audio audition](RC7-Audio-Cycle-03-Evidence.md) | [Secondary state cues in Low/Reduced](RC7-Effects-Polish-Cycle-03-Evidence.md) | [Results disclosure and destination labels](RC7-UI-Polish-Cycle-03-Evidence.md), [audition UI](RC7-Audio-Audition-UI-Cycle-03-Evidence.md) | Verified and merged #568 |
| 04 | [Original flagship arrangement studies](RC7-Audio-Cycle-04-Evidence.md) | [Ambush concealment and pickup direction](RC7-Effects-Polish-Cycle-04-Evidence.md) | [Grouped fit comparison and encounter labels](RC7-UI-Polish-Cycle-04-Evidence.md) | Candidate; exact combined verification pending |
| 05 | [Actual dense mixer diagnostic](RC7-Audio-Cycle-05-Evidence.md) | [Independent visual audit](RC7-Effects-Polish-Cycle-05-Independent-Audit.md), no separate justified change | [Recovery disclosure first-item reveal](RC7-UI-Polish-Cycle-05-Evidence.md) | Candidate; actual diagnostics pending |
| 06 | Pending | Pending | Pending | Pending |
| 07 | Pending | Pending | Pending | Pending |
| 08 | Pending | Pending | Pending | Pending |
| 09 | Pending | Pending | Pending | Pending |
| 10 | Pending | Pending | Pending | Pending |
| 11 | Pending | Pending | Pending | Pending |
| 12 | Pending | Pending | Pending | Pending |
| 13 | Pending | Pending | Pending | Pending |
| 14 | Pending | Pending | Pending | Pending |
| 15 | Pending | Pending | Pending | Pending |

The first integration candidate combines three independently authored, disjoint source/test patches (#557 effects, #558 UI, #559 audio). Each original head remains part of the commit ancestry. Verify the exact combined tree, not simply the individual focused results. Later cycles remain separate until their predecessor is qualified.

Cycle 02 combines exact #560, #561, #563 and #565 source/test changes after the Cycle 01 combined content. The explicit owner-approved eight existing audio call-site substitutions preserve every nonaudio line, including historical fallback; exact E01–E08 behavior and R15 fitted-path assertions remain mandatory. The opt-in native feedback witness independently must pass; optional step status alone is not proof.

## Cycle 01 integrated evidence (merged 30 December 2026)

- Exact head `8df222b13543e164d4c5ee00259ec30ff3a99aff` merged as `4ea99029c6413b03022ed63124c50d790edb7f80`, exact game/tree unchanged, candidate-to-main diff zero. GitHub recorded all #557–559 and #566 merged.
- Full Windows run [52745749863](https://github.com/mmilja/project-starfall/actions/runs/52745749863): 24/24 jobs, wall 31m 58s including hosted runner waits. Exact focus 52745716261 (25/25 selected), menu 52745750209, native 52745750191 (4/4), reference 52745751423 (6/6), parent 52745750957 (6/6), certified entry 52745750031 all passed.
- Exact native Normal artifact 18237809824 SHA-256 `b1a68127380191ab845cc898539f4e668934907d7c49b115bf29fcd062bc335d`: 5,269 UI checks, zero failures, four original salvage offers, 62 screenshots including eight new campaign status captures reviewed. 49/54 prior captures pixel-identical; five changed pairs visually reviewed, no blocking problem. Actual native display pointer remap, Keep/Revert, live flight input and all new UI checks passed.
- Actual Windows audio checks: score 13 tracks, 10 original variants and eight new secondary voices, zero failures; R15 six primaries zero failures; actual sector/flagship transition passed. 105/105 original PCM checks matched. 21 original sources cached and reused. Fitted routing for remaining eight audio call sites is not part of C01; #565 is included in C02. Known older headless teardown signatures remain; do not claim clean shutdown or subjective physical-device sound quality.
- Exact cert artifact 18240406306 SHA-256 `3f47f931924857e2f2525025666bd0117b395260be759f3be08c0e87fe757992`: 48 roots, 49 payloads, 48 exact phase rows, 32 paired transitions, nine boot markers. Source, signatures, receipts, entry ranks and profiles match. Native certified/fallback fresh Normal 3.539/6.312s, Expert 2.539/7.581s, BH 3.171/11.139s, EBH 3.598/14.496s; not an incremental C01 startup speed claim. VFX event logic passed; direct event pixel proof remains C02, as ordinary screenshots do not capture those events. No public release.

Cycle 03 candidate includes exact C02 fixture correction, the separately authored results and secondary-visual deltas, and combined soundtrack/audition helper plus UI and native regression coverage. No new imported asset, persistent score player, source/progression or combat changes. Exact integrated and native checks remain necessary.

## Cycle 02 integrated evidence (merged 30 December 2026)

- Exact head `2a67eaebb6b3e371d904aa6c1ae5ff47b97ee818` merged as `23c3369bd3004ed95d90747362422afd6c3b9ba3`, exact game/tree unchanged, candidate-to-main diff zero. GitHub recorded #560, #561, #563, #565 and #567 merged.
- Full Windows run [52754022904](https://github.com/mmilja/project-starfall/actions/runs/52754022904): 24/24 jobs, wall 15m 57s. Exact focus 52754022892, exported menu 52754022940 (5,385 checks/zero), native 52754023195 (4/4), reference 52754023005 (6/6), parent 52754022969 (6/6), certified entry 52754023307 all passed. Initial four Shield retrieval fixture failures were corrected by settling actual layout before the original pointer click and separating visibility, focus, selection, pressed and unchanged admission assertions; no production change or assertion removal. Final native actual Shield B visible and selected at all scales.
- Exact final Normal artifact 18243220654 SHA-256 `edac35e547556f96b319efa260ad0be55fa83be4f8a8b6a2caa2c21f77ddcf2d`: 5,480 checks, zero failures, four authentic salvage offers, 64 captures, 19 changed and two new images inspected, no clipping or blocking UI issue. Actual Test Lab path selection and utility restriction checks passed at all four scales; all original profile/geometry and action tests retained.
- Actual 24 fitted secondary module/path combinations and 18 existing authored warning scenarios passed. Original 13 score loops preserved; three new deterministic warning voices use independent Warning Signals bus. The owner-approved eight existing playback call-site substitutions preserve every nonaudio line and historical fallback. No new combat or progression behavior.
- Exact final Bullet artifact 18241294862 SHA-256 `16adb294393e163e8e97ebec2d988ea33ae091e6dc10309942b230474def4761`: all 27 720×960 actual gameplay images pixel-identical to earlier reviewed artifact; 12 A/B/A region comparisons independently matched, all restored, source and profile unchanged. Death pixels 60/60/43/43; pickup 89/128/94/94; shield glints 137/88/0/0 (Standard/High Contrast/Reduced Flash/Low). No unintended outside-crop differences. Actual arrival arrows, first enemy death, collected rank and protected carrier blocked shot observed; no hidden actor revealed.
- Exact cert 18243168424 SHA-256 `467876cdcc962920d7093d931c3c415460d954a20ca983f7ee64156dc3b547d8`: 48 roots, 49 payloads, 48 exact phase rows, 32 paired transitions, nine boot markers. Source/live signatures, Q, receipts, entry ranks and profiles match. Native certified/fallback fresh Normal 2.610/4.771s, Expert 1.956/5.681s, BH 2.509/8.061s, EBH 2.849/10.623s; not an incremental performance claim. Actual lifecycle/certification logs clean apart from expected renderer notice; packaging console known generic teardown warning eight objects/four resources (prior four/two; attribution unverified). No public release.

Cycle 04 keeps the original thirteen shipped tracks, adds two optional reproducible original flagship arrangement studies with rendered numerical comparisons, and addresses actual ambush fog, pickup indicator direction and fitting/Lab hierarchy. Optional native graphical witness expands prior real event captures with an exact predecessor comparison, without altering timing or source authority. Candidate only until exact qualification.

## Cycle 03 integrated evidence (merged 30 December 2026)

- Exact head `f5f955f55e968751bdb4a770a3c75d392bbe1678` merged as `0ebf9e3b7ae2e6e6d1ec4a72e7919e6114852a16`, exact tree unchanged, candidate-to-main diff zero. GitHub recorded #562, #564 and #568 merged.
- Full Windows [52757997118](https://github.com/mmilja/project-starfall/actions/runs/52757997118) 24/24 real wall 14m03s. Focus52757304193 (30/30), menu52757304279 (5554/0), native52757998066 4/4, ref52757998457 6/6, parent52757998219 6/6, cert52757997202 all exact success.
- Exact native Normal artifact18242999867 SHA-256 `0d33185a3d7e1ce04c10d4a1dfaed0c96f04d9b8ae183b098457ae136ae84740`: 5691/0, genuine salvage4/0, 70 captures, six added and 20 changed visuals reviewed, 44 common identical. Actual 100/175% preview buttons/readouts and mute feedback, pinned controls, actual route and independent bus/profile assertions all pass. Results expansion below fold at 100% is a verified remaining UX opportunity addressed in C05.
- Actual menu playback resumes its prior cursor in current Normal menu-to-Hangar-to-Back; alternative overlays preserve the original player, real sector launch uses sector start, Retry preserves score identity and return starts fresh. Focused dummy-mixer actual transfer/restore .18799999s, audition two independent buses/one player/profile unchanged, live sector-boss-Retry failures0. Existing 24 fitted paths and 18 warning cases, old PCM 105/105 preserved. No audio-specific errors or leaks; do not infer physical-device listening or observed clipping from Dummy driver.
- E02/03/04 actual live source/paid secondary tests passed, including profile/stock paths, actual guidance/target, fuse/charge and contact semantics. Low/Reduced markers stay meaningful; no actual secondary pixels in the ordinary prior VFX witness. Bullet artifact18244541880 SHA-256 `e02c77e824f4dfaa82e73d080cdf5f32542ca640e513b6adeeee29ea71c5e49b` all27 images pixel-identical C02, all12 actual A/B/A restored, exact profile/source/receipts.
- Exact cert 18244178878 SHA-256 `4e146f6b8f37817ef0c68cf30b906a65bb37ad377cca2e90e0eff93fc183195a`: 48 roots, 49 payloads, 48 exact phase records, 32 paired transitions, nine boot-marker logs (two headless markers observed after process exit due polling, not missing). All source, live signatures, Q, ranks, receipts and profiles match. Native certified/fallback fresh 3.309/6.193s Normal, 2.467/7.376 Expert, 3.169/10.764 BH, 3.589/14.096 EBH; not an incremental performance claim. Known generic packaging shutdown four objects/two resources; actual cert/lifecycle logs clean except renderer. No new release.

Cycle 05 includes an opt-in real native mixer capture plus verified recovery disclosure behavior defects; a separate VFX audit yielded no independently justified change. The previously approved but rejected visual tracking-indicator mutation is explicitly excluded, with all steering and presentation behavior unchanged for that scope. Diagnostic must independently pass actual output/coverage and profile checks before qualification; do not treat optional step success or failure alone as proof.
