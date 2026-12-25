# L32 — Source-priced encounter budget expansion and fourth scalar increment

Owner decision 25 December: increase the actual encounter budget so that sector budget and real total enemies rise; another +5% base enemy HP and 10% shorter recurring firing gaps. Approved experimental starting target: +20% additional paid encounter budget, spent on actual enemy entries, not on simply increasing the accounting limit or inflating debits from greater health.

## How our current budget is calculated

The real source is the unit of pricing. `quarter_pricing.gd` prices each enemy/hazard channel using authored integer quarter-points (four quarters per BP). `authored_reference.gd` and `rc2_dynamic_library.gd` map enemy behavior, health, duration, and real firing roles into channel costs; `quarter_pricing.gd` adds overlap via a square-root product weighted by simultaneous exposure, source links (protection/repair etc.) and bounded three-channel clusters. Actual channel and branch prices, not a sector-average estimate, are summed to obtain the real sector ledger. The dynamic source variant pools are required to have equal proved debit across alternatives and mirrors; real linked/return branches are reserved rather than counted as unpriced threats. Gates remain fixed identities and phase order, derived from actual receipt totals. Bosses are separately calibrated. The technical maximum ledger is not an allocation or difficulty metric.

At L31 the six underlying Normal route budgets were 983, 1325, 1771, 2157, 2716, 3039 q (245.75, 331.25, 442.75, 539.25, 679, 759.75 BP); directed budgets were 1061, 1433, 1851, 2251, 2755, 3084 q. Those are source-censused exact recipe/seed costs, not arbitrary 10/20/30 targets. Earlier L28 added 130 actual common-base actors, 461 to 591. L31 maintained the same 591 actor slots.

## Experiment

- Increase **content** after computing a scalar-only revision 12 baseline. For each sector use 20% of the prior real Normal sector debit (roughly +197, +265, +354, +431, +543, +608 q) as a target for *additional* physical pressure, over and above any debit changes from HP or cadence. Redistribute across existing dynamic encounter pools in proportion to their actual prices. Discrete enemies and nonlinear synergy mean a soft target, not an exact quota. Actual additional source debit and actor counts must be reported for each route.
- Candidate layout probes generate real Needle and Rook arrivals, cross-screen lanes and finite station timings. Choose source-price increments closest to the available allocation, prove all real variants and mirror alternatives, same finite source duration, physical visible ingress, and ordinary / regular Bullet Hell / ×2 geometry and prices. Preserve previously paid actors, previously admitted reward/protection/carrier/return identity, source seed/clocks and sector gates. When a packet cannot admit an extra unit, redistribute or leave budget unspent. Never weaken legal warning or reachability constraints. Expert directed/cadence and returning formations receive their existing full route proofs.
- Fourth durability factor 1.05^4 = 1.21550625; eligible recurrence 0.9^4 = 0.6561 from L28. Quantization applies to actual hull definitions. Keep full physical tells, previous named exceptions and additional exceptions where proof rejects the fourth step. No changes to player collision, grace, tier, controls, or drop chance. Actual base HP before additions is 7,773 across the existing 591 actors, vs 7,405 at L31 (+4.97%). No projectile-speed change.
- A finite private revision-12 sector ledger cap of 8,192 quarters accommodates the paid increase without relaxing per-packet legality, price-channel bounds or historic revisions; raising the cap alone is not spending the budget.
- Same 1,296 matched seed/packet/primary/cue geometry pilot benchmark with authored starting ranks. The roster is now intentionally expanded: every previous slot/model must remain, only additional paid budget actors permitted, regular and ×2 share exactly the same roster. Report prior-slot HP increase separately from HP on additional actors, per-mode actual source actors seen, projectile pressure, accepted contacts and per-primary actual defeats. Target ~50% genuine defeat for every primary in ×2 remains unmet before this test. Never label exits as defeats or alter the denominator. Source checks and matched gameplay outcome are separate.
- Keep the revision private until evidence reviewed. No release or merge. Human challenge remains unverified.

## Prior evidence

