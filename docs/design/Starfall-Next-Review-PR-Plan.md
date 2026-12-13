# Starfall — proposed next PR plan

**Supersession notice:** [Core Rules PR plan](Starfall-Core-Rules-PR-Plan.md) owns the revised survival, adaptive drops, passive shields, controls/layout, utility/goal compatibility and public rollout. Do not execute obsolete S01 timed shield, hard-floor P01 earning, or dual-layout rollout cards. B01, P01b behavior profiles and Q01 are reused with new rule acceptance, not duplicated. Legacy candidate/test evidence remains intact. No new gameplay is authorized by this notice.

**Status: design proposal, not approved gameplay work.** R01 is the documentation handoff. The earlier implementation pipeline ends with GF06. Do not start the conditional PRs below until their named decision is approved; no public release, no global retune, and no new roadmap feature by default. See [next design review](Starfall-Next-Review-Design.md).

| ID | Owner / dependency | Scope | Output / advance rule |
| --- | --- | --- | --- |
| R01 | Documentation now | Visual explainer, evidence inventory, latest verified candidate link, grouped remaining-work audit, shield/controls and rollout proposal | Docs-only PR; accurate current-vs-internal labels. No gameplay, profile, tests, clocks, input changes or new implementation authorization. |
| V01 | Player and device evidence, independent of R01 | Exact current Windows build; five neutral human sessions; physical frame-time and settings tests | Evidence report with source/artifact, raw observations, settings, field/input and hardware. No claim of fun or FPS from CI. |
| R02 | Release rights inventory, independent of gameplay | Enumerate actual shipped PCK and map each resource family to rights/source/notice | Document unknown items and required owner confirmation. Remove/replace/exclude unresolved families in separately approved PR(s), rerun exact candidate and new inventory. |
| B01 | Conditional boss review after GF06 | Internal fixed-tier Command Bastion comparison: unchanged control vs one small local core/pressure or opening candidate | Pulse and Spreader at 6/7/8/10 both inputs, matched start/lives/charge/shield; one-life low-tier and strong high-tier routes. Log attacks seen, openings, per-opening hits, reposition count, actual damage, survival. Keep or revert based on evidence; no public/global balance changes. |
| S01 | Conditional shield design comparison | Reuse O02/O03 fixed comparison, plus one representative dense authored encounter with Current/Minimal/None and identical power/clocks | Counterbalance order and record actual reflect/absorb contacts, purposeful crossing, fallback decisions, deaths, readability, voluntary replay. No campaign rule change here. |
| S02 | Explicit choice of shield and control defaults | Internal two-button mapping pilot using chosen rule; left primary, right secondary, keyboard unchanged, optional Shift/middle active only where available | Preserve remaps and fresh-input semantics; conflicting bindings require explicit choice. Compare Hold/Toggle, remaps, Retry, focus, setting reset, mouse/keyboard, 175% UI, muted/reduced settings. |
| S03 | Separate campaign shield approval after S01/S02 | Author public shield and utility migration decisions, goal compatibility, pickups/prompts and Settings; preserve existing save IDs and banked objective/gear ownership | One or more scoped PRs with compatibility and rollback. Validate all 6 originals/remixes, Belt, O trials, mastery, Return Fire/Return Path, profile migrations and both fields/inputs. No rollout if a required route or goal becomes inaccessible. |
| P01 | Separate approval after B01 plus player evidence | Choose published route set and exact protected floor/earning budget; use GF04/GF05/GF06 evidence | Internal route-by-route trials first. Fixed-boss power and natural entry both viable. Explicit actual public cap/profile decision, not inferred from GF05. One weapon role/profile at a time; no unexplained global cap change, other weapons or expert rungs until approved. |
| Q01 | Evidence-driven pacing | One named problematic wave with measured quiet/blocker interval (Furnace is current candidate), matched fast and late paths | Same warnings, safe gap, required carrier and reward. If earlier overlap not safe, revert. Do not tune a whole sector or combine with unrelated weapon changes. |

The order is a recommendation, not automatic dependency on every prior line. V01 and R02 can be done without changing the game, and shield and boss comparisons can be reviewed independently. Do not count human test sessions or physical hardware checks as completed by code. R01 is the only immediately authorized documentation delivery; subsequent implementation needs a review decision.

