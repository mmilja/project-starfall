# Low-level: implementation and verification

**Read this level when implementing, debugging or validating a specific change.** A technical document should identify the exact source, domain, invariants, paths, input/output behavior, tests and evidence. It does not override higher-level decisions.

The [low-level decision and restriction register](Decisions-and-Restrictions.md) records operational requirements and precise implementation choices with governing decision IDs.

| Area | Source locations or technical references | Verification |
| --- | --- | --- |
| Live combat and independent enemy lifecycle | [Combat scripts](../../game/combat/), [cyclic flight contract](../design/RC7-Cyclic-Flight-Paths.md), [wave strategy](../../game/combat/strategy/) | [Contract smoke](../../tools/cyclic_flight_contract_smoke.gd), [live cyclic smoke](../../tools/cyclic_flight_live_smoke.gd), [arrival evidence](../design/RC7-Arrival-Outcomes.md) |
| Encounter planning, physical source, safe-route proof | [Encounter sources](../../game/combat/encounters/), [pressure sources](../../game/combat/pressure/), [shared-base materialization](../design/L21-Shared-Base-Materialization.md) | [Wave smoke](../../tools/combat_wave_smoke.gd), [source fixture](../../tools/r48b_world_fixture_smoke.gd), [Encounter Lab plan](../design/Encounter-Lab-Automated-Balance-Plan.md) |
| Save, progression, fitting and authority | [Profile scripts](../../game/profile/), [RC7 equipment audit](../design/RC7-V16-Sector-Equipment-Entry-Audit.md), [persistent fitting](../design/RC6-Persistent-Fittings-and-Discovery.md) | [Profile smoke](../../tools/local_profile_smoke.gd), [selected fit](../../tools/e17r_selected_fit_smoke.gd), [native PR and release evidence](../Windows-Candidates.md) |
| UI, practice and presentation | [UI scripts](../../game/ui/), [game art](../../game/art/), [interface integration](../art/RC5-Interface-Integration.md) | [Core HUD smoke](../../tools/c13_core_hud_smoke.gd), [four-mode UI](../../tools/r37_full_mode_ui_smoke.gd), [production roster](../../tools/v23_production_roster_smoke.gd) |
| Balance experiment harness | [Tools](../../tools/), [reaction-model contract](../design/L40-Human-Reaction-Pilot.md), [entry methodology](../design/Encounter-Lab-Automated-Balance-Plan.md) | [Exact evidence index](../design/evidence/README.md) |
| CI, packaging and release | [Fast gate](../../.github/workflows/windows-playtest.yml), [full gate](../../.github/workflows/windows-full-playtest.yml), [selector](../../tools/ci_fast_checks.py), [contribution guide](../../CONTRIBUTING.md) | [Five-PR policy](../prototype/CI-Five-PR-Checkpoint-Policy.md), [native verified candidates](../Windows-Candidates.md), [generated-asset policy](../art/README.md) |
| Runtime performance and verified source preparation | [Certified packaging](RC7-Certified-Package-Integration.md), [runtime registry](../../game/rc/certified_source_registry.gd), [technical decisions T-06 and G-04](Decisions-and-Restrictions.md) | [Performance, UI and CI cycles](RC7-Performance-UI-Cycle-Register.md), [final native verification](https://github.com/mmilja/project-starfall/pull/580) |
| Audiovisual and UI engineering | [Art and audio direction](../art/README.md), [audio/effects/UI cycle register](RC7-Audio-Effects-UI-Polish-Register.md) | [Final native verification](https://github.com/mmilja/project-starfall/pull/580); human listening and visual review remain separate. |

The [25-cycle integrated improvement register](Starfall-25-Integrated-Cycle-Register.md) tracks new performance, gameplay robustness, UI, CI and maintainability audits together.

## Scope of technical records

- The PR/implementation plan and phase-specific design cards explain what changed and why; use [RC7 implementation plan](../design/RC7-Vertical-Slice-Implementation-Plan.md) as the current vertical-slice example.
- The [evidence index](../design/evidence/README.md) maps data back to exact test and build identities. Do not reuse a pass from an unrelated source.
- The [historical phase records](../prototype/README.md) preserve earlier implementation notes, contracts and measurements. They are useful for regression history, not new requirements.
- Active tests run with their exact workflow arguments and markers; historical diagnostic scripts and archived evidence need not be run on every docs-only PR.

Use the current code and full workflow as the detailed implementation source of truth. If an observed behavior differs from an approved contract, report it as a discrepancy; do not silently change the contract to match.
