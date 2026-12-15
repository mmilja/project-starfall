# R10 — Core enemy role silhouettes and arrival cues

Keep the existing authored enemy art, but provide meaningful role-specific hull fittings instead of treating reused sprites as identical opponents. Needle's swept nose, Rook's twin barrels, Relay's ring, Wraith's swept wings, Bastion's heavy plates and the distinct support hardware use original vector insets. All 15 behavior roles plus coordinator, escort and Lens distinctions have separate geometric silhouettes; a sprite-less actor receives the same role artwork at its actual collision radius. Existing plate, jammer, protection, carrier and warning cues remain authoritative. High contrast uses shape rather than hue. Existing sprites and provenance are untouched.

The next scheduled actor, up to 0.65 seconds before its actual authored time, gets a small directional chevron at the real route origin (clamped to the visible edge only for the marker). The arrival ring is bounded to 0.5 seconds around the actual live enemy; full visible hull and physics begin at the same original time. Reduced flash holds the marker's shape steady. Hidden ambushes do not receive early entry chevrons or rings, and no suppressed attack prediction is restored. Actual Hive leader/escort pairs briefly show assembly links only while both actors are visible and still present. No ghost target, extra attack, additional delay, altered collision radius or budget.

Initial zero-time actors cannot honestly receive advance notice before a run starts. Their first-frame body and arrival ring remain visible; R17–R23 will author real offscreen-to-screen assembly paths with pricing and legal warning lead rather than visually interpolating a target away from its collision geometry.

One actual private Lab run for each of the 13 Normal/Expert/Bullet routes checks real route origin cues against spawned actor data, hidden ambush exclusion, actor radius, distinct fitting shape/footprint, settled gate validity and no progression. The 960-tick samples are not complete sector qualification. Actual graphical readability and motion comfort require human testing. The full historical regression suite remains mandatory.

```
godot --headless --path game --fixed-fps 60 --script tools/r10_enemy_presentation_smoke.gd res://rc/private_core_entry.tscn
```
