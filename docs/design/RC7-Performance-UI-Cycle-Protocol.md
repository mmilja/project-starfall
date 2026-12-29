# RC7 repeated performance and interface review protocol

## Scope and decisions

Each track repeats four complete cycles. A cycle is investigation, reproducible evidence, scoped corrections, exact integrated verification, and a review of the updated build. A component PR is not a completed cycle. The two tracks may run in parallel, but their next cycle starts only from the prior cycle's verified merged result. Preserve gameplay, balance, generated-only media, saves, and all current source, CI and release restrictions. Do not publish a candidate absent authorization.

## Comparable checklist for every performance cycle

- Fresh/populated startup; cold/warm title, Campaign, Extras, settings, Test Lab and equipment panels.
- Actual entry, Retry and return for all modes, with matched certified roots, route, fitting and entry rank. Compare first and later standalone sectors. Keep the existing source integrity checks independent.
- Actual frame interval distribution after transition warmup, rendered draw-call counters when graphical, engine-reported process/physics monitor peaks (not per-frame CPU timing), object/node/resource and static memory snapshots, including repeated transitions and return. Distinguish process memory retention from a proven leak. A headless capped sample does not establish FPS or GPU latency.
- Input/focus/interaction behavior, duplicate-click and save-path checks. Do not equate programmatic callback timing to physical input-to-display latency.
- Compare baseline/candidate on the same runner, reset disposable data between invocations, verify engine/version and source signatures, and retain measurements and limitations. A hosted Windows graphical run is not the player's GPU or hardware. Compare repeat measurements before drawing conclusions about small differences.

## Comparable checklist for every UI cycle

Review actual title, campaign modes, Extras, settings pages, Hangar with current gear and path choices, practice, pause, HUD and results. Examine native captures when supported, all modes and 100/125/150/175% layouts, accessible contrast/reduced effects, keyboard/focus/back/continue behavior, action priority, readable complete labels, icon and art coherence, and information density. Use actual control geometry plus screenshots: horizontal bounds alone can hide empty/truncated captions. Do not remove information or invent visual semantics for a game rule. Tests can confirm behavior and layout, not human enjoyment.

## Evidence record

For each cycle record baseline and resulting exact revision, method and conditions, observations across the checklist, any repairs with PR IDs, quantitative before/after where possible, native visual evidence, full required verification results, and remaining gaps or findings. Scope improvements to actual issues rather than creating a fixed number of PRs. Four completed cycles per track are required, not four arbitrary changes.

## Paired graphical diagnostic

The optional `RC7 native lifecycle benchmark` uses the pinned published RC7 L42 Windows release pack and exact 4.7.2 editor, export-only candidate with verified real Normal launch/Retry, and pinned generated historical profile. Four independent Windows runners each compare one mode in Orbital Defense and Final Armada. Both packs run on the same graphical runner, with clean disposable profile directories for each case. Existing nonbanking checks verify both certified signatures, distinct Retry root, matched entry tier and unchanged profile. The Normal shard also records three fresh and three populated ordinary application boots for each pack (process start to observed ready log line, not physical display onset). The script records menu callbacks, Hangar, launch, pause/resume, retry/return, settings, warm frame intervals and memory/counters, and takes actual menu and sector captures. Native renderer identity must match. Results, logs and PNGs only are uploaded; no playable unpublished PCK or EXE. This is diagnostic, not a balance, performance-target, or release gate. The source-only required checks remain unchanged.

Run the same wrapper locally with `--headless` and the matching editor to get CPU-side callback comparison. `tools/run_rc7_lifecycle_benchmark.py --help` documents exact pack, profile, probe and output arguments. Headless results deliberately omit graphics counters and captures. The generated fixture is the pinned archived CI data, not a user save. For later cycles, dispatch the diagnostic with the previous verified merged full commit in `baseline_commit`; both exported packs are then rebuilt locally, with no uploaded binary. The local wrapper accepts either verified exported pack. Keep checksum and commit provenance in the evidence record.
