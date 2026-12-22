# Project Starfall — RC6 numerical implementation plan

**Companion:** [Numerical design audit](RC6-Numerical-Design-Audit.md). Baseline RC5 `0225e0172e02ad55fd7d80a6d2338b7a4711b11c`. This plan is a proposed queue, not implemented gameplay. No manual playtest dependency in the implementation phase. Maintain RC5 approved visual direction and RC4 fixed sector HP/weapon identity, all four Core modes, assured recoverability, and permanent acquisition authority. Design document merged through the normal PR gate; implementation is a separate next decision.

## Strategy

Use 15 scoped parent cards; count is a planning envelope, not 15 unconditional changes. Seven are objective measurement/data or correctness/presentation work; seven are evidence-triggered balance/presentation interventions and one final integration/packaging card. A candidate intervention with no demonstrated issue is closed as a documented no-op (no empty PR), and dependent work uses the unchanged baseline. Batch unrelated data work together only when it shares fixture/schema and avoids repeated imports; do not combine economy and source grammar changes in one gameplay PR. No new weapons, classes, evolution, wide mode, shield action, lives, separate new score system or public release.

| Card | Primary output | Depends | Kind |
|---|---|---|---|
| N01 | Shared numerical schema, pinned manifests and baseline receipts | — | data |
| N02 | All six 30-tier primary effectiveness matrix | N01 | data |
| N03 | Secondary/utility values, fit & matched encounter matrix | N01 | data |
| N04 | Six-sector/four-mode enemy/boss strategy baseline | N01 | data |
| N05 | Full source-token census and campaign recovery model | N01 | data |
| N06 | Correct acquisition source copy | N01 | correctness |
| N07 | Engine Accelerator B repair | N03 | conditional balance |
| N08 | Primary low/expected-tier consequential upgrades | N02,N04,N05 | conditional balance |
| N09 | High-tier cliff/re-entry review (separate from ordinary progression) | N02,N05,N08 | conditional balance |
| N10 | Secondary niche tuning, prioritizing Rail B and Rack | N03,N04,N07 | conditional balance |
| N11 | Ordinary encounter and mode pressure tuning | N02,N04,N05,N08 | conditional balance |
| N12 | Boss windows and part priorities, recovery | N04,N08,N10,N11 | conditional balance |
| N13 | Recovery economy calibration (if necessary) | N05,N08,N11,N12 | conditional balance |
| N14 | Visual equipment comparison and unlock roadmap | N03,N05,N06,N07,N10,N13 | presentation |
| N15 | Full four-mode qualification, before/after report and private RC6 if requested | all retained changes | integration |

N02–N05 can execute in parallel against the same immutable N01 baseline; their fixtures may share one schema, not writable source or saves. N06 independent correctness fix should not wait for balance measurements. N07–10 can use frozen fixtures concurrently while preserving strict order for changes to common files. N11–13 are sequenced to avoid compensating for a transient weapon or encounter value and to measure economy on the final pressure design. Re-run affected measurement cards after relevant changes, not every full matrix on every tiny PR. No need to wait for owner playtest before proposed automatic qualification. Human comfort/readability/fun are reported as open, not fabricated by CI.

## N01 — Shared numerical source contract

- Pin exact tree, Godot 4.7.2, root, source seed, route/mode, rank, loadout/path and input policy in every row. Explicitly identify current source-derived observations vs measured old baselines vs new actual runtime data.
- Support independent sector/mode shards and compare identical source signatures; maintain separate disposable profile paths, zero Lab banking, no gameplay edits. Use q03/Q14 and S19 infrastructure, not a second hand-built combat simulator for actual-contact claims.
- Create machine-readable CSV/JSON outputs with schema/version and human-readable Markdown summaries. Reject duplicate/missing matrix cases or unpaired comparisons. Use numeric units (seconds, px, damage, q, counts); distinguish missing, zero, timeout, dead.
- Validate reproducibility via two small identical diagnostic runs with exact same root and profile, separate seeds for loot; verify exact source, gate receipts, no profile mutation, public behavior unchanged. Native CI coverage is unchanged.
- Compare timing of each optional probe, avoid adding large diagnostic matrices to required fast gate; track development/local proof, CI critical path and green→merge separately.

