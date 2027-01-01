# Measurable cycle 09: isolate actual boss-mount and results transition work

## Scope and decision

Exact unqualified C8 integrated parent `e0b41b96dec5a3dd3d2249fe0d27726391af288e`, tree `94b751115c4ff494fe9c2a1e690733ed64da6ba9`, unchanged game tree `9603c620880fcefcf998a6c32e22f8cbf8f869f4`. Godot 4.7.2 stable official `ed1daf0bf`; exact local exported pack SHA-256 `c1523c7dbdad76d8b13537a313a64cbc9c6be9573e12d0ddee666f07d434e574`. Actual exported Normal launch and distinct Retry verified revision 20, Q 2236, rank 3, Classic, isolated=true, retry=true. No native Windows qualification.

C8 measured repeatable elapsed spikes at actual boss mount tick 120 and Expert boss outcome tick 632, not persistent frame cost. This cycle separates real scene construction, original lazy texture retrieval, configuration/calibration, attachment/UI scale, terminal settlement and actual result panel work. It also examines real title departure and asset release. The experiments use an explicitly disposable local pack; **no game source mutation is preserved** in the durable runtime branch. Do not reintroduce eager title loading merely to move a small cost out of boss mount.

## Matched actual sources and evidence method

Three independent original processes and three independent instrumented processes run the same actual authored current Final Armada Normal and Expert boss-only Test Lab sources, with pinned generated historical title profile, exact deterministic Lab seed, original nonbanking authority and actual mount. This is the existing Lab boss-only fixture, not a full Bullet Hell boss source or an injected fake terminal. Original scene entry and all gameplay step calls remain unchanged. The diagnostic only inserts timing markers around the existing mount/outcome subphases, the actual two lazy artwork loads and real `_private_result_actions` calls. The Normal boss remains fighting at 3,600 steps (3,480 terminal steps), Expert naturally reaches victory at 633 steps (513 terminal steps). No artificial damage or manually invoked result builder.

The diagnostic pack was built from temporary local-only commit `074e386b9f612a62218e6ac6420faee001a3e9da`, tree `6c724ec24bd73efc9d2ea0fb7e91ac3f85ffca79`, game tree `4ac92d4f444b7f70b178062468db6650f9c1b507`, pack SHA `047c30051abc96c93569de7298a7c578ec89a2c608a5de0d70acfdfccb989c91`. The real Normal launch/retry smoke passed for this pack. Neither temporary commit nor game modifications were promoted. The observer retains exact source, receipt, seed and sampled trajectory SHA, decoded original texture RGBA SHA, actual result node hierarchy/captions/geometry/visibility/focus, boss HP/outcome and lab/user profile/save parity. Presentation sample occurs after four actual process frames with the same frozen authoritative state; no native pixels or GPU upload timings are claimed. Both scenes and selected lazy texture leave cache on true title re-entry through the existing route helper; this measures the actual title replacement path and not a user's physical Back-button input or render-thread work.

## Phase measurements

All 12 actual boss runs from six independent processes have exact original/observer state, decoded art and RAW result control facts (including same result SHA), source/seed/receipt and profile/save facts; zero failures. 25,398 genuine fixed steps. Both selected textures were absent at title and through pre-mount entry, became resident on the natural mount, and were released after actual scene departure. Matching RGBA hashes Normal `250c3470e7b285e0592f29908c7076c685d86c9a36e4a6d856fbf989dee68ed0` (620×452) and Expert `21d2e57ab239f03da05349434ed695dbb97e450e87cd506157c306067a6ef3bf` (872×450). Source and trajectory digests equal to C8.

| Actual mount scope | Normal observed µs (three fresh processes) | Expert observed µs (three fresh processes) |
| --- | --- | --- |
| instantiate | 127 / 117 / 115 | 155 / 125 / 123 |
| configure | 44 / 41 / 42 | 55 / 46 / 42 |
| calibration | 4 / 4 / 5 | 5 / 4 / 3 |
| add_child | 7715 / 3744 / 3697 | 13567 / 4786 / 5286 |
| post_attach | 33 / 30 / 27 | 33 / 26 / 27 |
| ui_scale | 110 / 89 / 80 | 99 / 117 / 92 |
| final_bind | 24 / 20 / 20 | 24 / 25 / 24 |
| Lazy selected hull load (nested in attach, NOT additive) | 7492 / 3538 / 3503 | 9262 / 4553 / 5029 |

Asset load dominates the attachment scope consistently (Normal 3.503–7.492ms, Expert 4.553–9.262ms), not scene instantiation (0.115–0.155ms) or calibration/scale. The attach scope includes the nested hull marker print overhead, so do not sum it again or overinterpret small residual differences. The previous lazy asset policy remains justified by actual title absence/release; preloading to hide a few milliseconds could reintroduce title delay/residency. No actual asynchronous GPU/IO measurement justifies changing it.

| Expert natural victory tick 632 phase | Observed µs (three fresh processes) |
| --- | --- |
| resolve | 25 / 24 / 25 |
| cleanup | 5 / 5 / 6 |
| settlement | 163 / 158 / 157 |
| results | 6571 / 5154 / 5430 |
| Actual result-actions call 1 total (nested in results) | 2951 / 3059 / 3138 |
| Resources panel render in call 1 (nested) | 1564 / 1678 / 1717 |
| Actual result-actions call 2 total (nested in results) | 3078 / 1627 / 1810 |
| Resources panel render in call 2 (nested) | 2451 / 1083 / 1251 |

