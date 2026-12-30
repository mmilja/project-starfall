# RC7 big cycle 4: audio lifecycle, usability and CI timing

## Baseline and scope

The verified cycle 3 game tree is `c1db04de7c62beaa7e5d23c385fbbe08953d064e` (merged #541, `89595cafc71a5508cb9539148d93a4737004f402`); the additional concurrent CI implementation has the same game tree. This work preserves every existing validation, equipment/progression rule and generated-only media requirement. It does not publish a new release. Preliminary implementation may be prepared while prior CI completes; count the cycle only after exact integration passes.

## Runtime: immutable SFX residency

The actual Core sound-effects node synthesized all 21 fixed original cue WAV resources anew for each sortie. Reuse those identical immutable streams across scene lifetimes, keeping each scene's own dictionaries, three playback players, timing counters, reset and teardown. No waveform/cue timing/volume/dispatch change. Retained raw PCM is 86,194 bytes (~84 KiB). Across twelve sequential real node lifetimes, warm initialization median fell from 20.380ms (19.4–32.8ms) to 0.026ms (18–35μs). Cold initialization varied 20.750→19.011ms, not a cold-start performance claim. The eleven warm scenes all reused resources.

The new deterministic residency regression verifies byte-identical fresh PCM and metadata for all 21 clips, simultaneous separate players, independent reset and teardown, and a fresh scene getting the shared resource but fresh state. Existing real audio/mute parity and score/cue transition tests passed; the integrated export passes 105 synthesis comparisons, 192 runtime feedback comparisons, and the new 21-cue check. The improvement saves about 20ms of scene setup, not guaranteed whole-route latency or GPU FPS.

### Other runtime evidence

An exact-source, nonbanking full-route diagnostic used 300ms automated pilot and frozen current route entry ranks, independently admitted cyclic sources. All three measured Bullet Hell sectors cleared. These are CPU timings of actual physics callbacks under headless diagnostic conditions, not graphical FPS or human difficulty qualification.

| Route | Simulated duration | Kills / contacts | Steps | p50 / p95 / p99 callback (ms) | Dense p95 (ms) |
| --- | ---: | --- | ---: | --- | ---: |
| Hive | 411.433 s | 212 / 3 | 24,686 | .226 / .462 / .639 | .658 |
| Event Horizon | 475.717 s | 213 / 12 | 28,543 | .232 / .420 / .571 | .516 |
| Final Armada | 463.817 s | 204 / 10 | 27,829 | .224 / .442 / .670 | .550 |

Dense samples have at least 12 living enemies plus hostile bolts; 94/553/1084 ticks, peaks 13/14/16. Rare maxima 20.528/10.770/5.228ms were not identified by the initial instrumentation. Scene nodes 110→113 each sector; resources 605→615, 614→621, 621→626; telemetry accumulation itself affects memory, so no leak-freedom claim. Repeated backdrop transform consolidation gave mixed 141–161μs actual headless standard-draw results; a pickup outline conversion saves only ~0.25μs per icon. Reject both as immaterial. No authority, spawn, gameplay, warning or rendering changes were justified by these data.

## UI

- Warning Signals explicitly shows whether it follows Effects or has its own saved value. Legacy/fresh inherited warning slider and readout track actual Effects preview, cancel and commit; explicit warning setting stays independent. Actual bus, persistence, and fallback rules unchanged.
- Fitted ship accessibility descriptions use canonical current utility display names instead of obsolete IDs; selection and artwork-only rank changes update the announced state.
- Calibrated Bullet Hell ×2 Lab status communicates both finite calibration and double eligible ordinary shots; tooltip explains only the eligible slower companion, other attacks unchanged. No pressure or balance change.
- Added real nonbanking Lab high-scale result and Repeat verification (seed, packet, rank, draft, profile and fixed actions); new native 175% captures show combined stress status and actual isolated result. Original route/back tests remain.

Integrated local isolated export: 4,079 UI assertions, zero failures; settings drag and persistence probe passed, including inherited warning64 and independent warning75/Effects40. Captures and native verification remain pending.

## CI investigation

Repeated native lifecycle packs took ~63–70s prior and 48–57s candidate per job in the earlier cycle; these combine independent extraction/import/export/entry proof. Native certification's generator base and final export are intentionally different. The private pack-only verification lane imports the ordinary tree before overlaying, then imports the overlaid project again. The first import may be redundant but has not been proven so; retain both imports, their existing commands and every proof marker.

Add opt-in numeric monotonic packaging timing sidecars in existing CI package jobs: exact source/tree/game/engine identity and (where present) package hashes; stage extraction, import(s), generator, binding, final export, exact entry, archive and other bookkeeping measured separately. Never include a timing sidecar in a playable ZIP/PCK, and never upload the playable artifact. Numeric JSON and existing logs only. Disabled timing emits nothing; sidecar-write failure is nonfatal and produces no timing claim. Three synthetic timing tests pass, and the full selector self-test remains green. No promised CI savings until actual same-run evidence identifies a removable redundant operation without changing proof.
