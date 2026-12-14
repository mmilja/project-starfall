# C22: Dead Colony Classic qualification

[Playability PR plan C22](../../design/Starfall-Playability-PR-Plan.md) and [X03e](../../design/Starfall-Systems-Expansion-PR-Plan.md). This is a **named internal qualification library**, not a selected public Normal balance profile. It uses C21's real WaveDirector, frozen zero-carry settlement, and packet-source repricing. It makes no saved-profile changes and no changes to the original authored route, remixes, or public Retry.

- **Locked:** Approach introduction, Broken Conveyor after 98q, Relay Gantry after 156q, Foundry Sentinel at 266q. The existing actual carrier and its Rail Capacitor reward, existing pickup resource IDs after namespacing, and the same Sentinel with Induction Coil salvage stay intact.
- **Compared:** Salvage Line original or west mirror, with actual carrier/escort target priority swing; Loading Bay's original vs reversed Wraith ingress, with same centered Bastion lane/opening; Furnace original, full mirror (right-vs-left rail escape and Wraith approach), or only Rook shifted east while the original rail/safe side remains. Reflect real flight paths about Classic center x360, not art. No spawn-clock, HP, warning-lead, role or termination edits. C21 reprices each transformed packet from source and rejects any mismatch.
- A 1,024-key qualification sweep covers 12 named combinations. The seeded lookup only selects these matched test layouts for a fixed internal comparison; it doesn't enable the C20 generator or claim its all-template safety proofs. Qualification rerun intentionally repeats the same case; public guard remains off. The observed hybrid orientation is a genuine flank/target change, not enough to claim 20 or more strategically distinct generated runs.

## Measured Godot 4.7.2 fixed 60 Hz evidence

The technical pilot uses actual keyboard/mouse steering events, live real warnings/projectiles, and matched test damage after four seconds on active enemies. Fresh stock equipment, no usable shields. All 12 combinations × both inputs reached actual Foundry with required Rail Capacitor; five real timed crossings per sortie, minimum marked-gap margin **2.567 s**, no accepted hit through the measured warning/active crossing windows. All 24 controlled comparisons took **147.767 s** pre-boss (median 0.450 BP/s). Peak pressure proxy 5; longest quiet window 15.633 s.

Four further guided stock runs used only actual ship fire and no test damage, again no shield protection. Both left the same boss and carrier eligible. Proxy = visible in-world actionable actors + one real rail-warning/active channel + one in-flight bolt channel regardless of bullet count. Quiet = consecutive zero-proxy samples. These proxies aren't a full geometry envelope or human intensity measure.

| Input | Layout | Pre-boss time | BP/s | Peak proxy | Quiet maximum | Accepted hits |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Keyboard | fixed authored | 134.333 s | 0.495 | 2 | 17.983 s | 1 |
| Keyboard | west carrier / reversed pass / mirrored furnace | 134.583 s | 0.494 | 2 | 17.750 s | 1 |
| Mouse | fixed authored | 134.833 s | 0.493 | 2 | 17.983 s | 1 |
| Mouse | west carrier / reversed pass / mirrored furnace | 135.083 s | 0.492 | 2 | 17.767 s | 1 |

**Hold for public/calibrated v1:** The named candidates preserve the visible rail escapes and payoff, but don't solve dead air. Up to 17.983 s without observed relevant pressure is materially above C19's 3 s unexplained-quiet target. Don't mark C20 full-envelope admission approved, change global BP weights, inflate danger stock or quietly enable remaining layouts. Examine high-quiet authored trigger delays under fast clear before retiming; preserve warning and committed-tail safety. Full branch geometry, actual profitable adaptation for natural tier progression, parity, six-sector measured ramp, neutral player sessions and physical pack/rights evidence remain separate. C23 may continue its independently testable opportunity ledger/score binding without treating this threshold as approved public progression.

Run after Godot 4.7.2 import:
`godot --headless --path game --fixed-fps 60 --script "$PWD/tools/c22_colony_trial_smoke.gd"`
