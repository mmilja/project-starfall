# RC2 Core-only retirement

Dec 15 owner decision: retire superseded gameplay and code in this RC2, rather than maintain two games. Git history is the historical archive. Complete R18–R38 before changing their shared source dependencies. The final private Windows release candidate is Core-only; no public release or tag is authorized by this change.

## Actual source boundary

The R38 source project still sets `run/main_scene="res://ui/title.tscn"` in project.godot. The private RC invokes `rc/private_core_entry.tscn`, `private_boot.gd` and `private_scope.gd`; the latter permits only explicit editor entry or the private export feature. The private boot uses a dedicated settings store and an independent, non-tree campaign profile. Normal, Expert and both Bullet campaigns already use the same guarded live origin and bank receipts. Preserve those rules and actual source recipes.

Navigation, Sortie, RunState, LaunchContext, CombatField and local_profile contain both generations. Do not merely hide old controls while keeping their production logic. Remove branches of these classes after the default Core route replaces them. The former standalone ActiveShield and WideLayouts classes, Wide fixture, curved movement drill, active shield/lives controls and old public trial setup are candidates for deletion; distinguish dependencies actually shared with Core, such as equipment metadata, wave sources, record validators and accessibility settings.

## Entry and persistence

Use the same existing four-mode title and live Core routes from ordinary F5/source and the normal package. Keep private RC export separately isolated. Use a versioned Core campaign save and separate settings in the production user data directory, not a diagnostic fallback or an implicit Legacy menu. Existing old saves are read-only inputs; migrate explicitly validated legacy v1/v2/v3 into new stores once, preserving unlocked ownership, styles, choices, meaningful presets and previously unlocked replay entitlements. Keep legacy records historical and distinct from new Core outcomes. Never mint Normal, Expert or Bullet campaign completion certificates from old saves, standalone clears, or stored shapes without six accepted Core receipts. Do not overwrite, rotate or delete original old files. A damaged old profile with no validated backup must surface failure; no silent reset. A corrupted new profile uses its validated backup or surfaces recovery, not repeated remigration.

Carry forward validated display, audio, accessibility, steering and primary bindings. Keep fullscreen, borderless/windowed and window resize: they are display framing choices, not a wider combat field. Force Classic logical field and discard obsolete Playfield/active-shield remaps; preserve meaningful explicit secondary bindings, but default old middle-click assignment migrates to right-click. Primary defaults LMB/Space, secondary RMB/X. No manual shield action, shield battery, Lives UI, protected tier floor, hidden lives or alternate Legacy gameplay. Normal and Normal Bullet Hell support tiers 1–20, Expert and Expert Bullet Hell 1–30 (ordinary upper reach around 10/15), passive untimed cap3 shield stacks, accepted unshielded hit reduces one tier; fatal at tier1, existing sector-specific starting tiers/recovery. Test Lab remains nonbanking and exposes all four modes for testing.

## Removal and coverage

Keep stable save IDs and parser fields solely as required by migration, even where an old utility no longer exists in current gameplay. The new UI must not offer unavailable items or old modes. Preserve distinct Core sidegrades and historical mission/remix records while retiring the obsolete Remix and Derelict Belt playable routes; do not remove unique art or provenance merely because historical code references it. Delete genuinely obsolete code, scenes, imports, tests and CI artifact expectations only after reference audit and replacement coverage. Pin R38 commit in this document's implementation history for reproduction of the old experiments instead of keeping dead gameplay solely to keep old tests passing.

Current automation covers every mode, six sectors each, full routes and bosses, safe pressure, saved ownership, retry, settings, actual input, physical drops, native package and profile behavior. Replace old default-title checks with actual Core entry, save migration, all-mode and physical controls. Old Wide/active-shield/lives/Legacy trials tests and historical short single-sector Bullet variants may cease to be routine after current equivalents pass. Keep every actual active gate, fail-closed aggregate, relevant current captures and explicit versioned migration tests. Don't interpret historical archive availability as permission to delete user saves or source asset provenance.

Final package is a private verified Windows ZIP from the exact merged source; verify source and extracted native entry, matching immutable archive checksum and correct save separation, then deliver privately. Human fun, clarity, comfort, physical reference-PC performance and asset rights remain distinct from automated correctness.

## Transferred recovery routes (owner decision, December 15)

Move the eight previously Remix/Belt-only equipment recoveries into the existing six-sector Normal campaign, also available on legitimate unlocked standalone replays. No new route, attack, pressure points, mandatory kill, RNG stream, or automatic inventory grant. The real marked enemy must be defeated and its physical capsule collected; only the actual victory bank commits ownership. Missed items can be sought on a later eligible replay. Already-owned items are suppressed. The Lab cannot bank. Expert and Bullet Hell remain separate campaigns and do not require these equipment drops.

| Sector | Actual marked actor | Recovery |
|---|---|---|
| Orbital Defense | Bastion Lane: Bastion | Crossline Cannon |
| Dead Colony | Approach: second Rook | Sweep Disc |
| Dead Colony | Relay Gantry: tail Rook | Anchor Shot |
| Crimson Nebula | Split Signal: Rook | Threadbeam |
| The Hive | Feeding Lane: center Rook | Interceptor Pod |
| The Hive | Queen’s Corridor: heavy Bastion | Quick Charge Cell |
| Event Horizon | Lens Array: west Lens | Vector Lens |
| Final Armada | Picket Line: marked Rook | Signal Dart |

The recovered weapon is a permanent selectable sidegrade, not a temporary tier or an automatic equip. All six primaries maintain their ten ordinary ranks and five expert extension ranks, full sector-dependent starting rank, adaptive physical rank pickups, one rank lost on unshielded hits, passive shield stack cap three, fatal unshielded hit at rank one, and full secondary/utility progression. Keep rank drop opportunities and gear capsules separate, including when both originate from the same accepted kill. Do not nerf upgrade availability to pay for transferred equipment. Measure real upgrade offers and rank gains on the full current campaign, at low and high ranks, rather than treating a gear unlock as a level-up.
