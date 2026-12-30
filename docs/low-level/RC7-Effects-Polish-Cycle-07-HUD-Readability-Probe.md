# RC7 effects polish cycle 07 — HUD backing readability probe

**Status:** proposed diagnostic; native candidate execution pending. No production HUD, combat, warning, balance, input, or progression change in this work item.

## Decision and restrictions

Continue the whole-cycle effects audit alongside the audio and UI tracks. Prefer a small improvement to actual visibility over an arbitrary asset/style change. All current threat sources, collision geometry, attack timing, weapon behavior, user settings, existing UI layout, input behavior, and original artwork remain authoritative. Do not remove or bypass a verification assertion. Do not adopt a translucent HUD backing until an actual native comparison supports it.

This experiment excludes changes to the previously rejected combat-source tracking-indicator scope. It operates only on a temporary presentation control in a test. It is not a gameplay fix or a release authorization.

## Cycle 06 observations (verified)

Corrected native Windows lifecycle run [52792829213](https://github.com/mmilja/project-starfall/actions/runs/52792829213), Bullet Campaign job 163410242905, exact candidate commit `6a12691b1fb329bfa76760dff44856cc3c3489ab`, candidate PCK SHA-256 `f472cc2b08666ceefebb331132ef04face4e772923b7cb70ce5d15539e0b7fe2`.

The artifact `18258363275` was independently downloaded and inspected in memory:

- ZIP size 13,458,455 bytes, SHA-256 `c19642cb33404c12b3f368d9d40f31538ed37a0bc7f76c7d5328a934155594f6`.
- Four actual frozen projectile witnesses in the original Normal and Bullet Hell Final Armada routes reached the real co-present and dense thresholds. Normal dense: 42 friendly and six hostile, 7.0167 game seconds, 71 observations. Bullet Hell dense: 37 friendly and six hostile, 41.5167 game seconds, 416 observations. Sampled hostile peaks were six; no sampled unowned visible hostile projectiles.
- Raw actor/bolt allocation serials differed across three witnesses; the reports retain these raw values. Unique actual actor/bolt serial checks, source-to-actor ownership links, exact semantic actor/projectile state, source signature, receipt digest and profile remained matched. All four semantic hashes matched.
- All 32 decoded style image hashes matched their reported full-frame hashes; 28/28 candidate/predecessor PNG pairs byte-identical; 24/24 restores pixel-identical. Native draw p95 for dense Normal Standard/High Contrast/Reduced/Low was 267/267/181/133; Bullet Hell 258/258/181/133. This is measured render workload on the hosted renderer, not physical GPU timing.
- The previous accepted-feedback test also retained 35 images, 12 restored feedback cases, five receipts and three sources. Ambush predecessor and candidate had zero old fog pixels and exactly 290 marker pixels, hash `31a876090f17e6942dacf7d05978266a310e4ee0caddbf7f05c2c39bea78d523`, across every style.

Independent visual inspection of all four styles showed the friendly pulse remains slender and the hostile projectile remains a hollow ring, including the closest observed Bullet Hell pair (approximately 6.36 px apart). Low and Reduced preserve the essential hostile ring. There is no evidence here supporting a change to the projectile styles themselves.

However, at the actual Normal dense witness, a live enemy at the top-left intersects the status-strip footprint. Its lower artwork/thrusters are partly obscured by the solid backing. This is visible in the existing 720×960 Normal dense Standard, High Contrast, Reduced and Low images. No synthetic placement, geometry change or altered warning behavior is needed to reproduce this existing presentation concern.

## Comparative diagnostic

New test-only script:

- `tools/rc7_hud_backing_readability_probe.gd`
- Git blob `a68ab30e6e04ddcef40365b96ee70e312e0c00ee`
- Extends the existing exact dense VFX probe, which in turn inherits the exact real-entry feedback helper. No previous test is removed.

Run the original actual Normal and Bullet Hell entry, pressure and frozen projectile witnesses as before. In the actual Normal dense witness only:

1. Capture the original status-strip image for Standard, High Contrast, Reduced and Low. Keep the existing status strip in its real layout.
2. Place an isolated test-only child using the same presentation helper, exact resource values, scale, geometry, glyphs, lines and colors. Its copied current draw method differs only in the panel backing alpha. The actual original control drawing is temporarily suppressed without changing its layout. The fully opaque trial must reproduce the entire original bitmap and exact geometry first.
3. Render a backing with alpha 0.82, and a fully clear backing to establish the potentially revealable scene detail. Record actual changed backing pixels within the intersection of a real live actor's ROI and the measured panel rectangle, plus fully ink-colored pixel changes. Actor-linked ROI pixels may include background detail; they are not a segmentation of the hull and must not be presented as a count of visible enemy pixels.
4. Calculate sampled local foreground/background luminance contrast for fully ink-colored pixels adjacent to an opaque backing pixel, using a 4.5:1 reference threshold. Record actual minimum original and trial contrast, sample count and threshold status. This samples a particular actual frame and is not a full text, antialias, accessibility, human readability or safety qualification. High Contrast is evaluated independently; a contrast regression is a reason to reject the trial.
5. Restore the original control and remove the temporary child. Require exact full-frame restoration, original child count/geometry, zero pixels changed outside the actual HUD footprint, frozen projectile/actor/runtime values, source receipts and unchanged profile. Save the original, alpha trial, clear-backing reference and restored image per style (16 screenshots per pack).

A native result with a useful visibility improvement, acceptable sampled contrast, and no loss of important visual information may justify a subsequent review of a scoped production helper change. No such decision is made here. If there is no actual dense encounter or relevant actor overlap, explicitly report not observed rather than invent scene data. If a valid opaque baseline cannot be reproduced, reject the experiment and investigate the test fixture.

## Workflow and expected evidence

The combined optional native lifecycle workflow blob `4daec060d306410266d7db8eba82bea0e32e9a5c` incorporates the independently prepared strict audio workflow `31e0ee54eafc90f2c885dfd37abde14f510e0b5c`. Both versions parsed successfully with PyYAML; all 19 step names and positions, outer/job configuration and the other 18 steps were identical. The existing dense diagnostic step alone received additive HUD assertions and evidence; the baseline pin remains to be updated to the exact merged C06 predecessor in the integration step.

The existing opt-in dense step checks the HUD → dense → real-entry helper dependency chain and binds each checked-out script blob to the candidate tree. Native candidate and predecessor pack identities, engine, fixture hash and actual raw dense evidence remain mandatory. Existing paired dense schema 2 remains unchanged; the additional `paired-hud-backing-witness.json` schema 1 records exact probe blobs, pack/source/receipt/semantic identity, observed or not-observed status, actual per-style metrics and proof flags. All expected PNGs must exist and opaque/restored PNG hashes must match. A real failure in an optional step is not a pass merely because its job succeeds.

Native parse, execution, paired screenshots, independent inspection, exact profile/receipt parity and the necessary integrated checks are **pending**. No production asset, audio, HUD or gameplay mutation is associated with this diagnostic.