Actual terminal resolution/settlement is small compared with the results path. The current Lab's `_show_results` and subsequent `_show_core_record_probe_result` both call the shared result-action builder; the resources UI is created twice at the same actual victory time. No production code is changed by observing it. This is a more useful diagnosis than blaming combat settlement or the scheduler. Full title replacement with four frames takes a varied elapsed 8.682–64.140ms across the original and observer rows; boss-only mount API + freeze controls and intentional 75ms wait takes 216.340–368.067ms. These are aggregate local transition observations including fixed waits/layout, not measured individual CPU times or evidence of subsecond native Windows startup. Raw transition facts are in the receipt.

## Diagnostic A/B: keep the first resources panel in the nonbanking Lab

A separate explicitly opt-in local trial pack (local commit `a758672572f11d5f7cb3c89f24a1b73380564723`, tree `4e52150d78b8845ebc380eacae8f0d08e327fa1e`, game tree `c770da6649b166f58b0ab73da219d2e745271353`, pack SHA `9394651550a032ce4c3f4a6fbd4045740955c90e1609fdb5059a7fa61790426c`) changes only an optional flag on the *second* Lab result-action call. A = identical common observer pack default, B = runtime diagnostic flag skips only the second resources-panel reconstruction, retains every other action, style, text, focus and authority operation. The original source variant remains default; no real user profile touched. Both use the same local-only pack binary and same generated real Expert Lab boss scene; original export entry/retry smoke also passed. All eight actual matched victory pairs, 16 independent processes, 10,128 genuine steps, compare four UI scales × two contrast states with AB/BA ordering. Exact full RAW result facts match within every pair, including accessibility strings, control flags, font/color, scroll position, visibility, labels, size and focus; trajectory/source/receipt, decoded art and profile/save parity all exact. All 16 runs had zero failures and restored their independent isolated profile settings. Different scale/contrast result hashes differ as expected, not a bypassed output check.

| UI scale / high contrast | Full real results A→B (µs) | Second progress reconstruction A→B (µs) |
| --- | ---: | ---: |
| 100% / off | 7901→4465 | 1803→5 |
| 100% / on | 6246→4197 | 1384→5 |
| 125% / off | 6299→5025 | 1304→3 |
| 125% / on | 5583→4206 | 1137→3 |
| 150% / off | 5652→4953 | 1228→4 |
| 150% / on | 6812→4537 | 1381→3 |
| 175% / off | 5649→4496 | 1224→4 |
| 175% / on | 5720→4327 | 1224→2 |

Full measured results phase mean 6.233→4.526ms, reduction 1.707ms (27.4%), paired reductions 0.699–3.436ms. Redundant second resources reconstruction 1.137–1.803ms→2–5µs, demonstrating actual duplicate allocation. The diagnostic is **not promoted**: modest absolute one-off benefit on Lab-only victory; no demonstrated regular campaign/menu/whole-frame responsiveness improvement, native pixel/input qualification or reason to complicate shared result flow. Preserve evidence for a future broader measured result-path revision rather than overfit one tiny local elapsed win.

## Reproduce

Use the existing generated profile fixture from `tools/fixtures/rc7-l42-historical-progression.zip` (`historical-profile.save`, SHA-256 `183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b`), set PERF_FIXTURE, and isolate HOME/XDG directories for every process. Build the matching original pack. The provided opt-in Python instrumentation helper requires the exact original game tree and a clean disposable checkout's game directory. It only creates LOCAL diagnostic game edits; commit them locally if required by the existing pack exporter, never push, merge, or distribute the patched game files. For the observer pack omit the trial flag. For the same-binary A/B trial pack add `--include-local-trial`. Both variants require the existing pack-only exporter and matching engine. The diagnostic scripts are optional evidence tooling, never mandatory CI or release substitutes.

```sh
python tools/rc7_measured_c09_instrumentation.py --disposable-checkout /path/to/clean-disposable-checkout
# Build the temporary pack locally with tools/package_rc7_l42_cyclic.py --pack-only.
godot --headless --fixed-fps 60 --main-pack BASE.pck --script tools/rc7_measured_c09_boss_transition_probe.gd
godot --headless --fixed-fps 60 --main-pack OBSERVER.pck --script tools/rc7_measured_c09_boss_transition_probe.gd
# Build the trial pack from a fresh clean disposable checkout with --include-local-trial.
C09_TRIAL_WITNESS=1 C09_UI_SCALE=100 C09_HIGH=0 godot --headless --fixed-fps 60 --main-pack TRIAL.pck --script tools/rc7_measured_c09_boss_transition_probe.gd
C09_TRIAL_WITNESS=1 C09_UI_SCALE=100 C09_HIGH=0 C09_TRIAL_SINGLE_PROGRESS=1 godot --headless --fixed-fps 60 --main-pack TRIAL.pck --script tools/rc7_measured_c09_boss_transition_probe.gd
```

[Machine-readable timing and identity receipt](Starfall-Measurable-Cycle-09-Runtime-Evidence.json) retains each actual run's phase observations, source and outcome fact digests after checking deep RAW parity, without repeating equivalent full control trees in this file. No change to production source, art, gameplay, authority or gates.
