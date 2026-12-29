# RC7 runtime presentation and audio setup

## Scope

Against integration candidate `d857011763121539395cfa9f4534b87d2b771f6c`, avoid repeated presentation-only work in active sortie feedback, background motion, and original sound cue initialization. No combat, timing, input, audio events, art, source admission, collision, profile, or progression rules change.

- Resolve stable owned presentation children once instead of looking them up every physics tick. Do not write a legacy moving planet offset only to overwrite it with zero in Core. Read reduced flash and Low effects once; retain exact tint, plume, shake, scenery, and salvage visibility. Do not cache a mutable gameplay or settings value.
- When background motion is off and the density is unchanged, retain the previous identical drawing command list. A changed clock or effects setting still requests a redraw. Compute identical per-depth offsets once rather than repeating the same calculations for each tile; geometry and draw order remain intact.
- Classify each original synthesized cue once before its sample loop. Only the two timbres that use noise calculate it; only the selected oscillator is calculated. No samples, streams, settings, or state are cached across sorties. The original expression order for every output sample is retained.

## Local verification

Official Godot 4.7.2 Linux headless, current isolated nonbanking L42 revision-20 Normal Orbital Lab scene, actual feedback call with fixed simulated time. Five 20,000-call batches per background setting: first candidate median 116.7 ms moving vs 157.4 ms baseline (~26% less); static 114.4 vs 149.6 ms (~24% less). This is only ~2 microseconds saved per feedback call; not a claim of overall FPS improvement. A second candidate run under concurrent work measured 130.6/125.2 ms moving/static, with 192 visual state checks passing and no position, source receipt, ledger or profile change. See `tools/runtime_feedback_probe.gd`.

The existing six-sector actual backdrop smoke passed 12 rows, peak art luminance .314, zero failures. Native graphical rendering/draw timing is not measured on this headless host; the integrated Windows lifecycle check must cover it.

`tools/rc7_sfx_synthesis_parity.gd` compares exact PCM bytes, format, mix rate, mono/stereo and independent stream identities for all 11 base and 10 variant streams across five rounds. 105/105 comparisons passed. Median combined synthesis time 85.041 ms before and 36.981 ms after, a 56.5% reduction in this local microbenchmark. Per-round before/after milliseconds: 182.279/72.920, 142.215/68.317, 85.041/36.981, 69.223/30.285, 72.130/31.798. This reduces a small non-source portion of sortie setup; launch is still dominated by manifest and geometry compilation requiring separate work.
