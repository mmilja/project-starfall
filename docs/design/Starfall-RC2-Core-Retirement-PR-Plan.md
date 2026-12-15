# Core-only retirement PR plan

Dependencies: R38 verified and merged, prior source/asset provenance archived in Git history. Each card is scoped and must pass the actual required Windows checks with current coverage. Do not deploy a public release.

| Card | Change | Acceptance |
|---|---|---|
| R39 | Inventory and retirement design | Audit direct references and reachable routes for project.godot, private scope/boot, Navigation, LaunchContext, Sortie, RunState, preferences, local profile, test fixtures and ordinary/native package. Record the R38 reference SHA. |
| R40 | Default source Core + migration adapter | F5 and ordinary export enter existing four-mode Core UI, private RC remains isolated. Read v1/v2/v3 legacy profile/backup and write only new versioned store; existing ownership, settings and standalone replay preserved, no false unlocks. Cold reopen and blocked write/backup recovery tests. Replace legacy ordinary package entrance and output docs together, retain old code until new default checks pass. |
| R41 | Retire Wide and Legacy navigation | Actual reachable menus, route selectors, Playfield setting, movement drill, trial entry and layouts no longer offer deprecated choices. Classic geometry, window modes, valid records/settings/remixes, straight practice and Lab remain. Delete dead source/scene files once no live references. |
| R42 | Retire Legacy combat | Remove legacy active shield and energy, lives, old three-tier rules, obsolete controls/branches. Keep Core passive, rank and equipment behavior and historical save IDs. Actual contacts, weapon pickups, fatal tier1, zero active-shield bindings, six full Normal/Expert modes still work. |
| R43 | Prune obsolete code, fixtures, tests and CI | Trace all parse/runtime references and remove deleted functionality's fixture files/triggers/artifacts. Preserve compatible migration, equipment and current Core coverage including native package. Retain exact old commit as reproducible archive. Check no runtime references to removed APIs, no untracked caches or duplicate art; document replacement gate/capture inventory. |
| R44 | Core-only RC2 qualification and private package | Four modes × six complete live sectors, ≥120 active seconds each, pressure and safety, actual unlock and retry, two display modes, audio/settings, all Lab entries nonbanking, fresh and migrated saves, source and extracted native package. Immutable SHA and exact provenance. |

R40–R43 may be further split by safe bounded dependency (profile/entry, menu, combat, tests) rather than one destructive monolithic change. Do not weaken merge checks to get green CI. Historical tests are not a reason to maintain obsolete runtime code; replace their currently applicable coverage and use the archived revision for former behavior.
