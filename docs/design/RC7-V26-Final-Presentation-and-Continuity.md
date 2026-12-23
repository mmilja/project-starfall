# V26 — Shared presentation and campaign continuity

Existing RC6 shared hangars and fitting persistence are deliberately retained, not rebuilt. Tests independently verify all four actual Hangars, accessible A/B comparisons, the 22-item recovery/discovery catalog (19 recoverable modules), old authenticated campaign records, current source/loadout availability, Core practice without bank, and the same campaign UI for title/retry/standalone. No new required resource, separate legacy switch, or mutable equipment authority.

## Physical hull readability correction

The V23 live roster census exposed a concrete visual integration defect. Source-only model definitions have a deliberately authored sprite size and a standalone Ceramic Patrol texture but no inherited legacy sprite object. The renderer used the physical diameter of the collision body as the entire transparent image canvas, shrinking the actual visible body (including the smallest Picket and Ghostwing). The revised shared draw-size helper fits the transparent image within the original physical axis-radius footprint, bounded by the authored size. It uses the actual alpha bounds around the image center, caches only the art measurement, preserves the underlying radius and all hit/attack geometry, and uses the same visual size for entry traces. Existing inherited sprite assets retain their original presentation; fallback/legacy rendering is unchanged. No model art file is replaced.

Local source proof: all six actual Normal route manifests verify, 397 definitions evaluated, 31 source-only actor definitions visibly adjusted across 16 models, zero failures. Across the 24 representative actual source manifests, smallest Picket draw canvas ≈29→38 px, Ghostwing ≈29→33, Scout 32→48, Rook 28→38, Barge 48→65. The new canvas size is not a change to the hitbox. The alpha extent's physical fit check concerns the axis-aligned footprint, not proof of perfect collision perception.

The [actual-size before/fitted/grayscale recognition sheet](../art/RC7-Actual-Size-Recognition.png) shows the shipped sprite canvases at source-calibrated 1× minimum sizes. Repeat 276 color-independent pairwise comparisons at the newly derived source-minimum sizes: maximum standardized mask overlap 0.770; maximum actual-minimum-source overlap 0.758 (Bastion/Bulwark). Zero near-duplicate guards. All 24 approved physical identities are retained; heavy ship pairs and Brood/Courier remain human recognition priorities. This is a useful machine heuristic, not a guarantee of no misidentification in motion.

## Verified local regression results

- Q15: all four actual shared Hangar presentations, valid fitting and cold profile preference checks, no Lab preference banking, zero failures.
- E17r: 18 primary, 16 secondary, 8 induction and 36 fitting pairs; 2,112 admissions and 1,344 intended rejections, zero failures.
- V16: all six sectors, 19 actual recovery sources, 19 alternate owned fittings and 22 catalog rows, zero failures.
- S09c11: 22 modules, 19 recovery sources, 12 weapon signatures, 15 utility paths, zero failures.
- C14: live optional practice, skip and no bank passed.
- R36: released historical 12 full Bullet stages, two cold replays, zero failures after the V11 exact compatibility correction; V11 historical Bullet 12 source prices re-verified against the final source roster.
- R37: real cold historical records: two mode menu starts and standalone replays, zero failures, no unauthorized bank.
- S19c before the localized V25 tether change: all 24 genuine sequential current campaign sectors across four modes, 20 contiguous rank-carry links, 1,158 source-visible bolts across six source kinds, matched mode-duration maximum delta 0.138, worst quiet 3.717 seconds, zero failures. The final local integrated tree after V25 repeats all 24 genuine sequential current campaign sectors across four modes, 20 contiguous rank-carry links, 1,154 actual source bolts across six kinds, maximum duration delta 0.138, worst quiet 3.717, zero failures. Final native qualification rechecks that exact integrated tree. Final candidate source and real user playtest are not a public-release approval.

All earlier native checks remain registered. The new independent hull fitting proof is added; existing V23 actor and pairwise guards use the shared renderer calculation. No workflow timeout is introduced. Human recognition, audio/comfort, performance and game feel remain open.
