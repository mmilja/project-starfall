# RC7 Audio Cycle 06: teardown attribution, before remediation

## Observed problem and limits

Earlier exact full Windows package checks reported small, intermittent ObjectDB/resource cleanup counts. At C03 final `f5f955f55e968751bdb4a770a3c75d392bbe1678`, full run 52757997118, windows-package job 163291236247, the native console Editor 4.7.2 S09 actual four-mode source check printed `S09 actual mode sources=4 scenes=4 failures=0`, then reported four leaked ObjectDB instances and two resources still in use. The original command was `--headless --path game --fixed-fps 60 --script tools/s09_strategy_grammar_smoke.gd res://rc/private_core_entry.tscn`. The counters do **not** identify resource type. No attribution to the soundtrack or new audio nodes is justified without verbose evidence. C03's R15 accepted audio, score and real sector/flagship/Retry tests did not emit cleanup errors on their exact full audio steps. Previous 4/2 and 8/4 aggregate teardown reports are useful leads, not proof of cause.

The exact S09 original source fixture (Git blob 269415dff0866a1cbe40c8e754d0ea2475679a95 at C05 candidate 3bdea86219ddb6e0245998d5a7c3157b4d67800d) validates four actual grammar/source contracts and four real nonbanking scenes, receipts and recovery. After all assertions it immediately calls stop() and clears every AudioStreamPlayer's stream, queues the scene free, and awaits one process frame. Earlier exact test-only mixer acknowledgement improvements elsewhere motivate a matched teardown experiment. This is a plausible shutdown scheduling hypothesis only. No production change, gain adjustment, limiter, asset replacement, unapproved playback guard or weakening of the S09 gate is proposed.

## Matched diagnostic

`tools/rc7_audio_cleanup_ab.py`:

1. Verify actual official 4.7.2 console editor version, source commit/tree, and exact original S09 Git blob and sole cleanup anchor.
2. Use a separate real private-Scope boot-only fixture to measure the expected default settings write. Each S09 run starts an entirely fresh APPDATA/LOCALAPPDATA/XDG data/cache/config directory, and all final save/backup/temp-file hashes must match that exact boot witness. This preserves the original fresh-profile test conditions rather than seeding a private user save.
3. Repeat the unchanged original S09 process three times with `--verbose` (same original arguments otherwise). Interleave three fresh processes of a temporary exact copy, with **only** the immediate retirement statement replaced by stop all, three process frames, 75 ms mixer acknowledgement, two more frames, then stream clear. Inverse replacement must reproduce every original fixture byte (canonical CRLF conversion allowed on Windows). All original assertions, exact final marker and the four deterministic authored source rows must still pass.
4. Run two additional pairs of `tools/rc7_audio_cleanup_matched_probe.gd` with the same actual deterministic Lab packet admission for each of the four modes (seed 7, Orbital Defense, actual legal packet, current original historical/default L42-independent source). The matched fixture is separate from S09 because the original real scene mount may generate a fresh random attempt; it requires equality of independently validated actual runtime source signature, seed, receipt, rank and profile across conditions. It logs real AudioStreamPlayer names, stream paths/types, gain and playing state immediately before teardown without changing them. After either cleanup route it checks actual scene/player weak references are gone, and the true Lab/profile save policy and settings bytes remain unchanged.
5. Preserve raw verbose logs for every process, engine and exact commit/tree, generated-profile source hash, original/temporary fixture hashes, explicit instance and resource identities, ObjectDB/resource counts, and errors in `verification.json`. Counts alone never indicate audio attribution; report actual `AudioStreamOggVorbis`, `AudioStreamPlayback`, `OggPacketSequence` or similar resource evidence if it appears. If the baseline does not reproduce, attribution is inconclusive; if both conditions leak the same identities, reject the proposed cleanup hypothesis; if the immediate teardown consistently leaks identified audio resources and the drained variant consistently does not, review the **fixture-only** cleanup correction separately before any production change. A clean run alone is insufficient.

The default diagnostic repeats total six full S09 original/temporary processes and four matched-route processes, plus one boot witness. No process timeout. This is optional proof, not a mandatory CI prerequisite. Preserve existing mandatory full gate unmodified and do not infer success from the encompassing native lifecycle job if the optional diagnostic itself failed.

## Execution

In an authorized disposable exact checkout, use the standard source import command first:
```sh
godot --headless --path game --editor --import --quit
python tools/rc7_audio_cleanup_ab.py --repo . --godot /path/to/official-console-godot --out /chosen/evidence-directory
```
The official engine runs actual headless authored source scenes. Native Windows lifecycle optional integration can reuse the already installed exact console editor with independently isolated import profile and archive the complete log/JSON evidence. This teardown experiment intentionally reproduces the original headless source check; it is not the native nonheadless C05 dense gameplay mix capture or a listening test.

## Current status

Exact source audit and two scoped diagnostic files prepared, C06 source and profile comparisons specified above; local exact checkout and matching 4.7.2 console renderer unavailable to the child execution environment. No actual verbose causal reproduction, matched parity, cleanup fix, or leak-free assertion yet. C05 independent native mixer capture passed; see the integrated register. Keep the 13 shipped original soundtracks, C03 actual menu continuity/audition and C04 comparison studies unchanged until audible/actual mix evidence supports any additional production audio change.

### First native attempt (not qualified)

Exact draft `58cec1ba10b65952b037b1a882313780a655e45b`, lifecycle run 52786742666, Expert job 163389293983. All six S09 invocations (three original, three temporary drained variants) passed with no observed leaks; all four matched Lab invocations failed only profile consistency, despite matching external boot-default save bytes and deterministic route facts. One immediate Lab run reported four objects/two resources with actual OGG-related identities; the drained runs did not. This does not yet qualify a cause or cleanup fix. The test-only matched fixture now waits for the deferred source boot/title and initial campaign save before the baseline, retires only fixture title audio with stop/drain/clear/free, and records startup and before/after profile facts. The original S09 and external boot-default exact-byte check remain unchanged. Rerun all original and matched conditions.
