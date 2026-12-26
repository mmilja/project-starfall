# RC7 — persistent enemies and cyclical flight paths

Status: implementation in progress; separate experimental branch.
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
