# Contributing to Project Starfall

Start with the [README](README.md) and the existing design and implementation plans it links. From the repo root, use the same Godot **4.7.2 stable** editor as [Windows playtest CI](.github/workflows/windows-playtest.yml). Import once after a fresh checkout:

```sh
godot --headless --path game --editor --import
```

## Test the change you made

Run one focused check while iterating, then the matching workflow steps on the exact PR head. For a player-facing change, also launch through **Title** and reach the affected screen or sortie normally. A direct fixture is useful for isolating a case, but it does not prove the normal entry path. Use a disposable profile for smoke tests, migration and save-failure checks; do not attach real saves to an issue.

The workflow is the source of truth for script paths, flags and which evidence it uploads. These are starting points, not another suite.

| Change | Quick check from the repo root | Full check or evidence |
| --- | --- | --- |
| Wave, spawn, pickup or required carrier | `godot --headless --path game --fixed-fps 60 --script tools/combat_wave_smoke.gd` | Fly the affected route through the normal entry point with starter gear on keyboard and mouse. Check the last required condition, salvage and Retry. For a remix, run the workflow's starter and reopen steps. |
| Rail, projectile curve or attack warning | `godot --headless --path game --fixed-fps 60 --script tools/curve_smoke.gd` for curves and the J01 controllers. | Run the affected encounter's workflow render step in full and reduced effects. Check the warned danger area against damage and show the safe route. For another threat, use its named workflow fixture rather than assuming the curve smoke covers it. |
| Profile, progression or banking | `godot --headless --path game --script tools/local_profile_smoke.gd` | Use the extracted candidate and isolated profiles to check fresh launch, prior-save migration, failed-write retry and reopening the committed result. Record the source SHA and artifact. |
| Controls, menus or accessibility | `python tools/check_access.py godot` (pass the full editor path instead if it is not on PATH). | Exercise the packaged app through Title and Pause, with keyboard and mouse. Check remapping, focus return, readability and relaunch; use a physical display for monitor behavior. |
| Equipment, fittings or presets | `godot --headless --path game --fixed-fps 60 --script tools/fittings_smoke.gd` | Equip through Hangar, fly the affected fitting, then reload and check the active build or preset. Compare normal and reduced-effects captures for visual changes. |

The hosted job uses an isolated runner. For a local Windows session that starts the actual game or deliberately exercises saving, use a separate Windows test account or isolate Godot's app-data path before launching. CI sets `APPDATA` to a disposable directory for rendered profile tests. Confirm the selected profile path before running any destructive save test. Keep test profiles separate between runs meant to compare fresh and migrated behavior.

For the current save-recovery, focus and sortie HUD acceptance checks, see the [Current Build Polish checklist](docs/prototype/Current-Build-Polish.md).

## Report evidence someone else can reproduce

Include the exact source SHA (or [candidate artifact](docs/Windows-Candidates.md)), platform, route and wave, input method, display and effects settings, loadout, and short steps with expected versus actual behavior. For an encounter timing issue, note the entry position and which enemies and hazards were still live. Attach only the relevant screenshot, clip, or log.

On a PR, name the focused checks you ran, link the exact-head Windows run when it applies, and note what remains unverified. Report scripted and rendered results separately from human playtests and physical performance.
