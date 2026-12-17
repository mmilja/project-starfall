# Starfall — RC3 extension, RC4 and RC5 implementation plan

**Owner-approved scope, 16 December 2026.** This addendum is the dependency order for the latest authentic RC2 playtest findings. Keep earlier merged work; do not redo source foundations. The original [S01–S21 plan](Starfall-RC2-RC3-Polish-Strategy-PR-Plan.md) remains the base. [Design](Starfall-RC3-RC5-Playtest-Followup-Design.md) and [art bible](../art/Starfall-Art-Direction-Bible.md) are the specifications. All cards below are scoped candidates/PRs; merge smaller cards if actual implementation overlaps, not at expense of proof. Use the approved fast required + five-PR full checkpoint policy after the migration is verified. Full native checkpoint before each release candidate, any risky authority/export/save changes, and final consistency. No public activation or release without explicit owner request.

## First: CI and documentation
- CI-BATCH — Implement required exact-head fast checks, retain entire native full suite for five-PR checkpoint (exact fifth head before next batch), risky changes and release. Verify both on migration PR, maintain exact SHA ledger, report measured times. No skipped tests count as full. Stop on failure and repair.
- DOC-FOLLOWUP — Single docs PR publishes this design and implementation plan and art bible, supersedes old reset behavior only for genuine campaign carryover, scopes all new decisions; no gameplay code.
- S08 — Already locally implemented and verified on S07 exact main; rebase carefully after CI migration and register its actual focused test in the new full CI workflow/fast selector. No need redo logic. S01–S07 already merged.

## RC3 — strategic mechanics plus campaign integration

Order S09 then six new shared technical cards (insert before S10); do not implement a single sector first and later redesign the common foundation. S10–S18 original sector/mode integration expanded to consume shared contracts. S19/S20/S21 original verification/review and private candidate. RC3 includes 21 original cards plus six added cards (27 gameplay/quality cards total, excluding CI/docs). S08 still pending at time of planning; no presumed merged status.

