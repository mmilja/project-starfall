# Starfall — playability and progression: consolidated design-to-implementation roadmap

**Dec 14 completion update:** Historical 60-card baseline, not the current implementation queue. C01–C24/E01–E16 are now merged and technically verified; C25–C30/E17/M01–M13 are replaced or revised in the [active completion PR plan](Starfall-Completion-PR-Plan.md). The [completion design](Starfall-Completion-Design.md) resolves the owner's final choices. Do not execute obsolete Trial-first sequence or treat the original 60 count as the revised remaining count.

**Status: proposal, not active implementation.** This plan reconciles [Core Rules PR plan](Starfall-Core-Rules-PR-Plan.md) with five new detailed designs: [utilities](Starfall-Utility-Redesign-Design.md), [enemy/boss balance](Starfall-Enemy-Boss-Balance-Design.md), [fair rewards](Starfall-Run-Reward-Design.md), [campaign progression](Starfall-Campaign-Progression-Design.md), [first-run teaching](Starfall-First-Run-Design.md). User agreed to single-ship tier-as-health, adaptive upgrade rarity in both directions, passive stackable shields, randomized waves/fixed gates, ramp with plateau/grouping changes, reroll Retry, both automatic and optional equipment progression, separate expert/Bullet Hell. Single public layout recommended Classic; final layout choice, cap/entry/curve, actual utility effects, scores and experimental values subject to review. No implementation is authorized merely by merging plan docs. Completed A–O/GF work remains actual Legacy baseline. Prior proposals and tests are not discarded; this crosswalk supersedes conflicting planned assumptions and avoids building an old rule only to replace it.

## 1. Count: 10 umbrella groups, 30 core/route cards, 17 equipment cards, 13 optional mode cards

Count a planned **implementation PR card** only when source or test work might be required; evidence-only human/physical/rights, design review, docs PRs and candidate publication decisions not counted. One PR per numbered card is the reviewable default, not a command to execute or an invariant total. Conditional candidates may be rejected, combined when they share an atomic public exposure, or need an extra targeted corrective PR if actual evidence fails. The five follow-up topics fit within these 10 groups, not five parallel duplicated implementation roadmaps.

| Group | Proposed code PR cards | Count | Classification |
| --- | --- | ---: | --- |
| 1 Core damage + passive shield | C01–C02 | 2 | foundational |
| 2 Adaptive weapon loot and new attempt seed | C03–C05 | 3 | foundational |
| 3 Primary 1–10 profiles and boss evidence | C06–C11 | 6 | foundational / reviewed boss local candidate |
| 4 Single layout, controls/HUD, tutorial | C12–C14 | 3 | core |
| 5 Scoring, profile/goal, campaign handoff | C15–C18 | 4 | core; no competitive leaderboard |
| 6 Randomized pressure director | C19–C23 | 5 | core variety |
| 7 Cohesive pilot and six-original public rollout | C24–C30 | 7 | separate exposure decisions; one route at a time |
| 8 Expert and Bullet Hell | M01–M13 | 13 | optional separate modes, not core campaign prerequisite |
| 9 Secondary and utility specializations | E01–E17 | 17 | detailed full catalog; compatible utilities/headcount decisions can be required before C25 |
| 10 Final candidate/release acceptance | review/evidence only | 0 | separate human, physical, asset rights and release decision |
| **Total defined** | **C01–30 + E01–17 + M01–13** | **60** | **30 proposed core cards, 17 equipment cards, 13 optional mode cards** |

My recommendation: get the 30 core/route cards and necessary selected Normal utility roles into coherent shape first, without starting all modes. If full 17 equipment cards are executed, 47 cards before modes. The separate 13 mode cards make the upper defined count 60. An approved card may end with “not useful, revert/retain baseline”; no obligation to code every variant. If all six old remixes, Belt and three ordinary Trials later need full Core migration beyond compatibility checks, explicitly add one per remix (6), one Belt (1), and one Trials rules batch (1) = up to 8 new conditional cards, not included in 60. Optional local score leaderboard parity publication, additional bosses/assets repairs or new Bronze/Silver cosmetics remain separate decisions/evidence, not silently counted. Exact count of merged PRs will depend on gate results; no duplicating X03h/CR07c or U09/CR06.

Dependencies: C01–C05 enable isolated mechanics; C06–11 primary/boss; C12–14 selected layout and first-run UI; C15–18 score, utility compatibility/goal and campaign table; C19–23 randomized generator/profile integration (static pricing/planner may be done independently of gameplay); C24–30 approved real route exposure. E01–08 secondary and E09–15 utilities under internal, selected utilities required by C17/C25 can be accelerated before public; E16 pair balance/E17 separate public specialization only after verified route/gear. M01+ must wait for C01–11, approved mode policy and actual Core tests; M11–13 depend on C19–23 measured generator/time contract. Do not start Expert/Bullet Hell to justify unproven Normal. No broad automation unless scope expressly approved. 

