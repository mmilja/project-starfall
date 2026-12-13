# GF01 | Furnace Approach timing comparison

Baseline: main `27e1712277a95ea4a9c34fa3546c7c17a770f633`, matching the tested O04 source tree and Windows candidate. Proposal: shift only Furnace rail and Wraith four seconds earlier; retain the four-second warning, 0.8-second active strip, 2.5-second rail-to-Wraith overlap lead, safe geometry, Rook, clear condition, and weapon reward.

## Matched actual fixed-step runs (Godot 4.7.2)

`godot --headless --path game --fixed-fps 60 --script tools/gf01_furnace_smoke.gd` (absolute script path when the working directory is outside game). To reproduce baseline, run the same probe with `-- --baseline` against the pinned baseline encounter. Starts the real fifth-index wave at age zero in the Dead Colony scene with Flat Classic steering, starter gear and no shield input; never injects damage, advances the clock artificially, or removes an enemy. Each row reproduced with both keyboard and mouse.

| Trace | Rook kill | Rail warning / Wraith / active | Reach x570 | Longest no-live-enemy/no-current-rail/no-bolt wait | Clear | Lives |
| --- | --- | --- | --- | --- | --- | --- |
| Baseline fast | 1.700 | 21.500 / 24.000 / 25.500 | 24.967 | 19.800 | 28.000 | 3 |
| Candidate fast | 1.700 | 17.500 / 20.000 / 21.500 | 20.950 | 15.800 | 24.000 | 3 |
| Baseline late | exits at 26.000 | 21.500 / 24.000 / 25.500 | 24.967 | 0 | 28.000 | 3 |
| Candidate late | exits at 26.000 | 17.500 / 20.000 / 21.500 | 20.950 | 0 | 26.000 | 3 |

The fast kill leaves one scheduled Wraith and a pending authored rail. Its quiet interval is four seconds shorter, but still too long to call solved. In the late case the Rook is alive during the warning and Wraith overlap. Both inputs can safely leave the left flank at the Wraith arrival, reach the right gap before activation, and hold there while the Rook naturally exits. An exploratory attempt to move back into the Rook lane immediately after the earlier rail expired took a hit at 24.117 s; returning into an active threat is not necessary to clear. Preserve the dodge route rather than claiming every attack choice is safe.

The prior reduced-effects screenshot and live pilot sample move from 24.2 to 20.2 seconds, preserving stripe, Wraith arrow, open-corridor, life and arrival checks. M05a style samples and M06 public campaign pilot move to the equivalent event. The focused probe independently asserts the absolute authored times and actual observed transitions. Local M06 original Dead Colony cleared all four Classic/Wide mouse/keyboard flights; the only loss in each was in the earlier wave index 2 (116.5 s), not Furnace.

**Decision:** keep the smaller four-second change if the exact gate passes. The remaining quiet interval and a more aggressive 13.5/16.0 candidate are review findings, not authorization for a second patch. No inference about human enjoyment, perception or relative weapon preference follows from scripted flights.
