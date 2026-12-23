# RC6 final qualification

The original numerical plan and the owner-approved utility and progression extension are implemented and qualified. This is a source qualification, not a public release or a newly delivered Windows archive.

## Scope and outcomes

- Original N01–N15: [numerical qualification](RC6-N15-Qualification.md). Seven measurement/correctness/balance cards executed, six conditional changes closed with [documented evidence](RC6-N08-N13-Balance-Decisions.md), and the shared recovery roadmap and actual path comparison implemented. All 15 cards resolved.
- U01: [utility extension design](RC6-Utility-Extension.md), merged in #419.
- U02–U05: implemented together in [#420](https://github.com/mmilja/project-starfall/pull/420) because they share the fitting, Hangar, recovery and results contracts. Six selectable utility bodies; Flux and Supply remain real earned Rig A/B timing components, not separately selectable gear. Existing sources and ownership preserved, immutable launch entitlement and physical pickup behavior verified. Old owned equipped/preset fits map to the respective current Rig path without rewriting career data. Retired alternatives (fast weapon pickups and slow ammo pickups) are no longer live selectable specializations. No new grants, drop odds, charge capacity, shield capacity or damage inflation.
- Direct A/B/Stock path controls show actual effect and rank-five preview, selected/unavailable state and compatibility, including accurate Stock Engine movement. All four Hangars use shared comparisons and in-place fitting source selection; the last valid fit is remembered in-process for the same profile, subordinate to the carried campaign fit. Explicit equipped/preset files are unchanged. No promise of cross-restart persistence.
- Results show run resources separately from real permanent recovered gear, pending save and remaining sector recovery; Lab does not award campaign gear. All eight secondary A/B pairs retain mechanically distinct behavior; no unsupported blanket rebalance.
- U06: final exact-head focused and native full Windows qualification complete.

## Exact proof

Qualified PR head `aa87c8147023ffcfa0986bc45741424e448789d6`; merged gameplay commit `12477f7e98e1097d4ccc40999e93723b746cccef`. Both Git trees independently resolve to `c1456f98aba6cdff51f5b27ca83f789aca4c3767`.

- [Focused Windows run 51181672308](https://github.com/mmilja/project-starfall/actions/runs/51181672308): success.
- [Full Windows run 51181672254](https://github.com/mmilja/project-starfall/actions/runs/51181672254): all 21 jobs success, including full four-mode contiguous campaigns, actual route and boss Lab checks, extracted native Core entry, migrations, profile authority, recovery, rendering and source checks.
- Three unexpired exact-head artifacts: Starfall native proof ID 17598084776, F01 conductor ID 17597834527, E01 ambush ID 17600071909.
- Local Godot 4.7.2 Q15: four Hangar presentations, six active selection rows, 22 roadmap rows (including two Rig upgrade components), current Normal A/B launch cases with and without recovered component, actual physical pickup construction, unchanged cap/retry, visible path switching, migration/defaults, 175% High Contrast and result states; zero failures. E09, E14, E15, E17r, R08, X14, S09c11 also passed. E17r historical matrix 2112 admitted/1344 rejected. R32 six actual Normal and six Expert stages, Bullet witness, six physical offers, zero failures; R36 12 full Bullet-family stages, two replays, zero failures; R37 two menu starts and two replays, zero failures. Final rank-five label was rechecked with Q15 and the complete native checkpoint.
- Earlier superseded heads were not merged. No gate or existing coverage weakened.

## Boundaries

Numerical evidence demonstrates meaningful weapon and target-choice distinctions without claiming human enjoyment. RC5 remains the prior downloadable comparison. Actual human readability, comfort, difficulty, audio balance, physical PC performance and asset rights remain unverified. No release/tag or new archive was published as part of this qualification. Future playtest feedback can inform the next approved work without undoing source qualification.

## Final addendum — U07/U08: persistent fitting and equipment discovery

The owner-approved final additions are merged in [#422](https://github.com/mmilja/project-starfall/pull/422). This supersedes the earlier in-process-only fitting limitation above. See [the detailed design and implementation](RC6-Persistent-Fittings-and-Discovery.md).

- Last valid owned compatible fitting and both A/B paths now survive a cold restart in a separate bounded versioned JSON sidecar for the exact canonical current campaign. Carried campaign fitting remains first priority; explicit equipped/preset and career data are not rewritten. Validated atomic replacement and corruption/unowned fallback preserve existing authority; Lab, legacy and noncanonical stores do not use the sidecar.
- The shared recovery roadmap now shows owned/22, filters for All/Recoverable/Owned/Locked, and compact real carrier/boss-component sources for reachable or already-owned items. Locked sources remain hidden; no new menu, item grants, drop odds or balance changes.
- Qualified head `3880cd49d35412a271ec1279b2be706dadc21e68`; merged gameplay commit `06f364677adc483c0fc18467452c160d5081714b`. Independently verified identical Git trees: `a4a4f8d802e49f61e97cf6e9609230935b0b93a2`.
- [Focused Windows run 51198767626](https://github.com/mmilja/project-starfall/actions/runs/51198767626): success. [Full Windows run 51198776255](https://github.com/mmilja/project-starfall/actions/runs/51198776255): all 21 jobs success. Three unexpired exact-head artifacts: native proof 17605969043, F01 conductor 17607745382, E01 ambush 17606453899. The earlier unlabeled skipped run is not used as proof.
- Local Q15 exercised all four Hangars, all filters and 22 sources, corrupt and unowned rejection, Lab isolation, 175% High Contrast and exact fitting recall. Two separate Godot processes restored nonstarter Plasma Spreader/Rail Capacitor/Engine Accelerator with paths B/A and no career mutation. R32 six Normal, six Expert stages and Bullet witness (minimum durations 138.650/158.867/213.167s, eight physical offers), R36 twelve Bullet-family stages (minimum 138.067s) plus two replays, R37 two menu starts plus two replays, E17r, R08 and S09c11 passed with no failures. No gate was weakened.

The existing source-only qualification boundaries still apply. Human playtest and rights clearance remain outstanding; no new download or public release/tag was published.
