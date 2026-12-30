# RC7 effects polish cycle 08 — actual HUD palette and backing-opacity sweep

**Status:** test-only candidate. Native execution and visual review pending. No production HUD, gameplay, audio, control, balance or artwork change is authorized by this diagnostic.

## Why this follows cycle 07

Cycle 07 tested an opaque status strip against 0.82 backing alpha in a genuine Normal Final Armada dense witness. Its independent native archive verification found:

- Exact candidate `fb9a9808cd1721857e44875f76516d7770d80350`; [native run 52798863632](https://github.com/mmilja/project-starfall/actions/runs/52798863632), Bullet job 163430943706.
- Artifact 18261881494, 17,704,273 bytes, SHA-256 `a1153377c41a906fa74009e718388df40d52ea8658129c8e7be8671eaaaba017`; exact candidate PCK `5c589d16add27c9ff0c6a991db5efc09c28bad3db92b2b7565de13f750dd00ce`.
- 44/44 candidate/predecessor PNG pairs byte-identical; all 32 dense style image hashes and 32 HUD comparison hashes independently verified from decoded RGBA pixels. All 24 dense restorations and eight HUD restorations were exact, as were four semantic-state/receipt pairs, source signatures and profiles. The earlier 35 feedback images and 12 restored cases remained, with five receipts, three sources and the existing zero ambush fog / 290 marker pixels unchanged.
- The source-linked overlapping actor was `r23_1_1_count_2`, ROI (108,86,64×13), intersecting the actual status strip. 701 of 704 pixels with potentially revealable backing detail changed under 0.82 alpha; the full HUD footprint had 6,676 changed pixels (6,669 Low); zero outside. Three of 457 near-ink pixels changed. The 234 local contrast samples decreased from a minimum 7.2523 to 7.0999. These counts include the underlying scene detail, not a segmented enemy hull.
- Actual image inspection showed the opaque backing hides the two thruster tips; 0.82 makes them faint, while fully clear backing reveals the vivid orange or white tips. The small visual improvement did not establish a sufficiently meaningful production benefit.
- Critically, the prior style helper changed combat effects and the white hostile warning ring but did not call the frozen status strip's real palette configuration. The actual HUD glyph pixels remained the same in Standard and High Contrast. The prior contrast values do not qualify the actual High Contrast palette.

Decision: retain current production HUD. Improve the experiment rather than adopting the 0.82 opacity blindly. The current projectile silhouettes remain distinct. The new comparison must exercise the actual existing High Contrast status palette and evaluate the strength of visible backing detail, not merely count changed pixels.

## Restrictions and method

All original game mechanics, collision, warnings, source ownership, progression, receipt authority and existing UI layout remain unchanged. Preserve all prior dense and C07 HUD witnesses and screenshot requirements. Work only with the temporary presentation control; do not touch the previously rejected combat-source tracking-indicator scope.

The new script `tools/rc7_hud_palette_alpha_sweep_probe.gd` (Git blob `58f5dbf5790c89293784028cf3e46aa6c2df3259`) extends the exact C07 backing probe. Its superclass performs the prior actual dense and C07 comparison before the new sweep starts. It operates only on the real Normal dense witness:

1. Retain the original control, its resource values, existing geometry, scale, color, child count, and original frozen frame and authority state. Call the existing status-strip `configure` method explicitly for each actual High Contrast palette state. No new runtime control or settings behavior.
2. Require the Standard and actual High Contrast opaque HUD palette pixels to differ: more white pixels, fewer existing cyan pixels, distinct panel bitmap. The High Contrast preference must actually be applied to the strip.
3. For each of Standard, High Contrast, Reduced and Low, require the test-only fully opaque clone to reproduce the actual entire original frame and exact geometry. Capture the clear backing reference, then compare exactly 0.60, 0.70 and 0.82 alpha using the same actual frozen scene.
4. Record original/alternative/clear/restored frame hashes, actual actor-linked ROI, existing panel footprint, changed backing pixels, local original and trial foreground/background contrast, and a 4.5:1 reference threshold. Count contrast-rich backing pixels with summed RGB distance ≥0.30 from opaque to clear reference; record trial/reference reveal strength. This is measured pixel detail in a real actor-associated ROI, not enemy segmentation or evidence of improved safety, and not a human or full accessibility qualification.
5. Require no changes beyond the actual panel footprint, exact opaque/restored bitmap equality, original control configuration and child-count restoration, and exact frozen authority state including projectiles, live actors, source receipts and profile data. Preserve existing source/seed/pack/engine binding and earlier witnesses. If the threshold or overlap is not observed, record that limitation rather than introducing artificial enemies or projectiles.

Expected screenshots: original opaque, fully clear backing, alpha 60/70/82, restored for each of the four actual style configurations: 24 extra actual native screenshots per pack. Review these images and actual local contrast/reveal results before proposing production adoption. A favorable pixel count alone is not sufficient. In particular, retain opaque presentation where High Contrast readability would deteriorate.

## Combined workflow and pending checks

The integrated C08 workflow blob `12c6579f9d855ae19854a2a24acba3d954e66246` builds directly on the separate audio diagnostic workflow `fe47cd9f0b2e0c518664963d5417e1a7a90d5c4d`. Both versions parsed successfully with PyYAML. Outer/job configuration and step count are identical (20); only the existing dense visual diagnostic step is changed relative to that audio workflow, with the other 19 steps preserved byte-for-byte and parsed-identical. The original C07 dense and HUD verification logic and paired outputs remain, as do the newly added independent audio step and all prior mandatory jobs.

The probe dependency chain is bound by exact checkout blobs: palette sweep → C07 HUD backing → C06 dense VFX → real-entry feedback. The existing native pack/engine/profile and all raw source/semantic/receipt assertions remain. The workflow adds a separate `paired-hud-palette-alpha-sweep.json` schema 1 with observed/not-observed status, exact identities, palette, 12 trial observations, restoration, and contrast/reveal measures; each style's six actual PNGs and opaque/restored hash parity are verified. No production opacity is applied. The comparison pin will be set by integration to the exact merged C07 predecessor.

Native parser, actual native execution, independent artifact checksum and screenshot inspection, and full integrated checks are pending. A real failure in an optional step is not a pass merely because the parent job succeeds.