## 2. Core damage, drops and primary balance (C01–C11)

| Card / reuses | Scope and actual gate |
| --- | --- |
| C01 = CR02a | versioned CoreV1 alive+tier state; internal T3→2→1→fatal, no hidden lives/floor, stable accepted damage event, terminal precedence, actual all-source duplicate handling. Legacy exact. No UI/public switch. |
| C02 = CR02b | passive stack start0/max candidate3, pickup +1, shield first, all normal contact after actual hull geometry; short grace, same-step damage-before-pickup, legacy reflect unchanged. Test actual rail/tether/curve/mine/dive/boss, stack/overcap/death, reduced UI. |
| C03 = CR03a | immutable E curve/drop opportunity schema, quantized p0/k/p_min/p_max, deficit pity, independent keyed RNG, pure probability/cap tests and paper model. |
| C04 = CR03b | actual authored drop tokens, eligible actor/clear fallback, one pending item, safe pickup/expiry, no kill farming, real end-of-step rank-health/drop cases. Shield/missile/gear recovery separate. |
| C05 = CR03c | independent attempt enemy+loot seeding, fresh public Retry and explicit internal debug reproduction, freeze Retry Save, real fresh input and reset; fixed authored pilot gets fresh loot without pretending wave varies. |
| C06 = CR04a initial | existing GF05 Pulse/Spreader 1–10 under Core fixture, natural and fixed power, low tier critical/high shield stack/buffer, exact actual shape and recovery compare, no extra life. |
| C07 = P01b | Flare Cannon actual explicit rungs 4–10, legacy1–3 exact, split once launch snapshot, distinct use, bounded projectiles. |
| C08 = P01b | Warden Plasma Cannon 4–10, narrow heavy cadence, existing payload, compare center boss without dominance. |
| C09 = P01b | Threadbeam 4–10, same-target ramp and mine eligibility, no unbounded tier multiplier. |
| C10 = P01b | Crossline 4–10, alternating lanes and true next-side cue, no generic free coverage. |
| C11 = CR04b/B01 + BG01 | matched actual Command Bastion and natural entry under Core vs Legacy baseline. One reviewed local exposure or flank candidate (no duplicate B01 code); T1/3/6/8/10, S0 and stack, both inputs Classic; actual attacks/openings/damage and recovery, not old three-life traces. Keep/revise only if both low/high viable. |

Each code card exact Godot + relevant extracted Windows gate before next merge, no automatic public cap. Source-specific terminal tie/achievement proof and fresh input checked; old histories unaffected. If future approved expert cap and ordinary 4–10 tables differ, isolate one additional authoring card per primary only when actual data warrants. No hidden adaptive difficulty.

## 3. Layout, controls, tutorial, scoring and progression (C12–C18)

| Card | Scope / integrated design work |
| --- | --- |
| C12 = CR05a | confirm single layout before exposure. Classic candidate same world/steering coordinates; remove Wide from new rule only, preserve old Wide records and Legacy fixtures, actual fullscreen/borderless/resizable/max UI. Internal display/revert and profile migration proposal, no public switch. |
| C13 = CR05b + RS03 + ON01 | new Core HUD/feedback, passive pips and T1 critical/cause, left/right primary/secondary and Space/X, no active default, actual remap conflict/fresh press/Toggle/focus safety. Results compact normalized grade and pending/save states (score engine in C15, use real adapter before exposure), New variation vs Retry Save. Binding-aware teach strings and focus. |
| C14 = ON02–03 | actual optional Learn to fly sandbox/first-run briefing, real move/fire/charge pickup/absorb/rank loss/+1/rail proof, no persistent reward, skip and return, versioned seen not mandatory, never auto-launch, mode discovery only after valid public approval. Internal guard until rollout, no duplicated combat. |
| C15 = RS01 | immutable versioned ScoreContract actual X/Y/boss proof and fixed 500+350+150 formula; 0/1/2/6+ accepted contacts (shield impacts count), unscored valid clear if evaluation metadata invalid, no individual enemy/pickup score effect; generated parity still unverified no best enabled. |
| C16 = CR06b + RS02 | frozen outcome transaction, selected real survivor, actual earned carrier, stable ownership/versioned goal, Core record container/legacy archive and attempt summary. Duplicate/failed write/Retry Save, same-step death, earlier confirmed win, gear snapshot, cold restart and old Wide, no rank/HP saved. |
| C17 = CR06a/c + U01/U09 compatibility | legacy reflect Return Fire/Return Path/Prism Veil, Core no-unshielded-damage Saffron/Thread version, preserve actual reward IDs, compatible utility availability and old preset migration, replace authored battery refills under Core with real finite shield pickups. Do not implement all eight utility behavior profiles in one migration; E09–15 are separately reviewed role cards. |
| C18 = campaign CP01–CP03 | route contract, actual recovery target selection in briefing, all original prereqs/optional remixes/Belt, existing banked first clear Continue focus + Compare Recovered Gear/Hangar, no auto-equip or score gate, accurate reward missed/part destroyed/already owned, durable unlock independent of rank. Link to C16 transaction rather than duplicate. Real launch/defeat/save-fail/clear/Retry and legacy history. |

