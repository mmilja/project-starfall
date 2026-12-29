# RC7 menu responsiveness: pass 1

Status: measured CPU-side bottleneck and scoped fix; graphical Windows confirmation pending. No changes to encounter content, progression rules, balance, assets or release gates.

## Reproduction

Use the published RC7 L42 cyclic Windows ZIP (SHA-256 `b73f51841bb8866d486579fd8d903c3868c482139110fe54f0a77e290f3dd6aa`) and its exported PCK with matching Godot 4.7.2 stable Linux headless runtime. The historical progression fixture is the generated CI artifact already pinned in `tools/fixtures/README.md`, not a player's personal profile. Use disposable XDG/APPDATA. The source change is measured against a local pack rebuilt from main `3a026d48e5e567bc4f2d6ea4284b8aedad4a7510` plus the cache only.

`tools/rc7_menu_latency_probe.gd` opens the actual title and Campaign/Settings/Normal Hangar actions using the generated historical profile. It checks all four mode unlocks, exact 24 price lookups against independently parsed bank rows, invalid lookups and unchanged profile. The measurements use `Time.get_ticks_usec()` around actual callbacks; Hangar includes scene change and a process frame. Do not equate headless callback cost with rendered frame time, visible GPU latency or performance on Marko's PC. No absolute CI timing gate is imposed.

Example (matching editor with the exported PCK):

```sh
export PERF_FIXTURE=/absolute/path/to/historical-profile.save
export XDG_DATA_HOME=/absolute/path/to/disposable-data
/path/to/godot --headless --main-pack /absolute/path/to/ProjectStarfall.pck --script /absolute/path/to/tools/rc7_menu_latency_probe.gd
```

## Evidence

| Operation | Published RC7 | Cached price lookup |
| --- | ---: | ---: |
| Historical profile validation | 379.3 ms | 40.2 ms |
| Campaign click, median of three | 495.7 ms | 18.1 ms |
| Campaign click, range | 494.5–512.4 ms | 15.9–18.5 ms |
| Normal Hangar (warm) | 56.5 ms | 47.4 ms |
| 240 repeated bank-price lookups (source, matching headless engine) | 1,118.6 ms | 30.4 ms |

Campaign menu callback time fell about 96%. The Settings pages were already a few milliseconds in the headless test. The price microbenchmark returned the same sum (1,334,780) before and after. Individual timings vary by hardware and cold/warm caches.

## Cause and decision

The saved-record validators repeatedly call the revision-20 bank price lookup when building campaign access checks. Each lookup parsed the same immutable shipped 209 KB JSON data. Store only scalar prices derived from all matching rows in a read-only index, lazily built once per process. Preserve the existing rule (two or more agreeing positive prices), and keep independent `rows`, seed choice and source admission unchanged. Invalid routes and modes still return zero. Actual source, banking and save validation remain required. No runtime/personal data cache persists on disk.

Next: measure cold and warm real scene transitions and graphical Windows input/display latency; keep the UI redesign separate from this narrow data lookup change. Do not publish a new Windows binary without qualification and owner direction.
