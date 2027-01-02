# Contributing to Project Starfall

Start with the [README](README.md), the [documentation index](docs/README.md), and [current design decisions](docs/design/CURRENT.md). From the repo root, use the same Godot **4.7.2 stable** editor as [Windows playtest CI](.github/workflows/windows-playtest.yml). Use the [documentation standard](docs/Documentation-Standard.md) when adding or revising specifications; link decisions and restrictions to the owning [documentation level](docs/README.md#documentation-by-level). Import once after a fresh checkout:

```sh
godot --headless --path game --editor --import --quit
```

After importing or running tooling, review `git status --short` and stage only the intended changes. Godot can create `.uid` and `.import` sidecars even for existing resources; retain required asset/script metadata, but do not blanket-stage unrelated generated sidecars. Python bytecode caches are ignored.

## Project license status

The repository has no published project-level license. The owner has yet to make that decision. The [project's media policy](docs/art/README.md) and the engine notices included with releases cover separate topics. Ask the owner before relying on permission to reuse or redistribute project code or assets.

## Test the change you made

Run one focused check while iterating, then the matching workflow steps on the exact PR head. For a player-facing change, also launch through **Title** and reach the affected screen or sortie normally. A direct fixture is useful for isolating a case, but it does not prove the normal entry path. Use a disposable profile for smoke tests, migration and save-failure checks; do not attach real saves to an issue.

Use absolute paths to test scripts: `--path game` changes Godot’s project directory, so `--script tools/...` resolves under `game/tools/` instead of the repository-level `tools/`. The quoted `"$PWD/tools/..."` expressions below work from the repository root in Bash and PowerShell, including paths containing spaces. In Windows CI the equivalent is `(Resolve-Path tools/...).Path`.

The [full workflow](.github/workflows/windows-full-playtest.yml) is the source of truth for script paths, flags, markers and which evidence it uploads. The [five-PR checkpoint policy](docs/prototype/CI-Five-PR-Checkpoint-Policy.md) explains the fast/full gate cadence, retaining all full verification and requiring a checkpoint at release or for high-risk changes. These commands are starting points for a focused check. See [test and evidence types](docs/low-level/README.md#test-and-evidence-types) before citing a probe as required coverage.

| Change | Quick check from the repo root | Full check or evidence |
| --- | --- | --- |
| Wave, spawn, pickup or required carrier | `godot --headless --path game --fixed-fps 60 --script "$PWD/tools/combat_wave_smoke.gd"` | Fly the affected route through the normal entry point with starter gear on keyboard and mouse. Check the last required condition, salvage and Retry. For recurring independent enemies, additionally run the `cyclic_flight_contract_smoke.gd` and `cyclic_flight_live_smoke.gd` checks from the full workflow. |
| Rail, projectile curve or attack warning | `godot --headless --path game --fixed-fps 60 --script "$PWD/tools/r48b_world_fixture_smoke.gd"` for source-owned world fixtures. | Run the affected encounter's workflow render step in full and reduced effects. Check the warned danger area against damage and show the safe route. For another threat, use its named workflow fixture rather than assuming the world-fixture smoke covers it. |
| Profile, progression or banking | `godot --headless --path game --script "$PWD/tools/local_profile_smoke.gd"` | Use the extracted candidate and isolated profiles to check fresh launch, prior-save migration, failed-write retry and reopening the committed result. Record the source SHA and artifact. |
| Controls, menus or accessibility | `godot --headless --path game --fixed-fps 60 --script "$PWD/tools/c13_core_hud_smoke.gd"`. For actual four-mode menu flow, see the R37 step in the full workflow. | Exercise the packaged app through Title and Pause, with keyboard and mouse. Check remapping, focus return, readability and relaunch; use a physical display for monitor behavior. |
| Equipment, fittings or presets | `godot --headless --path game --fixed-fps 60 --script "$PWD/tools/e17r_selected_fit_smoke.gd"` | Equip through Hangar, fly the affected fitting, then reload and check the active build or preset. Compare normal and reduced-effects captures for visual changes. |

The hosted job uses an isolated runner. For a local Windows session that starts the actual game or deliberately exercises saving, use a separate Windows test account or isolate Godot's app-data path before launching. CI sets `APPDATA` to a disposable directory for rendered profile tests. Confirm the selected profile path before running any destructive save test. Keep test profiles separate between runs meant to compare fresh and migrated behavior.

On Linux, use a fresh temporary directory for each run and point `XDG_DATA_HOME`, `XDG_CONFIG_HOME` and `XDG_CACHE_HOME` into it, as in the [Linux menu verification](.github/workflows/rc7-menu-ui-check.yml). For example, from the repository root:

```sh
profile=$(mktemp -d)
XDG_DATA_HOME="$profile/data" XDG_CONFIG_HOME="$profile/config" XDG_CACHE_HOME="$profile/cache" godot --headless --path game --script "$PWD/tools/local_profile_smoke.gd"
```

Check the resolved user-data directory before destructive migration tests; do not reuse real profile files.

For human-facing verification, start with the [RC7 human playtest brief](docs/design/RC7-Human-Playtest-Brief.md). Older prototype checklists are historical, not current player instructions. For art, music and sound, follow the [generated-only asset policy](docs/art/README.md) and actual imported package inventory; never substitute third-party non-engine media, even when licensed.

## Report evidence someone else can reproduce

Include the exact source SHA (or [candidate artifact](docs/Windows-Candidates.md)), platform, route and wave, input method, display and effects settings, loadout, and short steps with expected versus actual behavior. For an encounter timing issue, note the entry position and which enemies and hazards were still live. Attach only the relevant screenshot, clip, or log.

On a PR, name the focused checks you ran, link the exact-head Windows run when it applies, and note what remains unverified. Report scripted and rendered results separately from human playtests and physical performance.
