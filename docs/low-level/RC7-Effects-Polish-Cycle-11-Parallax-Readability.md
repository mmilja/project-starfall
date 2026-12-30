# RC7 Effects Polish Cycle 11 — actual native parallax readability

## Decision and evidence

Keep the original six sector backdrops and two independent decorative depth
speeds. Keep the opaque combat status backing; the actual C09 twelve-case
test rejected the 0.60 backing because three of 24 sampled palette cases
fell below 4.5:1 and an enemy shield showed through the player's shield
pips. Do not redraw sector artwork or change any combat cue, source,
geometry, timing, movement, collision, profile, reward or progression in
this cycle without measured evidence.

The committed R11 backdrop smoke already checks six distinct imported
720×960 original textures (subdued sampled peak ≤0.36), layer parent and
z-order, different depth speeds, motion-off static offsets, Low density and
brightness, and unchanged gameplay/RNG/ledger/profile state. Since C06,
actual native VFX witness styles deliberately set Background Motion false
for reproducible same-frame comparisons. This means those actual PNGs do
not tell us how moving decoration changes local foreground separation.
In the C09 native arrival evidence (corrected run 52813517134,
artifact 18267067561, SHA-256
2c8d89c0ba6a766f623d5373392806e173f62fac680be1f97b0979d6f1e28fd5),
the Final Armada side entry arrow at x24 sits near a subdued fleet shape.
The measured early Standard shaft/backing ratio was 1.502; C10 has already
prepared its separate narrow brightness floor change. Do not duplicate or
prejudge that change.

## Test-only method

The optional actual Windows lifecycle step `rc7-parallax-probe` launches
each of the six genuine Normal campaign routes through the existing
visible Campaign/Hangar actions and certified source bank. It uses the
exact pinned generated profile and actual renderer. Search up to 60
game-seconds for an isolated, nonconcealed authored arrival cue with at
least 0.30s lead. The search is a diagnostic observation window, not a
sector timeout. If no such cue is observed, explicitly report absent
coverage instead of synthesizing cues, spawning enemies or teleporting
the ship. Similarly report only an available actual visible enemy ROI.

Freeze the actual live state and fittings process. Each route uses six
existing renderer configurations: Standard motion-off, motion-on at the
actual elapsed time, motion-on at elapsed+12 decorative seconds, and the
equivalent Low three. The +12 phase is a controlled decorative layer
sample through `compose`, not an advance to the game clock. Brightness
is 100% in every case; compare moving to static **within the same
effects mode**, not Standard to Low. The Low mode is the existing
reduced-density configuration, and this test does not redefine it.

Record the original actual background/detail texture paths, real
decorative clock and depth offsets, particle position and density, full
PNG and RGBA hashes, the count of changed rendered pixels against the
same-mode static reference, and the actual player ship / visible actor
local ROI hashes and sample RGBs. The ship metric is an observed local
75th-percentile inner luminance versus median surrounding ring ratio,
not a segmented foreground mask or a human recognition threshold. Where
an actual cue is present, preserve the inherited actual shaft and adjacent
backing sample method (four locations), recording the raw RGBs and
conservative contrast. Low's other presentation changes are not claimed
to be backdrop-only.

Restore the Standard motion-off frame after each trial and require exact
full-pixel hash and unchanged raw live state, including actors, ship,
live projectiles and source metadata, physical pickups, receipts,
certified root, arrival cues and visual events. Finally restore the
original settings and backdrop clock/density. Do not persist settings.
The six source identities, exact candidate commit/tree/packed game tree,
PCK hash, engine, dependency blobs and fixture checksum are recorded.
PNG and raw/verified JSON are uploaded alongside the existing lifecycle
artifact. Native script errors, leaks, absent images, wrong hashes or
state/profile mutation are failures; actual missing foreground coverage
is recorded separately and must not be interpreted as a pass for that
foreground.

Implementation: `tools/rc7_parallax_readability_probe.gd` (blob
`8aa6e4603e1b5b7970929532b9c00b6a3f1ff54a`) and additive existing
native lifecycle workflow step (combined blob
`f25080f353914ba8d2bc87581d6d6cbaf99ee220`, predecessor pin will be
updated by integration). No game source or original artwork modified.

## Qualification limits

Native outcome pending. The diagnostic is observational and is not
proof of human recognition, hardware performance, visual accessibility,
or a need for a production change. Inspect actual raster evidence
and determine if an observed contrast deterioration corresponds to a real
foreground overlap before proposing any scoped presentation correction.
The existing C10 arrival-floor, pickup identity, prior dense effects,
broad HUD, source and semantic parity checks remain independent and
unchanged.
