# Follow-up audit: native Windows lifecycle and visual evidence

## Method

The native Windows workflow [52564512123](https://github.com/mmilja/project-starfall/actions/runs/52564512123) compared exact prior candidate `95b1fc70be7ef1a5876d6d2727c631ed9e1a3b1d` with `c4069e50aa129e3288995c860fb657d3fafaff75` (PR #511). The four mode shards passed using official Godot 4.7.2. All eight entry/Retry source roots, signatures and entry tiers were matched, on the same hosted Windows runner within each pair. The graphics adapter was hosted software ANGLE. Different runs have different host contention; compare within each pair and do not infer FPS or the player's device performance.

| Mode | Sector | Launch before (s) | Launch after (s) | Retry before (s) | Retry after (s) |
| --- | --- | ---: | ---: | ---: | ---: |
| Normal | Orbital | 3.65 | 3.66 | 3.12 | 3.19 |
| Normal | Final Armada | 5.03 | 4.64 | 4.43 | 4.13 |
| Expert | Orbital | 3.62 | 3.58 | 2.90 | 2.86 |
| Expert | Final Armada | 6.45 | 5.97 | 6.00 | 5.61 |
| Bullet Hell | Orbital | 4.58 | 4.51 | 3.53 | 3.47 |
| Bullet Hell | Final Armada | 7.46 | 6.99 | 7.43 | 6.70 |
| Expert Bullet Hell | Orbital | 7.59 | 7.45 | 6.24 | 6.07 |
| Expert Bullet Hell | Final Armada | 16.32 | 14.44 | 15.60 | 14.07 |

The later sector benefits in every mode are modest and measurable. Normal Orbital is effectively unchanged in this single pair. The prior candidate's different-run absolute timings are not the baseline of this comparison. Preparation can still block delivered frames for seconds; see [cooperative preparation design](../../low-level/RC7-Cooperative-Sector-Preparation-Plan.md).

## Native UI observations

The actual graphical Test Lab and result panels at 100% and 175% show full Back and Launch/Retry captions, clear non-overlapping wrapped actions, and the complete standard recovery summary. The synthetic result-panel fixture is nonbanking, not a balance result. Final Armada Normal briefing accurately shows entry T9/20 and default preview T9. One further visible defect remains in the loaded isolated encounter capture: the adjacent Load packets button compresses to a narrow unlabeled sliver beside the seed input. The next scoped UI fix must preserve explicit load behavior and reserve its full caption and glyph at all supported scales.

All source, receipt, gameplay, progression and release rules remain unchanged. The full independent checkpoint is separately required.
