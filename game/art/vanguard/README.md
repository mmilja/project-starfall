Orbital Standard hull, fittings and equipment cues are byte-for-byte copies from `assets/packs/Project_Starfall_Cosmetic_Style_Kits.zip` (SHA-256 `0b9cce1567ac97d9b8744f4850dbc58d6190f227176f6a3e177e22ab88b73163`). Centered sprite pivots match the asset manifest. Socket positions, display sizes and primary tier sizes come from `assets/catalogs/vanguard-styles/style_catalog.json`.
The scene reuses the identical existing hull at `game/art/orbital/sprites/ships/vanguard.png` (SHA-256 `05f85844d152ba1f496601c0fd14318860c58fea90aad12f9bc4139b077cc5f3`).

Ceramic Patrol and Foundry Fleet each use the corresponding hull, 15 fittings and 15 equipment cues copied verbatim from the same verified archive. Runtime paths mirror their archive directories.

D07 derives each Rail Capacitor fitting and launch cue from the corresponding style’s Warden Missile Rack SVGs, and each Induction Coil fitting and signature from its Standard Shield SVGs. The added parallel rails, charge lance, copper winding and segmented ring distinguish them at the existing socket sizes.

Glacier Stencil uses the matching hull, original fittings and cues from the Texture Variations archive. Additional module silhouettes use the Glacier Stencil palette from the style catalog.

J04 copies the navigation lights and trails verbatim from the PNG paths in each shipped style’s customization catalog entry, in Project_Starfall_Customization_Pack.zip (SHA-256 9f5968e0ba28218a494ef17f17658563ee0d1f83437299bd9b84d8c433402647). Both use the catalog pivot and quarter scale. Trail displacement follows the resolved exhaust shroud. Absent appearance keys represent Stock in active choices and preset snapshots.

## Ceramic Patrol fitted hardware

The Core Hangar and live Vanguard share the same 34-cell hardware atlas:
18 primary bodies (six models × three existing physical-size stages),
eight secondary modules and eight utility modules. It follows the original
Ceramic Patrol studies: ivory plate edges over recessed blue steel and
dark socket shadows, copper windings where appropriate, and a small lit
port instead of a flat badge. It is new vector art drawn for the game,
not an import of a third-party kit.

Core fitting changes the visible part body and the metal treatment of its
underlying mount bed only. Hull palettes, style and ownership admission,
fitting positions, frame size/scales and pivots, cue artwork and timing,
tiers, source transforms, and combat rules are unchanged. The shared
hardware finish is fixed while the existing hull/livery choices remain
distinct. The legacy fitting entry keeps its original style-specific
textures. Primary ranks beyond the three original body sizes still use
the existing rank overlay rather than promising a different payload.