## N02 — Primary numerical audit

Implement the 180-row rank ledger against actual profiles and emitted projectiles/beam state. For each family and T1–30 report nominal/observed held payload, held/tap ratio, range, trajectories, split children, actual accepted contact. Compare static narrow/large and paired targets at 150/360/560px, lateral trajectories, movement and clipped/short boss openings; include sustained tracking and genuine release/re-entry. Use q03c/d and existing C/T/X checks rather than changing behavior. Include utility modifier fixtures only for legal fits. Record exact held-equivalent adjacent tiers, positive/negative deltas and intended mechanical differences, flag Warden T15 and Crossline lane shifts and late Flare/Crossline cliffs. No assumption that single-target damage is a universal metric. Acceptance: complete/deduplicated 180 primary records and matched relevant fixture rows with source-derived values reproducible; parity probe discrepancy explicitly documented; no gameplay changes.

## N03 — Secondary and utility numerical audit

Source manifest 8 secondaries × 3 paths × 5 rank entries = 120 declared rows (Stock repeats), plus 8 utilities × admitted paths: 17 path combinations × 5 rows = 85 declared rank rows (include Stock where allowed but avoid pretending its repeats are actual progression), exactly distinguish unsupported ranks/paths. Validate runtime selected snapshots and the existing 3,456 candidate/2,112 admitted/1,344 rejected E17r fit matrix. Match per-charge static/moving, narrow/group, exposed/closed boss part, timed windows, existing shieldable clusters, no-use control; measure damage/charge, wasted charges, bolts removed, subsequent contact and source timing. Match utility physical pickup opportunities including expiry, steering and contact under actual legal fits. Fixture sweep at R1/3/5; derive intermediate profiles without needless full scenario combinations. Acceptance: complete manifest + paired results; evidence whether Engine B, Rail B, Rack and utility paths have distinct numerically measurable upsides; no dominance conclusion across all play styles.

## N04 — Enemy/boss numerical and tactical benchmark

Use the audit's 432 route-case baseline (6×4×3 entry bands×2 roots×3 policies) as six independent nonbanking optional shards. Three policies: center hold, tactical source priority, careful avoidance. Measure actual admissions, HP, first-hit/kill, enemy muzzle timing, projectiles launched/active, pressure percentile and simultaneous channels, reachable corridor, gate identity and settlement, quiet/duration, rank, contact, boss part and opening times. Fatal and timed-out cases are real outcomes, not dropped rows. Report comparable per-mode and per-sector data, pressure plateaus, selected cadence slots overridden by role and source, not a target count invented from mode names. Reproduce Hive returned-vs-killed reserve with fixed source and add center-hold control. Reuse Q08–13 isolated boss fixtures to compare component-first vs core-first Pulse and scoped non-Pulse cases. Acceptance: exact rows and source signatures, complete paired histories; preserve all existing assertions; baseline can reveal an objective problem without forcing all diagnostic policies to clear.

## N05 — Progression census and risk model

Extract actual compiler rank tokens/gaps/expected targets from 24 routes × at least 16 roots (384 manifests), including mode-specific births and rebase, plus source-bound boss offers. Verify historical ideal upper bound and caps, differentiate source can exist vs player actually gets a pickup. Use explicit collection assumptions and contact-schedule sensitivity in an offline DP or seeded replay of actual recovery state transitions. Test pity/pending/expiry, terminal separate token, independent RNG, cap no-drop and fatal T1 action. Report per sector P10/50/90 ending ranks, below target, frontier/cap probabilities, crush/no-hit tail, deaths and conditional boss reach, carry-forward distribution; include first campaign and unlocked standalone separately. Acceptance: exact fixtures match existing C03/T02/T10 plus current 20/30 laws and source; no rank gains without collision in real implementation, no adaptive HP. Probability scenarios not estimates of user skill.

## N06 — Actual acquisition descriptions