| Card | Dependency / implementation focus | Acceptance / scope |
|---|---|---|
| S09 | S08; exact source grammar and actual receipt/mode integration | Shared candidate compilation verified against actual current RC2 source/seed/authority. Retain gate identities and original receipt order, same stable source IDs; recalibrate tranche debit from all permitted priced alternatives, not arbitrary 10/20/30. Real recovery opportunity migration by actor/packet, actual wave director installs admitted class/support/commander/volatile/evasion selections before actors; never overlap incompatible source plans or bypass save authority. Both authorized order variants; four mode entry unchanged. |
| S09a | S09; bounded escape/re-entry ledger and source reservation | Exact live exit/withdraw serial + stable source ID, one actual eligible return per source; paid later tranche slot, cap and maximum legal overlap. Early kill vs escape vs commander-death retreat, all partial branches, no duplicate pickup/reserve or cross-sector leaks. Actual return ingress and reinforced variant; no mandatory cargo/launch after terminal. |
| S09b | S09a; physical convoy/deployment and shielded hazard ownership | Actual visible carrier transports/deploys exact reserved escorts, finite shield/open/retreat, player counter. Event Horizon-style actual emitter move, block hit, expose and destroy/interrupt; source-origin attacks and persistent committed tails. No passive image or pop-in generating danger. Validate resource and finite capacity; all shared families, no active campaign until recipe integration. |
| S09c | S09; equipment demonstrate-before-recover authority | Distinct real signature action on earlier visible source, finite readable attack commitment, actual later physical carrier token. Record real source event, no need to take damage; exact eligible later drop, collect and bank, no fake/unavailable/duplicated rewards, no loss due early kill/retry/replay. Audit actual eligible catalog and migration rows. |
| S09d | S09; authentic contiguous rank carryover | max(earned end rank, next authored start) within same mode and valid origin, reset standalone/replay/new mode, shield/ammo unchanged. Save migration, atomic clear and Retry Save, exact next-entry receipts, no Lab/authority bypass; full native checkpoint required. |
| S09e | S09b; Expert defensive strategy source variants | Finite recurring armored shield/recovery and actual attack/exposure windows, visible blocked hits; seeded bounded lateral Rook alternatives and richer declared coordination. Price all variants, safe geometry, preserve finite duration and no generic stat buff/hidden impossible attacks. |
| S09f | S09e; mode-specific cadence/pressure source variant framework | Normal vs Expert vs Bullet and Expert Bullet finite actual role firing clocks, overload candidates 2×/3× only suitable roles, guard exact independent channels, readable warnings and no duplicate child reserve. Full B/E-B matched-time recipe not exposed until S17/S18. Retain balance candidate controls for RC4. |
| S10 | S09a–f; Orbital original S10 | Teach anchor/evasion/volatile/commander order, return reserve, demonstration pickup where applicable; paid actual introduction and safe two-channel guard, ≥120s. |
| S11 | S10; Dead Colony | Machinery source, slow gunships, meaningful hazard/guard choices, finite reserved returns, real pickups; calibrated existing fixed gates/clear constraints. |
| S12 | S11; Crimson Nebula | Bounded evasive/re-entry, volatile sources, visible jammer/weapon demonstration before later recovery, paid conditional escape; no hidden ambush changes. |
| S13 | S12; The Hive | Visible carrier delivery/assembly, protected escorts/commander, actual retreat/re-entry and priority tradeoff, no harmless cleanup stall or duplicate carrier. |
| S14 | S13; Event Horizon | Interactable shielded emitter craft, readable vulnerable window, moving gravity owners, staggered curving threats, return reserve, safe corridors; maintain length while meaningful danger rises. |
| S15 | S14; Final Armada | Coherent fleet strategy, Guard/Courier/Commander, reserves including escaped escorts, explicit actual deployment, final gates/identity and ending authority. |
| S16 | S10–15; Expert all six | Advanced defense cycles and tactical coordination, bounded Rook lateral movement, additional waves/distinct Expert bosses, actual normal clear authority and separate cap/records, all reserve/demo/carryover semantics. |
| S17 | S10–15; Normal Bullet Hell | Denser actual finite firing patterns with paid overlaps, same Normal duration, no excessive extra enemy-only padding; all six routes and separate records. |
| S18 | S16–17; Expert Bullet Hell | Combine actual Expert strategies and safe increased cadence, six matched durations; distinct authority and rare rank runway. |
| S19 | S18; actual whole campaign baseline | 24 sector/modes minimum duration, matched pairs, low/expected/high rank, both input routes, actual returning/withdrawal/priority/source/committed tail/physical pickup/next-sector rank receipts; seeded branch legality and finite maximum pressure, no unsupported fun claims. |
| S20 | S19; minimum integrated presentation/feedback | Use art bible as constraint; physically readable order/return/emitter/weapon demo cues in actual current art, fix serious visual source mismatches; integrated private package and no-bank Lab. Detailed UI and all asset overhaul remain RC4/RC5; do not delay strategy candidate for decorative completeness. |
| S21 | S20; final RC3 scope/quality/consistency checkpoint | Verify all prior actual gates, six sectors/four modes, artifact/source identity, docs, rights limitations, prepare private RC3 candidate with explicit remaining RC4/RC5 work. |

## RC4 — challenge calibration, recovery and presentation (21 original cards plus Q03b–Q03d)

RC4 uses actual RC3 source and current durations. The player found Orbital, Colony, Crimson and Expert bosses trivial and ordinary enemies fragile, Bullet Hell sparse, Expert too similar to Normal. Compare candidate health/frequency changes under matched actual source, never assume fixed multipliers or hide dead time. No public release activation.

