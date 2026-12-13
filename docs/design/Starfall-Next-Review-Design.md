# Starfall — next design review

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
