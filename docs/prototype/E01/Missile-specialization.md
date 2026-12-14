# E01 — internal Missile Burst specialization

[Playability PR plan](../../design/Starfall-Playability-PR-Plan.md) E01 / [equipment ladder](../../design/Starfall-Equipment-Expansion-Design.md) / X05b. Staged Core fixture only. No public branching, gear/shop/record migration, new scoring policy, rank-dependent health, or automatic refill. C05/C06 remain prerequisites and C01–C11 remain separate patches.

## Shared secondary rank ledger

Rank starts at 1 on each attempt and progresses at most four times. Choice Stock/A/B is latched at launch. Comparison uses the real C05 fixed authored Orbital attempt and retains its two separate seed streams; branch and immutable attempt identity are included in the internal replay envelope but never feed back into enemy selection or recovery rolls. Ordinary Retry creates fresh attempt seeds and rank 1, same chosen path unless the internal comparison operator selects a different path for the next run. Internal exact replay validates seed/fit and path before starting from rank 1. No rank or charges persist with an old seed.

| Fact | Source in existing Orbital route | Role |
|---|---|---|
| First guaranteed rank | Actual Rook Lanes clear | Sequence completion, no need to use a charge |
| Optional priority | Actual `cross_right` defeat in Staggered Dives | Resolve designated dive early with viable ordinary aim; does not require the tested secondary |
| Second guaranteed rank | Actual Center Flanks clear | Sequence completion |
| Optional priority | Actual `shield_rook` defeat in Offset Passes | Resolve designated flank threat before Warden; optional, no wait for a missed target |

Only matching authored clear or priority facts count, once per attempt; wrong wave, source and duplicates do not. Valid facts queue, then apply at step settlement if alive. No changes to the existing clear or ordinary pickup/score rules. A nonfatal Core hit loses only primary power: it does not lower secondary rank or restore a charge. An initial claim is not a permanent floor; the current internal rule retains earned ranks during that same attempt. There is no slot health buffer. Later utilities must use a separate ledger if approved.

## Stock and two candidate paths

| Rank | Stock (all milestones) | A: Precision | B: Coverage |
|---|---|---|---|
| 1 | ±6° and center, all 680 px/s | Stock | Stock |
| 2 | Stock | Center 720, outer 680 | Same |
| 3 | Stock | ±4°, same speeds | ±9°, same speeds |
| 4 | Stock | ±4°, center 760, outer 700 | ±12°, all 720 |
| 5 | Stock | ±3°, center 800, outer 700 | ±14° / center, all 720 |

All paths keep three missiles per real fresh press, one charge, capacity two, payload three, and ordinary collision/mark eligibility. Each candidate missile takes an immutable volley snapshot of game seed identity, path/rank, launch direction, speed, payload and cost. Physical shots preserve travel through later rank gains; secondary contacts never spend the primary-only Signal Dart mark. B5 uses the documented symmetric fallback because fixed forward aim has no truthful prelaunch bias selector. No mid-flight adjustment or new control. Legacy stock keeps its original projectile path outside the fixture, and Stock remains selectable for internal comparison.

Focused Godot checks use actual authored wave clears and enemy defeat events, actual charge spending and movement, exact C05 reproduction/fresh Retry, blocked held input on pause/Retry, ordinary hull tier loss, single-charge three-shot fan and actual compact center vs far-separated flanks. A produces 9 center damage and no flank damage in the test; B produces 3 center and 3 on each flank; stock produces 3 on center only. This is measured shaped coverage on matches, not a balance, human or release claim.
