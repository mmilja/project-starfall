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
| Runtime performance and verified source preparation | [Certified packaging](RC7-Certified-Package-Integration.md), [runtime registry](../../game/rc/certified_source_registry.gd), [technical decisions T-06 and G-04](Decisions-and-Restrictions.md) | [Performance, UI and CI cycles](RC7-Performance-UI-Cycle-Register.md), [startup and launch timing](RC7-Startup-Launch-Evidence.md), [final native verification](https://github.com/mmilja/project-starfall/pull/580) |
| Audiovisual and UI engineering | [Art and audio direction](../art/README.md), [audio/effects/UI cycle register](RC7-Audio-Effects-UI-Polish-Register.md) | [Final native verification](https://github.com/mmilja/project-starfall/pull/580); human listening and visual review remain separate. |

The [25-cycle integrated improvement register](Starfall-25-Integrated-Cycle-Register.md) records the completed integrated phase. The [15 measurable improvement cycles](Starfall-15-Measurable-Cycle-Register.md#final-hosted-qualification-and-merge) record the subsequent #607 qualification.

## Runtime map

| Stage | Start reading here |
| --- | --- |
| Launch and identity | [Godot project](../../game/project.godot) → [Core entry scene](../../game/rc/core_entry.tscn) → [entry script](../../game/rc/private_core_entry.gd) and [runtime scope](../../game/rc/private_scope.gd). |
| Campaign and fitting | [Normal campaign session](../../game/profile/normal_campaign_session.gd), [Expert journey](../../game/profile/expert_journey.gd), [Bullet campaigns](../../game/profile/full_bullet_journey.gd) and [fitting contract](../../game/profile/core_fit_contract.gd). |
| Encounter and combat | [WaveDirector](../../game/combat/wave_director.gd), [Sortie](../../game/combat/sortie.gd) and [RunState](../../game/combat/run_state.gd). The certified export can supply precomputed inputs through the [registry](../../game/rc/certified_source_registry.gd). |
| Settlement and saving | The campaign journey validates its result. [LocalProfile](../../game/profile/local_profile.gd) validates and saves eligible records. Lab sessions are isolated from campaign banking. |

### Accessibility warning preview

[Navigation](../../game/ui/navigation.gd) owns the Settings disclosure, its focus and scroll behavior. [RailVisualPreview](../../game/ui/rail_visual_preview.gd) mounts the sample controls and owns their temporary visual state. The first visible opening reads saved preferences. Subsequent edits affect the sample only.

The [first-open probe](../../tools/rc7_warning_first_open_probe.gd) exercises this through the packaged Settings menu at four UI scales with keyboard, controller and pointer. The [exported UI workflow](../../.github/workflows/rc7-menu-ui-check.yml) runs the probe alongside campaign and Settings return checks. The probe covers behavior and control state. Physical display readability needs a human check.

### Terminal salvage result presentation

[ResultsProgress](../../game/rc/results_progress.gd) owns the formatting of already-identified salvage choices, including the visible caption, accessible description, effect text, icon and container styling. [Navigation](../../game/ui/navigation.gd) retains the terminal's original-label identity resolution, ambiguous-label rejection, signal ownership and existing noninteractive effect-detail binding. The terminal still owns the offered parts and confirmation/settlement. The extraction does not alter rewards, profile writes, attempts, retry, focus or control order.

A matched exported RC7 L42 Cyclic baseline and candidate using Godot 4.7.2 exercised the real Normal entry and Retry; [salvage presentation](../../tools/rc7_salvage_presentation_smoke.gd) passed four offers, [salvage effects](../../tools/rc7_salvage_effect_probe.gd) passed eight, [mixed-input choice](../../tools/rc7_mixed_salvage_probe.gd) passed twelve and [Results reading](../../tools/rc7_results_reading_probe.gd) passed 77 assertions, all with zero failures. The first four logs matched byte-for-byte; Results reading matched after normalizing runtime object-instance IDs. The source change is limited to the two UI files; reversing the extraction reconstructs both baseline files byte-for-byte. Baseline `37fcefba8b6ef891a8c2343c89e9689ba71ae193`; tested game tree `4b16be20332d998ec36b93cc26237ef37d259920`. These are matching-editor exported checks, not native Windows or human playtest evidence.

## Test and evidence types

| Type | How to use it |
| --- | --- |
| Required workflow checks | Use the [focused Windows workflow](../../.github/workflows/windows-playtest.yml) and [full Windows workflow](../../.github/workflows/windows-full-playtest.yml) with the [checkpoint policy](../prototype/CI-Five-PR-Checkpoint-Policy.md). Use the applicable additional gates for the exact engineering export or release under review. A skipped job provides no pass evidence. |
| Optional probes | Use the method and source named in each report. For example, the [C15 Audio Reset probe](Starfall-Measured-Cycle-15-Audio-Reset-Evidence.md) adds diagnostic evidence outside the required workflow inventory. |
| Historical evidence | Use the [evidence index](../design/evidence/README.md) and its original commit, profile and sample. Later changes require applicable verification on their own source. |
| Human checks | Use the [human playtest brief](../design/RC7-Human-Playtest-Brief.md) for readability, accessibility, sound, replay value and physical hardware measurements. |

## Scope of technical records

- The PR/implementation plan and phase-specific design cards explain what changed and why; use [RC7 implementation plan](../design/RC7-Vertical-Slice-Implementation-Plan.md) as the current vertical-slice example.
- The [evidence index](../design/evidence/README.md) maps data back to exact test and build identities. Do not reuse a pass from an unrelated source.
- The [historical phase records](../prototype/README.md) preserve earlier implementation notes, contracts and measurements. They are useful for regression history, not new requirements.
- Active tests run with their exact workflow arguments and markers; historical diagnostic scripts and archived evidence need not be run on every docs-only PR.

Use the current code and full workflow as the detailed implementation source of truth. If an observed behavior differs from an approved contract, report it as a discrepancy; do not silently change the contract to match.
