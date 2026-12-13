# Starfall — next design review

**Supersession notice (Dec 13, after #130):** [Core Rules redesign](Starfall-Core-Rules-Design.md) is the current design direction for health, shields, rank earning, public layout, controls and Retry. The sections proposing active/one-hit timed shield, a hard protected floor, three lives with tier loss, or dual-layout public balance are historical candidate alternatives, not instructions for the new rule. Existing-playable status and B01 boss/Q01 pacing evidence remain valid historical context. New passive automatic shield stacks and tier-as-health replace those designs; old fixtures remain Legacy. See [revised PR sequence](Starfall-Core-Rules-PR-Plan.md).

**Status: proposal for discussion, not an active implementation queue.** The planned A–O features and GF01–GF06 gameplay comparisons are the baseline. This document distinguishes what is playable, what was implemented as an internal experiment, and what is deliberately unfinished. A proposed change needs separate approval before implementation or public exposure. The technical candidate is not a release.

## 1. What we have today

| Area | Status | What is present |
| --- | --- | --- |
| Campaign | Playable | Six sectors, six boss encounters and a final ending; original-clears unlock destinations. Optional Derelict Belt branches after Dead Colony. Classic and verified Wide fields. |
| Remix and mastery | Playable | Six independently tracked remixes, six optional mastery objectives, visible progress and banked cosmetic milestones. Original route records stay separate. |
| Equipment and progression | Playable | Starter Pulse, missiles and rechargeable active shield, six primary / eight secondary / eight utility choices in the catalog (including starters), earned modules and cosmetic choices, comparisons, named presets, Retry and atomic save recovery. Temporary primary tiers reset on a new sortie; the public cap is three. |
| Loadout trials | Playable | Hold the Line, Thread the Gap, Return Fire; owned or temporary loaner equipment, separate records, Retry and cosmetics. |
| Accessibility and feel | Playable | Display modes and last-good recovery, Classic/Wide, straight movement, keyboard/mouse remapping, Hold/Toggle fire, scaled HUD, muted/high-contrast/reduced effects, independent warnings and clearer pickup/damage/Results feedback. |
| Encounter polish | Playable | Furnace timing moved four seconds earlier; Split Brood lets eligible escorts disengage when their own coordinator is destroyed; jammer cues preserve physical tells. |
| Shield variants | Internal only | Current / One hit / None 60-second comparison, with identical authored clocks and safe lanes. No chosen public replacement. |
| Weapon progression | Internal only | GF04 protected floor, GF05 ten distinct tiers for Pulse and Plasma Spreader, GF06 Final Armada earning and fixed-tier boss comparisons. No public cap/floor change. |
| Release | Incomplete | Exact-head automated Windows evidence exists. Human enjoyment, physical display/performance, and shipped-asset redistribution rights still need verification. |

See the individual design and acceptance notes under [prototype](../prototype/) for evidence and [candidate index](../Windows-Candidates.md) for verified downloads. The illustrated original design remains historical rather than a description of every current feature.

## 2. What needs redesign or a measured decision

### 2.1 Final boss and equipment trade-offs — highest gameplay priority

GF06 establishes that the proposed earning schedule can actually reach the expected ranks on both inputs and with either pilot weapon: clean all pickups 4/7/10, missed Relay pickup 4/6/9, that miss plus two accepted contacts 4/5/7, all misses and two accepted contacts 3/4/6 versus unprotected 3/4/5. It does not show typical human ranks. The one-life recovery paths can finish in the scripted comparison.

More importantly, Command Bastion's existing core opens long enough for Pulse to win at all tested tiers 6–10 in about 4.3 seconds (one opening); Spreader takes about 21.1–21.8 seconds and four openings. The extra ranks do not meaningfully separate Pulse's fixed-tier finish times. Pulse should reward accurate center alignment and Spreader should reward managing a wider encounter, but a large difference on the finale and missing exposure to most of its attack families need deliberate review.

**Proposed design:** compare the unchanged boss with one internal, locally scoped variant of core exposure/pressure after a neutral baseline. Keep the three recognizable attack families and their readable safe responses. A skilled Tier 10 run should have a noticeable advantage without skipping nearly all of the finale, and a one-life Tier 6–7 run must have a viable route. Measure actual openings attempted/used, damage per opening, times, attacks seen, repositioning and lives, same gear/input/start. Include an alternate flank or assembly choice that makes Spreader's spatial coverage matter rather than rewarding only center contact. Do not solve this by globally nerfing Pulse, making a mandatory damage check, inflating every boss, adding new enemies, or changing the public boss before reviewing evidence.

### 2.2 Shield and mouse control policy

**Decision so far:** O02 implemented an internal, identical-pattern comparison of the rechargeable shield, a one-hit shield, and None. All three safe routes worked in scripted keyboard and mouse runs. Current and One hit could also reflect. One hit spends the charge on the first valid contact, including a reflect, and never passively recharges in that trial; two same-step contacts produce one save and one accepted life loss. None cannot absorb or reflect. No human comparison selected a winner. Campaign, public Return Fire and the reflection objective still use the current behavior.

**Proposed direction:** dodging and reading danger should be the player's dependable defense. Remove the rechargeable battery as a routine escape from dangerous mistakes in a matched internal campaign candidate. First compare:

- **None:** no baseline active defense; all dangerous attacks still need readable viable routes. This is the preferred ordinary-play starting hypothesis.
- **Minimal:** an authored, visible one-hit charge; start with at most one, spend it on an accepted absorb or timed reflect, no passive recharge and no immediate automatic refill. Keep active timing with a distinct warning or broken state. Test an offered replacement charge on an existing recovery beat only if the no-charge stretch is too punitive. No random drop or public rollout precedes this comparison.
- **Current:** the unchanged control; keep as a comparison and as the existing trial-specific rule until a separate decision.

Hold gear, tier, geometry and events constant. Use the existing O02/O03 fixed comparison rather than another Bullet Hell prototype. Test at least the dense overlap/crossing where danger is communicated before a shield could rescue an error; compare voluntary replay, understandable cause of loss, crossing choice, intended reflect versus panic hold, and recovery after a mistake. Alternate rule order across testers; avoid telling them which is preferred.

**Mouse proposal:** today left mouse/Space = primary, middle mouse/X = secondary, right mouse/Shift = shield. The preferred two-button defaults for None or Minimal are:

| Action | Proposed default |
| --- | --- |
| Move | Mouse horizontally; A/D or arrows stay available |
| Primary | Left click / Space; Hold or Toggle remains supported |
| Secondary | Right click / X |
| Optional active shield, when equipped/allowed | Shift; middle mouse or a remapped button |
| Pause | Esc; automatic focus-loss pause stays |

None should omit the active action in that route and show “No shield”; it must not pretend to carry an ability. In Minimal, a used/broken charge must not silently activate with another press. Do not bind a single click to both secondary and shield. Preserve personalized bindings; detect explicit conflicts, explain the conflicting actions, and let the player choose before saving. For legacy profiles that used defaults, show the revised defaults once; retain explicit remaps and existing controls reset. Preserve a safe single-device/keyboard path. Require a fresh input edge after focus return, retry, settings, or rule change; no shot/shield from held buttons. Keep existing trial snapshots immutable.

**Dependencies before rollout**
- Return Fire requires a reflected curve hit on a Guard and Return Path in Event Horizon Remix requires a specific curve reflection. Keep explicit trial/remix loaner shield rules available or author a separately approved replacement objective with versioned migration; never invalidate banked completions or make a goal impossible.
- Starter shield, Reflection Lens, Vector Lens, Warden Shield Core, Induction Coil, Flux Regulator and Quick-Charge Cell depend on rechargeable shield behavior. Engine Accelerator's movement effect is independent but its description promises standard shield behavior. Retain all stable saved IDs and owned gear, module unlocks, presets and banked rewards. Review each utility job and acquisition; do not silently delete or substitute earned gear. A one-hit utility must have a useful distinct job, not an energy/recharge number that has no meaning.
- Shield pickups in authored waves, HUD, feedback, prompts, tutorial/briefing, Settings/remaps, Results and salvage copy require a coherent policy. Remove or replace meaningless pickups without introducing invisible rewards; preserve actual carrier recovery and alternate dodge routes. A disabled ability is not a new unearned upgrade.
- Re-test all six original routes and remixes, Belt, public Trials, mastery, accessibility, save/Retry, and both inputs/fields. Human evidence is required before declaring the new choice more fun.

### 2.3 Progression rollout and incomplete weapon ladders

The public campaign still uses three temporary tiers. GF04's floor and GF05's behavior profiles for two primaries are internal. GF06 did not balance all weapons, all routes, or ordinary player rank distribution. No secondary or utility has a new tier path; no public Tier 11–15. Do not expand the global cap until a selected boss candidate and natural earning tests make the target meaningful. Review each other primary against its own gameplay role, then decide separately how to author per-route protected floors and offers. A clean run should get an extra rung without progression becoming a prerequisite or a grind; a rough run should retain a usable floor, not more lives.

### 2.4 Pacing and variety

Furnace's quiet wait is four seconds shorter but still about 15.8 s in the fast trace; this is a measured remaining weakness rather than permission to retime every sector. Split Brood is one authored case where stopping a coordinator removes passive cleanup. The same issue may exist elsewhere; measure the live/scheduled/committed blocker separately before changing an encounter. Preserve viable interrupt and dodge-first choices, required carrier salvage and actual score rules. A new random wave pool will not rescue a weak authored encounter.

## 3. Completely missing or deliberately parked

These are not defects in the completed A–O/GF scope and are not assumed approved for implementation.

- Public Bullet Hell mode, beyond the internal 60-second shield comparison.
- Authored wave variants or randomized waves. Prototype only after baseline pacing; use an explicit stable variant and repeat it on Retry.
- Expert ranks 11–15, any longer ladder, or broad per-weapon behavior ladders beyond Pulse/Spreader's internal 1–10. No permanent grind has been designed or approved.
- A public progression/shield redesign and any subsequent campaign-wide rebalance.
- Public release distribution and release tag. The exact candidate must satisfy rights, human, and physical-device gates first.

## 4. Validation before turning proposals into code

Use the current candidate index and [O04 run sheet](../prototype/O04/Run-sheet.md). Pin exact tested head, Windows run/artifact, inner ZIP SHA-256, field, settings, input and actual hardware for the review. Run five neutral exploratory human sessions on that same candidate, logging actual cue understanding, chosen strategy, route/gear preference, voluntary replay, discomfort and point of confusion; do not coach the intended solution. Separate authored original and remix records. Physical reference Windows PC: six sectors, two dense scenes, full/reduced effects (24 cases), paired Classic/Wide at 1080p and a higher supported mode, Belt Crossing/Breaker Rig and trial entry/Results. Record median/p99 frame times, long frames, actual display mode and recovery. No hosted CI claim substitutes for these measurements.

Independently inventory the exact shipped PCK, source and permissions for every asset family, required notices and imported/fixture-only resources; engine notices separately. Resolve unknown rights with owner confirmation or removal/replacement/exclusion and repackage/reverify. A credit or accessible public repository does not establish redistribution permission.

The next development should be selected with these results, not automatically appended to the completed A–O and GF roadmap. See [proposed PR sequence](Starfall-Next-Review-PR-Plan.md).

## 5. Detailed mechanics specification (proposed, not yet approved)

### 5.1 Design contract and decision register

The next game should reward movement, target priority, deliberate use of secondary equipment and mastery of a weapon. A mistake should cost a life and temporary power, not remove the ability to recover. Each encounter should offer a useful action or readable reason to move; dangerous moments should be separated by short deliberate breathing room rather than dead time. Optional recovery and mastery never gate ordinary campaign completion.

| Decision | Working recommendation | What can change it | Owner |
| --- | --- | --- | --- |
| Finale | Local exposure redesign; keep three attack families | Fixed-tier comparison, natural-entry and player evidence | B01/B02 |
| Normal defense | None by default; compare one-hit alternative | Players report fair learning and fewer panic saves without excessive failure | S01 |
| Mouse | Left primary, right secondary, optional shield on Shift/middle | Explicit remaps always take priority; verify fresh input | S02 |
| Shield-dependent gear and objectives | Preserve ownership, provide compatible explicit challenge rules | Each utility's new role and objective version approved before public switch | S03 |
| Primary progression | Protected floor plus temporary ranks; balance around 8, skilled headroom 10 | All public weapon roles viable, natural route earning and one-life recovery | P01 |
| Encounter flow | Eliminate measured non-threatening waits | Matched early/late routes without lost warnings, rewards or choice | Q01 |
| Expert ladder, public Bullet Hell, wave variants | Parked; separate experiments only | Strong base game and separate approval | Future |

The numbers below are first-pass design targets for a game, not measured outcomes or promises. Change one variable at a time; retain the control candidate when an alternative fails.

### 5.2 B01 — Command Bastion, finale identity and pressure

**Player loop:** read attack family → move to the safe response → decide whether to aim at an assembly or exploit the exposed core → earn damage before the next threat. The boss should be a recognizable culmination of Picket Line, Relay Wall and Fleet Gate rather than a stationary damage sponge. A failed attack interruption must leave a readable dodge route, and a successful interruption must grant a useful opening rather than dead air.

**Variant B1:** reuse the live Command Bastion and GF06 fixed-tier fixture. Keep body/assembly HP, player damage, attack emission types, safe gaps, projectile clocks, rewards and score fixed for the initial comparison. Record the existing core exposure length and damage committed in the first opening. For the internal variant only, start with a core-exposure window at 50% of the measured baseline opening, never shorter than the time required for a starter to get from the documented safe position to a firing position plus 0.5 s. Preserve the moment when the window opens and the physical warning for closure; the rest of the original attack family proceeds at its authored time. If that still permits a one-opening finish, try 35% as a distinct iteration only after confirming the lower-rank route; if it makes the rough route unreasonable, try 75% or restore baseline. These fractions are provisional, not approved tuning. Never close the core after an arbitrary damage threshold or disregard legitimate hits to force a cinematic.

**Variant B2 (conditional, do not mix with B1 in the first trial):** if Spreader still has no meaningful choice, compare positioning/target priority of existing assemblies or their exposed flank during one existing attack family. Preserve a safe central Pulse path and a flank where wide coverage can hit an exposed assembly while managing the nearby threat. Start with one authored position adjustment, no new actors, no globally changed weapon stats. Use the same safe move and record whether a deliberate flank strategy is preferable to simply holding center fire. The assembly must remain hittable by basic Pulse; collateral damage cannot destroy a salvage-dependent part outside the existing rules.

**Target experience and measurements:** the strongest matched legal route should normally see at least two meaningful openings, with a third attack family visible on a typical baseline-power route. Tier 8 should be a comfortable design target, Tier 10 should save measurable time/openings or reduce exposure to danger, and Tier 6–7 with one life should still be able to finish by recognizing patterns, without extra missile refill or invulnerability. A starting hypothesis is 2–4 productive openings at Tier 8 and 2–3 at Tier 10; do not enforce it during gameplay. Seek a measurable advantage (e.g. at least 10% lower matched time or one fewer opening) between 8 and 10; preserve each weapon's distinctive job. A slower Spreader finish is acceptable if its alternative route is practical; a repeatable ~5× difference with no compensating choice is not a satisfying result. Record attempts that fail, not only successful flights.

For every run capture exact variant, input/field, tier, lives, missile/shield use, first and last open timestamp, damage per opening, damage to parts, attacks actually emitted/seen, crossings, reposition count, death and elapsed time. Start with the same GF06 16 fixed entries (two weapons × two inputs × four tiers) for control and candidate, then both weapons/inputs at Tier 6 and 7 with one life; compare the strongest Tier 10 and GF06 natural-entry policies. Test Classic first, then repeat representative low/high paths in Wide. Shield policy is held fixed until S01/S02 selects a new comparison; retest with that policy before public boss/progression rollout. Keep B01 internal until a separate reviewed public change.

### 5.3 S01 — defense philosophy and exact rule states

Current production `active_shield.gd` supports Current, One hit and None in the internal trial. Current drains while held, recharges after release and delay; the base timed reflection window is 120 ms (existing utility changes remain). One hit spends the whole available charge on an intercept, with no passive recharge, but it can stay armed while held. None never intercepts. Do not silently change the O02 comparison while developing the new one.

**Preferred comparison:** start with None and the existing One hit as the minimum variant, alongside Current control. If indefinite holding of the single charge still turns every dangerous decision into panic holding, an additional **timed one-hit** variant may be compared after approval: fresh press arms for up to 350 ms, first 120 ms reflects eligible projectiles, remaining active time absorbs one eligible contact; a miss spends no charge, release ends absorb, a reflected contact still spends the charge. Cooldown for re-arming after a missed tap starts at 0.5 s, and there is no passive recharge. Those timings are provisional; do not apply them to the unchanged O02 rules. Every state conveys information independently of sound/color.

| State | None | One-hit policy |
| --- | --- | --- |
| Sortie start / Retry | No charge or active action | One charge; not armed until a fresh press |
| Fresh press with charge | No shield effect | Armed; timed reflect window |
| Valid absorb / reflect | Ordinary hit resolution | Spend one charge once; mark spent, show absorb/reflect |
| Two contacts same simulation step | Existing hit/invulnerability rules | First consumes charge then resolve the other through ordinary damage rules |
| Held at pause/focus/retry | No action | No new arm until release and fresh press |
| Spent + press | No effect | Broken cue, no rearm/recharge |
| Optional authored refill | No meaningless drop | Restore at most one charge; never stack; holding does not automatically arm |
| Unblockable hazard | Normal hazard rules | Never becomes blockable just because charge is available |

Start with **no automatic replenishment**, no random shield drops and no new reward currency. If one-hit feels too punishing, compare one visible fixed recovery opportunity after a named existing beat; never make approaching it necessary to survive. No-shield campaign must preserve authored rail gaps and dodge solutions. Deliberately compare a fixed 60-second O02 run and one representative normal authored overlap (e.g. Fleet Gate), with identical gear, tier, events, speed, missile budget and input. For human review counterbalance Current/One hit/None order and keep questions neutral. Count purposeful moves, intentional reflects, panic-held time, saves, actual hits, deaths, perceived fairness and willingness to retry; a safe scripted run only establishes feasibility.

### 5.4 S02/S03 — controls, equipment, objectives and migration

**Default mappings** in the project are currently left click/Space for primary, middle/X for secondary, right/Shift for active shield. Proposed default after defense decision:

- Primary left click/Space, Hold/Toggle still chosen separately. Secondary right click/X, one action per fresh press. Movement and pause unchanged.
- None: hide shield binding from normal sortie prompts and show “No shield”; keep binding accessible in Settings for challenge-specific gear. Minimal: Shift and optional middle mouse default, remappable. Keyboard-only and two-button mouse-only normal routes remain playable even with no shield.
- Use effective action bindings everywhere rather than hardcoded button labels. Existing explicit custom bindings win; for an ambiguous legacy saved configuration treat it as customized rather than overwrite. Determine inherited defaults from existing binding serialization/version first. Stage a migration candidate, show conflict pair and proposed fix, allow keep/cancel/reset. Never bind one physical input to two simultaneous combat actions. Reset restores new defaults only after confirmation, and the old safe bindings are recoverable if saving fails. No migration of profile ownership/scores for mere controls.
- Preserve immutable launch rule, gear, field and Retry context. A versioned profile migration only if required by actual format; older profiles should launch with equivalent explicit custom mappings. Do not reinterpret a remapped right button as secondary if the player intentionally assigned it to shield. On launch, focus gain, Settings close, remap, Retry and pause resume require fresh release/press; avoid leaked secondary or primary toggle from navigation.

**Utility reconciliation matrix.** Current effects are retained in legacy challenge rules. For a Minimal campaign, proposed first design jobs below are alternatives to be approved, not additional stacking upgrades. For a None campaign a shield-dependent item becomes challenge-compatible only until the approved non-shield redesign exists; never silently invalidate owned items or present them as effective in that route.

| Stable utility | Current identity | Minimal proposal | None migration proposal |
| --- | --- | --- | --- |
| Standard shield (starter) | Rechargeable defense | One standard charge, 120 ms initial window | Starter empty defense slot; same saved identity, explicit no-active-defense description |
| reflection_lens | Longer reflection window (180 ms), shorter hold | 180 ms reflect inside same charge, no extra charge | Explicit loaner/challenge role; normal alternative requires separate distinct active utility design |
| vector_lens | Aim-directed return, shorter 80 ms window | Aim-directed reflect, 80 ms, same charge | Challenge role; preserve direction/mastery and owned ID |
| warden_shield_core | Longer hold, slower recharge | Longer finite arm window only (e.g. 500 vs 350 ms if timed variant chosen); no second save | Challenge role; no invisible health bonus |
| induction_coil | Doubled return damage, increased absorb cost | Doubled eligible return damage, shorter reflect window (e.g. 80 ms), one charge | Challenge role; no global attack buff |
| flux_regulator | Timed-reflect refund and changed recharge delay | On successful intentional reflect, show a conditional recovery opportunity at next authored recovery beat; at most one, never same-step refund | Challenge role; no automatic replacement charge |
| quick_charge_cell | Lower capacity, faster recharge | Candidate only if finite re-arm/refill is adopted: shorter re-arm after a missed tap, not passive energy; otherwise hold as challenge-only | Challenge role; no passive regeneration |
| engine_accelerator | +25% steering and standard shield | Identical steering, follows same selected defense rule | +25% steering unchanged; remove shield promise from campaign description |

Minimal proposals involving a timed arm are contingent on that specific variant winning; if the plain One hit wins, avoid meaningless timing effects and keep the affected gear explicitly challenge-only pending new designs. Avoid several utilities solving the same problem under different names. If None wins, review every challenge-only item before a general rollout and choose whether to retain a restricted challenge use, convert to a separately approved utility (e.g. movement/repositioning, precision or recovery choice), or leave legacy mode accessible. A complete public utility catalog must communicate availability in Hangar, comparisons, presets and briefing; a selected unavailable item has an explicit prompt and user-selected compatible replacement, not a fictional combat effect. Preserve all stable IDs, earned ownership, old cosmetics and records.

**Reflect goals:** Return Fire and Event Horizon Remix Return Path must remain reachable under explicit, announced legacy shield or minimal loaner rule (if the exact existing objective remains achievable). The challenge rule is part of the launch/Retry snapshot, even with an otherwise None campaign; it never grants ownership or changes another sortie. Preserve objective ID and banked credit when behavior is unchanged. If a replacement is needed, document v2 completion event, migration of already banked records, exact old objective availability and compatibility test before removing old rule. Mark existing shield-refill pickups with a new authored purpose or remove them only after checking wave rewards, carrier salvage and clearance. For None, omit shield meter and meaningless refill text; for Minimal show Ready/Armed/Spent and remaining charge, timed reflect state if used, muted/high-contrast feedback, real loss cause and actual available action. Update field guide/controls/briefing/Hangar/Results together with the public implementation PR, not ahead of it.

### 5.5 P01 — earning power, protected floors and weapon roles

Keep the user-approved split: absolute protected floor F, effective temporary tier T, maximum C for that sortie. Start F=T=1. A once-only authored milestone raises F and sets T=max(T,F); it does not add a free tier to a stronger player. Earned +1 changes T=min(C,T+1). An accepted nonfatal life-loss hit removes at most one temporary tier: T=max(F,T-1). A shield save/invulnerable contact does not reduce a rank; fatal results follow existing terminal semantics. A capped pickup retains existing capped-score treatment when applicable. Clear/beat credit is queued and settled after existing damage/pickup resolution; duplicate credits, enemy farming, pauses, menu transitions and Retry cannot carry rank forward. A new sector and full Retry reset both numbers to 1. No durable grind currency or saved weapon-level increase.

**Rollout order:** first public decision for the two GF05 pilot weapons only on a selected route, not a blanket cap change. All other primary slots must either have explicitly approved behavior profiles and equal progression opportunity for that route, or continue in a clearly labeled internal fixture; never launch a public route where one weapon receives ten ranks and other equipment is silently inferior. Secondary/utility equipment keep distinct charges/roles; don't implement their own ladders unless independently justified.

**Earning sketch for authoring** (targets, not proof):

- Orbital: retain three-tier floor trial as recovery control. Bastion Lane grants floor 2 once. Compare floor 3 only at Center Flanks; if clean play is indistinguishable, keep 2. Survey each existing recovery offer before adding any automatic credit; nine ordinary waves can spread guaranteed progress without dropping +1 every few seconds.
- Dead Colony, Crimson Nebula, Hive, Event Horizon: author per-route milestones with actual encounter IDs: early meaningful threat resolved, middle multipart/formation decision, last pre-boss true clear. First paper budget for an expanded route: nine available increments total from start 1 (six guaranteed, three optional), floor milestones 2/4/6, typical entrants around 7–9, all clean up to 10. Assign offers to real existing movement lanes and leave at least one reachable dodge-first alternative; no forced detour into an unavoidable lane. Shorter or denser routes may need fewer milestone steps or different distribution, not artificial waiting. Belt/remixes retain their independent records and existing goals; do not auto-enable a campaign earning schedule there.
- Final Armada: reuse real GF06 Picket/Relay/Fleet beats, opportunities and clear credits. Keep the actual paper-to-live traces 4/7/10, 4/6/9, 4/5/7 and rough 3/4/6 vs control 3/4/5 as reference. No new credit simply because final boss duration is long; balance boss at Tier 8 before public release.
- Tune toward typical rank 8 and headroom 9–10 without requiring perfection to reach useful power. Five exploratory sessions can expose unclear offers and unfair loss but cannot establish a population percentile; publish distribution from larger real samples when available. Rank 11–15 is an expert-mode proposal, not normal campaign balance.

**Behavioral ladders:** GF05's Pulse and Plasma Spreader 1–10 remain the reference, not a universal damage multiplier. Author an explicit profile per remaining public primary using its existing purpose: Flare's split distance/timing, Threadbeam's precision/ramp, Crossline's alternating coverage, Warden Plasma Cannon’s heavier, tighter volley. For each rank 4–10 define one visible timing/pattern/coverage behavior (e.g. a slightly more useful split, follow-up burst or tighter lane), a trade-off and a bounded projectile or hit budget. Preserve legacy 1–3 exactly, preserve unique roles, snapshot launch payload/speed/range/pierce/split; no mid-flight changes or duplicate damage when tier changes. Never give precision gear free wide coverage just because it has ten levels. Use per-weapon authored profiles instead of assuming every emitter supports the Pulse stream. Accessibility at 175% and reduced effects must still show actual tier/F and distinguish hostile shots. The exact ladder for a non-pilot weapon is reviewed before its source PR, not invented by a broad cap migration.

**Initial reviewable rung sketches for the four remaining primaries.** These are explicit paper configurations to compare in P01b; exact firing budget is subject to that weapon's isolated comparison and a new design approval, particularly Warden's three-unit payload. Keep existing tiers 1–3, including Flare's 224 px split at ±15° and 0.25/0.20/0.15 s intervals; Crossline's alternating 9°/12°/15° at 0.125 s; Warden's tight 1/2/3 parallel projectiles, payload 3 and 0.25 s cycle; Threadbeam's existing ramp and target eligibility. Use independent counters per sortie and reset on Retry. Every proposed row differs from the previous in an actual observable way.

| Tier | Flare Cannon (distance-split) | Crossline Cannon (alternating flanks) | Warden Plasma Cannon (heavy center volley) | Threadbeam (focused precision) |
| --- | --- | --- | --- | --- |
| 4 | Split at 208 px, ±15°, 0.15 s cadence | ±17° with 0.125 s cadence | Stagger third projectile 40 ms, same payload/volley count | Ramp max reached after 0.55 s instead of 0.60, retain rank-3 damage ceiling |
| 5 | Split 208 px, ±17° | Every fourth left/right pair includes a narrower ±10° shot replacing that pair's normal angle | 0.235 s cycle, retain stagger | 0.50 s ramp, cone narrows by 5° from baseline half-angle |
| 6 | Alternate split distance 192/240 px, ±17° | Pairs alternate ±17°/±12° on successive pairs; alternate left/right every shot | Tight inner pair then outer at 35 ms; offsets keep center lane | 0.50 s ramp; target range +8 px, same cone |
| 7 | 0.14 s cadence; retain 192/240 split | 0.118 s cadence, same paired pattern | 0.225 s cycle, retain 35 ms outer delay | 0.45 s ramp, same range |
| 8 | Every fourth projectile splits at 176 px with ±12°, others unchanged | Every fourth shot substitutes narrow ±7° lane on its scheduled side; no center burst | Every fourth volley uses compact three-shot alignment, not an extra shot | On exact same valid target, add capped 10% terminal ramp output, no additional multiplier on different target |
| 9 | After a real release of 0.20 s, first new volley splits at 160 px; other shots same | After 0.20 s real release, next shot starts on the indicated side with ±8°, then resumes alternation | After 0.20 s release, next volley third shot delay 15 ms; no free cooldown reset | 0.40 s ramp, narrower another 3° to preserve precision distinction |
| 10 | Alternate 176/240 px split and ±12°/±19° coverage; 0.135 s cadence | 0.11 s cadence; alternate narrow/wide pairs with next-side cue | 0.215 s cycle, retain three projectiles and periodic compact volley; no payload escalation | Same 0.40 s ramp; capped 15% sustained output over existing Tier 3 only, target range +16 px total; maintain same-target commitment |

Values above are proposals, not live tuning. Flare retains one parent→two children, no second split or inflated child payload; Crossline always alternates and communicates next side; Warden remains heavy but slow and narrow, so first measure the existing damage advantage and reduce the proposed gains if it trivializes B01; Threadbeam must reset ramp for target loss, valid mine interception or release as it does today, never jump to a new target at full ramp. Rank >3 must not use the current Threadbeam tier×damage calculation unbounded or index Flare's three-entry list. The Tier 3 legacy behavior stays exactly calibrated. For each weapon compare center boss, off-center formation and a low-power recovery path against Pulse/Spreader; use actual range, pressure and hit data instead of treating extra projectiles or faster cadence as inherently better. A rung with no detectable difference gets reauthored, not described as an upgrade. Only the approved profile table enters code.

**Public rollout stop:** no mandatory new gear, no forced optimal route, no objective/records reset, no Tier 10 requirement to beat an ordinary boss. Validate both starter and alternative gear at low/target/high ranks with actual reachable earning. If protected floors make hits irrelevant, lower/space the floor rather than removing recovery or adding health. If late-tier upgrades barely matter, fix the particular weapon/encounter before adding tiers 11–15.

### 5.6 Q01 — pacing, authored decisions and variety

A wave's last required enemy must either be actively dangerous, defend a valuable optional reward, or be able to exit so the next authored beat can occur. Do not conflate an active committed projectile, upcoming scheduled threat, required salvage carrier or physically threatening actor with a harmless escort.

Log at 60 Hz simulation or event boundaries: wave ID, timestamp of last meaningful combat decision, active threatening actors and committed hazards, future scripted event, required alive actor, carrier and earliest reachable next beat. Classify spans: danger (aim/move/timing matters), recovery (collect/brief breather), harmless search/wait. Flag >3 s continuous harmless wait for review; a deliberately telegraphed recovery beat may be exempt with reason. Compare the fastest legal kill, missed/late target, dodge-first/fallback and a build with opposite targeting preference. Report max and total quiet time, clear and reward outcome. Do not use a fixed “any enemy alive skips” rule.

Furnace is the first specific candidate: GF01 reduced fast wait 19.8 to 15.8 s. A proposed second timing candidate moves current warning/Wraith 17.5/20.0 to 13.5/16.0, preserves 2.5 s spacing, 4.0 s warning lead, 0.8 s active and original safe geometry. Run actual fast and late Rook paths before accepting; late Rook must still be avoidable alongside rail and Wraith. If it creates unfair overlap, retain 17.5/20 and consider a later separately designed event-triggered beat instead. For preexisting Split Brood disengagement, keep authored group ownership, committed shots and real score, no bypass of required carriers. Other waves only after measured evidence; no global shortening, no new content just to cover idle intervals.

## 6. Parked designs and boundaries (for later review)

These are intentionally **not** part of the proposed immediate implementation, but record a concrete starting point so the design is not lost.

| Idea | First isolated candidate | What it must prove |
| --- | --- | --- |
| Public Bullet Hell | One named standalone 60 s trial with existing authored moving safe gap, fixed entry gear and selected shield rule; independent records, unlocked only by explicit route decision | Readable patterns, reasonable dodging without defense dependence, voluntary repeat play; no campaign modifiers or expert rank migration |
| Authored wave variation | One representative existing wave, two authored variants (left/right entry or escort flank) with same reward, warning lead, required threat and safe routes; record selected stable variant in launch and Retry snapshot | Genuine different target/movement decision while Retry repeats the original setup; not unbounded random spawns or seed fishing |
| Expert tier 11–15 | Explicit additional behavioral profiles for one proven primary, isolated expert rule/trial, ordinary cap and balance unchanged | Distinct visible benefit for mastery, no inaccessible required campaign power, no projectile/readability regression; no permanent grind |
| Deeper secondary/utility paths | Compare an existing pair at equal primary tier; only propose alternate behavior when each offers a distinct situation | Choices rather than mandatory DPS/charge escalation; preserve stable IDs and saved loadouts |

Each later candidate gets its own design, approval, test and decision. Do not infer the parked list is an implementation backlog.

## 7. Evidence, release and guide maintenance

V01 human protocol: record candidate SHA/checksum, device/input/field, accessibility settings and prior shooter experience; neutral brief (“play as you normally would”), five exploratory sessions, first confusion point, self-described loss cause, actual chosen route, gear choice, voluntary replay and unprompted preference. Keep individual notes separate from aggregate conclusions; compare defense variants only after internal build verifies safe routes. Do not equate scripted success with subjective fun. Accessibility observations include text at 175%, muted warning, low effects/high contrast, fatigue and actual physical mouse/keyboard. Performance matrix is six sectors × two scenes × full/reduced (24 paired samples) on named Windows reference hardware, plus Wide/higher mode, Belt, Trials and display rollback. Capture median/p99 frame times and long-frame count, actual resolution/mode; set performance threshold against declared device target before measuring.

R02 rights: enumerate actual candidate PCK resources with pack path, source version/hash, creator, license/permission, required attribution, derivative linkage, inclusion reason and evidence location. Separate own art/audio, imported/derivative kits, generated assets, engine notices, and unused fixtures; unknown is not “licensed.” Owner verifies missing evidence; independently approved replace/remove/exclude PR then rebuild, recompute candidate hash and repeat inventory plus runtime regression. No tag or distribution until all release conditions are satisfied.

Field guide: update diagrams and explanatory text only after actual public behavior changes, clearly contrasting internal and public rules. Keep the current [illustrated field guide](../art/Starfall-Field-Guide.md) as the entry point; add visuals for core opening sequence, shield state transition, and floor/temporary rank examples alongside approved changes. No diagram should show an unshipped rule as playable.
