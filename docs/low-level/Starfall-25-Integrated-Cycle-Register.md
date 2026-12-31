# Starfall: 25 integrated improvement cycles

**Status:** approved and in progress, 31 December 2026. Baseline `4a87ae86a04e05f486d9c02f7431a9eb97d4a413`, the verified result of the [audio, effects and UI polish cycles](RC7-Audio-Effects-UI-Polish-Register.md). The published RC7 playtest is unchanged.

## Purpose and scope

Improve the current six-sector game without depending on a human playtest to discover objective problems. Audit broadly in parallel, fix every supported defect in the current pass, integrate the changes, and use the resulting source as the next pass's starting point. Twenty-five cycles are the requested number of reassessments, not a quota for code changes or pull requests. A verified no-change result is preferable to a speculative intervention.

| Parallel track | Priority | Measure and verify |
| --- | ---: | --- |
| Performance and responsiveness | 40% | Fresh/populated startup, certified and fallback transitions, resource residency, input-to-action delay, frame-time distribution and dense combat. The native Windows startup goal remains under one second. |
| Gameplay robustness | 30% | Source-owned attacks, shield and recovery behavior, formation and cyclic flight contracts, boss phases, weapon progression, and paired-seed encounter/pilot outcomes. |
| UI consistency and accessibility | 15% | All entry paths, four campaign modes, Hangar, settings, practice and Test Lab, combat HUD, pause/results, focus/input and display scaling. |
| CI and test performance | 10% | Actual queue and execution time, critical paths, matched workloads, independent source proofs and authenticated artifacts. |
| Code and content consistency | 5% | Active decisions versus actual implementation, redundant definitions, obsolete paths, docs links and terminology, maintainability and provenance. |

Priorities allocate audit effort, not a minimum number of mutations. Tracks use isolated candidate workspaces; coordinate overlap, combine only compatible changes and confirm the exact integrated head before merge. Begin independent work while CI runs, but revalidate a candidate if its predecessor changes.

## Restrictions and acceptance

- Follow the [current design decisions](../design/CURRENT.md), [documentation standard](../Documentation-Standard.md) and [low-level restrictions](Decisions-and-Restrictions.md). Do not introduce new campaign sectors, new balance parameters or arbitrary changes solely to meet a metric. The four playable modes and diagnostic Bullet Hell ×2 are distinct; evaluate starting tiers and the 300 ms pilot against the approved shared-base balance criteria.
- Preserve source-owned threat fairness, cyclic flight design, save/progression authority and certified encounter proof/receipt relationships. Fix objective behavioral defects only with a reproducing witness and regression coverage. Human fun, aesthetics and physical-device feel remain unqualified by automation.
- Preserve all required checks, independent proofs and the existing full checkpoint policy. High-risk integrated cycles require the full Windows gate. Report queue versus execution separately. Do not remove assertions, reinterpret failures as passes, or add artificial timeouts to full verification.
- Preserve original authored art/audio provenance and accessibility. Do not change the public Windows release as part of this initiative.
- Use matched predecessor and candidate observations. Separate local/headless results from native Windows software-renderer results and physical-device results; report the limitations. No unsupported speedup claim or forced change where evidence does not justify it.

## Starting evidence

At #580, 24/24 full Windows jobs passed, with 48 certified roots, 32 matched transitions and 6,837 native UI checks. The full-gate log span was 14m27s, including about 5m48s critical runner queue time. Native software-rendered title was 4.766s fresh and 4.782s populated; headless 1.297s. These are observed baseline times, not physical-GPU or human-feel results. See [final qualification](https://github.com/mmilja/project-starfall/pull/580).

## Cycle results

Record each completed cycle's actual findings, changes or justified no-change, exact local and hosted evidence, merged pull request, and remaining limitations here or in its linked evidence note. Report only completed integrated cycles as verified.

### Cycle 01 — verified and merged #581

Exact predecessor: `4a87ae86a04e05f486d9c02f7431a9eb97d4a413`.

