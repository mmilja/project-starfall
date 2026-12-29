# RC7 cycle two: predecessor-layout reconstruction

## Decision and scope

Cycle one was merged at `e3808dd0fa2490856bc3ddd585aecf499d031903`. Native paired runs found 66–74% lower loading times yet Bullet Hell Final Armada remained nearly two minutes on a hosted Windows software renderer. This is a preparation bottleneck, not permission to change sector difficulty, pressure, gameplay, equipment, art or release qualification. No new release is produced.

Revision 20 density currently starts by recursively solving the predecessor layout for revisions 19 down to 8. This deterministic history is identical for a fixed set of profile inputs. The prior revision is only a starting candidate; every current candidate and all allowed variants and mirrors are still verified, as are the exact running source, its independent reconstructed expected manifest and admission receipt. The optimization ships only original revision-19 wings from the old recursion. It never uses a cached pass/fail decision or replaces current verification. Any other revision, ordinary/historical profile or unknown exact input falls back to the original recursion. An explicit slower no-hint path exists for reproducible verification.

## Data construction

Original exact cycle-one cyclic export, matching Godot 4.7.2, all 24 dense source roots of the existing bank, four per route (two regular and two Expert Bullet). `tools/rc7_parent_layout_probe.gd` materializes the original base and parent revision 19, evaluates the historical `derive_profile` with hints disabled. The key is the ordered JSON serialization of route, template, variant list, wave identity, original stock wings, and regular/double requirement; no seed-specific state is discarded when constructing the historical layout, and duplicate keys are independently rederived on both roots. Lookup returns a deep-detached copy. The exact data is stored in `game/combat/pressure/rc7_parent_layout_data.gd`.

| Route | Roots | Distinct layouts | Independently rederived duplicate checks |
|---|---:|---:|---:|
| Orbital Defense | 4 | 18 | 18 |
| Dead Colony | 4 | 24 | 24 |
| Crimson Nebula | 4 | 40 | 40 |
| The Hive | 4 | 44 | 44 |
| Event Horizon | 4 | 50 | 50 |
| Final Armada | 4 | 38 | 38 |
| Total | 24 | 214 | 214 |

## Required verification

- Exact original data derivation for all 24 dense roots, same table keys and values, duplicate keys consistent, unknown fallback and isolated caller mutation. No hint on historical revision 19.
- Six parallel route jobs compare actual original and candidate exports with the exact source bank; all 48 original source and full base/strategy manifest and receipt digests must match. Compare with cycle-one exact commit, not a reconstruction that already uses the hint.
- Existing reference-integrity matrix with mutation rejection across all 48 roots, required focused and Windows full checks; preserve prior source and ordinary profile isolation tests.
- Actual same-runner lifecycle benchmark after integrating other cycle-two scopes, compared with exact cycle-one commit, no gameplay or profile changes. No placeholder timing from developer scripts counts as native validation.

The full candidate clears none of these obligations by merely looking up an old layout. Results must be recorded before integration. Diagnostics publish only logs/JSON, never a playable package.
