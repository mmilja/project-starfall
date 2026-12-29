# RC7 extended pass native lifecycle evidence

## Method and exact provenance

Native Windows workflow [52560874351](https://github.com/mmilja/project-starfall/actions/runs/52560874351) compared prior verified integration candidate `d857011763121539395cfa9f4534b87d2b771f6c` (tree identical to merged main `c0d0908aaeab9b2233e5d57d91ede8cfac2adc07`) with extended integration candidate `95b1fc70be7ef1a5876d6d2727c631ed9e1a3b1d`. Official Godot 4.7.2, matched hosted Windows software ANGLE runner per pair. All eight entry and Retry source roots, signatures and entry tiers matched. All four native shards passed including actual graphical result/Lab capture assertions. Hosted measurements are not a claim about the player's device or GPU FPS.

| Mode | Sector | Launch before (s) | Launch after (s) | Retry before (s) | Retry after (s) |
| --- | --- | ---: | ---: | ---: | ---: |
| Normal | Orbital | 6.83 | 5.29 | 6.15 | 4.64 |
| Normal | Final Armada | 9.84 | 6.68 | 9.50 | 6.16 |
| Expert | Orbital | 6.45 | 4.52 | 5.46 | 3.64 |
| Expert | Final Armada | 12.98 | 8.09 | 12.36 | 7.55 |
| Bullet Hell | Orbital | 8.78 | 5.34 | 7.37 | 4.16 |
| Bullet Hell | Final Armada | 17.93 | 8.93 | 17.55 | 8.49 |
| Expert Bullet Hell | Orbital | 9.08 | 5.60 | 7.95 | 4.58 |
| Expert Bullet Hell | Final Armada | 22.88 | 12.57 | 22.44 | 11.41 |

## Visual and responsiveness findings

Native captures include title, campaign, all four settings pages, Extras, practice, pause, initial combat, all four mode Hangars, real Normal Final Armada briefing, actual result-panel fixture and Test Lab at 100% and 175%. Normal Final Armada correctly displayed entry T9/20 with preview T9, rather than incorrectly defaulting to T3. The synthetic result-panel fixture was nonbanking and is not a recorded sector defeat or balance outcome.

Two visual defects remain visible despite geometry checks: the Test Lab Back footer action is compressed to an unreadable sliver, and the 175% result Back to Campaign label is ellipsized. The 100% results body also clips its last recovery line behind the scroll region. Subsequent UI work must correct these states, retaining pinned actions and full keyboard/pointer/focus behavior. Further loading work remains justified: late Expert Bullet Hell still took more than 12 seconds on the hosted runner.

No change to gameplay balance, source certification, progression, release qualification or media provenance is implied by these performance and UI results.
