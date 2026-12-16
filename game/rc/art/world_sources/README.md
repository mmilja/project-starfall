# Starfall world hazard source artwork

Original fictional assets for Project Starfall R48, generated as two RGBA overhead sprite atlases on 2026-12-16. No imported reference art, brands, or sources were supplied. Individual game derivatives are cropped, contrast checked, registered to the visual launch point, and compressed as WebP. The engine includes only these game derivatives, not any raw or alternate atlas images.

| Asset | Visible hardware | Texture px | Suggested on-screen px | Visual launch UV |
| --- | --- | --- | --- | --- |
| `foundry_rail.webp` | Dead Colony suspended forge gantry, downward copper emitter | 144 × 96 | 72 × 48 | (.50, .85) |
| `ceiling_rail.webp` | Upper frame-mounted industrial slot; emitter sits at the top playfield seam | 144 × 56 | 72 × 28 | (.50, .00) |
| `horizon_lens.webp` | Event Horizon gravitational field coils with visible center optic | 128 × 96 | 64 × 48 | (.50, .50) |
| `armada_battery.webp` | Final Armada armored distant fleet weapon with central lower muzzle | 144 × 96 | 72 × 48 | (.50, .85) |
| `practice_drone.webp` | Orbital training target, with shield hardware contained against the hull and visible downward muzzle | 144 × 96 | 72 × 48 | (.50, .85) |
| `debris_hatch.webp` | Industrial debris ejection hatch; contents visible even before release | 144 × 96 | 72 × 48 | (.50, .85) |

The art draws around a physical/authored launch point, not the other way around: use `Rect2(launch_world - draw_size * launch_uv, draw_size)`. If a route expects a visible craft rather than fixed machinery, use the actual actor source and preserve its draw/target geometry. These textures do not determine visibility policy, collision extent, phase timing or hazard presence. Artwork must not convey a live charge by itself; indicate current action using a local-state effect and preserve warning/high contrast semantics. Front-facing sprites are world hardware where appropriate; do not make a decorative source look damageable, nor make a targetable source secretly immune.