- **Runtime:** [matched title resource residency evidence](RC7-Integrated-Cycle-01-Runtime-Evidence.md). Two deferred presentation resource loads save 2,788,334 monitored static bytes (5.48%) at actual headless title; identical decoded artwork is loaded when needed. No Windows startup speed claim.
- **Gameplay:** [actual recurring Needle and Mine Layer contact correction and pilot receipt proof](RC7-Integrated-Cycle-01-Gameplay-Robustness.md). Nine physical attacks across three independent fixtures, accepted contacts increase from 3/9 to 9/9 with identical attack times and no grace/damage/stat change. Same ongoing mine remains deduplicated. Five Python validation tests cover 3,888 archived rows; all pass. Deferred pilot-only prediction issue requires matched study.
- **UI:** [actual high-scale disclosure evidence](RC7-Integrated-Cycle-01-UI-Evidence.md); actual high-scale warning and Test Lab disclosure fixes preserve focus, settings and encounter selection. Exact candidate targeted exported warning 49/49 (predecessor six failures) and Lab 85/85 (predecessor nine failures). Full exported local UI 6,815 checks, zero failures; integrated native qualification pending.
- **CI:** [optional matched Normal Core tail benchmark](RC7-Normal-Core-Tail-Timing-Experiment.md) for existing C27–C30 serial chain and independent L10, with preserved raw logs and per-script markers. Required contact regression added to existing full and focused verification, and the receipt validator tests added to the existing focused Python check. Existing mandatory tests/job names remain intact. No measured native optional speedup yet.
- **Maintainability:** seven active docs aligned with the actual 24 full job keys, current build identities, #580 completion and startup target. Link audit 361 relative links/18 active pages; 2,426 original label trigger comparisons all pass. Static audit of 836 scripts found no exact duplicates. Candidate obsolete helper requires separately verified removal rather than deletion by name alone.

