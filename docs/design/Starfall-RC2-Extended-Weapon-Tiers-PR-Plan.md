# RC2 extended tiers implementation plan

Authoritative design: [Starfall-RC2-Extended-Weapon-Tiers.md](Starfall-RC2-Extended-Weapon-Tiers.md). This extends final RC2 after the existing gameplay and retirement sequence. Design-only first; no public release or tag. One scoped PR at a time with the exact current gate. The former 10/15 rule is now the expected target, not the final ceiling; record compatibility and original base-rung tests remain.

| Card | Implementation | Acceptance |
|---|---|---|
| T01 | Publish design and dependency plan | Explicit per-primary 16–30 rows and shared existing 11–15 ladder, actual mode caps and unchanged design targets |
| T02 | Rank/profile/drop foundation | Decouple cap and expected rank, deterministic overflow-safe 1–30 probability, independent existing keyed loot RNG and explicit finite source reachability audit |
| T03 | Pulse 16–30 | Actual immutable emitted event, lead/tail behavior, timing and contact; no extra unpriced projectile |
| T04 | Spreader 16–30 | Physical fork children, distinct fan reach/angle, bounded occupancy and actual hits |
| T05 | Warden 16–30 | Actual three-shot ordering, compact and committed timing, live part contact |
| T06 | Flare 16–30 | One parent/one split, actual child hits and re-entry; no recursive split |
| T07 | Crossline 16–30 | Alternating actual projectile, immutable volley and truthful side/interval preview |
| T08 | Threadbeam 16–30 | Nearest real target/ray, finite reacquisition and focus windows, no damage in grace, rank loss clears lock |
| T09 | Actual four-mode caps and presentation | Normal/Bullet=20, Expert/Expert Bullet=30, same tier behavior across modes, actual physical drop above expected, correct HUD/fit and cold save/Retry |
| T10 | Integrated qualification and final private candidate | Full four-mode actual campaign evidence and seeded rarity/reachability, expected-rank balance and 120-second active minimum, both inputs and cap boundaries, loss/fatal/Retry/Retry Save, genuine unlock and no-bank Lab, Windows source and extracted package proof |

All runtime or test cards preserve existing active coverage; if a former cap10/15 assertion conflicts, explicitly replace that assertion with actual boundary/witness at 20/30 while retaining exact lower-rank behavior. Do not merge a partially widened live cap before all rank dispatch rows are supported. Add new tables behind validated diagnostic scope until atomic integration. Human playtest and release gates are separate.

## Rare-path physical acceptance

The T10 isolated diagnostic deliberately starts one below the supported ceiling, then searches a deterministic attempt root whose actual first Scout recovery token has a sample below one basis point. The pilot fires the actual mounted weapon at the live actor, checks its lethal position against the falling item's birth position, steers to collect it, and checks rank 20/30 with no pending offer, forced pity, bank or ordinary save mutation. This proves the final rung is physically attainable through the real drop/collection path; it does not estimate the percentage of ordinary campaign runs reaching it. Native results: Normal and Normal Bullet Hell used root `000000000000000000000000000018b7` (four basis points); Expert and Expert Bullet Hell used `00000000000000000000000000003703` (one basis point). All four passed. The separate complete four-mode campaign test and Windows exact-head/extracted-package gates remain required independently.
