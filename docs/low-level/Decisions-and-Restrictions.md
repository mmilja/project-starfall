# Low-level decisions and restrictions

**Decision snapshot: 31 December 2026.** Technical decisions define the implementation and verification contracts. They inherit [high-level](../high-level/Decisions-and-Restrictions.md) and applicable [mid-level decisions](../mid-level/Decisions-and-Restrictions.md). This register distinguishes approved operational constraints from specific implementation choices so routine technical changes do not become product-level decisions.

## Approved operational restrictions

| ID | Decision / restriction | Applies to | Why and detailed source |
| --- | --- | --- | --- |
| D-11 | **Keep every required verification.** Focused pass per PR, full Windows after every five implementation PRs and for high-risk changes/releases; no custom full-verification timeout or passing a skipped run. Exact source, export and asset proof before publication. | Development and release | Faster iteration without losing meaningful coverage. [CI policy](../prototype/CI-Five-PR-Checkpoint-Policy.md). |

## Technical implementation decisions

These are the current recorded implementation choices. Their details may evolve within the governing restrictions with scoped review and evidence. Exact thresholds, source authority and release guarantees cannot be bypassed.

| ID | Current technical choice | Parent decisions | Verification or source |
| --- | --- | --- | --- |
| T-01 | Cyclic actors preserve unique serial, health and reward identity through physically continuous reentry; new attack commitments are disabled during return transit. | D-06, D-07 | [Cyclic contract](../design/RC7-Cyclic-Flight-Paths.md), [live smoke](../../tools/cyclic_flight_live_smoke.gd). |
| T-02 | The 300 ms entry pilot queues already-computed steering, aim and firing decisions through an 18-tick FIFO at 60 Hz. Continuous primary fire is continuous; passive responses are not delayed. | D-08, G-02 | [Reaction model](../design/L40-Human-Reaction-Pilot.md), [comparison report](../design/evidence/base-difficulty/L40-Completed-Summary.md). |
| T-03 | The isolated cyclic candidate admits two certified roots per route and mode, checks immutable source receipts and uses a separate save profile. Unproven roots are rejected rather than quietly reverting gameplay. | D-07, D-11, D-12 | [Candidate PR #481](https://github.com/mmilja/project-starfall/pull/481), [cyclic contract](../design/RC7-Cyclic-Flight-Paths.md). |
| T-04 | Match actual imported media to reviewed source provenance and exact exported PCK inventory, then pin ZIP/source hashes and retain engine notices. | D-10, D-11, D-12 | [Published evidence](../Windows-Candidates.md), [generated asset gate](../../tools/rc7_generated_asset_gate.py). |
| T-05 | Fast CI selects changed-scope checks and critical invariants from the canonical full workflow, using exact PR heads; docs-only changes still validate the selector and diff. | D-11 | [Selector](../../tools/ci_fast_checks.py), [checkpoint policy](../prototype/CI-Five-PR-Checkpoint-Policy.md). |
| T-06 | Certified encounter graphs may supply exact-build precomputed expectations only in the authenticated L42 cyclic export. Source, session, receipt and live install checks remain; missing or invalid certification falls back to independent derivation of the same admitted attempt. No reused proof or unchecked graph. | D-07, D-11, D-12; T-03 | [Package contract](RC7-Certified-Package-Integration.md), [runtime code](../../game/rc/certified_source_registry.gd), [final integrated verification](https://github.com/mmilja/project-starfall/pull/580). |
| T-07 | Contact deduplication identifies the actual committed physical attack, not just its persistent actor or lens. Distinct recurring dive, mine and field-pulse commitments have distinct identities while the first historical receipts remain unchanged; one continuing commitment cannot debit again merely because grace expires. | D-03, D-06, D-07 | [Dive and mine evidence](RC7-Integrated-Cycle-01-Gameplay-Robustness.md), [field-pulse evidence](RC7-Integrated-Cycle-02-Evidence.md). |
| T-08 | Ranked Rail Capacitor preserves the same physical mine and Bulwark-screen contact rules checked for ordinary projectiles: the arming mine can be defused, active mines and field pulses are not shootable, the linked screen intercepts a center shot and its exposed flank remains hittable. Paid payload, original piercing limit and A/B timings remain unchanged. | D-03, D-05, D-06, D-08 | [Ranked resolver](../../game/combat/ranked_rail_contact.gd), [matched actual paid-launch evidence](RC7-Integrated-Cycle-03-Evidence.md). |

## Technical performance goal

| ID | Goal | Status / acceptance |
| --- | --- | --- |
| G-04 | End-to-end startup and sector transitions in under one second. | Open; owner target, not a new test waiver or automated release threshold. Exact integrated [#580](https://github.com/mmilja/project-starfall/pull/580) measured hosted graphical startup 4.766 s fresh / 4.782 s populated, headless startup 1.297 s, and certified Final Armada entry 2.525–3.655 s across modes. None establishes a physical-PC under-one-second result. See the [performance cycle register](RC7-Performance-UI-Cycle-Register.md). |

## Candidate-specific acceptance

| ID | Goal or proposal | Status / acceptance |
| --- | --- | --- |
| G-03 | RC7 cyclic native qualification: each cleared sector 2–20 minutes, maximum relative paired-mode duration difference 25%, maximum pre-boss counted-threat quiet interval 6s (not boss downtime or useful target availability). | Owner-approved 27 December **only for this candidate**; exact-head verification passed and all historical regression checks remain. [Qualification](../design/RC7-L42-Cyclic-Windows-Qualification.md). |

D-11 and T-05 refine D-12: releases need exact verified builds and cannot be qualified by a skipped or unrelated job. G-03 is only the owner's explicitly approved RC7 cyclic pacing criterion; it does not change mode identity, the general CI thresholds or ordinary gameplay.

Use the [implementation map](README.md) for active sources and the [evidence index](../design/evidence/README.md) for archived results.
