# RC7 current-main Windows playtest handoff

The engineering baseline is main `814955aa73de885760ae9fec9e5cedb32be777fb`, game tree `cd61174c55ad7ab57bf351478308c6edb995bebe`. The candidate PR will add this run sheet only. Its exact build commit, archive checksum and qualification status must be recorded from the candidate workflow before sharing the ZIP. This is a technical candidate, not a public release or a balance sign-off.

## Technical baseline
- [#609 full qualification](https://github.com/mmilja/project-starfall/pull/609): all 43 required jobs passed, including 24 full Windows jobs; 48 certified roots, 32 actual entry transitions, 7,938 exported and 8,129 native UI checks, and 123 focused sweep checks. The game tree above matches this tested source.
- [CI timing audit](../../low-level/RC7-CI-Timing-Report.md): 15-minute exact checkpoint; no scheduling change was justified.
- [Startup/launch measurement](../../low-level/RC7-Startup-Launch-Evidence.md): Windows observed title medians 4.25s fresh and 4.39s populated; the uncompressed-script experiment was rejected.
- [Entry damage continuity](../../low-level/Starfall-Entry-Damage-Continuity-Diagnostic.md): 44 flights, 38 clears, 3 genuine defeats and 3 living censors. Twelve stock Bullet Hell ×2 trials across the two sampled packets cleared. No balance change or global difficulty sign-off.

Use the existing [isolated Windows candidate workflow](../../../.github/workflows/rc7-l42-cyclic-windows.yml), not the separate public release workflow. It verifies source pairs, native exported entry, audio, all four campaign modes, exact archive inventory, and generated-only asset provenance. Retain the exact source and ZIP receipt; do not distribute if these checks fail. The [existing public playtest](../../Windows-Candidates.md) remains unchanged.

## Human playtest (pending)
Extract the complete x86-64 ZIP before running ProjectStarfall.exe. Both the older L42 Cyclic download and this candidate use the same Windows account's `%APPDATA%/Godot/app_userdata/Project Starfall RC7 L42 Cyclic/` save identity; different extraction folders do not isolate profiles. For a fresh-profile comparison, back up the existing save directory before using a separate test profile. The ordinary Core save is separate.

1. Record cold launch to usable title, then Campaign → Hangar → Launch and Retry. Note subjective responsiveness and any visible hitch.
2. Run Normal Orbital and Dead Colony using held fire; note unclear equipment descriptions, navigation, enemy readability and whether hits feel avoidable.
3. Try a dense encounter and a flagship. Check the shield/secondary/weapon-slot cues, firing pattern, danger anticipation, boss component feedback and audio comfort.
4. Compare a stock Pulse and stock Crossline opening where available; record how reliably the intended target remains hittable while dodging. Treat the automated 300ms pilot results as diagnostics, not human verdicts.

Record the build ID, operating system, hardware/renderer, starting rank, equipment, mode, elapsed times, hits and the first confusing or frustrating moment. Keep accessibility, music/effects and subjective difficulty findings separate from machine verification. The sub-one-second target, human fairness and enjoyable sector identity remain open.
