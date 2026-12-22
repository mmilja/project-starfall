# RC6 extension — six useful utilities and frictionless fitting

Approved 22 December after RC6 numerical review. Current scope: consolidate Flux/Supply into Standard Rig, direct clear A/B choices for secondaries and utilities, last valid fitting and in-place Hangar source selection, visual temporary vs permanent progression, audit eight secondary pairs. Preserve RC4 balance and Ceramic Patrol visuals. No new equipment, no new reward authority, no extra lives, no public release.

## Six selectable utilities

| Utility | A | B | Constraint |
|---|---|---|---|
| Standard Rig | Weapon recovery: reach +0/2/4/6/8px; other pickup bonus max 2px | Ammo/score recovery: same reach curve, weapon bonus max 2px | Optional recovered components below |
| Engine Accelerator | Combat movement, R5 135% | Transit 145%, firing/recovery 110% at R5 | No rapid-tap exploit |
| Focus Lens | Narrow projectile spread | Wider coverage | Not Threadbeam |
| Vector Lens | Motion-linked bias | Counter-motion bias | Not Threadbeam |
| Induction Coil | Fast short secondary travel | Slow extended travel | Compatible Stock secondary only |
| Shield Carrier Core | No A | Shield collection reach +0/2/4/6/8px | No additional shield slot; cap three |

Keep the Basic Rig paths available. Flux Regulator remains the existing intact Horizon boss reward and becomes the Rig A timing component: new weapon pickups fall 190/180/170/155/140 px/s. Supply Cell remains the existing Hive carrier reward, now Rig B timing component: new ammo falls 190/180/215/230/245px/s and retains bounded reach at creation. Previously owned pieces automatically count as recovered components; neither is a separate selectable fitting. No additive reach beyond Rig caps, drop odds, charge capacity, shield capacity, duplicate acquisition or instant tiers. Rank remains sortie-local, tied to existing proof ledger. New effects derive from frozen launch ownership, never an item pending bank. Preserve original identifiers, receipts, glyphs and historical diagnostic behavior. Old equipped/preset Flux maps to Rig A and Supply maps to Rig B in the current draft; never overwrite raw historical receipts or grant unowned tokens.

## Path and Hangar interaction

- Existing four mode Hangars use one shared direct-choice presentation. Show A/B/Stock when appropriate, real effect name and numeric comparison at Stock/R5, selected check mark, focus, disabled/compatibility explanation. The existing path picker is a hidden adapter, not duplicate player UI. No automatic alternate selection on invalid pairing. Shield B only.
- Secondary source evidence: Burst A ±3° vs B ±14°; Sweep A420px/840px/s vs B570px/740px/s; Rack A±20° no delay vs B±90° with 0.16s guidance delay; Relay A22px/.30s vs B84px/.70s; Rail A960px/s immediate vs B1080px/s, .12s lead; Interceptor A225px ±25° vs B140px ±75°, both four bolts; Dart A960px/s 1.6s vs B660px/s 2.8s; Anchor A340px/.16s vs B620px/.45s. All R5 values; actual N03 useful niches. Retain all eight pairs, improve descriptions; no balance changes justified.
- Change source inside the same panel rather than reconstructing it. Use the already carried valid fit first, then last valid in-process selection for the same integrated profile, then saved equipped gear; no on-selection career save, no Lab carry, no invalid fallback or implicit equipment equip. Persisted fitted gear/presets remain explicit and separate. Actual continue and Retry path admission unchanged.
- Distinguish temporary run resources (tier, peak, ammo, shields) from permanent recovered unlocks, using existing rank/gear artwork. A failed save remains pending, no Lab rewards, Normal only gear acquisition. Report remaining recoveries and retain full roadmap. Use accessibility scaling, non-color status labels and actual frozen receipts.

## Implementation and proof

| Card | Output | Gate |
|---|---|---|
| U01 | Design, scope and secondary audit decision | Focused docs |
| U02–U04 | Six active utilities, recovery entitlement/migration, direct A/B comparison, last valid fit and in-place source selection | Combined cohesive code PR, high risk full checkpoint |
| U05 | Results progression cues and remaining recovery | Focused or full if selected |
| U06 | Final exact gameplay-tree qualification and report | Full Windows before final RC6 |

Combine U02–U04 because shared adapter and fit changes are tightly coupled; avoid rebuilding the same UI three times. Verify all four Hangars, direct buttons, incompatible fit, true actual stats, source-select focus, current and preset migration (no save overwrite), real current launch and physical pickup timing both with and without components, unchanged rank/charge/cap, Retry and source authority; preserve original E09/E14/E15, E17r, historical fixtures and all existing native checks. Test visual status using actual bank/failed-save/in-progress/no-bank mode receipts. Automated evidence does not establish human preference or real reference-PC performance.
