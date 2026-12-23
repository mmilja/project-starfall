# V16 — Equipment relevance and entry ownership

Audit actual six-sector strategic source carriers, supplemental recovery binding and terminal salvage. All 19 recovery IDs + three starters (6 primaries, 8 secondaries, 6 equipped utilities and 2 Rig parts) are accounted for. Recoverable at completion counts 7/4/2/3/2/1. First-entry example fittings only use prior sector sources, at most one of three Orbital salvage choices, and preserve the starter fallback. Signal Dart only appears on a Final Armada replay after its own recovery; it is not required for initial clear. These are isolated test profiles comprising feasible prior acquisitions, not claims a particular player owns them or bypass career authority.

| Sector | Candidate A | Candidate B | Practical role |
|---|---|---|---|
| Orbital | Pulse/Burst A/Rig A | Pulse/Burst B/Rig B | A/B behavior, no recoverable primary at initial entry |
| Colony | Spreader/Burst/Engine | Pulse/Warden Rack/Focus | wide coverage vs narrow tracking |
| Crimson | Crossline/Sweep/Focus | Warden/Rail/Induction | alternating lane coverage vs precise commitment |
| Hive | Threadbeam/Anchor/Engine | Flare/Sweep/Focus | continuous contact vs offset fork |
| Horizon | Pulse/Interceptor/Shield Core | Spreader/Relay/Rig B | clear danger or cover/recovery |
| Armada | Threadbeam/Rail/Rig A | Crossline/Interceptor/Vector | priority precision vs lateral lane pressure |

Actual baseline 76 private mode/sector/gear runs (72 first-entry + four replay) at same root/rank and generic target-focused policy with real secondary input. 62 clears, 14 stalls; all four modes have starter and at least one distinct viable alternative in every sector, including the 3 Orbital starter A/B arrangements. All 24 starter cases clear, all four replay Dart cases clear. The generic pilot fires down the center of the split Flare and angled Crossline streams and stalls in 12 cases; another 2 Expert-family Spreader cases reach a boss but stall. This is a material usability/balance finding, not proof that the equipment is impossible to use. Examples: normal Hive Flare generic 0 kills; an off-center policy clears and spends the actual secondary, although boss time is long.

V16 implementation emphasizes a practical visual cue in the existing Hangar schematic: an actual Ceramic Patrol miniature target sits on a canonical off-axis Crossline lane or Flare child path instead of misleading the player to aim down the empty center. Existing Pulse preview is unchanged. Concise tooltips now describe alignment. This does not adjust actual weapon damage, cadence, tier values or utility behavior. Preview remains canonical, not a promise after optional utility steer/width modifiers. Existing Q15 all four Hangar presentations green, 15 direct preview checks across ranks 3/8/15/20/30; 19 exact fitting admissions and all source identities green, no profile write.

All 14 previously stalled cases cleared with the final model-aware off-axis aiming policy (same route, fitting, rank and seed). The policy uses the physical muzzle, the current Crossline heading/offset preview, a fork branch, and a representative Spreader lane; it preserves recovery, shield, rail and curve avoidance, true input and paid secondary stock. It never injects hits or changes enemy source. Fourteen retests range 219.900–393.133 s; 6 total accepted contacts. Lead/angle awareness establishes a feasible clear, not equal pacing: late boss times can exceed 130s and some runs exceed double the starter duration. These remain balance warnings rather than reasons to flatten weapon identities. Further weapon tuning is explicitly conditional on V24/V25 and player evidence; do not flatten differences or reinterpret a timeout as difficulty.

### Model-aware retests (diagnostic)

| Mode | Sector | Previously stalled fit | Clear time | Boss time | Contacts |
|---|---|---|---:|---:|---:|
| Normal | crimson_nebula | crossline_cannon | 275.667s | 65.900s | 0 |
| Normal | the_hive | flare_cannon | 219.900s | 44.017s | 0 |
| Normal | final_armada | crossline_cannon | 314.750s | 93.467s | 0 |
| Expert | crimson_nebula | crossline_cannon | 278.850s | 64.550s | 0 |
| Expert | the_hive | flare_cannon | 221.067s | 37.333s | 1 |
| Expert | event_horizon | plasma_spreader | 338.800s | 139.183s | 0 |
| Expert | final_armada | crossline_cannon | 350.883s | 122.517s | 1 |
| Bullet Hell | crimson_nebula | crossline_cannon | 268.100s | 60.967s | 1 |
| Bullet Hell | the_hive | flare_cannon | 308.433s | 130.700s | 0 |
| Bullet Hell | final_armada | crossline_cannon | 288.750s | 60.017s | 1 |
| Expert Bullet Hell | crimson_nebula | crossline_cannon | 302.733s | 80.183s | 0 |
| Expert Bullet Hell | the_hive | flare_cannon | 242.933s | 37.333s | 1 |
| Expert Bullet Hell | event_horizon | plasma_spreader | 362.217s | 139.183s | 0 |
| Expert Bullet Hell | final_armada | crossline_cannon | 393.133s | 144.817s | 1 |