### Merge and verification rules

Keep one code PR at a time, explicit exact-head tests and applicable Windows gate, no failed gate or blocking review merge. If Work/Codex is later used, honor the existing allowance thresholds; use Dot only when explicitly authorized. Verify tested source and candidate tree rather than confusing the tested head with the squash merge. Keep existing progression, profile and record IDs stable. Never weaken a positive regression check because a changed clock moved; move the test to the equivalent authored event and preserve absolute events and safety assertions. Retain captures and actual trace logs; label paper estimates separately. No release or tag until independent release gates are complete.

### Explicitly not in this queue

Public Bullet Hell, randomized/seeded waves, expert Tier 11–15, every other deep weapon ladder, additional modes or content, broad public progression and unconditional shield removal are parked design topics. A later proposal may specify an isolated candidate only after the current findings have been reviewed. The completed A–O/GF01–GF06 implementation remains the baseline.

## 1. Execution order and decision checkpoints

The table above is the overview. The detailed sequence below refines those identifiers without adding new authorized gameplay. A parent marked conditional is only a design checkpoint, not permission to start its descendants. No automatic progression past a checkpoint unless explicitly approved. R01 is complete (#128); R01 expansion is documentation-only.

1. V01 and R02 independent evidence, can overlap approved development; record incomplete physical/human/rights gates truthfully.
2. B01 and S01 independent internal comparisons at fixed inputs/power; share existing fixture and trace/report conventions, not mechanics. Q01 may proceed independently after its named candidate is approved.
3. Pick one shield rule and control mapping. S02 internal migration/control pilot; before S03 public use, approve the actual utility and goal decisions, not merely the mapping.
4. B02 (conditional public boss change) only after B01 plus selected defense cross-check. P01 may reuse the internal boss variant while authoring route profiles. Public progression cannot precede a viable selected boss, shield policy, all eligible primary roles, natural entry and player evidence.
5. S03 and P01 public exposure are separate review decisions. Re-run the exact candidate gates after both are integrated. R02/V01 release requirements apply to the actual new candidate; no earlier artifact is treated as proof of the new one.
6. Park public Bullet Hell, variants, expert tiers and additional ladders unless a new decision approves a bounded candidate. No GF07 or Phase P is silently created.

## 2. Detailed PR cards

Each card has a scope, implementation approach, positive checks and explicit stop. Where a task is internal-only, guard it against public Title/Sector Select/Briefing/Hangar routes. A shared implementation is acceptable only if the existing path remains equivalent by default. Names of proposed new fixture flags and report files are provisional; source is authoritative.

### R01 expansion | documentation (this update)

- Extend the same design and plan, preserving the status matrix and source evidence. Link them from the existing README entry, no new queue or duplicated roadmap file.
- Review actual production behavior against the proposal; validate links and that PR IDs and dependencies agree. No code/build/test changes. Complete when the docs-only PR is merged and both files are visible on main.

### V01 | human and physical evidence (not a code PR)

- Pin the latest exact Windows artifact via the candidate index. Create a session sheet and device matrix under the evidence directory; record five neutral real sessions, individual observations, input/field/accessibility choices, replay and discomfort. Record comparison variant order when evaluating S01/B01.
- On actual named reference hardware capture 24 six-sector × two scene × full/reduced cases, and separate Wide/high resolution, Belt and Trial/recovery cases. Include frame times, long frames, actual mode and driver/hardware. Do not schedule fictitious participants or count CI as a session; if unavailable mark blocked/unverified.
- Advance gameplay review with available evidence but keep public enjoyment claims and release verification open. Repeat affected samples with the exact selected candidate.

### R02a | PCK inventory and rights evidence (docs/report)

- Obtain exact inner ZIP checksum and packed resource listing, not only git tracked assets or credits. Include imported/derived assets, hidden resources and engine notices. For each family map pack path(s), original source/version/hash, owner, permission basis, attribution and derivatives. Identify unexpected fixture resources and unknown permissions.
- Output manifest/unknowns and proposed remediation list; owner verifies missing grant, no redistribution claim based on public availability. R02b only after a scoped approval.

### R02b | conditional asset remediation

- One coherent asset family or exclusion batch per PR. Replace with verified original/licensed material or exclude if truly unused; check import references, fallback and candidate UI. Preserve readability and no missing resource in exported pack.
- Rebuild exact Windows candidate, compare actual PCK listing to inventory, notices and checksum. Repeat affected capture and physical checks; no publication/tag on unknown rights.

### B01a | unchanged boss evidence

- Reuse GF06 fixed-tier and natural-entry fixtures; report exact baseline 16 fixed entries and existing GF06 traces. Extend trace if required to capture actual opening start/end, attacks, assembly/core damage, position and deaths; no changed clocks or tuning.
- Run two inputs × two primaries × four ranks (6,7,8,10) at matched three lives/field/charge/utility. Add one-life 6 and 7 for both inputs/weapons, report failures. Check trace instrumentation cannot alter game state; ordinary public Command Bastion remains original. Evidence-only if existing output suffices.

### B01b | internal exposure candidate

- Locate the Command Bastion exposure in the terminal/boss data path used by `game/combat/terminal_encounter.gd` and actual live sortie. Reuse fixed-tier fixture guard; define one local exposure variant, default off. First variant 50% measured existing duration subject to safe movement margin in design §5.2. Do not alter HP, all boss damage, general primary profiles, warning lead, other bosses or score. Preserve actual damage already accepted, terminal victory/salvage and same-step fatal tie behavior.
- Same matrix as B01a plus natural Pulse/Spreader 4/7/10, 4/5/7 rough and one-life low-tier cases; check core exposure/closure semantics and no phantom hits. Report openings, families, damage, raw time, movement and survival; native screenshots full/reduced/high contrast and representative Wide. Compare thresholds without treating them as engine-enforced. If failed, record outcome and compare one adjustment (35%/75%) only if approved; if lower tier is unfair, retain baseline.
- If B1 still yields no spatial choice, B01c is a separate conditional follow-up, not a second unreviewed lever.

### B01c | optional internal flank alternative

- Only if evidence establishes Spreader's spatial role is missing. Adjust one existing assembly/position in one existing family, leave HP, basic damage and current B1 result fixed. No additional enemy or mandatory gear. Match center vs flank strategy at equal ranks and inputs; verify ordinary Pulse route, safe reposition, unchanged recovery/salvage, and no new dead zone. Discard if change simply makes the boss longer or one route objectively dominates.
- B01 result report recommends baseline or selected candidate. Review required before B02; public game remains unchanged.

### S01a | comparable defense evidence

- Reuse `game/combat/active_shield.gd`, `trial_catalog.gd`, existing O02/O03 fixed fixture. Compare unchanged Current, One hit and None in Classic; add one fixed-power authored overlap (Fleet Gate or other named approved representative) guarded as internal only. Preserve identical actual wave timeline, gear, steering, tier, missile budget, contact/rail rules, pickups and field. Use two inputs × three rules × safe path and deliberate late/reflect route where applicable; record attempts, saves, failure and actual emitted hazards, including one-life and two-contact cases.
- Assertions: None never arms/absorbs/reflects/refills; existing One hit spends once, no passive regen; Current behavior unchanged; unblockable stays unblockable; same-step second contact uses ordinary hit rules; Retry fresh charge/rule, never leak rule into campaign. Old Return Fire and Return Path remain unchanged.
- Report quantitative trace plus neutral human preference when possible. A computer-only pass cannot decide “more fun.” Stop at comparison, not public removal.

### S01b | optional timed minimal refinement

- Only if plain One hit's indefinite armed hold remains a documented problem. Add isolated rule, not change O02. Implement named states Ready/Armed reflect/Armed absorb/Spent/cooldown; existing one-charge and valid-contact ordering, initial 120/350 ms and 500 ms missed-tap re-arm; release/focus behavior, no passive regen. Compare one fixed authored refill only as a subsequent single-variable iteration if approved.
- Test exact boundary before/at/after reflection and arm expiry, miss/cooldown, two contacts, release, held Retry, disabled action, visual text reduced/high contrast at 175%. Same safe/late traces and player comparison; keep or revert. Do not combine utility tuning with this rule trial.

### S02 | two-button controls and migration pilot

- Inspect `game/project.godot` default action entries, Access autoload/Settings remap persistence, sortie secondary held edge and active shield handling. Establish whether legacy saves distinguish defaults from explicit input. Implement internal selected rule mapping (primary button 1/Space, secondary button 2/X, optional shield button 3/Shift), with fresh physical release/press guards for each action. Preserve Hold/Toggle, remaps, and Settings control focus. If default schema cannot distinguish custom mappings, preserve legacy entries and present a migration choice; no destructive blanket reset.
- Build a read-only proposed migration and confirm/cancel before writing; explain conflicting actions, rollback on failed write. Test untouched default, explicit right-as-shield, custom left/side-button, same-button conflict, keyboard-only, mouse-only when None, previous profile/invalid mapping, controls reset, failed save and cold reopen. All enabled action labels from current binding; no double event/shot/arm on held click across pause, focus loss/gain, settings, Retry, confirm or toggle. Run real title→Settings→launch→Pause→Retry, two fields, max scale/muted. No public defaults switch in this pilot.

### S03a | shield and utility compatibility design lock (docs/evidence)

- After explicit choice (None vs approved Minimal), approve a complete route/rule table and each stable utility in design §5.4. Enumerate shield-refill resources and tutorial/UI references; map all to keep/replace/remove with reason. Enumerate Return Fire/Return Path and any recovery/reflect-dependent mastery/gear event. Preserve current save IDs, scores, cosmetics and ownership, and challenge availability. Specify new profile version only if format needs it; record migration from every supported old version.
- Stop if any utility lacks a truthful role or route/goal becomes inaccessible. Keep old rules until explicit compatible design accepted. This is a prerequisite, not a gameplay PR.

### S03b | immutable rule and goal compatibility

- Introduce selected rule only behind route policy/guard; keep public default Current until S03d. Reuse LaunchContext trial snapshot: explicit legacy/loaner when a reflection objective is selected; preserve exact versioned completion/banking, no free ownership, no changing an already launched/Retry snapshot. If behavior changes, separate approved objective version migration, preserve all recorded old completions; test lost save/Retry Save, old v3 profile, remap and relaunch.
- Verify actual Return Fire hit and Return Path designated reflection in both inputs/fields with compatible gear; normal clear without objective, defeat, replay, fail save, retry, bank once and old banked credit. Test challenge-specific rule cannot leak to normal sortie or alter ownership. Keep all existing tests positive.

### S03c | utility and authored recovery reconciliation

- Implement approved distinct jobs from S03a, only selected rule, preserve Current variant's old behavior. Review each utility in Hangar comparison, ownership, rewards, slots, presets and explicit unavailable selector. No recharge stats on a batteryless rule. Any challenge-only gear is explicitly selectable and explained in compatible modes, with user-chosen alternate on incompatible route. Engine Accelerator same movement boost, correct description. No deletion of saved IDs or invented stack bonuses.
- Replace/relabel/remove authored shield refills only in selected rule per inventory; assert original score, clearance, carrier recovery and independent missile pickups still correct. Capture Ready/Spent/No shield, reflect/absorbed/life-loss reason, binding-aware prompts and correct fitting. Validate all eight utility IDs and every original shield-related goal, legacy profile migration and rollback, both inputs and fields. If None wins and new non-shield utility design is needed, do not implement guessed replacements.

### S03d | public rule and input default switch (separate approval)

- Wire the verified selected campaign rule and S02 mapping; ensure all briefing/Settings/controls/reset/HUD/Results/tutorial and guide copy reflect real rule. Use one atomic default migration with explicit conflicts; keep old challenge snapshot and legacy compatible path. No new mode, shield recovery random drops or progression tuning here.
- Exact full Windows gate with six originals/remixes (both fields and inputs), optional Belt preserve/destroy, all three trials, six objectives, gear unlock, profile migration/backup/corruption/failure, both fire styles, 175%/mute/reduced/high contrast, safe gap/damage feedback. Reproduce actual starter clears without relying on removed shield; accessible two-button controls and keyboard. Record any previously dependent routes and fix only approved local geometry if blocked, otherwise stop/revert public switch.

### B02 | public Command Bastion (conditional, after B01 and chosen shield compatibility)

- Publish only reviewed B1 or B2 selected boss tuning. Same baseline approach for public three-tier cap: confirm starter/Tier 1–3 routes viable before changing public boss; if not, keep old until P01 public profile rollout can safely be atomic with boss change. No unrelated boss HP changes.
- Repeat real original finale and separate remix; all attack families, actual salvage/terminal rules, no mandatory alternative weapon, both inputs/fields, selected defense policy and legacy challenge compatibility. If public boss relies on higher tiers, B02 and P01d must be one atomic exposure PR after independent internal checks, not two partial public migrations.

### P01a | route-specific earning and protected floor authoring

- Reuse `game/combat/run_state.gd`, `finale_progression.gd`, GF04–GF06 end-of-step credit/floor semantics. Build a data table of per-route actual wave/beat/offer/floor IDs and version, under an internal guard. Start Orbital and Final Armada; paper trace all proposed routes before implementing other rows. No global cap, no profile rank field. Offer at reachable authored place/time, expire at clear, fallback beat once even when threat interrupted early. Do not stall wave for offer.
- Verify at/below/above F, capped pickup, repeated/duplicate credit, queued clear + accepted/fatal contact, restored lives not granted, shield/invulnerable no tier loss, terminal tie, Retry/fresh start, actual pickup in-flight and cap behavior. Reproduce GF06 trajectories and GF04 matched rough/clean. Native labels show effective/protected ranks at max scale with high contrast. Record per-route traces, compare rough and missed pickup; no population claims.

### P01b | remaining primary behavior profiles (one primary per PR)

- After design confirms the primary role and exact 1–10 profile table, implement in existing firing path with per-launch immutable payload and role-specific tests. Reuse GF05 `game/shared/deep_weapon_profiles.gd` and `projectile_stream.gd` only where mechanically applicable; beam or alternate emitter needs its own explicit profile, not a generic DPS multiplier. Retain prior three tiers, current fitting/appearance and existing weapon jobs. One PR per remaining primary; only activate profiles in explicit internal route fixtures until all eligible primaries are ready.
- For every rank compare actual cadence, visible pattern, travel/coverage, distinct behavior from adjacent rank, bounded projectile/hit counts, eligible-target/armor/carrier/boss edge cases, no mid-flight changes, split/pierce/beam cancellation, fresh press/Retry. Compare at least starter and named alternatives at same tier on relevant real route. Captures normal/reduced/high contrast. Keep standard secondary/utility behavior; separate approval if expanding their paths. Do not author expert ranks.

### P01c | internal route and boss balance integration

- Combine approved profiles and route tables with selected internal B01 variant and chosen defense rule under fixtures, keeping normal public path unchanged. Test actual natural ranks, not only fixed setup: clean, missed optional, two accepted hits plus miss, one-life recovery, dodge vs interrupt, alternate weapon. Both inputs/fields; route milestones and carrier salvage should still work with altered kill order and projectile timings.
- Confirm target 8, headroom 10, viable low tier and meaningful tier advantage; test each original with starter/different role at low/target/high. Schedule real player review where possible, record actual distribution. If another route needs different credit distribution, author just that row and rerun. No published cap if any eligible weapon lacks comparable opportunities or boss forces gear. Stop for explicit rollout decision.

### P01d | public progression exposure (separate approval)

- Switch only the selected complete public original route set to approved profile/earning data. If scope is single route, maintain labeled cap/explicit rules for other routes; no invisible disparity among selectable primary gear. If B02 requires this update for starter viability, include selected boss in the same public-exposure PR after internal review. Keep route unlock, mastery/remix/Trial records, save and recovery semantics. All tiers reset on Retry/new sortie; no durable rank/migration bonus.
- Run full extracted-Windows gate and actual title/hangar/briefing → original clear, starter and alternatives, low/high natural entry; repeat all unaffected remixes/Belt/Trials and legacy fixtures, UI and both fields/inputs. Record exact cap in guide and Results, do not claim new tiers on unsupported modes. Re-evaluate human/physical/packed rights gates for candidate. Roll back cleanly if public starter route fails or per-weapon identity collapses.

### Q01a | measured pacing trace

- Evidence-only if existing instrumentation suffices; otherwise small trace-only fixture. Log live/scheduled/committed blocker intervals with reason under normal authored rule, time since relevant threat/decision, reward and clear. Compare starter fast and late, alternate weapon, interrupt vs dodge; both inputs. Flag continuous >3 s quiet search, not deliberate recovery or active warning. Prioritize Furnace 15.8 s quiet and report named next candidate(s) only if actually measured. No global pacing knob.

### Q01b | one authored wave change

- Furnace candidate first if approved: warning/Wraith 17.5/20 → 13.5/16.0, preserve existing 2.5/4.0/0.8 spacing/lead/active, rail geometry, Rook, reward and score. Compare fast-kill quiet time and late overlapping Rook with viable safe route in both inputs/fields, no shield reliance, actual emitted threats and carrier/clear. If overlap is unfair or timing loses a real choice, restore current GF01 values. Other waves require their own measured card (e.g. eligible passive escort disengagement only for its authored group, no counted kill).
- Each wave is a small PR, not sector-wide retune. After merge update exact authored-event regression checkpoints, retain safety assertions and report actual quiet time before/after. Reuse Q01a trace; stop when no meaningful measured target remains.

## 3. Shared regression and acceptance matrix

| Category | Required success | Applies |
| --- | --- | --- |
| Internal isolation | Normal public route retains current rule until named exposure; internal fixtures not exposed via Title/Briefing | B01, S01, S02, S03b/c, P01a–c |
| Live route | actual launch, beat, movement, damage, clear/defeat, Results, Retry; both inputs/fields when public | every gameplay PR |
| Combat accounting | actual emitted warning/attack, accepted hit, damage, life, carrier/salvage, score; no phantom kill, no weakened assertion | B/S/P/Q |
| Persistence | stable IDs/records, old profiles, explicit remaps, atomic save failure and Retry Save, cold restart | S02/S03/P01d, public B02/Q01 if affected |
| Accessibility | 175%, muted, reduced flash/shake/effects, high contrast, binding-aware prompts, physical readable tells | B/S/P/Q where relevant |
| Candidate | Godot 4.7.2, focused source gate, exact-head applicable Windows gate and artifacts; compare exact checkout, report skips and candidate checksum | each gameplay PR |
| Human and physical | neutral real sessions and actual reference hardware, not substituted with CI | final design decisions and release |
| Asset rights | verified packed inventory and source/permission evidence plus notices | release candidate and asset change |

Common report rows: PR/head, case/variant, route/wave/field, input/loadout, elapsed sim time, life/charge/effective tier/floor, visible/committed attacks, reason for any failure, screenshot/trace artifact, expected vs actual. Keep negative outcomes; use same baseline settings. Make one scoped code PR at a time; while CI runs, next approved independent preparation may occur but it must not be published over a failing prerequisite. Use existing allowance/authorization rules. If failed gate or blocking review, fix within authorized scope or pause and report; no bypass, no force push. Documentation-only PRs use link/consistency/diff review and do not claim gameplay verification.

## 4. Parked follow-on PR templates (not active)

- **X01** internal public-mode proposal for Bullet Hell: reuse fixed comparison, one selected moving-gap pattern and separate record/launch snapshot. Approve access rule, reward and defense policy first. Internal feasibility, human fun, independent record and accessible warning review; **X02** public exposure only if chosen. Don't introduce expert ranks in the same implementation.
- **X03** one two-variant authored wave: immutable variant ID at launch/Retry, both variants same required rewards and safe routes. Check deterministic Retry, every approved input/field, no record corruption, distribution/choice in actual repeated sessions. No global random generator/seed farming; public enable separate.
- **X04** isolated expert ranks 11–15 for one proven primary: explicit behavior table per rung, separate expert entry rule, no normal campaign cap/balance change. Positive mastery earning, bounded projectiles and readable threats; separate review before public. Other ladders each require documented role and implementation card.

These are design placeholders. The next review can reject, retain or refine them without reopening the completed implementation queue. None is automatically started when another PR merges.
