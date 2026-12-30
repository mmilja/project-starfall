# RC7 performance, UI and CI cycle register

The owner requests 15 big cycles. A cycle is a fresh broad audit, all warranted improvements, and verification of the integrated results. It is not a PR quota. Record real fixes and measurements, and distinguish isolated timings, complete entry/transition timings, queue effects, graphical evidence and rejected experiments. No release is implied by a merged maintenance cycle.

| Cycle | Status / exact integration | Highlights and evidence |
| --- | --- | --- |
| 1 | Verified through [#537](https://github.com/mmilja/project-starfall/pull/537), `644d8513abc7dda31d950df4235a671be2f34345` | Extensive four smaller passes and follow-ups: title/Hangar/cards/Settings/results, focus and practice, deferred combat-offer startup, certified encounter prebuild, exact source fact optimization, CI sharding. Native title startup improved in matched tests; renderer floor remains. Full 24 jobs, UI 3,458, certified 48 roots / 32 transitions. |
| 2 | Verified [#538](https://github.com/mmilja/project-starfall/pull/538) and [#539](https://github.com/mmilja/project-starfall/pull/539), `1ba881602c5b8b0fd2ac995d9d7dbeac8bd15881` | [Runtime/UI evidence](RC7-Big-Cycle-2-Evidence.md): route backdrop cold load 3–4.5× faster; 12 to 2 resident textures. Lab, accessibility and pinned campaign controls. Full 24/24, graphical UI 3,801/0, 48 roots/32 transitions. Full CI 18m37s; no guaranteed aggregate speedup. |
| 3 | Verified [#540](https://github.com/mmilja/project-starfall/pull/540), [#541](https://github.com/mmilja/project-starfall/pull/541), [#542](https://github.com/mmilja/project-starfall/pull/542), `a1a7008132c6911102181ad2688f6535e6e1328b` | [Evidence](RC7-Big-Cycle-3-Evidence.md) and [CI experiment](RC7-Headless-Pair-Experiment.md); 3,941 native UI checks, 36 captures, all 24 jobs on #541. Measured repeatable pair wall reduction Hive 46–48%, Lab 41–43%; mandatory adoption verified all 24 jobs, latest full gate 11m57s including variable runner scheduling. |
| 4 | Candidate prepared | [Evidence](RC7-Big-Cycle-4-Evidence.md): audio residency, warning-slider feedback, accessible equipment names, Lab clarity and result test, packaging timing. |
| 5–15 | Planned | Fresh substantive audit and implementation after earlier verified baseline. |

Report each completed cycle to the owner, including concrete fixes, measured impact and verification. Retain all required gates; continue independent development while CI runs. If a substantial audit yields no justified change in a track, explicitly record what was checked, rather than inventing a fix.
