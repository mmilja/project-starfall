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
  readable, with exposure windows even at Expert. Demonstrations and
  reinforcements are one-shot rewards/arrivals unless explicitly priced anew.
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
