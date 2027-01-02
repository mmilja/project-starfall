# Native startup renderer-floor observation

The current qualified game tree is `cd61174c55ad7ab57bf351478308c6edb995bebe` (main `0dfbf59ec8b7037d8f66730980c31403334da1d8`). The [startup evidence](../../low-level/RC7-Startup-Launch-Evidence.md) observed 4.25s fresh and 4.39s populated on hosted Windows, and an uncompressed script experiment did not justify adoption. The player target is under one second. The January 2 [playtest candidate](../../Windows-Candidates.md) remains available unchanged.

## Measure before changing

Use the existing [native certified entry workflow](../../../.github/workflows/rc7-certified-native-entry.yml) with the optional renderer-floor observation enabled. Build a single exact certified package; use the same verified executable for a synthetic minimal Control/Button PCK carrying only the identical display/render settings. Compare automatic graphical, headless, and explicit ANGLE only if the automatic runs consistently show ANGLE fallback. Alternate game/minimal ordering with three fresh isolated profiles each. Require live title markers, matching renderer identity and verified executable/package hashes; retain exit-only and noncomparable observations without estimating a speedup.

Run ordinary certified and original-fallback entry/Retry/transition witnesses on the original pack unchanged. The optional [renderer probe](../../../tools/rc7_render_floor_probe.py) must not alter shipped files, choose a driver for players, change the save profile, reduce checks, or publish a release. Record the exact source, tree, PCK/EXE and synthetic settings hashes, native boot/renderer samples, and cumulative entry observations. This measures log-observed readiness on hosted hardware, not first-pixel timing or physical reference-PC performance.

The comparison quantifies the remaining software-renderer floor and incremental game work. It may show little practical room on hosted Windows; physical testing remains necessary. Do not promote renderer or startup changes without a separate measured improvement and exact functional parity.