L31 complete [comparison](https://github.com/mmilja/project-starfall/actions/runs/51659275724): all 1,296 clear, zero defeats. Across L28→L31 base HP +14.84%, ×2 shots +6.14% (5,388→5,719), contacts 2→6, no encounter with >1 accepted hit. Full report and raw data archived in `L31-Completed-*`. This motivates using more actual encounters/threats rather than only scalar price.

## Initial candidate allocation

The all-variant/mirror physical layout probe offered a single actual extra arrival in 105/111 source pools. The discrete subset selection minimizes absolute distance to each sector target with deterministic source keys; it chose 95 extra arrivals (80 Needle, 15 Rook), +2,294 q of +2,398 target (95.7% of requested paid increment, ~19.1% of prior underlying total). Price-only HP changes are excluded from that calculation.

| Route | Prior normal q | Target extra q | Initially selected additional q | Extra actors |
|---|---:|---:|---:|---:|
| Orbital | 983 | 197 | 197 | 6 |
| Dead Colony | 1,325 | 265 | 265 | 7 |
| Crimson | 1,771 | 354 | 354 | 18 |
| Hive | 2,157 | 431 | 430 | 21 |
| Horizon | 2,716 | 543 | 502 | 23 |
| Armada | 3,039 | 608 | 546 | 20 |

The latter two routes admit less than target in the single-extra-actor proof. Their existing threat density is high; don't force unsafe additional arrivals. Candidate evidence is in `L32-Initial-Budget-Selection.json`, with actual incremental cost across all three modes. Initial proposed count 591→686 (+16.1%) is not yet a final runtime result: the directed and Expert route proofs follow. A source price increment can be larger than actor count percentage because simultaneous exposure has a nonlinear price.

At this revision the authentic original Signal/escort health crossed an integer price bucket. Directed role asset checks now reconstruct the exact same authored model with the specifically authorized revision-12 HP before comparing its full source signature (not bypassing identity checks). The historical revision checks remain unchanged. Both candidate alternative pools and actual selected source use the same verified role definition.

## Directed and Expert proof adjustment (provisional)

The first all-pool pass revealed additional constraints from actual demo, volatile and grouped-branch overlap, and denser Expert layouts. Retained the existing admitted actors and removed rejected *new* extras rather than relax any proof. Reallocated early Orbital source where alternatives were legal. After removing the additional Expert-inadmissible layouts, the current 80 extra actors spend 2,023 quarters independently calculated content pressure, +16.87% over the prior underlying sector total (2,398 target), before durability and cadence repricing. Sector additions: Orbital 6 / 219q, Colony 7 / 265q, Crimson 18 / 354q, Hive 11 / 239q, Horizon 23 / 502q, Armada 15 / 444q. The target is deliberately soft: narrowed legal envelopes in Hive and Armada leave more of the extra allowance unspent. Retain the requested original duration rather than increase it just to spend all points. The resulting actual budget including the separate health and rate steps is reported from the exact route manifests. This candidate still needs final directed source proof; see `L32-Directed-Budget-Selection.json` for current selected IDs.

## Exact final qualification

Source commit `beca6cc3a30b2c06bbbef7afc5aa915303ebaa79`, game tree
`da8d2ce2ef89ccedf9640d4b05c7f93d5aa4c17c`. [Full comparison](https://github.com/mmilja/project-starfall/actions/runs/51684996545):
19/19 jobs green. Source proofs 9/9 and focused Windows green. Normal
underlying sector total 11,991→14,302q (+19.27%) including scalar repricing;
actual independently added content 2,023q. Base actors 591→671, directed
Normal 602→682, each dense source 708→788.

All 1,296 actual flights passed, no genuine losses, no unfinished cases.
Each primary cleared 72/72 in ×2. Normal bolts 1,642→1,858, hits 14→20;
regular Bullet Hell bolts 3,422→3,718, hits 6→9; ×2 bolts 5,719→6,246
(+9.22%), hits 6→9. Matched source receipts and prior actor slots verified
independently against all 18 exact artifact shards. Gzip rows, contexts
and summary saved as L32-Completed-* in evidence/base-difficulty.
The benchmark is not yet difficult enough; the next controlled experiment
addresses missing higher-mode special attack pressure before further scalars.
