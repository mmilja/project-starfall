# RC7 — persistent enemies and cyclical flight paths

Status: implemented and merged in [PR #480](https://github.com/mmilja/project-starfall/pull/480); the isolated playtest build requires separate qualification. The original L42 control remains immutable. See [V9 matched evidence](evidence/cyclic-flight/V9-Completed-entry-summary.md) and [current decisions](CURRENT.md).
Control: exact L42 benchmark commit `fba5e4b068004223aaf7d194d9af68e3f8e0d525`.
Owner decision, 26 December: independent ships stay and fight; ships whose
attack is their path execute the whole flight, return to the top, then repeat
if still alive. Only formation ships may retreat. Develop this in parallel
with L42, never change the control or mix its measurements with this revision.

## Why

The arrival audit in #479 counted real instances, rather than authored slots.
Dead Colony L41 had 117 arrivals but 58 player kills and 58 ordinary route
exits. Generic finite paths despawn ships even when they are not attached to
a formation. This eliminates threats, makes added enemies much less effective,
and can make a wave clear without handling them. This is a lifecycle redesign,
not another scalar adjustment. Preserve all L42 HP, firing scales, arrivals,
sector tier floors, and mode multipliers.

## Contract

* A live independent actor retains its unique serial, current health,
  authored reward identity, collision radius, and damage history.
* Complete its original route and path-driven attack. Repeat movement with a
  physically continuous return to the original entry, using a perimeter leg
  above the field and the authored entry side. A route already closed, or a
  stationary turret, needs a recovery pause only. One complete cycle must
  remain attackable; no indefinite off-screen wait or instant teleport.
* Attacks are source-owned. During the return transit no offensive commit
  may leak from stale clocks; committed hazards remain until their normal end.
  On re-entry renew the eligible local attack schedule, movement warning,
  dive contact eligibility, and per-cycle finite attack indices. Do not reset
  health or duplicate actor/reward records. Keep shields and repair windows
  readable, with exposure windows even at Expert. Demonstration entitlement, reward and reinforcement arrival claims remain
  one-shot. The same fitted demonstration ship may repeat its actual weapon
  signature without adding actors, panels or additional entitlement.
* Formation membership means an actual authored coordinator/escort,
  convoy/release, or reinforcement formation relationship. It is not a
  model name, a count slot or an incidental nearby ship. Deliberate formation
  withdrawal, including existing commander-loss reserve behavior, is allowed.
  Mandatory/reward-bearing hulls cannot retire. The exact expendable hostile
  rail demonstration panel is a separate physical mechanism, not an ordinary
  enemy departure. Migrate reserve rules that relied on ordinary exits.
* No independent ship vanishes on a wave transition. Wave clear requires
  actual kills of all remaining independent actors, legitimate formation
  dispositions, and settled hazards; no forcing clear to meet an old timer.
* Keep all six sectors, 24 models, four modes, actual source ownership,
  fixed weapon progression, and original-generated asset rule. No new
  health/cadence/count increment and no stable release change.

## Implementation and verification sequence

1. **Lifecycle math and membership (this commit).** Pure return-path helper,
   fixed-tick recovery clock and source-based classification; contract smoke
   tests standalone, formation, required, reward-bearing, rail panel,
   top-to-bottom dive, closed/side-to-side/stationary/interior route. This is
   not yet wired to gameplay.
2. **Live lifecycle.** Separate immutable arrival time from repeating route
   clock in WaveDirector, including ambush/evasive/commanded path offsets.
   Recurring actor attack reset must be explicit, not re-instantiation.
   Ensure movement, rendering, swept collision, fire and special ability
   clocks agree. Gate attack emission during return; verify with actual
   live actor serials, damage preservation, kill reward once and no
   independent exit. Handle held station routes and required moving routes.
3. **Role-specific rearming.** Repeat direct, dive, sweeping and visible
   special attacks with fresh read cues; reset only per-cycle state. Rebind
   class/support plans to a cycle clock without discarding history.
   Rework one-shot curve/rail/tether ownership into repeated eligible actions
   where justified, and retain finite paid convoy/deployment and demo records.
   Confirm real victim and source links, clean defense/recovery states.
4. **Formation and recovery integration.** Preserve authored group
   withdrawals and legal reserve/return branches. Remove independent path
   retirement as a reserve trigger. Verify no duplicate child serial, reward,
   score, bank, or spawn. Show all existing actor fates in arrival audit.
5. **Pressure proof.** Existing pricing and finite source envelopes were not
   designed for repeated occupancy. Keep exact first circuit proof, qualify
   return geometry, repeated tell/commit tails, persistent overlap and
   reachable evasion corridors. Do not treat unbounded lifetime as unlimited
   new arrivals; do not silently cap the actor lifetime. Resolve pressure
   defects by coherent encounter/role contracts, not individual-sector
   scalar holds. Source proof across every current sector and four modes.
6. **Matched gameplay and qualification.** New standalone nonbanking profile
   initially. Re-run the L42 300 ms entry matrix with identical seeds,
   starting ranks, primary and player policy, plus all six sectors × four
   modes and all terminal/boss/formation/recovery proofs. Report actual
   arrivals vs kills vs legitimate withdrawal vs independent exits (target 0),
   loop count, emitted shots, accepted hits, genuine losses and unfinished
   runs, duration by sector and total campaign, simultaneous threats and
   hazard overlap. Preserve five-PR full verification cadence, no custom
   full-suite timeout. Compare source tree hashes and retain evidence;
   human playtesting is still required for perceived fairness/readability.

Do not promote this independent branch until the complete behavior and
verification are available. The frozen L42 run is a before-state even when
both tracks run concurrently.

### First runtime witness (development fixture only)

The draft now has an explicit, default-off director fixture switch. On a
finite independent path, the same actor moves along the return leg and
re-arms the basic direct or path attack. Godot 4.7.2 exact local tests:

* Frozen, disabled Rook: 1 arrival, 1 exit, 0 cycles, 2 shots, 0 kills.
* Enabled Rook: 1 arrival, 0 exits, 2 repeated cycles, 5 real emitted
  volleys (all three circuits), 1 kill, 1 physical reward.
* Enabled Needle: 1 arrival, 0 exits, 2 repeated cycles, repeatable real
  swept dive contact on both completed circuits, 1 kill, 1 physical reward.
* Both retain reduced HP across cycles, with the same actor object and serial;
  no offence during return transit. Contract and live smokes: zero failures.

No actual campaign or Lab selector enables this revision yet. Remaining
integration includes explicit repeat binding in the class/support registries
(their current serial admission is intentionally one-time), cycle-aware
support scheduling, source-owned rail/curve/tether continuation, finite
intent/armor windows, command/ambush route clock and reserve certificate
updates, then source and full live qualification. Do not treat this fixture
as evidence that all enemy types or encounters are implemented.

### Repeating admitted action plans (development fixture)

The same serial can now restart its selected plan only when the old instance
is finished and the exact same actor, plan, and next cycle are witnessed.
Initial admission still rejects duplicate serials. Subsequent plan witness
rows carry their circuit index; previously committed records remain immutable.
Actual class-plan Rook volleys were committed in circuits 0, 1, 2 and
Needle motion in circuits 0 and 1. Local repair, protection, mine, and guard
support clocks follow the actor's next entry instead of the original wave
absolute time. The Mine Layer fixture deployed three distinct real mines from
one persistent source serial, with three matching support commitments and
one kill/reward after all tails settled. No offense or remote protection
during transit. Historical S02 class-plan and S05 support-lifecycle smokes
also reproduced their exact expected summaries, zero failures.

Rail, curve, tether, and other globally scheduled mechanics still require
cycle-aware emission and exact physical proof; the profile remains off.

### Recurring physical hazards and formation lifecycle (development)

The latest draft re-arms exact autonomous Lens curves, remote Rail Tender
charges, paired Pylon/Lens curves and Grappler tethers from real physical
sources with fresh original tells. New circuit contact IDs distinguish
committed rails/tethers/mines without adding objective credit. Existing rail
projector and lane are reused; if two rail windows overlap, the new circuit
does not create an invisible second rail and tries again on its next cycle.
Loss of a linked recipient cancels the later attempt, not the already
committed tail. Actual fixture witnesses for each of those mechanisms span
three circuits, with canceled-recipient cases as well. Mine and Lens plans
rebind to the exact original local schedule. Held moving approaches now
complete a visible action round before looping; a held Rook emitted 11
volleys through three circuits. Stationary continuous roles remain active.
Visible volatile returns retrace their certified geometry, preserving their
physical lethal-origin proof (one actual fuse and release from a return kill).

A real Hive formation lost its coordinator, both actual escorts completed
their withdrawal; its independent relief ship did not depart. A real Brood
Carrier convoy had exactly one carrier, two paid children and one independent
relief entrant. The three actual convoy participants exited; the relief
repeated. Neither formation duplicated actor arrivals. All local Godot 4.7.2
cyclic fixture assertions passed, as did the historical S02/S05 proofs.
Existing return reserve can pay only an actual allowed departure: a
persistent independent source cannot release its old conditional reserve.
Physical withdrawal completion blocks new wave settlement in this candidate.

Preliminary live verification (not qualification): a separately labeled
workflow mounts actual revision-20 encounter packets in all six sectors in
Normal, Bullet Hell, Bullet Hell ×2, Expert and Expert Bullet Hell, using
the same 300 ms pilot policy and proper entry ranks. Its only motion prediction
change is following the actual cycle pose rather than the old clamped route.
The live probe reports source, actor fates, repeats, bolts, hit/defeat and
plan evidence before enabling any candidate selector. No arbitrary gameplay
cap or scalar changes are introduced. A missing, non-resolving, illegal
or source-invalid case is reported rather than silently considered a clear.
Recurring overlap/source geometry and full-sector verification remain
separate acceptance gates; this is not yet a playable release.

The same fitted Crossline demonstration hull also fired both original
signature beats in each of two circuits, with exactly one actor arrival.
No reward or equipment entitlement is reset; the existing demonstration
receipt continues to require genuine evidence from its single admitted source.
The first actual production Lab flight (Orbital Normal, r18_entry_patrol,
seed 240001, Pulse Tier 3, 300 ms) cleared in 18.733 s: six entrants/six
kills, zero exits, three repeat circuits, seven emitted bolts, zero accepted
hits and zero source errors. That is one real observation, not a balance
conclusion. Six-route/five-mode preliminary probes precede a broader
recurring geometry and full campaign test.

### Recurring pressure is a separate qualification issue

The existing finite gate is not a proof of later asynchronous circuit
overlap. A new source-only diagnostic exports actual selected L42 route
resources and the reconstructed finite contact envelopes. The analyzer
expands three or more circuits of every recurring source with conservative
one-tick repeat padding, retains existing 20px player-plus-grid margin,
uses a slower 6px/60Hz steering grid from both original entry edges, and
records the original independent-channel and closure ceilings separately.
Unreconstructed historical/held/compound waves are explicitly marked
incomplete, not counted as passes. It neither mutates the game nor admits
a playable candidate. It omits arbitrary later volatile-death alternatives,
commander timing branches, and unbounded asynchronous periods.

First selected Normal source census: Orbital root 240001 (94 actual authored
hulls), Armada root 240006 (205). All recurring paths examined have a visible
attackable portion and continuous return closure. Of 18 Orbital nonterminal
waves and 26 Armada waves, 7 and 20 finite geometries were reconstructed.
In those bounded diagnostic envelopes, 4/7 and 11/20 respectively exceeded
the existing three independent-channel ceiling at some later circuit;
observed peaks 6 and 5. All 27 still had a conservative reachable corridor
from both ingress edges and a reachable persistent safe grid cell over the
reconstructed recurring bands. This is NOT a source proof or permission
to drop the existing ceiling. It establishes why an exact recurring
occupancy qualification is required rather than relying on the original
finite certificate. Unreconstructed waves and other modes remain open.

Reproduce with tools/cyclic_source_occupancy_probe.gd (default
safe-alternates=0) and tools/cyclic_occupancy_analysis.py. Exact local source
rows and analysis are archived under docs/design/evidence/cyclic-flight/.
The game code remains identical to preliminary live probe head e65218d0.

Further exact selected-source observations: Colony Bullet Hell ×2
root240002 (135 authored hulls, 18 nonterminal waves) and Event Horizon
Bullet Hell ×2 root240005 (214 hulls, 30 waves). The geometry diagnostic
could reconstruct 12 and 25 respectively. Of those, 11/12 and 22/25
exceeded the three-channel ceiling in later cycles; both peaked at five,
never two strong closure envelopes at once. All retained an ingress
corridor and reachable persistent safe grid cell in this bounded model.
Across the four routes, 64 of 92 finite/held source waves reconstructed,
48 had a later channel-count exceedance, 0 lost the conservative corridor.
No independent path lacked visible occupancy or return continuity across
648 authored hulls. The 28 unreconstructed waves and two untouched routes
remain open, and multiple phase combinations/volatile branches still need
complete proof. These diagnostics are deliberately not new admission gates.

### First completed all-five-mode production probe

Dead Colony r19_approach_rail, root 240002, exact game tree
c46f4d74aeaac62754a26a2986dcef504a8ec034, workflow 52007323018,
artifact 17936075608. All five flights cleared and no unclassified
dispositions or independent exits occurred. The three actual hostile
rail-panel removals did not count as player kills. Across five modes,
47 arrivals → 44 player kills and 3 hostile-panel removals; zero defeats.

| Mode | Entry tier | Seconds | Arrivals | Bolts | Accepted hits |
|---|---:|---:|---:|---:|---:|
| Normal | 6 | 49.100 | 9 | 13 | 0 |
| Bullet Hell | 6 | 49.083 | 10 | 27 | 1 |
| Bullet Hell ×2 | 6 | 59.850 | 10 | 45 | 1 |
| Expert | 11 | 49.117 | 8 | 22 | 0 |
| Expert Bullet Hell | 11 | 59.900 | 10 | 42 | 1 |

All pilot command delays exactly 300 ms. Exact raw log archived. These
are single encounter probe outcomes, not full sector duration or a
complete matched L42 difficulty comparison. The Windows focused gate
rejected missing full-workflow registration of the two new smokes before
running Godot; both checks are now explicitly registered with the same
failure assertions. The independent Ubuntu contract CI already passed.

Hive r21_1_1 root240004 all-five-mode probe also passed, exact same
e65218d0 game tree (artifact17935188510). 54 actual hull arrivals, 47
player kills and 7 genuine completed formation withdrawals; no ordinary
route exits, unclassified dispositions, hits or defeats. Normal/Bullet
Hell/×2 emitted 2/6/9 bolts, and cleared in 11.383/12.650/12.650s. Expert
and Expert Bullet Hell cleared 11.383/12.750s with 2/6 bolts. This
independently exercises physical formation retirement in the actual game.

### Scoped repeat command and tether-tail refinement

Same commander may attempt its admitted order again on its next circuit,
but only with the same actual source actor, immutable policy, original
full warning, and phase-aligned actual recipients at the certified beats.
Asynchronous recipient or missing owner cancels that attempt; no silently
retimed or recreated group. A prior committed pincer alternative returns
to the original admitted route for a fresh circuit; it is not a permanent
overwrite. A recurring tether remains registered past its last swept
contact step, including if its owner already died. Local exact Godot
4.7.2 fixtures: aligned sync committed five actual rounds from the same
source, asynchronous sync committed initial only and canceled three
later attempts, actual alternate pincer restored original on the next
circuit; full cyclic fixture zero failures. Historical S07 still matches
five kinds, 30 pairs, six malformed rejected and zero failures.

## Owner-approved escalating recurring pressure (26 December)

Retain the original initial-wave source checks. For actual continuing
circuits use 5 independent hazard channels, monotonically unlocking 6, 7,
and 8 when a real independent, still living actor survives at least 15,
30, or 45 further seconds after its first completed circuit. Reset at each
new wave. A removed actor cannot earn a future unlock; an already
committed tail is not undone by a subsequent kill. This is permission for
additional safe pressure, not extra simulated ships, HP or automatic
attacks. Full warning windows, physical ownership, at most one strong
closure envelope and proven reachable gameplay corridors remain required.

A conditional proof cannot assume all previously authored actors survived.
Each active threat must be attributed to an actual source; only a cue
after an owner's actual earliest qualifying survival can guarantee that
higher monotonic allowance. For each stage check the active channel subset
that could exist without a higher stage being earned. Duplicate channels
retain the most conservative (lowest eligible) stage. Require <=8 even in
the final stage. Actual fixture held one real Rook alive: first path
completed at 6s, unlock receipts 6/7/8 at 21/36/51s, same serial. Its
phase-certified physical circuits were 8s apart. Killing it on its first
repeat produced no unlock. Next wave reset to 5. Both tests completed.

The new typed periodic proof in cyclic_pressure_proof.gd binds integral
source-relative periods with a common lattice, preserves natural flight
and minimum physical return, and tests the complete transient followed
by one steady full period. It finds a greatest sustainable invariant set
of player positions in the periodic field at the conservative 6px/tick
grid and verifies that both original ingress paths can reach that set.
It therefore does not mistake an arbitrary short survival sample for
infinite safe recurrence. It searches phase periods with minimal total
extra return time; a new circuit may use a longer physically continuous
return, not a despawn or teleport.

Synthetic proof tests: real conditional counts can reach 8 only after
the survival thresholds; changing the eligibility times to be too late
is rejected at the 5-channel limit. A full-width unavoidable band and a
short cue are rejected even with fewer than five channels.

Four-route diagnostics extended to Crimson Normal and Hive Bullet Hell
×2. All six selected materialized sources cover 1,057 authored hull slots,
all 24 nonboss visual models. 98/144 finite geometries reconstructed,
67/98 exceed the original three-channel bound on sampled recurrence,
only two exceed five. All 98 retained bounded escape paths; 97 have a
reachable permanent safe cell, Hive r21_2_2 needs a moving corridor.
The periodic planning diagnostic found a feasible schedule on all 98
reconstructed envelopes (mean extra recovery ~0.98s, largest ~7.72s).
Three typed Godot cross-checks reproduced the Python schedules exactly:
Orbital entry sweep/crossfire and Hive r21_2_2, including the moving
periodic witness. No max closure exceedance. 46 unreconstructed source
waves and all omitted branch alternatives remain explicitly open.

The actual isolated Lab packet admission now computes a source-bound
certificate before enabling certified recurrence. It refuses held,
compound command/volatile and unsupported formation branches until
covered; neither the ordinary campaign nor menu enables it. A first
certified real Orbital r18_entry_sweep L42 source flight (seed240001,
Pulse Tier3, 300ms) used exactly the computed 930-tick common phase
period and eight actor-specific periods. The proof peak is four with 63
sustainable cells; actual flight 83.3s, eight arrivals/eight kills, 15
repeat circuits, 21 bolts, zero exits, zero hits, no source errors,
actual staged allowance reached 8. This does not claim that eight
channels were all used in that flight or that the remaining packets
are qualified. Held/source branch coverage and full-source safe proof
remain required before enabling a real play selector.

### Full native-reference technical comparison, first complete sector

Dead Colony Normal, root1502, Tier6, same actual L42 source signature
07d45b660df482e1f81f6ba9a07255195de64db4395f779caa7e3fbca8882e73,
same fit and established native reference pilot. Natural-cycle precursor
before phase approval vs frozen old lifecycle, not 300ms entry benchmark:

| Metric | Old lifecycle | Cyclic |
|---|---:|---:|
| Full clear | 222.017s | 372.167s |
| Preboss | 183.400s | 333.550s |
| Boss | 38.617s | 38.617s |
| Authored realized arrivals | 120 | 120 |
| Player kills | 59 | 119 |
| Independent route exits | 60 | 0 |
| Physical panel removal | 1 | 1 |
| Repeat circuits | 0 | 78 |
| Emitted hostile bolts | 98 | 124 |
| Accepted hits | 0 | 1 |
| Paid and settled q | 3648 | 3648 |

Both clears, no source errors, both exact nonbanking authority. The old
panel was not instrumented by the newly opt-in panel event, so one old
disposition was outside that event counter; this is the known actual rail
demonstration removal, not a missing enemy in the cyclic result.

First broad five-mode probe (natural-cycle predecessor e65218d0) now
has successful Orbital, Colony, Crimson, Hive, and Armada shards; all
25 isolated flights cleared and no independent exits occurred. Event
Horizon remains in progress at the time of this archive. This is not
the staged-pressure, phase-certified verification; the new strict
certificate requires its own live source proof.

### Recurring commander branch proof (v2)

The exact source certificate now reconstructs each original finite commander
commit/cancel subset from the authenticated materialized source. It preserves
the existing finite admission for every subset, then unions corresponding
source-owned contact bands and time intervals conservatively before proving
the complete periodic schedule. Different subsets may occur on successive
rounds; the union does not assume one preferred branch forever. A change of
hazard identity, channel or owner is rejected. Recurring orders still commit
only when actual actors and their phase match the original contract.

The source census (`tools/cyclic_route_certificate_census.gd`) calls the typed
runtime builder on all nonterminal waves of the actual materialized source.
It records uncovered waves explicitly. Orbital Normal root 240001: 9 of 18
certified, including 1 commander packet (2 commit/cancel subsets); 7 held
source waves, 1 volatile death-time wave, and 1 legacy Wraith sweep not
reconstructible by the original finite geometry validator remain uncovered.

Actual certified `r18_patrol_relief` Normal, same source and 300 ms entry
policy: 23.85s clear, 8/8 kills, 8 repeat circuits, 16 emitted bolts, two
accepted contacts, no independent escapes, no source errors, allowance 6.
Both command alternatives were source-proved before admission; this actual
flight does not claim both alternatives occurred. Period 1050 ticks,
peak three, 73 sustainable cells. The ordinary campaign/menu still does not
opt in. Volatile death phase, held sources and complete campaign coverage
remain explicit preconditions for release.

A separate full-sector comparison workflow runs the established native
reference pilot on old and natural cyclic lifecycles in all 24 sector/mode
pairs. It measures completion, dispositions and duration, not staged
certificate readiness or the matched 300-ms entry benchmark. Up to two
route shards run concurrently while the L42 benchmark is active.

### Physical threat utilization, measured separately from capacity

Selected actual L42 materialized sources, six routes (144 nonterminal waves):
97 reconstructed by the v2 typed runtime certificate. Counts of conservative
peak independent channels across those 97: two=8, three=44, four=35,
five=10; no certificates need six or more. Remaining 47 are explicitly
unqualified (21 held, six volatile, two no independent cyclic source, 18
original finite geometry reconstruction failures). Different coverage from
the earlier 98-wave diagnostic: do not equate the cohorts. The earlier
natural-cycle sample had two waves peaking six, while phase schedules
peaked at five. Keep current 5+3 timed allowance; no further scalar buff.

Read-only fixed-tick observer records visible hulls (partially visible
included), all living hulls, visible hostile bolts, and live physical source
keys (projectiles, active defensive-field contacts, beams, tethers, mines,
and diving hulls). Source keys are **not** identical to the conservative
independent-channel proof; captured after actual simulation steps, no
pilot decisions or combat data are changed. Old control has no staged
allowance. This observation is not a difficulty threshold.

| Certified 300ms L42 packet | Peak visible/living hulls | Peak visible bolts | Peak physical sources | Peak proof channels | Allowance reached |
|---|---:|---:|---:|---:|---:|
| Orbital Normal commander | 6/6 | 6 | 3 | 3 | 6 |
| Dead Colony Bullet Hell ×2 approach rail | 8/9 | 14 | 4 | 5 | 8 |
| Orbital Normal volatile protected flank | 5/5 | 5 | 3 | 4 | 5 |

First two rows are v2 local observer evidence (initial body opportunity
counter included all close hulls; current refinement counts only active
Needle/Wraith, while visible/living counts are identical). The last row
uses v3. Dead Colony cleared in 83.4s, nine kills plus physical panel,
26 repeated circuits, 60 bolts and two accepted hits. All three clear,
no unresolved independent route exits. Unlocking eight is NOT using eight.
Marko confirmed to retain five initial channels and the timed unlocks.

### Volatile recurrence proof (v3)

The original finite branch compiler checks all accepted lethal-position
bins. The cyclic version rechecks each exact bin under the existing
validator, then conservatively reserves the union of the possible lethal
fan contact bands, permanently from earliest possible contact. Actual
death remains once-only, and reverse transit retraces exactly the same
source geometry. This is intentionally more restrictive than any
single actual lethal discharge at an arbitrary later phase. It counts
one extra channel, never an extra real spawn or attack. A synthetic
contract proves that a permanent reserve cannot disappear after its
first finite tail; a valid narrow band still admits an infinite path.

Orbital Normal `r18_protected_flank`: exact source root240001, 22 bins
(including no-death), 480 tick common period, proof peak4, 48 sustainable
cells. Actual certified 300ms flight 23.467s, 7/7 kills, five repeat
circuits, 13 bolts, two hits, no source errors. Orbital source coverage
10/18 with v3; remaining seven held sources and one unreconstructed
legacy finite sweep. Full route and all variants are not qualified yet.

The earlier natural-cycle 30-flight probe on e65218d0 is complete,
all six sectors and five modes clear: 302 arrivals, 292 kills, seven
actual formation withdrawals, three physical panel removals, zero
generic independent exits, zero defeats, ten accepted hits. Shot totals
Normal45, BH79, BH×2 122, Expert48, Expert BH105. This is precursor
evidence, not a fully staged production benchmark. Focused Windows
CI for v2 passed; the six-route native full-sector comparison is running.

### First complete four-mode native comparisons

Run 52012869274 pinned to 61eb07f6b03a2558a5ef391d41100ba8cceea360,
game tree d6b95d4c6bd7ddfbbecd18be893f58849f09392a. Exact same source
signature and budget/settlement for each old/cyclic pair. Both complete
routes, all modes, 16/16 clears. No independent route exits in cyclic
flights. Conditional return reserve means one BH Orbital arrival avoids
a previously triggered return (103→102); absolutely no added scalar
or generic escape. Native instant-reaction reference, NOT staged
certificate or 300ms balance signoff.

| Sector/mode | Seconds, old→cyclic | Kills | Enemy bolts | Hits | Old→new route exits | Repeated circuits |
|---|---:|---:|---:|---:|---:|---:|
| Orbital N | 226.217→304.767 | 61→93 | 69→96 | 0→1 | 32→0 | 46 |
| Orbital E | 217.650→275.067 | 65→98 | 107→111 | 0→1 | 33→0 | 33 |
| Orbital BH | 229.167→307.633 | 61→102 | 109→165 | 0→2 | 42→0 | 76 |
| Orbital EBH | 228.933→289.283 | 67→115 | 154→187 | 0→0 | 48→0 | 71 |
| Colony N | 222.017→372.167 | 59→119 | 98→124 | 0→1 | 60→0 | 78 |
| Colony E | 222.933→367.567 | 61→123 | 80→100 | 1→1 | 62→0 | 66 |
| Colony BH | 231.667→376.883 | 56→131 | 144→213 | 2→3 | 75→0 | 113 |
| Colony EBH | 230.733→395.200 | 64→146 | 141→225 | 0→1 | 82→0 | 131 |

No failed source checks in these natural lifecycle probes. Remainder
of full-route matrix continues independently.

### Historical held geometry and all-or-nothing route admission

The v3 permanent one-death reserve qualified all six selected volatile
waves, raising selected source coverage to 103/144 (v2 97/144). v4 adds
a separate actual historical envelope builder for original ungrouped
Rook/Bastion/Needle/Wraith/Relay/Target, held finite action rounds and
actual one-shot fixed rail fixtures. Exact actual route, held clock,
readable tells, projectile/motion contact bounds. Original dynamic
generated packets still pass their own unchanged finite validator.
Orbital Normal selected source v4 16/18 (including a historical Wraith
sweep reconstructed with periodic ingress path rather than a fixed
endpoint), full Normal route at root1501 also 16/18. Actual certified
held `guarded_dives` and `rook_lanes` both clear with no source errors.
The full-route admission rejects incomplete proof without enabling
the switch. Full all-or-nothing verified certification remains in progress.

The first prototype historical proof applied a three-channel limit to
all historical first circuits, even though the original authored
reference did not use this dynamic generated-packet validator. v5
preserves the original historical source and checks the owner-approved
five-channel initial allowance, readable tells, one strong closure
and both ingress paths throughout the complete periodic proof. This
does NOT change original dynamic first-circuit admission (still two on
teaching / three otherwise), nor does it introduce any real extra attack.

**First full staged route success:** Orbital Normal native reference at
root1501, actual source f7267b356518cd11588f1079b3e7d83d7d125f4b8dc61e650fe4156359958050,
all 18 nonterminal waves certified by v5 before the route was enabled.
307.117s clear (244.0s preboss, 63.117s actual boss), 93 arrivals/93
kills, zero independent escapes, 79 hostile bolts, zero accepted
hits, total/settled q2236, no source errors. Peak visible hulls8,
living hulls9, 7 visible bolts, four physical hazard source keys;
allowance reached seven. This is the first actual whole-route
staged-phase proof, not a 300ms difficulty baseline or qualification
of other modes. Complete campaign-wide qualification remains open.

### Duration acceptance and lower-edge return recovery

Marko chose a maximum acceptable sector duration of **900 simulated
seconds (15 minutes)**. This is a design/verification threshold, NOT
a gameplay timer, forced defeat or wave-cleanup action. Full diagnostic
observations now default to 2400 simulated seconds (40 minutes), and
clears, genuine defeats, alive unfinished and over-duration outcomes
are reported separately. An optional --require-duration=1 qualification
enforces it after observing the flight. No CI job timeout is introduced.

First natural Crimson full-route run, exact shared L42 source and
native policy: Normal and BH cleared in 749.433s and 746.883s,
but Expert and EBH were both alive unfinished at 1200s. Source
x10_split_low (expert_split_approach) remained at 6/6 HP, at the exact
same bottom-edge Wraith route; in Expert it completed 78 circuits.
No phantom enemies, extra rewards, or automatic exit. A 15-minute
threshold alone would hide this gameplay issue.

Corrective rule: an actual lower-edge path attacker returns through
the top and a visible upper-screen recovery lane, keeping its source
identity and HP, never firing or contacting the player during recovery.
Its original threatening outward trajectory, attack clock, health,
and rate remain intact; no enemy is discarded. Initial short upper
return gave too brief an intercept window (47 repeats, still full HP).
A longer, physically traversed upper recovery corridor made the exact
same hull vulnerable. Regression contract proves same endpoints,
actual top return and visible recovery. Exact repaired Expert natural
flight 770.000s, 179/179 kills, one hit; EBH 829.900s, 219/219 kills,
four hits, both genuine clears under 900s.

Extend that physical recovery rule to any low-side-entry path attacker
rather than the previous all-low path only. This is not a sector-specific
health adjustment: the same path geometry criterion applies everywhere.
Crimson Normal 300ms staged full-sector evidence:

| Same source/fit/300ms native policy | Duration | Ordinary kills | Accepted hits | Outcome |
|---|---:|---:|---:|---|
| L42 old lifecycle | 303.433s | 102 | 13 | Boss defeat |
| Low-only cyclic return | 959.917s | 174 | 13 | Boss defeat; over-duration |
| General lower-entry visible recovery | 465.367s | 174 | 14 | Boss defeat; under-duration |

The genuine boss defeat also occurs in the old L42 control, not a
new #480 failure by itself. The revised return geometry roughly halved
pursuit time while keeping all actual enemy kills. These are native
reference pilot cases, not a human difficulty estimate or the matched
entry matrix. Preserve difficulty; do not make encounters longer
through an inaccessible or eternally escaping hull.

### Native and delayed whole-sector evidence

Full v5 Orbital staged actual source: all four native-mode routes
cleared, 307.117 / 305.517 / 320.117 / 327.083s (Normal / Expert /
BH / EBH), 93 / 98 / 102 / 115 kills, zero generic escapes or
accepted hits. The full route proof is enabled only on the explicit
nonbanking Lab fixture; no ordinary campaign selection changed.

First delayed full route: Orbital Normal 296.383→561.383s, old
44 kills vs cyclic 93, old 50 generic exits vs zero, 78→125
hostile bolts, 2→3 accepted hits, both clear. Exact FIFO audit
18 ticks each decision, no delayed command violations. This uses
the existing native reference decisions (movement and primary trigger,
no secondary decision); the separate 1,296 matched encounter
matrix continues to test the established all-command policy.

Natural Hive four-mode paired source diagnostic all eight clear:
Normal 258.867→496.750s, Expert 247.600→471.083s,
BH 256.617→480.267s, EBH 259.467→511.917s. All new route exits
were actual formation-authorized dispositions; no independent
generic escapes. Conditional return reserves explain actual arrival
count differences, source and paid budget held identical.

Historical marked sources: real ambush reveal delays and first
attack clocks re-derived from the actual source, including the
authored visible side marker, actual jammer relay link, visible
projectile reaction travel, and real Wraith movement; the actual
Expert Crimson root1503 source census certified all 27 waves
before the most recent proof refinements. The recurring proof
still uses the existing finite authority for generated dynamic
packets: ordinary base/density packets use original visible-field
geometry, directed compiler/reprise/demo/return packets use their
explicit larger collection-tail geometry. Rechecking an ordinary
base packet with the unrelated larger three-channel tail caused false
reconstruction failures; this corrects the admission provenance,
not its health, firing, count or initial proof requirements.
Historical steady shooters/formation members use conservative
always-reserved actual contact lanes after movement settles, never
a synthetic new actor or an artificial stage unlock.

Exact current Hive BH×2 selected source root240004: 24/27 recurring
wave certificates and three stationary/formation-only unchanged
waves. All six earlier false-negative finite checks were recovered
by selecting the original source's correct visible-field proof tail;
no original source gate is relaxed. Full actual route/mode runs still
required. The v6 certificate includes actual low path return geometry
and whole-route all-or-nothing admission.

**Updated owner pacing decision (Dec 26, 23:19 Zagreb):** maximum
acceptable sector duration is now **1,200 simulated seconds (20
minutes)**, superseding 900 seconds above. It remains a design/
qualification threshold rather than a game timer, with the same
2,400-second diagnostic observation window. Prior rows retain their
original recorded 900-second flags as historical evidence; current
qualification recalculates against 1,200 seconds. The 16-minute boss
loss would be within the new duration threshold, and the shorter
recovery route remains desirable (no needless pursuit downtime).

The full-sector diagnostic accepts an explicit Bullet Hell ×2 selection
as a separate stress-only Lab case, including a real terminal boss.
The default four campaign modes remain unchanged; ×2 still doubles
only eligible ordinary source pressure, not an invented blanket boss
multiplier. Its terminal results are reported separately from the
existing isolated matched-entry matrix.

**Updated acceptance decision (23:22–23:23 Zagreb):** freeze additional
difficulty increases pending complete results. Normal and regular
Bullet Hell must clear in matched automated validation; only the
Bullet Hell ×2 stress experiment targets a 50–60% genuine-defeat
band per primary at actual sector entry tier. Any Normal or regular
Bullet Hell loss/unfinished outcome is explicitly a regression signal,
including terminal outcomes in full-route testing. A genuine delayed
Normal boss defeat was also present in the frozen L42 control, so
compare the matched controls before changing balance. Do not equate
native pilot completion with human enjoyment or the delayed matrix.

### Frozen-candidate verification expansion (no difficulty changes)

Historical world-projector reconstruction matches the current actual
runtime: an old fixed world curve is one-shot even if its enabling
Lens survives; already-physical actor events recur using their
existing physical owner. No new attack source or repeat is introduced
while the owner waits for all results. Selected exact Horizon BH×2
root240005 source proof covered 28 recurring waves and two unchanged
world-fixture-only waves, closing the previous historical stationary
route gap by deriving the actual fixed curve contact envelope. This
is source qualification, not an actual full-route clear.

Natural precursor matrix all six routes / 24 mode pairs: all 24 old
control clears, 22/24 cyclic clears and two alive unfinished Crimson
Expert/EBH (both repaired as documented), no independent route escapes.
Horizon actual Normal 333.250→629.250s, E295.500→582.933s,
BH356.400→702.517s, EBH311.950→639.250s, all clear.
Armada Normal261.333→481.867s, E263.450→473.917s,
BH266.000→453.667s, EBH276.817→513.433s, all clear.
Formation-authorized exits remain distinct from independent escapes;
conditional formations can change realized arrivals while authored
source and paid budgets stay identical.

The exact delayed isolated entry benchmark is now separately wired
for a source-only preflight of all 216 actual root/mode/packet contexts,
then 1,296 actual flights with the established all-command 300ms
FIFO and exact L42 starting rank, roster, fit, seed and receipt.
The optional isolated observation window extends to 300 simulated
seconds; unfinished is never treated as defeat. All certificates
are computed by the actual Lab director, not assumed from a source
census, and formation-only unchanged packets are explicitly marked.
A full staged-route 300ms qualification workflow separately compares
old and certified cyclic source including actual bosses across four
campaign modes plus explicit BH×2 stress. Only the ×2 intended
failure band is acceptable; non-×2 defeats are flagged for later
balance review, not silently counted as success. Current owner
direction is to wait for all results before tuning again.