Correct Sweep Disc and Signal Dart display entries against authoritative demo-qualified later carriers (Colony Gantry right, Armada later relief Rook). Preserve explicit IDs and acquisition receipts, no new reward source. Add automated source-to-label assertion and verify S11c and S15c current physical carrier and bank-on-win rules; avoid stale hard-coded duplications if resolver can safely share source names. Lab loans never count as acquired. Include source/UI copy only, no loot balance edits. This is a confirmed correctness change, not conditional on human or balance measurement.

## N07 — Engine Accelerator B

After N03 confirms the source scalar comparison and keyboard/mouse snapshots, compare stock/A unchanged with candidate B R3/4/5 transit 1.34/1.39/1.45, firing 1.20/1.15/1.10 unchanged. Candidate target: measurable nonfiring speed advantage over A and lower firing speed (clear specialization). No changes to move direction, caps or input curves; prevent rapid release/toggle alternating from keeping A-like damage while using B transit speeds. Confirm edge, straight line, firing state and both control modes, actual relevant E09 plus E17r fixtures. If a distinct benefit already exists in runtime not represented in audited scalar, report it before revising. No claim that comfort is proven.

## N08 — Primary progression relevance at normal ranks

Use N02 and N04 current rank distributions/target contacts to select only rows with no mechanically meaningful gain or a documented harmful upgrade. Keep distinct identity, no global DPS multiplier. Re-entry-only tier needs plausible deliberate re-engagement gain without spam; Warden T15 candidate reduce committed extra .035s interval only as far as necessary to avoid unjustified sustained regression, or retain if earlier window advantage demonstrably justifies it. Crossline lane shifts and T10→11 close-lane tradeoffs should be verified before change; don't turn it into straight Pulse. Each candidate before/after table at T−1/T/T+1 includes emitted vs accepted payload, selected geometry and same source. Existing hold-fire parity, boss reward/part interactions, duration and low-rank clear gates must remain. Keep exact foreseen rank caps and fixed HP ladder.

## N09 — Expert/rare-tier progression

Reassess T16–30 slope and Flare T28 / Crossline T24 step sizes against N05 reachability, actual coverage, contact and sustained window. The owner wants exceptional long progression, not homogenization. If an outsize jump makes intervening tiers nominal with no tested quality difference, redistribute a small part of later effect to an earlier adjacent tier while preserving T20/30 and high-rank payoff; only after actual fixture evidence. If mechanically distinct and appropriately rare, retain cliff. Include actual brief-release vs rapid-tap checks and rank-loss regression through mounted appearance. No weapon evolution, new equipment or new hard caps.

## N10 — Secondary niche and utility interception

Start with Rail B: prove a crossing/position-timing advantage at current .12s lead or compare a .035–.055s R5 lead bounded candidate; validate actual frozen launch origin and heading, contact/pierce eligibility, max charges, boss stop. Check Warden Rack against Burst/Relay with actual narrow vulnerable window; if lock frequency compensates, keep 3 payload. Don't multiply damage or charges simply because paper maxima differ. Dart, Anchor, Disc, Interceptor retain separate roles; only intervene where N03 proves no useful matched case. Pickup-speed utility changes only if source expiry/interception measurements disprove meaningful choice; snapshot utility reach and preserve shield cap. Larger capacity/payload changes require explicit design review, not incidental tuning. All E01–E17r and affected route checks pass.

## N11 — Ordinary pressure and mode distinction

Use N04 on final primary behavior. If specific early pickups, spawn windows or role substitutions allow center hold to trivialize multiple sources, target precise behavior. Compare one knob at a time (earlier cue with full response interval, selective surviving Rook HP, different legal route movement, or authored grouping/cadence). Preserve relative weapon growth vs enemy HP, and avoid using player current rank to scale enemies. Keep fixed sector ladder anchored on Orbital. Use actual q cost and paid overlap model; same fixed gate identities and authorized sources, maximum legal channels, clear dodge corridors and safety margin. Keep Bullet/Expert Bullet corresponding duration and distinct pressure; no blanket 2×/3× projectile or ship count if it violates legal paths. Avoid reward/demo actors or requalify them explicitly. Acceptance: exact matched manifests, source signatures/updated paid prices verified, each changed route >=120s and <=4s quiet, no hidden threats, no idle padding, improved tactical pressure objective without breaking low-entry recovery. Report mode metrics and any plateau kept deliberately.