| Card | Scope | Acceptance |
|---|---|---|
| Q01 | Actual post-RC3 baseline capture | 24 source modes/sectors; low, expected, high/rare ranks, carryover, gear/input, actual clearing/accepted contacts/hazard occupancy, time to meaningful part/phase/quiet. Use earlier RC2 measurements as control. |
| Q02 | Ordinary durability one-knob comparison | 1×/1.5×/2× appropriate source health; per-role clear time/attacks and viability, no arbitrary global values; source costs and recovery unchanged except repriced actual source. |
| Q03 | Normal six-sector pressure ramp | Choose calibrated role-specific health/pressure, intentional plateaus, preserve duration and safe choices; low and high carryover actual pair checks. |
| Q03b | Fixed later-sector durability ladder | Tune Orbital as the starting reference. Author fixed sector/role HP from expected weapon effectiveness, never the player’s live rank. Preserve gains with conservative increases or plateaus where damage does not grow. Keep light enemies, support targets, scripted carriers and bosses out of the curve. Verify authentic pressure pricing, stable gate thresholds, low/high carry, and no padding. |
| Q03c | Mechanical tier baseline and hold-fire parity | Measure actual held vs repeated tap/re-entry shots and damage for all six primaries, all reachable tiers, fixed aim and real contact. Fix only cadence/re-entry advantages with regression proof for mouse, keyboard, Hold and Toggle. Preserve distinct sidegrades. |
| Q03d | Mechanical primary tier rebalance and fixed-HP recalibration | Author mechanical tier progression separately from visuals. Preserve stronger useful weapon progression than sector hull growth; revalidate starting/low/high-rank clears, sidegrade coverage, shield cycles and fixed enemy HP before boss tuning. |
| Q04 | Expert strategic tuning | Compare actual recurring shields/openings and lateral evasive/commander branches, tactical challenge beyond Normal without general endless shield or stat scaling; preserve meaningful exposed shot. |
| Q05 | Normal Bullet Hell density/cadence | Compare 1×/2×/3× suitable actual shooting frequencies and only if needed count 2×/3× candidates, full finite budgets and legal dodge proof, matched Normal duration. |
| Q06 | Expert Bullet Hell combined | Actual Expert+Bullet calibrated branch comparison on all six, same duration, true mode distinction, no forced impossible overlap. |
| Q07 | Actual boss part adaptive recovery | Unique finite accepted part-lethal source, actual death-local collected rank/pickup recovery, more helpful at low rank; no duplicate/farm/fake full heal and no permanent-reward bypass. Shared across all bosses, actual tests. |
| Q08 | Orbital Normal/Expert boss balance | Compare baseline and larger part/core durability (including ×10 candidate where sensible) at low/expected/high actual rank, real part action changes, multiple attack decisions, starter viable. Both Bullet variants. |
| Q09 | Dead Colony Normal/Expert boss balance | Industrial component choices, actual time to kill and meaningful rail/emitter phases, low-rank comeback pickups, no sponge; four modes. |
| Q10 | Crimson Normal/Expert boss balance | Actual emitter/jammer/counter, moving opening, low/high tier viability; all four. |
| Q11 | Hive Normal/Expert boss balance | Actual node/formation choice, real source phase, part recovery and persistent tails; all four. |
| Q12 | Horizon Normal/Expert boss balance | Actual lens/regulator/curve source and moving core exposure, readable shields and fair low-rank recovery; all four. |
| Q13 | Armada Normal/Expert boss balance | Actual multiple fleet/plate/commander components and finale authority, genuine high-tier challenge and reliable low-tier comeback; all four. |
| Q14 | Full balance hardening | All 24 actual mode-sector variants, low/expected/high ranks, measured time/pressure/part cycles, seeded route/parity and cold save/retry; full native checkpoint. No claim subjective fun without owner. |
| Q15 | Four-mode shared UI route bug | Normal, Expert, Normal Bullet, Expert Bullet from both title and campaign-completion offers use same actual current Hangar; lock/selected fit/launch/replay semantics, no old list view. |
| Q16 | Learn to Fly redesign | Remove in-field buttons/boxes, timed actual attacks and pickups, short top instruction, physical visible shield/blocked shot, normal controls and external pause/back; no banking. |
| Q17 | HUD and danger clarity | Compact rank/secondary charge/shield pips, no player-facing wave count or redundant text; beam source/actual beam edges instead of labels, remove unnecessary slow-shot paths, preserve fast cue/high-contrast/reduced effects. |
| Q18 | Utility and equipment contract audit/redesign | All current primaries/secondaries/utilities/paths inventory; obsolete unusable shield/reflect utility redesign or retire with exact safe ownership migration, actual Core behavior and meaningful tradeoffs; no fake usable option. |
| Q19 | Visual-first shared Hangar and settings/title | Actual stats/equipped-vs-selected comparison, concise plain-language A/B paths, real firing pattern preview and integrated placeholder-compatible fitting; simplified settings hierarchy and aligned launch/action rows. Preserve UI scale, display confirmation and focus. |
| Q20 | Sector-clear/pause/results fixes | Align and prove actual Continue Campaign action and mode offer; compact visual reward/earned/banked status, next step; explicit save failure and retry. |
| Q21 | RC4 consistency/native candidate | Source/measure/quality review, all modes UI and actual stages, real native artifact exact SHA, private candidate; mark balance findings/remaining art work, await owner subjective validation when available. |

## RC5 — coherent art and weapon spectacle (22 proposed cards)

The art bible precedes all asset revision. Entire active game, six sectors and 12 distinct bosses, all four modes. Use approved original art; exact source/provenance and actual collision/muzzle/part mapping. Each weapon rank receives an intentional visual identity, not only a purple recolor or extra shot. Q03c/Q03d establish the mechanical baseline. A03–A08 render that baseline and do not silently adjust damage, latency, collision or recharge.