Evidence ON04 human comprehension/replay, V01 actual device, R02 asset rights are separate not counted as code PRs. C13 may need score adapter stub internal only; C15 before actual public results. A tutorial never gates unlock. A lack of compatible utility/goal blocks public exposure even when core damage works. 

## 4. Randomized encounter director and per-route rollout (C19–C30)

| Card | Scope / gate |
| --- | --- |
| C19 = X03b | source-calibrated pressure catalog, integer quarters, enemy type/HP/route/actual warning durations, nonlinear pair/interaction/branch/max, time/path safety separate from BP. Static unit proofs and named illegal overlap rejection; calibrated route reference, no generic 30 or width-based scaling. X03a data and ramp review evidence prerequisite. |
| C20 = X03c | versioned deterministic planner using exact feasible tranche fills/mandatory gates, weighted soft allocation, seeded selection, finite fallback, preserves recovery/teaching. 1000 seeds property check, identities/cost/failure, no player-health adaptation. |
| C21 = X03d | Core live guarded manifest assembly WaveDirector real resource/events, namespaced linked IDs, commit/settle exact BP, preserve real danger until safe boundary; actual gate/terminal, early/late/branch/death; no new spawner. |
| C22 = X03e | calibrated Dead Colony Classic pilot template library with actual gates and salvage; safe variations and overlap, actual seed matrix plus timed safe crossings, quiet span and role differences. Internal first. Reference values source-derived, calibrate v1 total/density/peak using actual route times and Core survival. |
| C23 = X03f | rank-health/adaptive loot expected trajectory and fixed opportunity ledger integrated in manifest, same token availability across equivalent seed, independent enemy/loot RNG, always fresh Retry; score contract and bank adapter reuse C15–18. Reproduce internal exact seed only; no public same-seed mode. |
| C24 = CR07a/BG02 | cohesive internal real route pilot(s) with all eligible primary options, passive stack, chosen controls/layout, recovery/terminal, reward/score, teaching and legacy compatibility. Actual low-rank T1 death/recovery, high tier and stack, clustered hits/miss, optional alternative, no actual active shield. Human/physical findings required for public review; no shield pickup mandatory. |
| C25 = CR07b | separately approved selected public Core pilot, coherent atomic exposure (health/loot/controls/HUD/layout + rewards/score/route), use compatible utility list, no score gate. Exact Windows gate. Core default only if explicitly selected; otherwise clearly labeled replay or preview. |
| C26–30 = CR07c/X03h/BG03 | five remaining original route exposures **one per card**, source gate/teaching/recoveries, density ramp/plateau, real low/high rank and boss role/timing, same pressure independent of T. Choose pilot route order based on actual trial results; recommended Orbital/Dead Colony/Crimson/Hive/Event Horizon/Final Armada sequence for first public campaign after one selected pilot. |

No repeat of Q01 measured tracing/retune; include a focused local adjustment only if actual evidence merits, otherwise add no change. Separate optional Belt/remix/trial public Core variant cards only if separately approved; Legacy existing original clear/remix/Trial compatibility required now, banked records not removed. Developer mode exact reproduced manifest no banking, public fresh seed always. Once pilot/route selection changes, recompute actual count (C25 selected initial one, C26–30 remaining five, no hidden seven global switches). Exact candidate roll back if starter incompatible, required gear missing or objective impossible.

## 5. Equipment specialization (E01–E17)

E01 shared secondary milestone/rank/path ledger and Missile Burst stock comparison/internal candidate (X05b), exact charge/travel/tier/seed and fresh input. E02 Sweep Disc, E03 Warden Rack, E04 Relay Pod, E05 Rail Capacitor, E06 Interceptor, E07 Signal Dart, E08 Anchor Shot: one explicit reviewed per-module rank/branch table, actual launch snapshot, hit/range/charge eligibility, bounded projectile output, unique decision, no extra health/auto refill or score. Use prior equipment design only where compatible with Core. 
   
