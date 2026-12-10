# Starfall gameplay follow-up: PR implementation plan

**Status:** Staged follow-up, not part of the active queue. Companion to the [full gameplay design](Starfall-Gameplay-Follow-Up-Design.md) and [staged reference proposal](Starfall-Star-Defender-Design-Proposal.md#11-staged-follow-up-against-the-current-game). Finish the existing work first and bring this to the existing review checkpoint. Phase O remains the roadmap endpoint. These are small comparisons; merging one does not authorize public rollout or the next conditional stage.

## Sequence and stop points

GF02 is an evidence checkpoint, not a mandatory PR. The sequence has six steps, not necessarily six code branches.

| ID | Depends on | Output and scope | Advance when |
| --- | --- | --- | --- |
| GF01 | Existing work + handoff | Furnace Approach timing only | Gap and late-Rook routes remain fair; faster case loses the empty wait. |
| GF02 | GF01 closed with its outcome | Evidence checkpoint: equal-tier Cut the Link comparison; no PR unless a focused fixture is missing. | Pulse remains viable and the other weapons favor meaningfully different decisions, or a specific encounter issue is recorded. |
| GF03 | GF02 reviewed | Split Brood owning-group retreat, only for authored eligible escorts | Both groups, committed shots and the clear/reward rules pass. |
| GF04 | GF03 closed with its outcome | Isolated three-tier Orbital protected-floor comparison | Recovery is useful after a miss and two hits, clean play still matters, and the HUD is readable. |
| GF05 | GF04 outcome reviewed and deeper work agreed | Internal Pulse/Spreader Tier 1–10 profile pilot, no Final Armada economy changes | Adjacent tiers play differently, launch snapshots hold, and both weapons retain their jobs. |
| GF06 | GF05 outcome reviewed | Internal Final Armada authored credit/floor pilot and Command Bastion comparisons | Fixed-tier feel and normal-entry access both support the design. Decide separately whether to roll out. |

GF01 and GF02 are the first review slice. If GF01's timing worsens the overlap, close it with that finding rather than leaving a patch active. GF02 can still compare the unmodified encounter. GF03 is separate so it can be reverted without discarding the timing or equipment findings. GF04 is a hard stop before investing in the full ladder. A failed gate does not justify speculative features or wider tuning in the same PR.

## Common evidence and merge rules

- On the first PR, pin main and the exact playable baseline. Check the named routes in current source and the finished J–M work; do not redo behavior already landed. Each code PR has a dedicated branch, exact head, one comparison and clear revert boundary. Use Work/Codex only for implementation. At each new start, five-hour allowance must be **above 10%** and weekly **above 3%**.
- Log the actual build, route and wave IDs, input, field, gear, rank, living blockers, scheduled and committed events, clear time and outcome. Match initial positions and settings for scripted comparisons. Run focused local regressions and the repository's exact-head Windows gate on each code PR. Verify current head, checks and blocking reviews before merge. Observe human feel separately; missing human sessions are not a technical-merge gate.
- No existing gear, score, settings, profile, reward or public route ID changes as collateral. Use fixtures or internal setup for experiments. Migration, release and public option exposure are out of scope. Use the existing Phase M readability settings in relevant checks.

## GF01 | Furnace Approach timing

**Touch:** Dead Colony encounter resource plus a focused assertion or replay fixture. Move only the Furnace warning and Wraith pass to 17.5 s / 20.0 s. Preserve the lead, active duration, gap geometry, Rook and clear reward. Compare the late Rook and faster kill cases on keyboard and mouse, same starter gear and field. In the late case, show a reachable safe gap without extra lives or shield help; show the same before/after clear blockers and that no help is needed from another wave. If the fast case still waits, document the time and decide on the 13.5 s / 16.0 s candidate separately before changing it. Keep the four-second patch only if both paths still work.

## GF02 | Cut the Link sidegrade evidence

**Default: evidence only, no code PR.** Reuse the Phase L Hangar comparison for equipment jobs and trade-offs, and the Phase O trial launch setup if it is already available. Do not wait for Phase O just to prepare the comparison: the verified existing Hive Remix route and existing fixtures are enough if setup can be matched. Only submit a focused fixture PR if the comparison cannot be made reproducible with what's already there. Compare Pulse, Threadbeam, and Plasma Spreader at the same live tier, from the same start, with the same secondary, shield state and input. For both carrier-first and coordinator-first, check arming mine interception or readable avoidance, alive carrier holds, salvage delivery, mine/beam reset, reposition count and first priority-target opening. Repeat the baseline with keyboard and mouse and check cue readability at reduced effects. A short comparison report alone is sufficient if no fixture change is needed. A dominant weapon or a blocked starter route is a finding, not approval to add a new module; propose one local change only after identifying the problem.

## GF03 | Split Brood retreat

**Touch:** group or spawn-authored eligibility and the small wave-director lifecycle path, only wired on Split Brood. Use same-group confirmed coordinator defeat, once per group. Mark eligible escorts withdrawing, exclude them from future linked orders and required clear participation, show the withdrawal briefly and deterministically, then exit them without awarding a kill or reward. Do not blanket-delete enemies or existing projectiles. Disengagement must not introduce unintended collision or leave a pending blocker into the next wave. Prove left-only, right-only, both orders, committed shot in flight, normal kills during permitted withdrawal, and an ineligible or required carrier. In the normal Hive entry path, verify the existing wave reward and Results outcome. Retain the alternate dodge path.

## GF04 | Three-tier protected floor

**Touch:** sortie-local run state, authored floor grant, end-of-step settlement and HUD fixture. Keep the firing profiles, pickup offers and current cap. Add floor 2 after Bastion Lane in the first comparison; floor 3 after Center Flanks is optional within the fixture only if the first trace warrants it. Queue the grant with the cleared wave identity and settle after normal damage resolution before the next firing step. Avoid reordering the current wave, bolt or boss result logic. Fresh Retry and sector launch reset local floor/tier; pause and menu focus don't.

**Checks:** below, at and above floor when awarded; capped weapon pickup; duplicate callback; queued award plus accepted hit or death; shield/reflection/invulnerability no tier loss; final core kill with fatal contact retains victory/salvage, no floor grant at zero lives. Match two accepted hits plus missed pickup against floor 1, plus a clean comparison with the same offers and pickup sequence. Confirm no extra lives, credit, charge or permanent unlocks. At 175% UI and reduced effects, show actual tier, protected tier, and a readable attack warning simultaneously. If floor 2 helps and floor 3 flattens the risk, keep only the smaller fixture. If neither helps, stop before GF05.

## GF05 | Explicit Pulse and Spreader profiles

**Touch:** internal profile data and the two primary firing paths, not global cap expansion or a new saved field. Preserve live ranks 1–3 under both profiles. Author 4–10 as in the design. Use per-launch shot speed, payload, lifetime and split inheritance wherever they vary by tier. Verify an accepted hit and an award while shots are in flight, cooldown and release behavior, pierce with eligible targets, shot removal, bounded projectile counts and unchanged non-pilot Flare/Threadbeam/secondary behavior. Compare adjacent rung firing traces and capture at least one visual/readability sample for each large behavioral change. A stronger Pulse should not gain the Spreader's job, or vice versa. Record values and measured output before starting finale tuning. Do not author 11–15 in this PR.

## GF06 | Final Armada earning and Command Bastion

**Touch:** internal data only for the three pre-boss waves and a fixed-tier entry fixture. Preserve regular production route, terminal and Relay Wall missile reward while comparing. Give each wave a distinct once-only beat credit, optional pickup and clear credit, with the 2/4/6 absolute floor schedule. Credit skipped valid beats on clear, not by lengthening a wave. Verify offer placement, expiry, no clear hold, same-step damage settlement, cap behavior and no additional farming. Check a fresh Final Armada launch and a Retry reset. The same candidate traces must produce **4/7/10**, **4/6/9**, **4/5/7** and the all-miss protection comparison **3/4/6 vs 3/4/5** under the specified event order.

Separate the evidence:
1. **Fixed Command Bastion:** compare Tier 6–7, 8 and 10 with matched lives, starting gear, missile charge, shield and entry positions. Show a readable, viable lower-power route and a strong Tier 10 route that still sees meaningful attacks.
2. **Natural entry:** trace credits, misses, hits and actual tier from normal fresh launch; repeat the one-life Tier 7 case. Compare first touch of 10 vs still entering at 10. Record the number of openings and whether recovery was usable, not whether an artificial Tier 10 setup can win.
3. **Review:** if lower tiers make the fight unreasonable, tune the opening or move an existing late guaranteed credit and rerun before adding drops. If the paper distribution demands perfection for an outcome we want most players to see, change the budget and report the new distribution. No campaign-wide tuning or Profile/Results changes in this pilot.

## Existing work and unapproved follow-ups

- Phase N's wave-ending and warning/jammer work remain with the existing M–O documents. GF03 owns the authored Split Brood change; N02 owns the Belt Crossing comparison. Share clear-blocker fields and findings, not fixtures that would modify the other encounter. Attack tells, dangerous edges and safe gaps stay readable even when optional predictions are hidden.
- Keep the Phase O shield comparison internal and fixed-power under O01–O04. O01 owns the fixed launch/Retry snapshot and rule selector; O02 owns all three shield behaviors. No separate gameplay follow-up shield PR. Use identical input setup, emitter schedule and field for Current / One hit / None. Prove a one-hit absorb or reflect consumes the one charge, normal campaign shield resumes on exit, and Retry restores the fixture. The fixed pickup is a potential later comparison, not another PR in this sequence.
- Broader weapons, expert 11–15, a changed campaign shield, authored wave variants and any public rollout require their own measured decision. If the early pilots are not worth keeping, stop with the findings and revert the experimental wiring; don't stretch the roadmap to justify it.
