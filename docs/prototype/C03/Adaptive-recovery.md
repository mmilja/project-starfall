# C03 — adaptive recovery policy (internal)

C03 / CR03a only. RecoveryProfile validates a versioned candidate cap, increasing planned budget anchors and distinct authored opportunity IDs with source/branch IDs. Budget positions are integer quarter points; target ranks interpolate in hundredths and round half up. The profile copies only the authored fields it uses; C04 supplies actual event proof, placement, expiry, boundary/fallback arbitration and pickup collection. C03 adds no launch integration, ship state, encounter changes, saves, pickups or public defaults.

AdaptiveRecovery is scoped to one attempt. A valid resolved opportunity is evaluated at most once (including suppressed opportunities). Eligibility, the one-pending limit and survival are supplied by the future caller. The integer threshold is nearest 1/10000 using a versioned fractional power lookup for the proposed 0.25 × 1.5^(E−R), clamped to 1%–85% below cap. Pity raises the next eligible offer to 100% after two failed eligible rolls at deficit at least two; an offer resets pity before collection, and a resolved state no longer below that deficit clears it. An ineligible or suppressed event does not add a failure. Independent SHA-256 keyed loot randomness uses signed attempt seed, loot domain, model version and length-prefixed UTF-8 token, with the first 32 bits compared against the scaled threshold. No mutable RNG stream is consumed. Public fresh-attempt seed allocation belongs to C05.

## Verification

Run the focused smoke from repo root after importing the game:

    godot --headless --path game --editor --import
    godot --headless --path game --fixed-fps 60 --script "$PWD/tools/c03_adaptive_recovery_smoke.gd"

Local Godot 4.7.2 passed. The smoke checks authored trajectory interpolation and rejection, immutable copied opportunities, cap, duplicate and suppression, two misses plus pity at Tier 1, return above deficit, sample independence with a golden seed/key vector, both directions of monotonicity and deterministic distribution across 4,096 keys per row. E6 at T1/4/6/8/10/14 theoretical percentages 85/56.25/25/11.11/4.94/1 (cap15 for comparison); realized 85.11/55.54/24.76/10.79/4.59/1.12. At normal cap10 there is no upgrade.

Paper propagation over the 16 authored target examples, not gameplay: perfect collection/no hits ends T8 42.2%, T10 3.8%; two spaced hits T8 33.3%, T10 0.6%; first three opportunities hit, perfect collection fatal 27.3%, and hypothetical 75% collection fatal 41.6%. This does not validate real pickup reachability, actual balance, human difficulty or release readiness.
