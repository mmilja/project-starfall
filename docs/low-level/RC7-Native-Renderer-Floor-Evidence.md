# Native Windows renderer-floor comparison

[PR #615](https://github.com/mmilja/project-starfall/pull/615) implemented the [observation plan](../design/evidence/2027-01-02-native-render-floor-plan.md) with no game or configuration changes. [Native run 53308317165](https://github.com/mmilja/project-starfall/actions/runs/53308317165/job/165089523592) succeeded; its [evidence artifact](https://github.com/mmilja/project-starfall/actions/runs/53308317165/artifacts/18470307313) was independently downloaded, ZIP-checked and reconciled with the raw logs and Build receipt. The artifact SHA-256 is `b2f755bb9822b6b3ea13fb032f7e5bcbf32ab93a657e17d5f8b89ec7685eb656`.

## Identity and method

Source `940580c834b600309241f25d73d8e465af1cf6c5`, tree `b92e5c01710f79b524a4742b3861d07b6f5cfc51`, game tree `cd61174c55ad7ab57bf351478308c6edb995bebe`. Both packages use identical executable SHA-256 `d34d36f3be1a6c49c56525ae86469b92e4f417ddf0b43cf00dd80c385c4b0562`, Godot 4.7.2. The original game PCK SHA-256 is `d1c77fb3e7bc41f107be8687991cbede49e387eb2ccf08a9308bf4d65639d4e9`; the minimal synthetic Control/Button PCK is `565968e4bbec7cc34b1e0f897d99f5ded4f7ee315cf3dd62251de0af03bc55d8`. Identical display/render settings hash `7a467799aad8d8aff6753b5b5667f46907ffa0d8081d7590dd6e799768c0ce90`. The alternating, fresh-profile samples use Dummy audio, log-observed readiness rather than first pixel, and hosted Windows software graphics (Microsoft Basic Render Driver via ANGLE). The minimal package contains no Starfall content or autoloads.

## Results

| Arm | Game samples (ms) | Minimal samples (ms) | Game / minimal median (ms) | Comparability |
| --- | --- | --- | --- | --- |
| Automatic graphical | 5078, 5094, 5093 | 4656, 4390, 4281 | 5093 / 4390 | Valid; all live, matching ANGLE fallback |
| Explicit ANGLE | 5047, 5047, 5063 | 4406, 4375, 4281 | 5047 / 4375 | Valid; all live, same renderer, no fallback |
| Headless | 1297, 1312, 1297 | 640, 641, 640 | No qualifying comparison | One actual marker exit-only |

The minimal automatic title accounts for approximately 86.2% of the observed game-title median, leaving a 703 ms incremental difference; explicit ANGLE leaves 672 ms. This is **not** a precise decomposition of game CPU or a universal lower bound: the minimal scene includes engine initialization, software rendering, standard UI and measurement overhead. It is an empirical matched comparator on this runner. Explicit ANGLE lowers the game median by only 46 ms (0.9%) and the minimal median by 15 ms. The no-game-content comparator alone misses the sub-one-second target. Do not select a different default renderer for players based on these results.

The independent standalone real title observations for this run were fresh 5203, 5375, 4984 ms (median 5203); populated 5062, 5063, 5062 ms (median 5062); headless fresh 1297, 1297, 1297 ms, all live. These are separate samples from the renderer comparison. The earlier exact #609 had 4250 ms fresh and 4390 ms populated; different hosted runner performance is not a code-level regression.

## Current native entry/transition measurements

The original certified package verified 48 roots (1,769,608 graph bytes), and all 16 certified plus 16 intentionally damaged original fallback transitions. Observed Final Armada action-to-ready times:

| Mode | Certified Launch (ms) | Fallback Launch (ms) | Certified Retry (ms) | Fallback Retry (ms) |
| --- | ---: | ---: | ---: | ---: |
| Normal | 3562 | 6323 | 2999 | 5830 |
| Expert | 2626 | 7288 | 2018 | 6630 |
| Bullet Hell | 3410 | 10332 | 2854 | 9835 |
| Expert Bullet Hell | 3885 | 13891 | 3263 | 13228 |

Campaign ready was 66–68 ms and Hangar ready 161–330 ms across the eight arms. Certified Launch remains 2.6–3.9s and Retry 2.0–3.3s on this runner; precomputed certification substantially reduces measured fallback costs but does not establish a physical reference-PC result. Preserve exact authority and identify remaining admission, resource/scene creation and renderer costs with a matched reference device before promoting a new optimization. The [existing Windows playtest](../Windows-Candidates.md) is the appropriate way to measure actual player hardware. Fresh and populated profiles should be tested separately, with actual display settings and audio enabled.

No production renderer choice or balance change is justified. The [prior uncompressed-script experiment](RC7-Startup-Launch-Evidence.md) remains rejected. Human responsiveness and the under-one-second target remain open.