Integrated local import with exact 4.7.2 succeeded; actual recurring contact, cyclic live, Core survival and passive shield probes exit 0. Core survival retains existing teardown warning. Exact candidate `9336d4ed479e4d69aaa44a65bb1eaac8cf4600ff` merged as `4daddcaff30e3b0b02aef39c48980d93b8039670`; confirmed exact tree `8700edcfd0865039cb85d06c71fdea5c61cbd455`. [PR #581](https://github.com/mmilja/project-starfall/pull/581), all seven exact mandatory/independent production verification workflows passed (focused 52985539927, full 52985571184 24/24, menu 52985578993, ref 52985583996 6/6, parent 52985588550 6/6, native 52985599375 4/4, cert 52985565723). Actual full campaign 24 clears and native UI 6,996/0, 48 roots and 32 entry transitions. Full CI dispatch-to-completion 13m57s. Optional tail benchmark 52985604924 failed the Windows unit path fixture before benchmark commands: native speed gain not established. Corrected fixture in C2, retest optional there. No required check waived or failed; no release.

### Cycle 02 — verified and merged #582

[Five-track evidence](RC7-Integrated-Cycle-02-Evidence.md): release detached verification-reference rows after actual scene departure; correct Wellwright unique lens pulse contact IDs; keep long binding captions accessible and reset focus/retry visible; fix optional Windows benchmark fixture and add opt-in campaign phase timing; remove confirmed unreferenced helper and correct contributor commands. Reconstructed exact integrated source was locally compiled and exported, real cyclic contact witnesses passed (C1 9/9 and C2 24/24), actual UI suite 7,029/0 and Python tests passed. Exact candidate `c54125be33c6532cf749a151466f72d1fedc1f86` merged as `d8e7c8a4f4189bc6527e393df435d0c87664a126`, verified exact tree `1abb95fa625f7688428e6067f80124cfce409397`. [PR #582](https://github.com/mmilja/project-starfall/pull/582): all seven production workflows passed (focus 52988398883, full 52988414637 24/24, menu 52988420332, reference 52988425262, parent 52988430046 6/6, native 52988440315 4/4, certified 52988411075). Full CI 15m45s dispatch-to-completion; 7,214 native graphical UI checks, 48 roots and 32 entry transitions. Optional native tail benchmark 52988445760 still running at merge; corrected Windows fixture passed; no speedup claimed. No new release or balance-parameter changes.


### Cycle 03 — verified and merged #583

[Five-track evidence](RC7-Integrated-Cycle-03-Evidence.md): rejected a slower graph decoder; corrected ranked Rail contact with nonshootable mines and physical Bulwark screens; restored continuous high-scale Hangar comparison and Recovery filter reading; enabled matched S19c telemetry and optional Expert Early worker timing; removed redundant route authority and clarified documentation. Actual full exported UI 7,252/0, targeted UI 24 failures to zero, E05 three failures to zero. Exact candidate `28600888489a4ee050dae25850beb3b82af53ad7` merged as `6351cb4804f4d0918bb527eeec7adf26382b924b`, verified exact tree `7ad5c6c33b3984ee78e01f1a0e6c3fd650eedfa8`. [PR #583](https://github.com/mmilja/project-starfall/pull/583): all seven production workflows passed: focus 52991544488, full 52991562407 24/24 (15m29s dispatch-to-completion), menu 52991568235, ref 52991571996, parent 52991578993, native 52991587853 (7,437 graphical UI checks), and certification 52991560127 (48 roots, 32 transitions). Real native timing retained all 54 original proof lines, 75.145% of campaign time source preparation. Optional Expert Early experiment still executing, no native promotion. Separate C2 Normal Core tail benchmark completed success in both counterbalanced arms; C4 adopts only that measured change.


### Cycle 04 — verified and merged #584

[Five-track evidence](RC7-Integrated-Cycle-04-Evidence.md): defer six original flagship texture loads, fix actual exposed stationary terminal contact and Results reading, adopt independently measured native Normal Core scheduling while retaining all proofs and jobs, unify Settings page authority and clarify generated-only policy. Local actual UI 7,287/0 plus 71/71 Results and 24/24 terminal checks; six current and three legacy matched headless boss mount observations. Exact candidate `bbe2cfcc17d6453b754cac824b3ff4d6a8c5c276` merged as `2847c1b6a2512e54be47524d4686304108cb1ce8`, verified exact tree `8e6ab8a4a298c2d62e35106fc266430be3c2a084`. [PR #584](https://github.com/mmilja/project-starfall/pull/584): all eight production qualification workflows passed: focus52994511983, full52994525850 24/24 (18m52s dispatch-to-completion), menu52994529613, reference52994533329, parent52994536878, native52994545593 7,472/0, cert52994520327 48 roots /32 transitions, matched native art52994552194 9/9. Exact nine complete frame and nine ROI PNG pairs identical; title resource count 457→454 and cache3→0, mount6→1, return6→0. Native static memory increased slightly 1,116–2,788 bytes; local ~2.21MiB headless gain is not a native memory/startup claim. All five actual required Normal Core wrapper commands passed, authenticated roots and witness unchanged. No whole-gate speed claim.


### Cycle 05 — verified and merged #585

[Five-track evidence](RC7-Integrated-Cycle-05-Evidence.md): rejected subthreshold signature optimization, strengthened accepted-contact evidence (12,960 genuine rows/2,106 contacts), fixed visible salvage effects in all four scales with real keyboard/controller/pointer input, optional staged package scheduling experiment not promoted, canonical recovery starter ownership and technical decisions. Actual 7,295 exported UI checks passed. Exact candidate `d47c8bb7ae4a81f622f974c69b4cd95b61e9153a` merged as `4ff164507f7dcbc978659d57895935e2e9215185`, verified exact tree `d5a083e22c5022de4ced0b8d1ece42a48cfd329c`. [PR #585](https://github.com/mmilja/project-starfall/pull/585): all seven exact production workflows passed: focus52997735534, full52997757726 24/24 (12m26s dispatch-to-completion), menu52997761557, reference52997769006 6/6, parent52997771259 6/6, native52997781912 4/4 (7,480 native UI checks, zero failures), cert52997753500 48 roots /32 actual entries. New 8 genuine boss-only Lab salvage visual fixture views across four scales passed; exact artifact18343433002 independently inspected. 12,960 genuine flight records/2,106 contacts retained. Optional package scheduling experiment not promoted; no balance or startup-speed claim. No new release.


### Cycle 06 — candidate, qualification pending

[Five-track evidence](RC7-Integrated-Cycle-06-Evidence.md): rejected slower witness filter, restored complete keyboard/controller reading of all 22 recovery roadmap rows, adopted the independently measured native Expert Early worker schedule without removing checks, added raw occupancy reporting and canonical preference domains. 57,152 actual paired validator calls over eight roots matched exactly; local runtime candidate was 3.16% slower and not shipped. All 32 mode/scale/input combinations read every row in order, and actual exported full UI 7,319/0. Gameplay audit found no demonstrable new defect. Exact native and certification qualification pending.
