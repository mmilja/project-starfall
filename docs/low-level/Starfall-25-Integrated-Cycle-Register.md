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


### Cycle 06 — verified and merged #586

[Five-track evidence](RC7-Integrated-Cycle-06-Evidence.md): rejected slower witness filter, restored complete keyboard/controller reading of all 22 recovery roadmap rows, adopted the independently measured native Expert Early worker schedule without removing checks, added raw occupancy reporting and canonical preference domains. 57,152 actual paired validator calls over eight roots matched exactly; local runtime candidate was 3.16% slower and not shipped. All 32 mode/scale/input combinations read every row in order, and actual exported full UI 7,319/0. Gameplay audit found no demonstrable new defect. Exact candidate 360fd8bd3d24af8ce18b2ffc01e7bb02f210ba7b merged as e4b5bc3c8d5d919e2002d167a0d2c88e89d4d630, verified tree ff6d64a8e9f706e83a3ab06ef217dec13836f0b9. [PR #586](https://github.com/mmilja/project-starfall/pull/586): seven exact workflows passed: focus53000733482, full53000747499 24/24 (14m46s dispatch), ref53000753788 6/6, menu53000759694 7319/0 and all 32 exact 22-row traversals, native53000765058 4/4 (7504/0, 100/175% actual roadmap captures), parent53000771567 6/6, certified53000777082 48 roots/16 certified plus 16 fallback entries. C3 measured Expert Early schedule confirmed with all original checks. Certification queue 6m43s, package 9m20s, four-mode entry/fallback 8m32s. No release or balance change.


### Cycle 07 — verified and merged #587

[Five-track evidence](RC7-Integrated-Cycle-07-Evidence.md): recurring proof event-boundary reuse preserves original steering and proof result; local actual 212 paired calls 61.32% targeted improvement, all 48 original committed bank roots rederived exact. Fixed actual paid Patient Rack B5 contact time interval, three controls and full E03. Long fitting source names readable through actual popup selection across four modes and scales (64), exact exported 7375/0; existing input/profile preserved. Canonical seed and rank domains, optional Armada timing experiment not promoted. Exact candidate 6562d517d2165597a0bab0ec4449ab5335b23853 merged as 50e9c7f3195c09783af885362ad59019d86e356c; verified main tree 8e6f90c114a1c225f797f599f24919ee481cfbd2. [PR #587](https://github.com/mmilja/project-starfall/pull/587): all seven exact gates passed focused53004652484, full53004662484 24/24 (11m57s dispatch), ref53004667023, exported menu53004671142 (7375/0 and 64 cases), native53004676625 (7560/0 and eight verified fit source PNGs), predecessor53004679862, certification53004687417 (48 roots and 16 certified +16 fallback native transitions). Actual nine boot markers, fresh4.890s/populated4.813s/headless1.297s on software renderer; <1s native goal unmet. No release.

### Cycle 08 — verified and merged #588

[Five-track evidence](RC7-Integrated-Cycle-08-Evidence.md): rejected marginal warning extent optimization, corrected false moving Needle split contact with exact control intervals, prevented overlength seed truncation, clarified fixed steering utility and bound ROI receipts to actual input pixels. Actual exported UI7415/0 and targeted typed seed7/0. Exact candidate e7b8766e78834e4a41f69032d7bb71dec1309dc2 merged as ea2053e71dd7f59cee7390632d8915ccb77f1a9c; verified main tree 1d0220e293d8728dea73d674c5347681e6fbbb7a. [PR #588](https://github.com/mmilja/project-starfall/pull/588): all seven exact gates passed focused53009012138, full53009028320 24/24 (13m09s dispatch), ref53009031392, exported menu53009029482, native53009029802 (7600/0 and actual native_paste=true 9/0), predecessor53009031430, certification53009027903 (48 roots and 16 certified +16 fallback native transitions). All 43 original job receipts passed. No balance or release change.

### Cycle 09 — verified and merged #589

[Five-track evidence](RC7-Integrated-Cycle-09-Evidence.md): actual eight regenerated Final Armada roots match, diagnostic signature and sweep hot paths identified with no runtime mutation; no proven new gameplay defect; practice geometry and actual pointer presses verified; correct pending reward duplicate in remaining results and preserve banking authority. Exact 77/0 controlled result proof and 7415/0 exported UI. Strict exact-head CI evidence index rejects ambiguity; six units and original selector 3110/0. All seven exact mandatory native and independent gates required before merge. No release or balance change.

Exact candidate `764d1d686fcdee3a8fcad293bceb2ae949b55ef1` merged as `541f8d31918e7a62dbdbe163ac118a672e9d50ce`, exact main tree `fa33bab26b4b181e4c75b27d54b03103b76bc4dc`. [PR #589](https://github.com/mmilja/project-starfall/pull/589): all seven exact mandatory workflows passed (focused53014126673, reference53014126697, menu53014126651, certified53014126696, parent53014126653, full53014126751, native53014126635), 43/43 jobs including 24/24 full Windows. Exported menu 7,415/0; controlled Results 77/0; 48 roots and 16 certified +16 fallback native transitions. Both stale 71-count markers corrected to 77, preserving original assertions. Optional aggregate timing telemetry unavailable; no timing improvement claimed.

### Cycle 10 — verified and merged #590

[Five-track evidence](RC7-Integrated-Cycle-10-Evidence.md): exact cyclic endpoint settlement, measured local route sweep reuse, actionable unbound-control practice guidance, current Rig B supply-cell caption parity, and additive verification. Native qualification pending. All seven original mandatory workflows required; no release or balance change.


Exact candidate 3526616727b79a42c7c5659d22f26471522a4b86 merged as d09fa3ad05537cbd98acf555e2ea2d85072cd6d2, exact main tree 5be90859e27e76f72330014770f8c72f2291b155. [PR #590](https://github.com/mmilja/project-starfall/pull/590): all seven required workflow runs passed (focused53017864130 full53017874236 menu53017875293 native53017876860 cert53017874357 predecessor53017876362 reference53017877665), 43/43 including 24/24 full Windows. Native UI 7600/0, exported7415/0, Results77/0, actual sweep126/0 (Needle2/Wraith2/Evasive6), actual native Rig caption2/0, actual practice 175% unbound prompt geometry passed, 48 roots and 16 certified +16 original fallback entries. Aggregate timing summary recorded for exact own attempt. No native whole-game speed claim.

### Cycle 11 — verified and merged #591

[Five-track evidence](RC7-Integrated-Cycle-11-Evidence.md): actual blocked Rail contact feedback, safe Test Lab return/fresh confirm, exact first fitting denial, two offline CI timing analyses. Local exported 7456/0; seven mandatory workflows required before merge. No balance or release change.


Exact candidate ef2a5f5c5a4984c79f33c8f1147f764cf27dc05c merged as 2fee77e59c518edcbb6d93b1db6c069e1ed581ce, exact main tree 3a7b2dc2315a4e1eeb2b0c98fd5e8c55cd677b04. [PR #591](https://github.com/mmilja/project-starfall/pull/591): all seven exact mandatory workflows passed (focused53020551700 full53020564396 menu53020566036 native53020566041 cert53020566061 predecessor53020565766 reference53020565924), 43/43 including 24/24 full Windows. Native UI7642/0, exported7456/0, Results77/0, actual E05 Rail and ordinary blocked shield stamps match exactly, all controls and E05 failures0, native stale fit first rejection exact. 48 roots and 16 certified +16 original fallback entries.

### Cycle 12 — verified and merged #592

[Five-track evidence](RC7-Integrated-Cycle-12-Evidence.md): deliberate audio and brightness slider input (20 physical hover-wheel cases), truthful dense Dead Colony boss source disclosure, pressure diagnostic rejected mixed performance. Local exported 7506/0, exact four source receipts, seven original mandatory workflows required. No balance or release change.

Exact candidate 715546712d89397991b9ce69f4f58c182d5e75ab merged as 74670cf570876b6c1fb92c83cc6ed43dcd7c56a7, exact main tree 8c3ae6235e3408d927abbdf1e9ff0148d16bc4ee. [PR #592](https://github.com/mmilja/project-starfall/pull/592): 43/43 mandatory jobs including 24/24 full Windows, focus53023935081 full53023945329 menu53023947287 native53023947790 cert53023947057 predecessor53023947804 reference53023948062. Native UI7694/0, exported7506/0, actual physical slider155/0 across20 combinations, Results77/0, four real selected practice boss-source witnesses, cert48 roots and32 entries. Full dispatch-to-completion 13m06s; latest native worker artifact uploaded19:35:35Z. No release.

### Cycle 13 — verified and merged #593

[Five-track evidence](RC7-Integrated-Cycle-13-Evidence.md): corrected actual moved carrier contact for E05 Rail; accessible pending Lab launch/load; combined qualification label selector 9538/0, prior individual selectors retained, C13 qualified using original labels. Rejected inconsistent ingress diagnostic; no tuning. Local exported7522/0.

Exact candidate 9f4d36e7c726d55e8b086c035074c0d26d331f1d merged as f7d83fd94e2843a5fe8d0d5ac7ee0594368d26db, exact main tree ea8b0375963ed3d356e655a9498341f4c63a94a9. [PR #593](https://github.com/mmilja/project-starfall/pull/593): 43/43 mandatory jobs including 24/24 full Windows, focus53026632901 full53026735490 menu53026736759 native53026736102 cert53026735511 predecessor53026737078 reference53026737729. Native UI7710/0, exported7522/0, Results77/0, actual E05 moved carrier unowned6→3/follower6→6 and owned6→3/follower6→3, 48 roots and32 entries. Selector9538/0, all 17 focused checks; full dispatch-to-completion18m09s. No release.

### Cycle 14 — verified and merged #594

[Five-track evidence](RC7-Integrated-Cycle-14-Evidence.md): actual focused rank editor wheel ownership 104 physical cases, canonical optional fitting preference sidecar retry, strict raw certified timing coverage; no gameplay or tuning change. Exported7860/0. Combined qualification label to run the same 43 jobs; optional renderer diagnostic omitted during backlog.

Exact candidate bbf5e494d9452c9a25b1e436e382371197b9e068 merged as 0d0b703669ec763e56ef8e2994c2031d9c0d3298, exact main tree 3e92984ea047c8a58ae8493f1f426969fe0546a9. [PR #594](https://github.com/mmilja/project-starfall/pull/594): 43/43 mandatory jobs including 24/24 full Windows, focus53030131478 full53030141202 menu53030141492 native53030141509 cert53030141223 predecessor53030141436 reference53030141613. Native UI8048/0, exported7860/0, exactly104 actual rank-wheel cases each, actual fitting preference retry failures0, Results77/0, 48 roots and32 entries. Selector9538/0, all15 focused checks. First combined label:62 workflow records, seven required active successful workflows. Full dispatch-to-completion16m15s; no causal speed claim. No release.

### Cycle 15 — verified and merged #595

[Five-track evidence](RC7-Integrated-Cycle-15-Evidence.md): truthful Standard Rig timing in Lab, actual rank-five physical pickup probe, strict 43 CI receipts, nested source signature profiling with unchanged game source, exported7908/0. Combined label qualifies all mandatory jobs. No tuning or release change.

Exact candidate 15ef30d9b3fadc1a152e09c583a184c7dcbb9918 merged as e7289b8fbe69f000cdb6ae3ae8fe5431d79cdf4c, exact main tree 59cd76209484ee4c0c7d8afacd1d07429e11f156. [PR #595](https://github.com/mmilja/project-starfall/pull/595): 43/43 mandatory jobs including24/24 full Windows, focus53034059471 full53034068564 menu53034068887 native53034069051 cert53034069014 predecessor53034069115 reference53034069024. Native UI8098/0, exported7908/0, real rank-five Rig A140px/s B245px/s reach8/2, timing failures0, native A/B175 screenshot guard, Results77/0, 48 roots and32 entries. Selector9538/0, ten exact CI receipt mutation tests and all14 focused checks. Full dispatch-to-completion16m48s. No release.

### Cycle 16 — verified and merged #596

[Five-track evidence](RC7-Integrated-Cycle-16-Evidence.md): actual pending Accept/Cancel input ownership with Enter mapped to Pause, fourteen repeat/cancel cases; truthful unavailable Shield Stock fitting and B guidance; rejected slower signature alternatives. Exported7936/0. Combined label qualifies 43 mandatory jobs. No tuning or release change.

Exact candidate 086bf92997bac7abac01144fb8bf1de640b905c6 merged as d6c57cc08bd42c435fe4ef1297a0ad205d8ef7dd, exact main tree 5aa5b59fbc1ed3d7a43be7635ae3905b6c7812da. [PR #596](https://github.com/mmilja/project-starfall/pull/596): 43/43 mandatory jobs including24/24 full Windows, focus53037965257 full53037975242 menu53037975369 native53037975372 cert53037975574 predecessor53037975428 reference53037975450. Native UI8127/0, exported7936/0, fourteen actual pending acceptance/cancellation outcomes, four truthful Shield choice denied/restored markers, native175 screenshot guard, Results77/0, 48 roots and32 entries. Selector9538/0, all15 focused checks. Full dispatch-to-completion16m54s. No release.

### Cycle 17 — verified and merged #597

[Five-track evidence](RC7-Integrated-Cycle-17-Evidence.md): truthful nonbanking result reader names across all modes, 24 actual markers; three alternate stale preset amber denial markers with exact profile and authority preserved; rejected variable graph decode diagnostic. Exported7936/0. Combined label qualifies 43 mandatory jobs; no tuning or release change.

Exact corrected candidate 038dac0d7c6d930b8ad0295042f908f22312a55a merged as bc82ec0dd37300d0d47194ff2e83e87bf7c8dda1, exact main tree8b26b13e2ed61310a880da337ad7a724c99c3128. [PR #597](https://github.com/mmilja/project-starfall/pull/597): first attempt42/43 (native shutdown leak with all functional checks passed); test-only completed audio/final title/boot retirement corrected and strict gate preserved. Exact corrected 43/43 jobs including24/24 full, focus53045685190 full53045685233 menu53045685224 native53045685227 cert53045685182 predecessor53045685189 reference53045685220. Native8127/0, exported7936/0, 24 actual names, three truthful stale preset markers, eight native captures, both retirement checks true, Results77/0, 48 roots and32 entries. Selector9538/0, all13 focused checks. Full gate completed22:23 UTC. No release.

### Cycle 18 — verified and merged #598

[Five-track evidence](RC7-Integrated-Cycle-18-Evidence.md): correct deferred audition and roadmap focus scroll, unavailable Shield/Focus Stock comparisons; 16 targeted baseline defects corrected, exported7936/0. C17 verified test-only cleanup retained. Rejected startup deferral that worsened first Hangar latency. Combined label qualifies all43 jobs. No tuning or release change.

Exact candidate `8480d1d10e5607c9f671c2a257a599253a32a0ee` merged as `56d4405a9fd07baa315285e54580f1705b651455`, exact main tree `27d054ada492fd0a6f4d0e399d4e265e913d3f07`. [PR #598](https://github.com/mmilja/project-starfall/pull/598): seven exact workflows passed (focused53049097529 full53049103209 menu53049103454 native53049103283 cert53049103530 parent53049103410 reference53049103471), 43/43 jobs including24/24 full Windows. Selector9538/0, focused13/13, exported7936/0, native8127/0, audition89/0, eight truthful unavailable comparisons and eight roadmap focus cases, Results77/0, exact C17 test retirement retained, 48 roots and 16 certified +16 original fallback transitions. Optional aggregate timing summary unavailable. No release.

## Consolidated final qualification

Owner approval, 31 December: cycles 19–25 retain separate development and locally tested evidence, but use one full exact qualification of the cumulative final source and one merged PR. This avoids six redundant full gates without dropping a test, weakening any required check or treating individual local results as hosted proof. The final batch passed all original required checks and independent native proofs. The C17 verified test-only retirement correction is carried from main.

### Cycle 19 — verified and merged in consolidated #599

[Five-track evidence](RC7-Integrated-Cycle-19-Evidence.md): truthful Induction A/B rank-five description across four scales, 8/0; actual primary wheel guidance, 2/0; full exported7936/0. No gameplay or balance mutation; no proven runtime speed gain.

### Cycle 20 — verified and merged in consolidated #599

[Five-track evidence](RC7-Integrated-Cycle-20-Evidence.md): Relay fan preview 12/0, four real steering/shared binding control witnesses, full exported7936/0; Results77/0 guarded by exact source/workflow/registry marker checks and six negative mutations.

### Cycle 21 — verified and merged in consolidated #599

[Five-track evidence](RC7-Integrated-Cycle-21-Evidence.md): mixed salvage12/0, secondary tradeoff137/0, actual exported7936/0 and typed seed7/0; exact typed/native clipboard counts and 11 negatives. Three native mixed captures required. Separately review-blocked completed Restart correction excluded.

### Cycle 22 — verified and merged in consolidated #599

[Five-track evidence](RC7-Integrated-Cycle-22-Evidence.md): reserved binding82/0, truthful utility237/0, 128 existing fit-source rows and eight blocks, full exported7936/0; native reserved binding84 expected. No established runtime gain.

### Cycle 23 — verified and merged in consolidated #599

[Five-track evidence](RC7-Integrated-Cycle-23-Evidence.md): comparison Settings return143/0, missile preview137/0, exact roadmap32/4 markers, Python invocation and exit guard, full exported7936/0; native comparison145 passed. Blocked fix register and neutral support technical report included, not rejected code.

### Cycle 24 — verified and merged in consolidated #599

[Five-track evidence](RC7-Integrated-Cycle-24-Evidence.md): current warning first-open218/0, specialist205/0, E05–07 actual passed, full exported7936/0. Optional matched local two-worker menu workload 49.94–50.67% faster over 384 identical cases; not promoted to hosted gates. Native warning221 passed.

### Cycle 25 — verified and merged in consolidated #599

[Five-track evidence](RC7-Integrated-Cycle-25-Evidence.md): locked alternate presentation319/0, optional consolidated fitting matrix1410/0, full exported7936/0, Results77/0 and seed7/0. Native locked alternate322 passed with three captures. No change to balance or public release; native sub-second startup goal remains unmet. Final exact cumulative game tree `5897e2180acefe8c4491aa557a865d309faa361f`.


## Final consolidated hosted qualification — 1 January 2027

[PR #599](https://github.com/mmilja/project-starfall/pull/599) exact corrected head `81bdc140f2b751a5af49e070214cb7783e5476fb` merged as `aaf272998409accc8b4d2202583e0793cbb82d4a`, exact fetched main tree `04bf886db62a552f1eac4047aca670c850c6d1f1`, game `5897e2180acefe8c4491aa557a865d309faa361f`. All 25 cycles are integrated. All seven exact mandatory workflows passed: focused53056318992 full53056318979 menu53056318965 native53056318948 cert53056319156 parent53056319174 reference53056319028. 43/43 required jobs, 24/24 full Windows, selector9538/0, focused20/0, exported7936/0 native8127/0, locked fit322/0, warning221/0, comparison145/0, reserved84/0, mixed salvage12/0, Results77/0, typed/native seed7/9, certified48 roots and16 certified +16 fallback native transitions. All native capture guards passed.

The first two attempts exposed intermittent test-only scene shutdown leakage after complete functional assertions/screenshots. Four menu probes now explicitly stop/drain and retire actual completed scenes, preserving every assertion and the strict native error guards; all12/12 locked,12/12 warning,8/8 comparison and4/4 reserved retirements passed on exact qualified Windows head. C17 prior retirement retained. No production game mutation, balance retuning or public release in the cleanup. The blocked fix register remains accurate; two independent review issues remain unresolved.
