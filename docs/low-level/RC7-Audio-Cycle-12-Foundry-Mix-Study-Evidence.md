# RC7 audio cycle 12 — natural Foundry mix hierarchy study

## Decision and restriction

The player's ordinary impact/shot feedback should remain concise and below the score; critical warnings stay salient. The vulnerability-opening cue is a separate tactical signal and must not be reduced by a routine-shot adjustment. This is a controlled test of original audio gains, not a production edit, new asset, new attack, timing change or subjective listening verdict. Preserve all C09 zero-dB source/export routing assertions and historical raw evidence.

## Actual evidence before the study

C05 final measured dense regular Effects roughly 20 dB below coactive Music, while C07 final repeat of the Foundry dense mix observed ordinary Effects about +0.597 dB and independent Warning about +4.758 dB relative to coactive score (coarse block metric). C09 final exact `629b89999c40f55b744bfd4a5893e15383eca4bc` actual Foundry source/export artifact 18268240372 verifies both original named Effects players at authored 0 dB. At full Effects level, captured Master peak 0.24590875; zero setting silences it, quarter-level Master 0.06366880 for simultaneous pre-gain 0.25467521. The original continuing pre-fader Music RMS was approximately -26.87 dBFS across this actual practice sample. Both cues naturally occurred: CoilBolt first actual bolt in phase 2 at about 3.967 s, CoreOpen exposed core after two bolts in phase 3 about 4.95 s. No clipping/discards, profiles and actual route/receipt facts preserved.

Read-only independent decode of the exact original generated mono 16-bit PCM, 22,050 Hz WAV assets on current C10 `79a19d06a02318b8b50babfec97d28a4413156f8`:

| Asset | Nature | Duration | Peak dBFS | Full-wave RMS dBFS | Exact SHA-256 |
| --- | --- | ---: | ---: | ---: | --- |
| coil_bolt.wav | routine authored bolt emission | 0.130 s | -12.248 | -19.517 | e3d272d12382747caad44f981d83f56a3930fd1c3507e0579db42d0d2764ba6c |
| core_open.wav | tactical vulnerability opens | 0.420 s | -12.249 | -19.518 | 27ee815507c75216a5e8924ec20e7ebb6f6d3422ca1674a09049ffa080bbfe07 |
| rail_warning.wav | independent critical rail warning | 0.380 s | -12.248 | -19.518 | af8554ade1adf64145d3f22395869dc746324324c5c7cac641b5541c339c5e48 |

All three have essentially identical raw peak and RMS, and the original scene players have unity local gain. The ordinary bolt is therefore at the same local waveform level as vulnerability/critical warning. Raw WAV and segment music RMS are not matched per-cue acoustic or listening evidence. They motivate testing two routine-bolt local attenuation candidates, -6 dB (predicted raw RMS -25.517 dBFS) and -12 dB (predicted -31.517 dBFS), not selecting a final gain from averages.

## Proposed actual source/export comparison

`tools/rc7_foundry_mixed_gain_study.gd` inherits the exact C09 authentic source/packaged practice helper. It asserts the real original CoilBolt and CoreOpen players, exact existing WAV resources, Effects bus and local 0 dB before natural activity. Introduce two temporary unity diagnostic capture sub-buses that send only to real Effects, so the two naturally emitted voices can be measured independently without disabling other real effects. Music, Effects, Warnings and Master remain unity for this isolated actual mixed sample. No cue or attack is directly invoked. Restore original routing/gains before ordinary teardown; remove temporary buses and capture effects and restore all committed mixer controls.

Run six fresh authentic Normal Dead Colony rank-8 Foundry practice attempts per native source/export environment in order original, gentle -6, strong -12, strong -12, gentle -6, original. These are nonbanking attempts; actual fresh attempt roots may differ but each actual source/seed/receipt/Q/wave/terminal snapshot is unchanged before/after. Match cue phase, bolt count, vulnerability and actual timing within 0.1 s across fresh cases. Preserve original CoreOpen gain and existing critical warning output. Both source and packaged runtime must independently prove the real capture:

- Natural routine coil peak scales by (10^{g/20}), energy by (10^{g/10}), within explicit fixed tolerances; actual CoreOpen peak and energy and critical warning peak remain equivalent. Require real per-cue, real Music, Effects, Warning and Master output, no unrelated direct Master player, clipping or discarded frames.
- Coactive process-block RMS difference is recomputed from actual simultaneous captured cue/music energy and frame counts. It is not perfectly sample-aligned and is not subjective audibility. A candidate is supported only if both matches have original coil within 3 dB of music, candidate below music by more than 3 dB and at least 3 dB better than corresponding original.
- Recommend the smallest of -6/-12 dB supported by both repeats in both source and export, otherwise no production gain. A clean diagnostic may explicitly reject both. Never normalize away the C09 original assertions or silently modify the scene based on aggregate output alone.
- Exact original assets, scene source, inherited probe code, candidate commit/tree/pack/engine and raw marker are independently bound. Saved profile bytes, existing route/source/receipt facts, independent warning and mixer controls remain unchanged.

Local preflight: exact probe blob `71ee743344f2c9e569744be8908e43c9887a7a84` parsed successfully with official Godot 4.7.2 stable ed1daf0bf against imported exact C11 `0bef57c70ea2f281f49c1502c6482f3115d67760` using copied adjacent real source helper and isolated profile. No actual Windows run yet, no production gain changed, no music or sound asset generated or replaced. Native Dummy output can support the numerical hierarchy decision, not perceived listening or hardware playback quality.


### Combined exact local structural preflight

Official matching Godot `4.7.2.stable.official.ed1daf0bf`, candidate local synthetic `0722f1cba6afb543d11eae1e20460219a55d353b` tree `1887b8c646a6da469e834a21b78d93793bbe6ba1` (exact proposed 14 content blobs; only future evidence/register and qualified baseline pin remain), exported PCK SHA-256 `e4b9f5562c72dd86a003b49d9992de75075c47c4597a3aa52fa15c2a58f1d674`. Exact source import and exported matching-editor pack entry/Retry/parser all passed. A temporary headless structural derivative ran all six authentic nonbanking attempts on both isolated source and exported pack, retaining original actual route/phase/gain/source/receipt/profile and temporary routing logic, without PCM capture/attenuation recommendation. Twelve real rank8/Q291/wave6 cases and eight within-order matched comparisons passed: original/−6/−12/−12/−6/original local CoilBolt, constant CoreOpen0, actual original AudioStreamPlayer/AudioStreamWAV identities and unity child Effects sends, actual phase2 CoilBolt3.966667s and phase3 CoreOpen4.95s; local gain and routing restored per case, temporary buses and original faders restored, source/receipts exact within attempt and saved profile bytes unchanged. No raw errors. Temporary derivative not committed. **No PCM, mix or listening conclusion; actual native comparison remains required before any production gain change.**