| Card | Scope | Acceptance |
|---|---|---|
| A01 | Full inventory and visual anchor samples | All active assets by role/sector/gear/rank/state, keep/repair/redraw/retire, asset rights and repo size. Representative fitted ship, role silhouettes, actual boss part and backdrop, HUD sample rendered together. |
| A02 | Vanguard and coherent mounted gear system | Consistent top-down perspective, light, socket/occlusion/material, stable collision. Actual composite across Hangar/combat, primary/secondary/utility. |
| A03 | Pulse Cannon 1–30 visuals | Authored 20/30 runway, every rung intentionally distinct, mid/high dramatic shape/muzzle/rhythm/trail milestones, actual emitted profile and safe hostile separation. |
| A04 | Plasma Spreader 1–30 visuals | Wide coverage identity, actual profile, recognizable successive visuals and stable contact geometry. |
| A05 | Warden Plasma Cannon 1–30 visuals | Heavy narrow identity, actual committed profile, fitting and readable tiers. |
| A06 | Flare Cannon 1–30 visuals | Actual parent/child split identity, distinct tier effects, truthful firing. |
| A07 | Threadbeam 1–30 visuals | Distinct ramp/target beam identity, actual contact/ramp state and clear visual stages, no hostile confusion. |
| A08 | Crossline 1–30 visuals | Actual alternating flank/center profile identity, distinctly visible successive tier motifs. |
| A09 | Secondary catalog A/B visual pass I | Burst, Sweep Disc, Warden Rack, Relay Pod actual rank/path changes, mount and Hangar behavior previews. |
| A10 | Secondary catalog A/B visual pass II | Rail, Interceptor, Signal Dart, Anchor Shot, actual role/contact/cost and mount/preview identities. |
| A11 | Admitted Core utility visual pass | Actual post-Q18 utility list and paths, same material/fit style and truthful previews, no obsolete choice. |
| A12 | Enemy role art and motion I | Scout/Needle, Rook, Wraith, Bastion, Relay, Broadside, Guard, variant/entrance/exit and actual attack components; delete placeholder shapes. |
| A13 | Enemy support/formation art II | Mender, Mine Layer, Tender, Pylon, Grappler, Courier, barge, Signal/Commander, volatile cell and protected carrier/escape/re-entry art; every source visible/physical. |
| A14 | Orbital sector and both bosses | Cohesive backdrop/parallax, sector identity, both actual multipart hull/parts/disabled states and real source origin. |
| A15 | Dead Colony sector and both bosses | Industrial materials/rails, moving parallax, component art/actual source linkage. |
| A16 | Crimson sector and both bosses | Nebula palette/negative space, real moving Veil enemy and part identities. |
| A17 | Hive sector and both bosses | Coherent biomechanical faction and carrier/formation ingress, actual nodes and boss art. |
| A18 | Event Horizon sector and both bosses | Moving/interactive gravity craft/art (not geometry), visible shield/impact/muzzle and lens source, layered depth. |
| A19 | Armada sector and both bosses | Distant moving fleet/parallax, foreground real source arrival and cohesive flagship hardpoints. |
| A20 | Effects, projectiles, pickups, icon family | Actual friendly/hostile distinction, restrained particles/audio/charge cues, visual rank gain, physical collectible and shield source feedback, reduced effects. |
| A21 | Whole-interface art integration | Real title/menu/Hangar/practice/results/settings/HUD icon language, text only where necessary, actual fit art at all scales, accessible contrasts/labels. |
| A22 | Final art/gameplay consistency and private RC5 | Audit every active asset and real source, actual all 24 sector modes, no placeholders/false geometry, full native proof and reference screenshots, artifact from exact merged main, owner human playtest before public activation. |

## Reporting and order rules

At drafting S01–S07 merged, S08 locally verified pending publication; this is not a forecast of final merge throughput. CI then documentation and S08, complete RC3 shared cards and sector integrations; RC4 balance and UX; RC5 art. Keep separate candidate milestones so Marko can test gameplay without waiting for every cosmetic revision. Reuse an existing card/PR when scopes materially overlap (for example S13 Hive physical arrival and A17 artwork are different source/tuning vs art); do not implement the same behavior twice. If a necessary new card is discovered, record dependency and reason. User authorized automatic scoped merge after applicable gate and no unresolved comments. Use direct Dot-funded work; no Work/Codex spend unless user asks, no public executable tag, no destructive history/save operation. Only ask for a real design decision or permission blocker; continue independent reversible work. Full batch failures must stop and be fixed. Keep playtest discomfort/readability/interest and unverified rights/performance distinguishable from automated technical evidence.
