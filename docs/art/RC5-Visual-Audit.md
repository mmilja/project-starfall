# RC5 visual baseline and asset audit

This is the A01 handoff from RC4, not a new game build. The [art direction bible](Starfall-Art-Direction-Bible.md) controls every replacement. The asset pass must not move playfield bounds, change contact, increase damage, alter hostile lead time, affect saves or silently change an equipment path.

![Comparison board of the existing Vanguard mounts, five role silhouettes, Orbital art and compact HUD](RC5-Visual-Anchors.webp)

The plate reconstructs a stock Vanguard fit from the source textures and authored offsets, shows actual role and flagship assets, and sketches the current HUD. It is not a screenshot or geometry proof. Keep it alongside the Windows release proof's native captures when judging in-game fit and scale.

## Inventory and rights

[Asset inventory](RC5-Asset-Inventory.tsv) covers **979 tracked audiovisual files** under the two game-art roots. Their total source size is **5,268,722 bytes**; it is not the Git history size, texture memory usage, or full Windows download size. Source rows exclude Godot import metadata but retain art that is indirectly loaded or historically relevant. The inventory labels **71 literal runtime references**, **897 dynamic Vanguard fitting-family files** and **11 assets requiring indirect-use review**. A file without a literal reference is not safe to delete. Confirm links from composed scenes, generated paths, preload dictionaries and historical record presentation first.

Original sector, flagship and world-source derivatives have local README source notes. That is a provenance lead, not a rights clearance. Vanguard variants, notices, any imported originals, external dependencies and the Godot notices need distinct source/permission records. Unknown means retain for audit or replace with an original; do not assume project possession is permission. Do not copy Star Defender assets or enlarge the repository with unused raw renders.

Regenerate the inventory from the selected exact source tree:

    python tools/rc5_art_inventory.py --out docs/art/RC5-Asset-Inventory.tsv

Regenerate the illustrative sheet with Pillow and Inkscape installed:

    python tools/render_rc5_anchor_sheet.py --root . --out docs/art/RC5-Visual-Anchors.webp

## What each authoring pass inherits

| Scope | Keep | Repair or redraw |
|---|---|---|
| A02 Vanguard and fitting | Source mount centers, top-down hull identity, true collision, current loadout selections | Match perspective/material on the three equipment mounts; redraw floating-looking or front-on modules |
| A03–A08 primary ranks | Six real model families, their current 1–30 cadence and authored shot geometry | Explicit per-rank visual rows; distinguish primary projectiles and silhouettes, preserve hostile contrast |
| A09–A11 gear | Eight secondary and eight utility IDs, Core compatibility and actual A/B effects | Make timing, spread, interception or pickup behavior readable without suggesting a nonexistent action or charge |
| A12–A13 enemies | Role silhouettes, actual entrances/exits, commander and owned source logic | Replace placeholder shapes; tune the side-entry and escape effects around real behavior |
| A14–A19 sectors and bosses | Six plates, twelve actual hulls, existing collision/phase/muzzle anchors | Build sector-specific depth and integrated physical hardpoints, including darkened disabled art |
| A20 effect and pickup family | Accepted hit/drop source and pickup collisions; warning accessibility | Distinguish friendly, hostile, salvage and shield silhouettes under low and standard effects |
| A21 menus and HUD | Current icon meanings, active/empty shapes, held focus, explicit save feedback | Make stock and fitting previews visually clear, remove decorative geometry or duplicate words |
| A22 release | Private proof and honest Playtest/Performance/rights limits | Verify source and native output; compare against A01 board only as a visual baseline |

### Before replacing any asset

1. Identify the actual renderer, geometry owner, draw bounds, source transform and state transitions.
2. Keep the existing baseline and measure from the same route, mode, equipment and rank before and after the change.
3. Inspect at 100–175% UI, standard/reduced effects, high contrast and reduced motion. A static board can identify style mismatches, not combat readability or fairness.
4. Bind every replacement to its real draw state; include source and notices, and avoid moving geometry to make a decorative image fit.
5. Escalate genuine provenance, source identity or readability uncertainty rather than retiring art based only on the scan.
