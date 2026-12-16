# RC3 S04 — finite seeded evasive route family

S04 implements an explicit authored family for the existing finite light
Needle source in the dynamic pincer packet. It is not a new active campaign
recipe or a blanket randomizer for arbitrary enemy routes. S08 prices
the complete admitted source/branch reserve and S09–S18 integrate the
campaign recipes. Existing unselected source, actor and save rules are
unchanged.

## Authored source and entry decision

The source uses the real five-point Needle route from the pincer packet:
entry (540,-45), approach (540,230), wind-up (550,250), crossing (620,880),
exit (760,1010), or its exact horizontal mirror in Classic. The real
source defines duration, dive clock, damage and actor size. Three
alternatives retain identical ingress/exit, total time, actual attack
clock, hull, and source identity:

|Alternative|Approach point|Wind-up point|Decision|
|---|---|---|---|
|Oscillate|(480,230)|(565,250)|Early lateral movement then reversal toward the authored crossing.|
|Reverse late|(600,230)|(555,250)|Opposite lateral movement, then later reversal.|
|Retreat/re-enter|(540,280)|(570,250)|Brief upward retreat then re-enter the authored dive.|

There is no continuous reactive movement. Every waypoint and turn beat
is fixed at source admission, based on the actual source travel
duration. The deterministic choice hashes the validated attempt root and
director plus sector, wave, actor and its authored entry tick, in a
separate evasive-entry namespace. Same root reproduces the selected
variant; fresh roots across the same finite family may choose another.
It reads no ship rank, shield, health, score or loot result.

## Legality and presentation

Before selection, materialize **all three** routes in separate copies of
the actual source encounter and validate the real catalog and complete
packet geometry using the existing legality and quarter-price routines.
Reject a route outside the exact source family, a shared route ID,
required/reward-bearing/hidden/linked actor, an invalid seed, a point
outside the conservative field envelope, excessive peak segment
velocity, a changed packet duration, illegal corridor, or changed source
debit (reserve changes belong to S08). The three branch routes and both
mirrors retain the existing finite time; their peak segment velocities
do not exceed the actual base path's peak. A later admission must
recompile and verify the full selected source signature, branch proofs,
and seed, not trust mutable Godot Resource data or a stale digest.

The selected source uses the same inherited physical position_at path
for movement, collision and tell. During the final up-to-0.25 seconds of
a real upcoming junction, a small steady hull-local engine streak points
along the next actual segment; no complete path/debug arrow is added.
It uses existing high-contrast and outline options, remains steady in
reduced-flash settings, and is suppressed for invisible/withdrawing
actors or mismatched physical position. The existing Needle warning and
swept collision remain authoritative. If the authored dive extends
until the real finite source exit, let actual route exit cancel only the
remaining plan bookkeeping rather than truncating the contact window.
No actor or effect is prolonged.

## Actual verification

Godot 4.7.2 S04 focused actual source/Director and Sortie fixture:
three branches × both mirrors each validate the entire original pincer
packet at its existing 30-quarter debit, distinct real trajectories,
one real swept source contact and finite exit per selected actor, and
three actual visible local turn beats per path. Six variants, six
contacts, eighteen turn beats. An independent seed per option
reproduces the same exact signature and does not change the original
source or loot seed; modified/stale candidate and unsupported source,
actor and seed are rejected.

Two isolated actual Sortie rare-rank diagnostic fixtures (rank 20 and
30, not campaign access or unlock evidence) use the chosen real path
and existing Core collision: each accepted named dive contact removes
one rank without banking. Existing T09 separately covers genuine
current mode rank access. S03 six role parity and focused actual
current Lab comparison remain green; the additional compatible finite
Needle slot may increase the measured positive planned commit count
without changing the original scene geometry, duration or source
receipt. Existing native S03 assertion already requires positive actual
commits, not a prescribed count.

Run from repository root with the pinned editor and isolated data:
```
godot --headless --path game --fixed-fps 60 --script tools/s04_evasive_route_smoke.gd res://rc/private_core_entry.tscn
```
Native S04 smoke is additive on the existing runner. No human fun or
difficulty claim, new campaign activation, or public release is made.
