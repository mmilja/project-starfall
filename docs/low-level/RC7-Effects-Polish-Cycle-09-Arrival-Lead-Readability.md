# RC7 effects polish cycle 09 — actual arrival cue lead readability

**Status:** test-only candidate. Native execution and paired graphical review pending; no production change.

## Decision and restrictions

Study the existing local arrival markers across their actual visible lead. Marko wants clear but restrained danger guidance, particularly for fast or side-entering ships; he does not want gratuitous geometry, persistent predicted flight paths, or warnings on every slow projectile. Preserve the authored source, marker shape, direction, footprint, reveal timing, encounter schedule, concealment, collision and all game authority. Do not edit the separately rejected combat-source tracking-indicator scope.

## Observed evidence

Fresh independent audit of verified C07 candidate `a0216c0fddef860314a09145b0165fede03d6e63`, [native run 52800480461](https://github.com/mmilja/project-starfall/actions/runs/52800480461), Bullet job 163436391851, artifact 18261779199, 17,703,936 bytes SHA-256 `8a513bbfbfa710443955f63b4328d1b694880462bf609699ace9ddf83b527287`.

All 123 existing VFX, dense and HUD screenshots in this final artifact were independently verified byte-identical with the earlier C07 graphical artifact. Existing accepted death fragments remain small and local, recovery tips point toward the collected item, shielded targets retain their distinct rings and Reduced/Low omit purely cosmetic impact glints. Dense projectile styles preserve the thin friendly pulse and hollow hostile circle. The ambush warning uses its clear existing amber chevron without revealing a concealed ship. These witnesses do not support additional production changes to those effects.

The actual `first_left` Orbital arrival screenshot at lead 0.2333s is visibly dim in Standard and Low. The existing actual pixels sampled on its shaft (center at x286, y15–21) and adjacent rendered backing showed:

| Style | Actual shaft RGB | Adjacent backing RGB | Local luminance ratio |
|---|---|---|---:|
| Standard | 87,102,120 | 34,46,60 | 2.35:1 |
| Low | 98,113,132 | 37,49,62 | 2.65:1 |
| High Contrast | 181,184,189 | 53,63,74 | 5.38:1 |

These are exact sampled RGB values from actual 720×960 native images, not a human recognition test. They compare the shaft to its nearby backing, not the entire scene or every marker pixel. The matching authored cue receipt records origin (286,-40), direction (0,1), and lead 0.2333s.

The current authored presentation helper `game/combat/enemy_presentation.gd` has `ARRIVAL_LEAD` of 0.65s. Its Standard strength ramps from 0.20 to 0.53; Reduced/Low use a static 0.48 and High Contrast 0.68. The marker is deliberately compact, with a four-pixel dark backing under a two-pixel color stroke. The first receipt is not a full lead-window measurement. An earlier dim phase may provide substantially less useful guidance, but that is not proven until real later cues are observed across their authored lead. The three-to-one ratio is only a comparison reference, not a full visual-accessibility or gameplay-safety qualification.

## Test-only method

`tools/rc7_arrival_lead_readability_probe.gd`, Git blob `8fd5fcbcda8964ab982143a3f7dca567e96fb254`, extends the existing real-entry combat feedback harness. It uses actual pinned generated profiles and actual campaign launch for Orbital Defense and Final Armada. It does not create, hide, reschedule or reposition enemies, markers or projectiles.

- Follow the same real pilot and source manifest used by prior diagnostics; search actual non-ambush cues with an isolated early marker (lead ≥0.55s). Record the cue ID, actual wave index, scheduled instant, origin, direction, authored source signature, accepted receipt digest and live state.
- Sample the same cue in the early, mid (0.12–0.36s) and late (0–0.12s) lead bands. Abort observation of that cue if its authored wave or scheduled instant passes. Exclude concealed ambushes and record any cue proximity as a limitation.
- For each actual frozen cue, sample Standard, High Contrast, Reduced and Low. Record the actual strength returned by existing presentation code, image and region hashes, four shaft positions and exact nearby rendered pixel RGB values, conservative local contrasts against both sides, minimum/median/maximum, and below-three-to-one reference status. The sample intentionally avoids the tip; it is not every pixel of the arrow or a human qualification.
- Restore the Standard frozen frame after each style and require the complete bitmap, live authority snapshot, all actual cues and source receipts to remain equivalent. Save seven images per observed stage (four actual styles and three restored Standard images).
- Verify pinned profile bytes, persisted-save state, in-memory profile, exact certified root/source/entry tier, immutable receipts and all requested actual routes. If the full lead window is unobserved, report that rather than manufacturing a cue or adjusting timings.

If the actual early markers prove consistently too faint, review a narrowly scoped Standard-opacity adjustment in the existing presentation helper (no enlargement or timing change), compare actual same-source native screenshots, preserve the static High Contrast/Reduced/Low contract, and only adopt a change if the evidence supports it. No such decision has been made.

## Workflow and expected evidence

The combined C09 workflow blob `5adca5acb1cd5fa8351fa4c703617de8fc5630f1` is based on the separate audio diagnostic workflow `a7cf4fbbd95a6ff4eed85db4067794c2da3fcc39`. Both versions parsed successfully with PyYAML. Outer/job configuration is identical, and all prior 21 steps are preserved byte-for-byte and parsed-identical. The new standalone optional Normal lifecycle step, label `rc7-arrival-lead-probe`, is the sole addition before the existing uploader. Mandatory gates, the C08 HUD comparison, prior VFX tests, and the independent audio diagnostic are untouched. The integration step must pin the actual merged C08 predecessor.

Native verification binds the exact candidate and predecessor pack/core/engine, fixture hash and test/helper checkout blobs, uses isolated fresh profiles and exact current raw source receipts, and requires the actual per-stage/style image and RGB measurement schemas. Actual restored Standard PNG SHA parity is required. The additional `paired-arrival-lead-witness.json` records route/stage coverage and both real observations, with an explicit unobserved full-lead diagnostic if any route lacks an early/mid/late witness. Native parsing, real cue execution, decoded screenshots and independent review remain pending. A real failure in an optional step is not a pass merely because its parent job succeeds.
