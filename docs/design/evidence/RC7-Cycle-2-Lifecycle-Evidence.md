# RC7 cycle 2 native lifecycle evidence

## Scope and method

Windows lifecycle workflow [52548168428](https://github.com/mmilja/project-starfall/actions/runs/52548168428) paired the exact cycle 1 baseline `e3808dd0fa2490856bc3ddd585aecf499d031903` with integration candidate `5e1983ef9fb1d497db29670c4a54725d88bb7c72`. Both were built with official Godot 4.7.2; each pair ran on the same hosted Windows software ANGLE adapter. All four mode shards passed; all eight pairs retained identical admitted source and Retry roots, signatures and entry tiers. These are native hosted measurements, not measurements on the player's device.

| Mode | Sector | Launch before (s) | Launch after (s) | Retry before (s) | Retry after (s) |
| --- | --- | ---: | ---: | ---: | ---: |
| Normal | Orbital | 4.91 | 4.14 | 4.40 | 3.58 |
| Normal | Final Armada | 7.30 | 6.78 | 7.05 | 5.88 |
| Expert | Orbital | 7.09 | 5.99 | 6.14 | 5.06 |
| Expert | Final Armada | 15.92 | 12.13 | 15.63 | 11.68 |
| Bullet Hell | Orbital | 37.13 | 10.61 | 34.24 | 9.17 |
| Bullet Hell | Final Armada | 103.07 | 23.83 | 103.24 | 22.58 |
| Expert Bullet Hell | Orbital | 28.76 | 11.25 | 26.49 | 10.05 |
| Expert Bullet Hell | Final Armada | 78.27 | 28.54 | 77.15 | 27.83 |

## Findings and follow-up

All eight matched launches improved, especially density-heavy modes. The remaining 24–29 second late-mode launch is unacceptable as a final responsiveness target. These measurements do not establish an FPS improvement. Native title, campaign, Hangar, settings, Extras, practice, pause and early-sector screenshots were reviewed. The new persistent action header and independently scrollable equipment body are visible; further icon hierarchy, results and presentation consistency remain for subsequent cycles.

The full Windows gate initially rejected the historical package entry verifier, which still assumed direct-child Compare and Settings buttons before the scroll-body refactor. The verifier locates those same named actions in the actual subtree, explicitly requires visible enabled buttons, and retains the original profile equality and focus checks; no qualification thresholds or gameplay changed. The corrected exact head must pass the full gate again before merge.
