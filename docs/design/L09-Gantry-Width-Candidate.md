# L09 — evidence-supported Gantry rail pending-width cue candidate

Baseline PR #441 exact head `07288602a59adc4708be6fdcbd0ca37cf288d4dd`. Isolated candidate only; not merged or applied to root baseline.

## What / why / how

Real L07 matched diagnostic showed the existing exact band appears at 2.4s, active 3.15s, but real owner starts charge at 1.6s. Both immediate response runs could clear. With fixed artificial 0.25s response delay, both mirrored far-edge cases responding only to exact band incurred one accepted contact, 14 overlapping and 16 safe active ticks. Starting same fixed delay from owner charge enabled both to avoid contact. This does not establish human response times, but it isolates a plausible precise-cue weakness without modifying actual difficulty or attacks.

Add a read-only `WaveDirector.precommit_rail_width()` (scoped to the currently installed exact Dead Colony strategy resource and `r19_gantry_rail` only). It requires a physical visible live healthy Rail Tender owning the actual rail, exact current world projector kind and muzzle, and existing charging state within precommit time boundaries. It returns the actual existing Rail resource, never invents or changes a hazard. Returns null before charge, after resolution/commit, after cancellation, in unrelated packets, or without live source. `Sortie._draw` calls it only in the existing Core threat-source draw path; `Rail.draw_precommit_width` displays static amber dashed exact edges, white with High Contrast, 5px Warning Outlines/3px standard, no fill or flashes. Thus Reduced flash / Low Effects keep the static cue. Existing charge link and normal committed warning remain, no duplicate pending cue after commit. No active fill, no simulation trigger, no labels.

Existing `current_rail`, owner resolution behavior, charge/commit/active times, attacks, resource/receipt signature, damage/health, budget and collision code are unchanged. This narrowly addresses the only repeated arbitrary-position negative warning identified by L06 rather than modifying every rail or foe. No unrelated balance changes.

## Actual focused post candidate verification

`tools/l09_gantry_width_smoke.gd` mounts actual isolated paid Lab packets. Same seeds, same source signatures and actual 50q receipt unchanged (`index 14`, `659→709`). Starting far side by actual mouse steering, hold fire and wait for the **actual query used by drawing**, then respond after fixed .25s using the actual resource's escape lane. Assert pending not committed/active, exact visible source/projector and geometry, no pending before charge or duplicate after commit; actual controller damage/cancellation both before and after charge; unrelated rail remains unchanged. This headless predicate is draw eligibility, not framebuffer proof. No bank, saves, terminal, or score/unlock mutations.

| Pinned seed | Baseline late-band response (accepted hit / overlapping active ticks) | Post actual-width response (accepted hit / overlapping active ticks) | Pending actual cue | Active start | Clear |
|---|---|---|---|---|---|
| 19002 / right band | 1 / 14 | 0 / 0 | 1.6s / 48 ticks | 3.15s | 7.5s, T8 |
| 45002 / left band | 1 / 14 | 0 / 0 | 1.6s / 48 ticks | 3.15s | 7.5s, T8 |

Both post flights had 30 safe active ticks; x110 / x610 at activation, no accepted contact. Actual commit stays 2.4s, both mirrored source signatures remain exactly the L07 baseline. Cancellations: pre-charge canceled at 1.1667s → 0 pending ticks; post-charge canceled at 1.7333s → exactly 8 pending ticks then none. Neither cancellation committed an attack or activated. Their one accepted contact each is unrelated to nonexistent rail activation and unchanged vs L07. Unrelated `r19_approach_rail` shows no pending preview, real existing active time 2.3s, 39 safe ticks, no contact. All five cleared; actual source/receipt assertions and no-bank checks pass. No script errors. `L09 rail cases=5 failures=0`.

This supports the candidate as a presentation-only correction and measured controlled response improvement, not evidence that every Human player reacts at .25s or reads the effect. Native visual review under High Contrast/Reduced Flash, full post matrix on actual integrated candidate, and eventual player experience remain separate checks.

## Reproduction / integration

The candidate is 41 inserted gameplay presentation lines across `game/combat/wave_director.gd`, `game/combat/sortie.gd`, `game/combat/encounters/rail_pulse.gd`, plus standalone focus test `tools/l09_gantry_width_smoke.gd`. `L09-gantry-width.patch` includes all four files; complete changed copies also supplied. Apply only to exact branch or reconcile context, then verify `git diff --check` and run:

```sh
Godot --headless --path game --fixed-fps 60 --script ../tools/l09_gantry_width_smoke.gd res://rc/private_core_entry.tscn
```

Compare actual evidence against `../observation/rail-delay.jsonl`. Raw post log and `post-focus.jsonl` retain exact rows. Root determines integration/PR; this isolated task has no GitHub edits.