## N12 — Boss choice value

Re-run actual boss part windows after preceding tuning. Identify part-first vs pure core policy distinction; both can be valid, but no universal center hold should eliminate all choice. If attack cadence/exposure rather than HP causes fast clears, tune existing phase/interrupt behavior first. Preserve already committed hazards after component destruction, visible source and safe exit. Do not copy raw multipliers: prior Q10/Q12 showed padding. Candidate: one extra meaningful opening only where old boss is trivial in measured expected-rank fixtures, avoid adding nothing but idle time. Compare low, expected and high rank plus scoped weapon choices. Actual part-origin terminal recovery one maximum, no fatal/victory duplicate, intact salvage option and signature demo retained. Current 24-mode/sector full route qualification and Q07–13 assertions remain; boss duration is reported, not forced into uniform fabricated threshold.

## N13 — Recovery calibration

Re-run N05 with final enemy/weapon timing. Adjust only identified rank starvation or premature saturation: finite source timing/target redistribution before changing global curve; if curve necessary compare scoped one-variable scenarios around baseline 25%, factor1.5, max85%. No pity after cap, no magic nonphysical drops, no free life, no rank minted on retry, no mode memory leaks or live performance-adaptive manifest. Report relative percentile impact and change to lower rank fatality scenarios, preserve rare highs. General player collection and contact schedules are not human measurements. Accept only with actual source compiler, T02/T10, C03 survivors, boss part break and contiguous carry receipts unchanged in authority, reproducible finite results. If baseline adequate, close as no-op.

## N14 — Evidence-led equipment and recovery presentation

Render actual stats and sidegrade distinctions as compact visual comparisons (direction/range/pattern versus generic descriptions); show relevant metrics with context, e.g. lock, timing, width, charges, not fabricated universal power. Use same Ceramic Patrol style and current icon conventions, don't reopen the deferred full capsule redesign. Add sector recovery roadmap: gear icon/category, field vs boss choice, owned vs reachable, demo/collection and bank-on-clear state when actual receipts exist, no source changes or fake acquisition. Distinguish Lab loans. Use existing menu focus at 100–175%, accessibility high contrast and compact layout, no unwanted movement into UI. Check through existing Hangar/Results routes across all modes, route source labels, actual equip compatibility and all 22 catalog items. No human readability claim.

## N15 — Integration and delivery

Reproduce the exact merged tree with targeted tests, full Windows checkpoint, source/renderer/import, real contiguous campaigns across all four modes, 24 full routes + 24 boss routes in nonbanking Lab, record authority and retry, loss/pickup/boss actions, accessible cues and save isolation. Do not confuse passing scripted policies with enjoyment. Preserve current fast CI, full Windows every fifth merge and before release/high-risk changes; do not skip required checkpoints or weaken coverage. Parallelize diagnostic shards; mandatory full work remains exact head and old check names preserved. Measure build/CI/merge elapsed separately; no speculative throughput promises. Before packaging any private candidate, verify source SHA, ZIP integrity and actual extracted entry; if Windows executable itself cannot be tested, state it explicitly. No public release/tag without authorization and rights verification. Report exact retained cards, no-op cards, before/after metrics, failures or limitations, and the shortlist for later human testing.

### Decision policy

Only N01–N06 are unconditionally useful now, plus N14 presentation and N15 integration when scope is approved. N07–N13 are candidates dependent on evidence, not a mandate to alter each subsystem. Criteria in this plan are numerical proof and preserved invariants, not a fabricated difficulty curve. Any choice affecting permanent rewards, mode unlocks, capacities, lives, design identity, score authority, or public exposure must be treated as separate design scope rather than slipped in as balance. The current RC5 download stays a stable comparison build.
