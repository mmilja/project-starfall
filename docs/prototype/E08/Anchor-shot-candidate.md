# E08: internal Anchor Shot specialization

This fixture uses the existing E01 opportunity ledger and guarded input, the
real ordinary two-charge budget, the current stationary Anchor Line, and the
same underlying swept capsule and drawing segment. Only the internal fixture
uses the profiles. It does not expose a path, rank, new control, or ownership
in the campaign. Ordinary rank events change future shots only.

Stock and rank one retain the exact 510 px placement, 76 px half-width, 0.30 s
arm and 2.10 s active time. Rank two shares a 0.27 s arm. Ranks three through
five carry the authored A/B rows: A5 is a 340 px, half-width 54 near line
armed in 0.16 s for 1.60 s; B5 is a 620 px, half-width 100 far line armed in
0.45 s for 2.50 s. The paid launch captures immutable route origin/direction,
precise clipped endpoints, timing, rank/path, seed and damage. When a ranked
line has meaningful edge overlap, both its drawing and collision endpoints
are that single clipped segment. Entirely outside or less than half visible
is refused before spending, not refunded. Stock retains its original geometry.

An accepted paid launch neither collides during arming nor hurts an actor
already overlapping when it arms. A later real eligible entry consumes the
line for four damage, without a second enemy hit, homing, mine/guard bypass,
bonus points, or refill. The first accepted exposed boss entry consumes it
too. Paying for a line that expires gives no refund. Retry clears transient
anchors and refreshes the normal attempt/charges only.

Scripted evidence: a near crossing shortly after placement was hit by A5
and not B5; a later deep crossing was hit by B5 and not A5. The smoke also
covers both stock-equivalent paths, all ranks, actual arming overlap and
re-entry, armor, mines, first exposed moving boss, field edges, pause/held
input, expiry, no-profile writes. This is not a playtest or role-balance
approval.
