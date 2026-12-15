# R09 — Visible threat origins and vertical hazard readability

Private Core only; attack times, swept collision, damage, curve trajectories, budget receipts and owner cancellation rules are unchanged. This is the presentation pass, not the R22 redesign of a destructible/shielded combatant.

| Sector | Existing attack source represented |
|---|---|
| Orbital Defense | Live ship launch points, visible Warden mounts. |
| Dead Colony | Rail emitter at the exact column center; real warning/active edges and authored safe-gap marker. Moving Rook/Needle identity belongs to R10/R19. |
| Crimson Nebula | Revealed ambusher / physical exit and mines; existing jam/ambush information policy preserved. |
| Hive | Live coordinator and escorts; formation assembly belongs to R10/R21. |
| Event Horizon | Gate Rim, Flyby, Pocket and Anchor independent curves: sealed field node at the exact start of each curve, no target/collision. Lens Array: existing living emitter linked to exact curve origin. Custodian: Regulator link and exact origin node while the preview is live. |
| Final Armada | Command Bastion's existing curved attack link to its part and exact physical curve origin; existing rail geometry where applicable. |

Core curve warning now includes a high-contrast, bracketed emitter at the actual first path sample, with a direction notch and distinct field/link label. A short solid source mark at commitment is drawn from the actual live bolt's immutable curve; it cannot survive longer than the bolt. The field node isn't a new ship or a selectable target. An emitter killed before its existing commitment cannot emit a newly authorized curve; previously committed attacks are never removed by visual changes. Expert Horizon's moving source and independent lens use their actual authored geometry. For a genuinely attackable temporary shielded enemy (shield break or timeout), R22 must price the new actor and test the escape and terminal rules.

Core rail graphics are derived from the exact authored left/right contact bounds, with broken charging edges, solid active edges, transparent fill, source and clearly marked safe gap. The line/label doesn't change the ship contact radius or time. Reduced flash uses the same fixed shapes without added flashing; high contrast and warning outlines retain geometric distinction. Ordinary Legacy remains visually unchanged. No human readability approval is asserted by headless tests.

## Verification

Run the exact private editor scope with a fresh isolated data folder:

```
godot --headless --path game --fixed-fps 60 --script tools/r09_threat_source_smoke.gd res://rc/private_core_entry.tscn
```

Four actual Normal Event Horizon runs: original and mirror seed, each normal and reduced/high-contrast effects. The test verifies independent and linked physical origins through the actual director, the owner is alive at linked commit, live projectile samples match the same preannouncement, retained west-Lens tails, safe rail crossing and full 106q settled route, actual Custodian victory and separate bank. The two effects variants must agree in actual sources, trajectories, damage, duration, and receipts. The preexisting C29r, X12 and other historical gates remain mandatory. Real visual comfort and visual recognition need private human testing.
