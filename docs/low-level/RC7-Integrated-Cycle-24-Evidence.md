# Cycle 24 — warning preview, specialist readouts and measured mode-specific cold dependency

Clean C23 predecessor a67e7888a0b789fb425d413301cc720fd90202e6, game66fc11dae5477357e32f05b295de03a2c78dddbe, no release, balance or separately blocked source changes.

## Runtime diagnostic

Actual first open of Bullet and Expert Bullet Hangar loads the FullBulletJourney dependency graph, including combat preparation, before actual Launch. A static reachable preload census identifies 126 extra paths, 1,319,914 source bytes; that is not runtime memory. Independently validate causality using exact C23 exported game (8a6b077b...), pinned generated profile, 8 fresh ABBA processes (two cold and two explicit preload per mode) with actual menu tab, fitted Hangar, first Launch and actual ordinary Retry. Preload only in diagnostic arm, after mode tab, retains one script ref through actual input. Four representative dependency paths all uncached before input, all true after explicit preload. All actual case source root, immutable signature, receipts, entry rank, Retry root/signature/receipts/rank and profile exact per mode. No observed script or error marker.

| Actual local median ms | Bullet cold | Bullet preload | Expert Bullet cold | Expert Bullet preload |
| --- | ---: | ---: | ---: | ---: |
| Explicit preload | 0 | 1073.1 | 0 | 971.9 |
| Hangar readiness | 1160.8 | 93.2 | 1256.5 | 88.1 |
| Launch readiness | 5283.1 | 5266.5 | 5981.5 | 5967.3 |
| Retry | 4379.3 | 4346.4 | 4901.7 | 4705.8 |
| Title to flight including pre-load | 6656.4 | 6647.4 | 7478.2 | 7269.5 |
| Actual maximum delivered menu frame gap | 1160.4 | 1166.1 | 1256.2 | 1059.5 |

This isolates the cold script-graph cost: moving the synchronous load before the button merely shifts ~1 second of latency and does not resolve overall Launch responsiveness. No production mutation; not a native/physical speed claim. A light briefing adapter may deserve a separate diagnostic, but only adopt if total title-to-first-flight and actual frame gaps improve rather than moving work. Existing actual source/receipt qualification remains required.

## Gameplay and UI

Fresh objective audit of Rail demonstration panel isolation, matching emitter/payment/no mastery or rewards, field protection through physical final commit and cyclic return, volatile-death origin/source and committed tail. No proven defect, no gameplay mutation.

Actual first-open warning preview: 4 scales × keyboard/controller/pointer, 12 real Settings cases. Player changes saved High contrast, Warning outlines and Background Brightness before first reveal; baseline 218 checks, 24 actual stale flags/readout/art-state failures. Other physical input, cancellation, geometry, profile bytes and deliberate sample changes passed. Current only first disclosure synchronizes from latest saved preferences through no-signal setters and actual visual state/readout; subsequent sample adjustments remain independent across collapse/reopen. Candidate218/0; exact existing settings and career preserved, actual visible art and pinned controls. Native 175% captures three input methods with 221 expected checks in existing native job.

## Maintainability

Three physically meaningful descriptions: Rail B delay captures original position and aim on press; Interceptor finite up-to-four bolt cap; Signal Dart zero impact damage and one eligible +3 follow-up for the marked enemy/part. Actual at four scales: 36 path/scale +4 role cases, base 173 passes +32 intended deficiencies =205; candidate205/0. Existing unchanged Rail Stock/A controls remain truthful, no source, fitting or profile authority change. E05 real paid queued origin/direction, E06 exact paid cone/eligible timing and independent seed, E07 paid mark identity and one bounded follow-up all pass. E07 retains separately tolerated generic exit warning (18 ObjectDB/3 resources), no script error. Exact scoped prep 79580da0a9e7dbbb9a2ba5df27d25585f01cbed1 tree3120df9d78f83c5a9e4060aebf2c45c9afc1c67e. Original source checks kept.

## CI

[Optional menu scale timing audit](RC7-C24-Menu-Scale-Timing-Audit.md) exact C23 local Linux export, same committed roadmap and fitting-source scripts, isolated profiles, barriers retained. Complete actual ABBA serial106.6906→bounded2 53.4146 s (49.935% faster), bounded2 52.1637 vs serial105.7384 s (50.667% faster). 32 processes/384 genuine cases, all matched raw logs byte-for-byte, all existing exit/error/pattern and exact identity checks pass. Optional helper 3/3 tests, exact scoped branch75e504369bdeabb7d14618e38895519e26239951 unchanged game. This is measured local-only, not comparable hosted evidence; no mandatory parallelization promoted, no removed tests/job or additional hosted jobs. Added targeted warning/specialist proofs to existing menu and warning captures to existing native. Existing Results and seed count guards, roadmap/fitting identity, immediate PowerShell exit guard, and all 9538 selector comparisons preserved.

## Integrated current qualification

Exact local candidate f31474aa878e6cfbeeb3ddbb365af0b299dbebc7 game98f0910d69106698526e87f49942d8e70e55b188. Matching exported 4.7.2 pack actual entry+Retry passed; console has generic 4 ObjectDB/2 resource shutdown warning, not a clean shutdown claim. Targeted actual warning218/0, specialist205/0, Results77/0, typed seed7/0. Full local actual UI and exact native gate outcomes recorded below. No release.

Final exact matching pack SHA-256 566a90028fd3ca62ec52a060b2651e781048f488aa898d37a8089dd8fcffb856, game98f0910d69106698526e87f49942d8e70e55b188; full exported UI7,936/0, warning218/0, specialist205/0, Results77/0, typed seed7/0, no script/error marker in the focused/UI actual runs. Optional benchmark unit3/3, original marker and exit guard/selector selftests all pass. Candidate preserved without previous separately blocked fixes; all seven exact mandatory native/independent gate receipts required before merge.
