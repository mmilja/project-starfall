# A02: Vanguard mounts

The fitted ship uses one top-down mounting bed shared by combat and the
Hangar. A shaped dark contact shadow, upper-left seam light and three
metal collars integrate the existing module art with the underlying hull.
The hardware sits above the hull and below every mounted module. The
existing per-style body, equipment silhouette, local cue and tier overlay
remain independently readable.

| Socket | Existing ship-local center |
|---|---|
| Primary | (0, -16) |
| Secondary | (13, 12) |
| Utility | (0, 13) |

The bed and its anchor shapes are original vector artwork authored for
A02. They are cosmetic only: no muzzle, projectile, body/collision radius,
gear path, profile, or animation-timing change. Historical fitting views
that do not use the Core assembler do not draw the new bed. Four current
Hangar presentations verify texture presence, layer order, and anchor
centers; native candidate review should also inspect dark and bright hull
styles for mounting contrast.