E09 U02 shared utility profile and Standard Rig plus Engine Accelerator if compatible with existing steering adapter (split Engine into extra card only if actual independent work prudent). E10 Focus Lens, E11 Vector Lens, E12 Shield Carrier Core, E13 Induction Coil, E14 Flux Regulator, E15 Supply Cell: one per approved role, actual catalog ID, appropriate compatibility to explicit selected primary/secondary profile, physical pickup or projectile/movement evidence, no active shield in normal, separate named Legacy challenge, no power/loot abuse, no extra drop probability or slot rank-health. U01 design lock and U09 public compatibility fit C17/C25. Alternative utility direction can be rejected without blocking previously banked ownership; choose complete normal role availability before exposure. 
   
E16 X05f combined equipment balance: compare stock and path extremes across low/target/high primary T, same seed/pressure/actual charges, shield pickups vs Interceptor/gear, no automatic rank health, no extra charge, no pair dominance. Reject overpowered/unused effects or modify one approved pair. E17 explicit public specialty exposure with Hangar availability/rule/role/branch/UI data, profile and actual record/goal compatibility, same starter viability. If E17 prerequisites already merged with C25 approved atomic public exposure, combine and reduce actual PR count; no duplicate switch. All equipment work needs actual gear path and hold/toggle/input tests; no new permanent rank saved, no normal gate requiring alternate gear.

## 6. Optional Expert and Bullet Hell modes (M01–M13)

Separate review after C01–11 and real Normal viability. X04 and X01–02 prior designs reused with Core survival, fresh reroll and one selected layout. 
- M01 internal Expert rule/entry/mark opportunity ledger fixed trial, compare T6/8/10 entry, cap15, single-ship low rank real recovery. No protected floor10, pressure independent, fixed or separately approved marks without double counting ordinary drops.
- M02 Spreader 11–15 actual behavioral profiles, natural mark wins/misses, real play after peak rank.
- M03 Pulse, M04 Warden Plasma, M05 Flare, M06 Threadbeam, M07 Crossline: one conditional expert primary profile per weapon after its normal 1–10 profile; exact approved ranks and safe role, no extra hidden health; all paper profiles may be rejected. No broad cap expansion.
- M08 public fixed Expert Trial optional after human evidence; ordinary clear prerequisite, loaner available, no durable power/mandatory campaign.
- M09 internal varied Expert comparison after C19–23, equivalent seed pressure/mark/recovery opportunity and fresh Retry, no favorable seed farming.
- M10 public varied Expert only if M08/M09 approved; distinct records, no standard score comparison.
- M11 Bullet Hell fixed-duration internal patterned variant and budget/time planner (start 60s comparison, calibrated pressure patterns, same time at 2×/4×/6×/10× if safe). Price real channels not bullets, same drop/charge schedule. X01a measurement evidence separate.
- M12 one full-route Bullet Hell internal variation: actual Normal median pre-boss D, field-specific BP/time gates, single life and passive shield, compare maximum safe ratio and real boss. No silent duration extension or more health due to BP. 
- M13 public single selected Bullet Hell variation after real human/physical gate; normal and Expert separate, no combined mode automatically. Additional routes or expert Bullet Hell combination are future separate cards.

## 7. Validation and stop criteria

One code PR at a time, reviewable exact-head branch, full applicable Godot 4.7.2 and Windows extracted candidate gate, no failed gate/blocking review merge. Meaningful authored hazards and source events tested in real launch, not merely fixture output. Legacy tests remain positive for old rules; no weakening old assertion to satisfy new core. Exact source SHA, manifest/version and actual event log, budget/rank/shield and role proof, artifact ID/checksum. Core public only chosen Classic layout after confirmation, previously banked Wide and records intact. Human first-run, utility role distinction, damage/recovery risk and willingness to replay; actual reference-PC frame times/display rollback, maximum scale and accessibility, packed asset rights and notices. No release/tag before independent gates. 
   
Decision backlog (resolve only when needed): actual shield stack cap and opportunity count; Core contact grace and terminal same-step outcome; actual entry/expected rank and adaptive curve coefficients, token count; final one layout selection; exact legacy goal/utility role migration; score normalization and comparative record policy; expert entry/mark/reward budget; actual safe Bullet Hell ratio. Player preference and evidence can reject proposals. User's prior limit thresholds and model preference apply if approved Work used; never silently start new code tasks or reactivate implementation automation from docs. 
