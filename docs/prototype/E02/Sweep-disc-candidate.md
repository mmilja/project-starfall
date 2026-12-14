# E02 Sweep Disc candidate table and integration notes

This internal comparison does not change public or Legacy gear. It defines the
authored stock / A Fast Near Pass / B Deep Flank Sweep geometry, bounded
speed and immutable launch snapshot. Rank 1 matches the actual 34-point
stock path exactly; A/B share rank 2 speed 780 with identical geometry.
Unchanged values carry forward from the previous rung. Stock remains stock.

At the fixed Classic x=360 test origin, uninterrupted A5 takes approximately
1.096 s at 420 px forward reach; B5 takes approximately 1.706 s at 570 px
forward reach. A returns sooner and favors a close threat; B reaches deeper
and bulges farther left, at the cost of the later return. These are geometric
measurements, not demonstrated combat advantage.

The E02 fixture inherits E01’s actual attempt, held-input, event ledger and
settlement. It captures rank/path after successful ordinary charge spend,
generates each SweepDisc route once, and uses the captured speed in
_advance_discs. Existing _disc_contact remains the authoritative
swept actor/boss order: at most one hit per exposed enemy serial per disc,
stop on first exposed boss part. Stock damage is MISSILE_DAMAGE (3), not
a new rank effect; design prose describing one damage should read one
contact per serial if preserving the current implementation. Keep the existing
one-charge capacity and no replacement pickups or ledger mutations here.

Focused scripted evidence: the same near moving target was hit at steps
15 Stock, 13 A5, and 15 B5; the two deep formation targets were reached by
B5, neither by A5 or Stock. One real charge, empty/held rejection and an
actual ammo pickup were checked. A disc in flight retained its captured
rank and speed when an actual opportunity granted a rank. The live replay
also tested swept repeat contacts on both legs, no out-of-field ranked hit,
and first exposed boss part stopping the disc before a farther enemy.
These two scripted cases do not establish that either branch should ship.
