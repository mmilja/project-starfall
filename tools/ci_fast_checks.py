"""Select actual existing Windows checks, without copying their assertions.

The full workflow remains the canonical test registry. The fast required
check runs the original PowerShell blocks for a small critical core and
affected paths, including any newly changed registered smoke test.
"""
from __future__ import annotations

import argparse
from concurrent.futures import ThreadPoolExecutor
import difflib
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import time

FULL = Path(".github/workflows/windows-full-playtest.yml")
RC7_NATIVE = Path(".github/workflows/rc7-l42-cyclic-windows.yml")
RC7_NATIVE_SMOKE = "rc7_l42_four_modes_smoke.gd"
RC7_PARALLEL = Path(".github/workflows/rc7-parallel-native-sector-probe.yml")
RC7_PARALLEL_SMOKE = "rc7_parallel_sector_smoke.gd"
RC7_PROGRESSION = Path(".github/workflows/rc7-parallel-progression-probe.yml")
RC7_PROGRESSION_SMOKE = "rc7_parallel_progression_smoke.gd"
RC7_LOCAL_SMOKES = (
    (Path(".github/workflows/rc7-menu-ui-check.yml"), (
        "rc7_alternate_stale_preset_probe.gd", "rc7-menu-ui-check", "C25 LOCKED FIT cases=12 checks=319",
        ('mkdir -p "$RUNNER_TEMP/alternate-stale-presentation-profile"', "set -euo pipefail"))),
    (Path(".github/workflows/rc7-menu-ui-check.yml"), (
        "rc7_specialist_preview_probe.gd", "rc7-menu-ui-check", "RC7 SPECIALIST PREVIEW",
        ('mkdir -p "$RUNNER_TEMP/specialist-preview-profile"', "set -euo pipefail"))),
    (Path(".github/workflows/rc7-menu-ui-check.yml"), (
        "rc7_warning_first_open_probe.gd", "rc7-menu-ui-check", "C24 WARNING FIRST cases=12 checks=218",
        ('mkdir -p "$RUNNER_TEMP/warning-first-open-profile"', "set -euo pipefail"))),
    (Path(".github/workflows/rc7-menu-ui-check.yml"), (
        "rc7_comparison_settings_return_probe.gd", "rc7-menu-ui-check", "C23 COMPARISON RETURN cases=8 checks=143",
        ('mkdir -p "$RUNNER_TEMP/comparison-return-profile"', "set -euo pipefail"))),
    (Path(".github/workflows/rc7-menu-ui-check.yml"), (
        "rc7_missile_preview_probe.gd", "rc7-menu-ui-check", "RC7 MISSILE PREVIEW",
        ('mkdir -p "$RUNNER_TEMP/missile-preview-profile"', "set -euo pipefail"))),
    (Path(".github/workflows/rc7-menu-ui-check.yml"), (
        "rc7_reserved_binding_probe.gd", "rc7-menu-ui-check", "C22 RESERVED BINDINGS cases=8 checks=82 failures=0",
        ('mkdir -p "$RUNNER_TEMP/reserved-binding-profile"', "set -euo pipefail"))),
    (Path(".github/workflows/rc7-menu-ui-check.yml"), (
        "rc7_utility_preview_probe.gd", "rc7-menu-ui-check", "RC7 UTILITY PREVIEW",
        ('mkdir -p "$RUNNER_TEMP/utility-preview-profile"', "set -euo pipefail"))),
    (Path(".github/workflows/rc7-menu-ui-check.yml"), (
        "rc7_seed_input_probe.gd", "rc7-menu-ui-check", "LAB SEED INPUT native_paste=false checks=7 failures=0",
        ('p="$RUNNER_TEMP/lab-seed-input"', "set -euo pipefail"))),
    (Path(".github/workflows/rc7-menu-ui-check.yml"), (
        "rc7_fit_source_reading_probe.gd", "rc7-menu-ui-check", "FIT SOURCE READ failures=0",
        ("for scale in 100 125 150 175", "popup=true input_selected=true", "set -euo pipefail"))),
    (Path(".github/workflows/rc7-menu-ui-check.yml"), (
        "rc7_roadmap_reading_probe.gd", "rc7-menu-ui-check", "ROADMAP READ failures=0",
        ("for scale in 100 125 150 175", "focus=22 reverse=true filter=true fixed=true profile=true", "set -euo pipefail"))),
    (Path(".github/workflows/rc7-menu-ui-check.yml"), (
        "rc7_mixed_salvage_probe.gd", "rc7-menu-ui-check", "C21 MIXED SALVAGE offers=12",
        ('mkdir -p "$RUNNER_TEMP/mixed-salvage-profile"', "set -euo pipefail"))),
    (Path(".github/workflows/rc7-menu-ui-check.yml"), (
        "rc7_secondary_tradeoff_probe.gd", "rc7-menu-ui-check", "RC7 SECONDARY TRADEOFF",
        ('mkdir -p "$RUNNER_TEMP/secondary-tradeoff-profile"', "set -euo pipefail"))),
    (Path(".github/workflows/rc7-menu-ui-check.yml"), (
        "rc7_salvage_effect_probe.gd", "rc7-menu-ui-check", "RC7 SALVAGE EFFECT UI offers=8",
        ('mkdir -p "$RUNNER_TEMP/salvage-effect-profile"', "set -euo pipefail"))),
    (Path(".github/workflows/rc7-menu-ui-check.yml"), (
        "rc7_results_reading_probe.gd", "rc7-menu-ui-check", "RESULT READING checks=77 failures=0",
        ('mkdir -p "$RUNNER_TEMP/results-reading-profile"', "set -euo pipefail"))),
    (Path(".github/workflows/rc7-menu-ui-check.yml"), (
        "rc7_exposed_terminal_contact_probe.gd", "rc7-menu-ui-check", "TERMINAL CONTACT $route",
        ("for route in orbital_defense dead_colony the_hive", "checks=8 failures=0", "set -euo pipefail"))),
    (Path(".github/workflows/rc7-menu-ui-check.yml"), (
        "rc7_salvage_presentation_smoke.gd", "rc7-menu-ui-check", "RC7 SALVAGE UI offers=4",
        ('mkdir -p "$RUNNER_TEMP/salvage-profile"', "set -euo pipefail"))),
    (Path(".github/workflows/rc7-menu-ui-check.yml"), (
        "rc7_lab_recovery_caption_smoke.gd", "rc7-menu-ui-check", "RC7 LAB RECOVERY actual_collections=5",
        ("mkdir -p \"$RUNNER_TEMP/lab-recovery-profile\"", "set -euo pipefail"))),
    (Path(".github/workflows/rc7-result-navigation-check.yml"), (
        "rc7_result_navigation_smoke.gd", "rc7-result-navigation-check", "RC7 RESULT NAVIGATION actual_expert_replay=1 actual_bullet_replays=2",
        ("scenario: [replays, expert, bullet]", "matrix.scenario == 'replays'", "d47503250c0d395c93528f2edd1a93363ba6acdbfc9c9bfec236115dd975b0dd", "sha256sum -c -", "set -euo pipefail"))),
    (Path(".github/workflows/rc7-result-navigation-check.yml"), (
        "rc7_campaign_offer_navigation_smoke.gd", "rc7-result-navigation-check", "RC7 CAMPAIGN OFFER mode=$MODE clears=6",
        ("scenario: [replays, expert, bullet]", "matrix.scenario != 'replays'", "MODE: ${{ matrix.scenario }}", "set -euo pipefail"))),
    (Path(".github/workflows/rc7-menu-ui-check.yml"), (
        "rc7_campaign_tabs_smoke.gd", "rc7-menu-ui-check", "CAMPAIGN TABS checks=",
        ("d47503250c0d395c93528f2edd1a93363ba6acdbfc9c9bfec236115dd975b0dd", "sha256sum -c -", "set -euo pipefail"))),
    (Path(".github/workflows/rc7-menu-ui-check.yml"), (
        "rc7_console_identity_smoke.gd", "rc7-menu-ui-check", "IDENTITY checks=",
        ("mkdir -p \"$RUNNER_TEMP/identity-profile\"", "set -euo pipefail"))),
    (Path(".github/workflows/rc7-reference-cache-check.yml"), (
        "rc7_reference_cache_smoke.gd", "rc7-reference-cache-check", "REFERENCE CACHE checks=",
        ("route: [orbital_defense, dead_colony, crimson_nebula, the_hive, event_horizon, final_armada]", "expert_bullet_campaign_contract_v1", 'wait "${pids[$i]}"', 'exit "$status"'))),
)
BASE = (
    "c01_core_survival_smoke.gd", "c02_passive_shield_smoke.gd",
    "c05_attempt_seed_smoke.gd", "c19_static_pressure_smoke.gd",
    "c21_manifest_runtime_smoke.gd", "n05_core_mode_records_smoke.gd",
)
STRATEGY = (
    "s02_class_plan_smoke.gd", "s04_evasive_route_smoke.gd",
    "s05_support_role_smoke.gd", "s06_volatile_source_smoke.gd",
    "s07_commander_order_smoke.gd",
)
UI = ("c12_classic_field_smoke.gd", "c13_core_hud_smoke.gd", "c14_core_practice_smoke.gd")
PRESENTATION = ("r10_enemy_presentation_smoke.gd", "r11_sector_backdrops_smoke.gd", "r48a_threat_source_smoke.gd")
SAVE = ("c16_core_outcome_smoke.gd", "c17_core_compatibility_smoke.gd", "c18_campaign_handoff_smoke.gd")
# Native-sensitive changes require early full. Locally verified route
# wiring may use the owner-approved five-PR native checkpoint. Save
# checks still run whenever any authority file changes.
RISK = (
    ".github/workflows/", "tools/ci_fast_checks.py", "tools/package_windows.py",
    "tools/check_core_candidate.py", "tools/run_rc7_normal_core_tail_gate.py",
    "tools/benchmark_rc7_normal_core_tail.py", "tools/run_rc7_expert_early_pair_gate.py",
    "tools/benchmark_rc7_expert_early_pair.py", "game/project.godot", "game/export_presets.cfg",
    "game/profile/", "game/combat/run_state.gd", "game/combat/core_mode_records.gd",
    "game/combat/core_campaign", "game/rc/private_scope.gd",
    "game/combat/pressure/manifest_encounter.gd", "game/combat/pressure/budget_run.gd",
)
# Exact certificate authority and actual package/native binding files must
# not be deferred by the ordinary five-PR checkpoint. Optional benchmark and
# detached timing-report tools are deliberately not included in this set.
CERTIFICATE_RISK = frozenset((
    "game/rc/certified_source_graph.gd", "game/rc/rc7_cyclic_seed_bank.gd",
    "game/rc/rc7_cyclic_seed_bank_data.gd", "tools/package_rc7_l42_cyclic.py",
    "tools/rc7_certified_sources_generate.gd", "tools/rc7_certified_sources_package.py",
    "tools/rc7_certified_package_binding_probe.gd", "tools/run_rc7_certified_entry_gate.py",
    "tools/hardening_pck_inventory.py", "tools/rc7_native_boot_measurement.py",
    "tools/run_rc7_lifecycle_benchmark.py",
))
# Independently isolated headless scripts only; no native visual/UI
# captures, shared outputs or unreviewed novel test in the concurrent pool.
PARALLEL_SCRIPTS = frozenset(BASE+SAVE+STRATEGY+(
    "r47_physical_pickups_smoke.gd", "r48a_threat_source_smoke.gd",
    "l03_encounter_lab_ui_smoke.gd", "l12_bullet_stress_smoke.gd",
    "s08_strategy_compiler_smoke.gd", "s09_strategy_grammar_smoke.gd",
    "s09a_return_reserve_smoke.gd",
    "s10a_orbital_strategy_campaign_smoke.gd",
    "s10b_orbital_return_campaign_smoke.gd",
    "s10c1_orbital_demo_campaign_smoke.gd",
    "s10c2_orbital_terminal_demo_campaign_smoke.gd",
    "s11a_colony_strategy_campaign_smoke.gd",
    "s11b_colony_command_return_smoke.gd",
    "s11c_colony_equipment_demo_smoke.gd",
    "s12a_crimson_strategy_campaign_smoke.gd",
    "s12b_crimson_return_campaign_smoke.gd",
    "s12c_crimson_equipment_demo_smoke.gd",
    "s13a_hive_strategy_campaign_smoke.gd",
    "s13b1_hive_delivery_campaign_smoke.gd",
    "s13b2_hive_return_campaign_smoke.gd",
    "s13c_hive_equipment_demo_smoke.gd",
    "s14a_horizon_strategy_campaign_smoke.gd",
    "s14b_horizon_return_campaign_smoke.gd",
    "s14c_horizon_utility_smoke.gd",
    "s15a_armada_strategy_campaign_smoke.gd",
    "s15b_armada_return_campaign_smoke.gd",
    "s15c_armada_dart_smoke.gd",
    "s16_expert_strategy_campaign_smoke.gd",
    "s17_bullet_strategy_campaign_smoke.gd",
))
# Full native-only comprehensive actual-route regressions. These still
# require their exact registered native assertions, early, on the same head.
# Do not duplicate long campaign flights in the fast basic gate as well.
# R36 consumes real completed R32 records; R37 consumes R36 records from the same
# full-workflow job. Its isolated Hangar counterpart does not mint authority.
HANGAR_PROBE = "q15_shared_hangar_visual_probe.gd"
GP_CONTACT = "gp_cycle1_contact_witness.gd"
GP_WELLWRIGHT = "gp_cycle2_wellwright_contact_witness.gd"
NATIVE_CHECKPOINT_ONLY = frozenset((
    "r32_integrated_candidate_smoke.gd", "r36_full_bullet_authority_smoke.gd",
    # Native-checkpoint source flights already run in the full registered
    # workflow; a four-sector authority batch must not repeat these long
    # route clears within the 12-minute focused gate.
    "r20_crimson_redesign_smoke.gd", "r21_hive_redesign_smoke.gd",
    "r22_horizon_redesign_smoke.gd", "r23_armada_redesign_smoke.gd",
    "r26_frigate_redesign_smoke.gd", "r27_regent_redesign_smoke.gd",
    "r28_custodian_redesign_smoke.gd", "r29_bastion_redesign_smoke.gd",
    "s12b_crimson_return_campaign_smoke.gd", "s13b2_hive_return_campaign_smoke.gd",
    "s14b_horizon_return_campaign_smoke.gd", "s15b_armada_return_campaign_smoke.gd",
    "v12_crimson_ghostwing_live_smoke.gd", "v13_hive_brood_live_smoke.gd",
    "v14_horizon_sources_live_smoke.gd", "v15_armada_sources_live_smoke.gd",
    # These are complete multi-mode production flights with physical
    # source witnesses; run the unchanged tests in the mandatory native
    # checkpoint, not a second time in the short focused gate.
    "v10_orbital_picket_live_smoke.gd", "v11_colony_industrial_live_smoke.gd",
    "v12_crimson_ghostwing_live_smoke.gd", "v13_hive_brood_live_smoke.gd",
    "v14_horizon_sources_live_smoke.gd", "v15_armada_sources_live_smoke.gd",
    "v20_expert_tactics_smoke.gd", "v21_bullet_cadence_smoke.gd",
    "v22_hybrid_tactics_smoke.gd", "v22_hybrid_cadence_smoke.gd",
    "v23_production_roster_smoke.gd",
    "r34_bullet_campaign_smoke.gd", "r35_expert_bullet_campaign_smoke.gd", "r38_expert_pacing_smoke.gd",
    "r37_full_mode_ui_smoke.gd", "s18_expert_bullet_strategy_campaign_smoke.gd",
    "l02_encounter_lab_smoke.gd",
    "s19_strategy_rank_matrix_smoke.gd", "s19_strategy_four_modes_smoke.gd",
    RC7_NATIVE_SMOKE, RC7_PARALLEL_SMOKE, RC7_PROGRESSION_SMOKE,
    *(entry[0] for _, entry in RC7_LOCAL_SMOKES),
))
PROFILE_DIR = re.compile(r"""(?im)^\s*\$env:APPDATA\s*=\s*Join-Path\s+\$env:RUNNER_TEMP\s+['"]([a-z0-9_-]+)['"]\s*$""")
TOOL = re.compile(r"\btools/([A-Za-z0-9_]+\.gd)\b")


def read_blocks(text: str):
    """Read the repository's controlled 2/6/8/10-space literal-step format.

    This is not a general YAML parser. Fail closed if a selected registered
    test is not a self-contained headless Godot block.
    """
    steps = []
    for m in re.finditer(r"(?m)^      - name: ([^\r\n]+)\n", text):
        rest = text[m.end():]
        boundary = re.search(r"(?m)^ {2}[^ ]|^      - ", rest)
        section = rest[:boundary.start()] if boundary else rest
        run = re.search(r"(?m)^        run: \|\n((?:^ {10}[^\n]*\n|^\n)+)", section)
        if not run:
            continue
        command = "\n".join(line[10:] if line.startswith(" "*10) else line
                            for line in run.group(1).splitlines()).rstrip()
        names = set(TOOL.findall(command))
        if not names:
            continue
        eligible = ("--headless --path game" in command
                    and "$env:GODOT_EDITOR" in command
                    and not re.search(r"\b(?:builds/|--export|export_templates)\b", command))
        steps.append((m.group(1), names, command, eligible))
    return steps


def required_pair_registry(text: str, direct_steps):
    """Expand only the five exact reviewed full-checkpoint pairs for focused selection."""
    from benchmark_rc7_headless_pairs import PAIRS, ERROR, NO_SCENE_PAIRS
    gate = 'tools/run_rc7_headless_pair_gate.py'
    specs = {
        'hive': ('windows-rc2-integration',
                 'Verify S13b2 and S13c actual Hive linked return and physical demonstration on Windows',
                 (('s13b2_hive_return_campaign_smoke.gd','Verify S13b2 actual Hive linked reinforcement return on Windows','s13b2-hive-return'),
                  ('s13c_hive_equipment_demo_smoke.gd','Verify S13c actual Hive physical and terminal demonstrations on Windows','s13c-hive-demo'))),
        'lab': ('windows-rc2-lab-sources',
                'Verify L02 and L39 actual isolated receipts and calibrated Lab entry on Windows',
                (('l02_encounter_lab_smoke.gd','Verify L02 real isolated encounter receipts across all six sectors and four modes','l02-encounter-lab'),
                 ('l39_calibrated_lab_smoke.gd','Verify L39 actual calibrated Test Lab menu, full entry, repeat and isolation','l39-calibrated-lab'))),
        'paced-expert': ('windows-paced-expert',
                         'Verify R38 and S16 actual paced Expert and six-sector strategic campaign on Windows',
                         (('r38_expert_pacing_smoke.gd','Verify R38 paced Expert and Expert Bullet actual matched duration on Windows','r38-paced-expert'),
                          ('s16_expert_strategy_campaign_smoke.gd','Verify S16 actual six-sector Expert strategic campaign on Windows','s16-expert-strategy'))),
        'bullet-normal-hive': ('windows-bullet-normal',
                               'Verify R34 and S13a actual matched Normal Bullet and Hive strategic campaigns on Windows',
                               (('r34_bullet_campaign_smoke.gd','Verify R34 actual six matched Normal Bullet sectors and pressure on Windows','r34-full-bullet-campaign'),
                                ('s13a_hive_strategy_campaign_smoke.gd','Verify S13a actual Hive strategic campaign authority on Windows','s13a-hive-strategy'))),
        'orbital-colony-qualification': ('windows-normal-core',
                         'Verify C25r and C26r actual Orbital and Colony qualification on Windows',
                         (('c25r_orbital_qualification_smoke.gd','Verify C25r actual Orbital Core candidate and measured recovery on Windows','c25r-orbital-qualification-profile'),
                          ('c26r_colony_qualification_smoke.gd','Verify C26r actual Colony Core candidate and measured recovery on Windows','c26r-colony-qualification-profile'))),
    }
    if set(PAIRS) != set(specs) or len(re.findall(r'(?i)\brun_rc7_headless_pair_gate\.py\b', text)) != len(specs):
        raise ValueError('Required measured pair contract missing or duplicated')
    job_matches = list(re.finditer(r'(?m)^  (windows-[A-Za-z0-9_-]+):\n', text))
    jobs = {m.group(1):text[m.end():(job_matches[i+1].start() if i+1<len(job_matches) else len(text))] for i,m in enumerate(job_matches)}
    registered = set().union(*(names for _,names,_,_ in direct_steps))
    result = []
    for pair,(job,title,entries) in specs.items():
        if job not in jobs or tuple(script for script,_ in PAIRS[pair]) != tuple(e[0] for e in entries):
            raise ValueError(f'Wrong required pair job or members: {pair}')
        block = '\n'.join([
            '      - name: '+title,
            '        shell: pwsh',
            '        env:',
            '          HEAD_SHA: ${{ github.event.pull_request.head.sha || github.sha }}',
            '          PYTHONIOENCODING: utf-8',
            '        run: |',
            *(['          python -m unittest discover -s tools -p test_benchmark_rc7_headless_pairs.py',
               '          if ($LASTEXITCODE -ne 0) { throw "Required pair runner tests failed" }'] if pair in {'hive','bullet-normal-hive'} else []),
            f'          python {gate} --godot "$env:GODOT_EDITOR" --pair {pair} --output "$env:RUNNER_TEMP/required-headless-{pair}" --expected-head "$env:HEAD_SHA"',
            '          if ($LASTEXITCODE -ne 0) { throw "Required R34 and S13a source verification failed" }' if pair=='bullet-normal-hive' else
            f"          if ($LASTEXITCODE -ne 0) {{ throw 'Required {pair} source verification failed' }}",
        ])
        starts=list(re.finditer(r'(?m)^      - ',jobs[job]))
        blocks=[jobs[job][m.start():(starts[i+1].start() if i+1<len(starts) else len(jobs[job]))].rstrip() for i,m in enumerate(starts)]
        found=[b for b in blocks if gate in b or b.startswith('      - name: '+title+'\n')]
        if found != [block]:
            raise ValueError(f'Required pair invocation changed or duplicated: {pair}')
        for (script,marker),(_,old_title,profile) in zip(PAIRS[pair],entries):
            if script in registered or re.search(r'(?i)\btools[/\\]'+re.escape(script)+r'\b',text):
                raise ValueError(f'Duplicate required pair case: {script}')
            command='\n'.join([
                f"$env:APPDATA = Join-Path $env:RUNNER_TEMP '{profile}'",
                f'$pilot = (Resolve-Path tools/{script}).Path',
                '$log = & $env:GODOT_EDITOR --headless --path game --fixed-fps 60 --script $pilot' + ('' if pair in NO_SCENE_PAIRS else ' res://rc/private_core_entry.tscn') + ' 2>&1',
                '$code = $LASTEXITCODE',
                '$log | Write-Output',
                f'if ($code -ne 0 -or ($log | Select-String \'{ERROR.pattern}\') -or -not ($log | Select-String \'{marker}\')) {{ throw "Required {script} focused verification failed" }}',
            ])
            registered.add(script)
            result.append((old_title,{script},command,True))
    return result


def required_normal_tail_registry(text, direct_steps):
    """Expand only the exact reviewed five-case required Normal Core tail."""
    from benchmark_rc7_normal_core_tail import CASES, RECOVERY
    from benchmark_rc7_headless_pairs import ERROR
    gate = "tools/run_rc7_normal_core_tail_gate.py"
    title = "Verify C27r C28r C29r C30r and L10 actual independent Normal Core proofs on Windows"
    specs = (
        ("c27r_crimson_qualification_smoke.gd", "Verify C27r actual Crimson Core candidate and measured recovery on Windows", "c27r-crimson-qualification-profile"),
        ("c28r_hive_qualification_smoke.gd", "Verify C28r actual Hive Core candidate and measured recovery on Windows", "c28r-hive-qualification-profile"),
        ("c29r_horizon_qualification_smoke.gd", "Verify C29r actual Horizon Core candidate and measured recovery on Windows", "c29r-horizon-qualification-profile"),
        ("c30r_armada_qualification_smoke.gd", "Verify C30r actual Armada Core candidate and six-route technical completion on Windows", "c30r-armada-qualification-profile"),
        ("l10_recovery_order_smoke.gd", "Verify L10 canonical recovery source order in all modes and sectors", "l10-recovery-order"),
    )
    if tuple(script for script, _, _ in CASES) != tuple(e[0] for e in specs) or len(re.findall(r"(?i)\brun_rc7_normal_core_tail_gate\.py\b", text)) != 1:
        raise ValueError("Required Normal Core tail registry missing or duplicated")
    job = re.search(r"(?ms)^  windows-normal-core:\n(.*?)(?=^  windows-|\Z)", text)
    if not job:
        raise ValueError("Missing Normal Core job")
    expected = "\n".join([
        "      - name: "+title,
        "        shell: pwsh",
        "        env:",
        "          HEAD_SHA: ${{ github.event.pull_request.head.sha || github.sha }}",
        "          PYTHONIOENCODING: utf-8",
        "        run: |",
        '          python '+gate+' --godot "$env:GODOT_EDITOR" --output "$env:RUNNER_TEMP/required-normal-core-tail" --expected-head "$env:HEAD_SHA"',
        "          if ($LASTEXITCODE -ne 0) { throw 'Required Normal Core tail source verification failed' }",
    ])
    section = job.group(1)
    starts = list(re.finditer(r"(?m)^      - ", section))
    blocks = [section[m.start():(starts[i+1].start() if i+1<len(starts) else len(section))].rstrip()
              for i,m in enumerate(starts)]
    found = [block for block in blocks if gate in block or block.startswith("      - name: "+title+"\n")]
    if found != [expected]:
        raise ValueError("Required Normal Core tail invocation changed or duplicated")
    registered = set().union(*(names for _, names, _, _ in direct_steps))
    result = []
    for (script, marker, _), (_, old_title, profile) in zip(CASES, specs):
        if script in registered or re.search(r"(?i)\btools[/\\]"+re.escape(script)+r"\b", text):
            raise ValueError("Duplicate required Normal Core tail case: "+script)
        command = "\n".join([
            f"$env:APPDATA = Join-Path $env:RUNNER_TEMP '{profile}'",
            f"$pilot = (Resolve-Path tools/{script}).Path",
            "$log = & $env:GODOT_EDITOR --headless --path game --fixed-fps 60 --script $pilot"+(" res://rc/private_core_entry.tscn" if script == RECOVERY[0] else "")+" 2>&1",
            "$code = $LASTEXITCODE",
            "$log | Write-Output",
            f'if ($code -ne 0 -or ($log | Select-String \'{ERROR.pattern}\') -or -not ($log | Select-String \'{marker}\')) {{ throw "Required {script} focused verification failed" }}',
        ])
        result.append((old_title, {script}, command, True))
    return result


def self_test_required_normal_tail(text, steps):
    from benchmark_rc7_normal_core_tail import CASES, RECOVERY
    expanded = required_normal_tail_registry(text, read_blocks(text))
    assert len(expanded) == len(CASES) == 5
    for runner in ("tools/run_rc7_normal_core_tail_gate.py", "tools/benchmark_rc7_normal_core_tail.py"):
        assert plan([runner], steps, lambda _: True)[2], "Required runner edit must trigger early full"
    for script, marker, _ in CASES:
        selected, engine, _ = plan(["tools/"+script], steps, lambda _: True)
        commands = [cmd for _,cmd in selected if script in cmd]
        assert engine and len(commands) == 1 and marker in commands[0]
        assert ("res://rc/private_core_entry.tscn" in commands[0]) == (script == RECOVERY[0])
        assert all(other == script or not any(other in cmd for _,cmd in selected) for other,_,_ in CASES)
    block = re.search(r"(?ms)^      - name: Verify C27r C28r C29r C30r and L10.*?(?=^  windows-|\Z)", text).group(0)
    for altered in (
            text.replace(block,"",1), text.replace(block,block+block,1),
            text.replace("--output \"$env:RUNNER_TEMP/required-normal-core-tail\"", "--output wrong",1),
            text.replace("throw 'Required Normal Core tail source verification failed'", "Write-Host ignored",1),
            text.replace(block,block.replace("        shell: pwsh","        if: false\n        shell: pwsh"),1),
            text + "\n      - name: Duplicate L10\n        shell: pwsh\n        run: |\n          $pilot = (Resolve-Path tools/l10_recovery_order_smoke.gd).Path\n          & $env:GODOT_EDITOR --headless --path game --script $pilot\n"):
        assert altered != text
        try:
            required_normal_tail_registry(altered, read_blocks(altered))
        except ValueError:
            pass
        else:
            raise AssertionError("altered required Normal Core tail accepted")


def required_expert_early_registry(text, direct_steps):
    """Expand only the exact reviewed two-case required Expert Early pair."""
    from benchmark_rc7_expert_early_pair import CASES
    from benchmark_rc7_headless_pairs import ERROR
    gate = "tools/run_rc7_expert_early_pair_gate.py"
    title = "Verify X10 and X11 actual independent Expert Crimson and Hive stages on Windows"
    specs = (
        ("x10_expert_crimson_stage_smoke.gd", "Verify X10 actual expanded Expert Crimson stage and Veil Marshal on Windows", "x10-expert-crimson-stage"),
        ("x11_expert_hive_stage_smoke.gd", "Verify X11 actual expanded Expert Hive stage and Hive Sovereign on Windows", "x11-expert-hive-stage"),
    )
    if tuple(script for script, _, _ in CASES) != tuple(e[0] for e in specs) or len(re.findall(r"(?i)\brun_rc7_expert_early_pair_gate\.py\b", text)) != 1:
        raise ValueError("Required Expert Early registry missing or duplicated")
    job = re.search(r"(?ms)^  windows-expert-early:\n(.*?)(?=^  windows-|\Z)", text)
    if not job:
        raise ValueError("Missing Expert Early job")
    expected = "\n".join([
        "      - name: "+title,
        "        shell: pwsh",
        "        env:",
        "          HEAD_SHA: ${{ github.event.pull_request.head.sha || github.sha }}",
        "          PYTHONIOENCODING: utf-8",
        "        run: |",
        '          python '+gate+' --godot "$env:GODOT_EDITOR" --output "$env:RUNNER_TEMP/required-expert-early-pair" --expected-head "$env:HEAD_SHA"',
        "          if ($LASTEXITCODE -ne 0) { throw 'Required Expert Early source verification failed' }",
    ])
    section = job.group(1)
    starts = list(re.finditer(r"(?m)^      - ", section))
    blocks = [section[m.start():(starts[i+1].start() if i+1<len(starts) else len(section))].rstrip()
              for i,m in enumerate(starts)]
    found = [block for block in blocks if gate in block or block.startswith("      - name: "+title+"\n")]
    if found != [expected]:
        raise ValueError("Required Expert Early invocation changed or duplicated")
    registered = set().union(*(names for _, names, _, _ in direct_steps))
    result = []
    for (script, marker, _), (_, old_title, profile) in zip(CASES, specs):
        if script in registered or re.search(r"(?i)\btools[/\\]"+re.escape(script)+r"\b", text):
            raise ValueError("Duplicate required Expert Early case: "+script)
        command = "\n".join([
            f"$env:APPDATA = Join-Path $env:RUNNER_TEMP '{profile}'",
            f"$pilot = (Resolve-Path tools/{script}).Path",
            "$log = & $env:GODOT_EDITOR --headless --path game --fixed-fps 60 --script $pilot"+" 2>&1",
            "$code = $LASTEXITCODE",
            "$log | Write-Output",
            f'if ($code -ne 0 -or ($log | Select-String \'{ERROR.pattern}\') -or -not ($log | Select-String \'{marker}\')) {{ throw "Required {script} focused verification failed" }}',
        ])
        result.append((old_title, {script}, command, True))
    return result


def self_test_required_expert_early(text, steps):
    from benchmark_rc7_expert_early_pair import CASES
    expanded = required_expert_early_registry(text, read_blocks(text))
    assert len(expanded) == len(CASES) == 2
    for script, marker in (
        ("x08_expert_orbital_stage_smoke.gd", "^X08 Expert Orbital stage rows=28 failures=0$"),
        ("x09_expert_colony_stage_smoke.gd", "^X09 Expert Colony stage rows=21 failures=0$"),
        ("x14_expert_campaign_cohesion_smoke.gd", "^X14 expanded Expert campaign stages=6 standalone=1 failures=0$"),
    ):
        result=[cmd for _,names,cmd,eligible in read_blocks(text) if script in names and eligible]
        assert len(result)==1 and marker in result[0]

    for runner in ("tools/run_rc7_expert_early_pair_gate.py", "tools/benchmark_rc7_expert_early_pair.py"):
        assert plan([runner], steps, lambda _: True)[2], "Required runner edit must trigger early full"
    for script, marker, _ in CASES:
        selected, engine, _ = plan(["tools/"+script], steps, lambda _: True)
        commands = [cmd for _,cmd in selected if script in cmd]
        assert engine and len(commands) == 1 and marker in commands[0]
        assert "res://rc/private_core_entry.tscn" not in commands[0]
        assert all(other == script or not any(other in cmd for _,cmd in selected) for other,_,_ in CASES)
    block = re.search(r"(?ms)^      - name: Verify X10 and X11 actual independent Expert Crimson and Hive stages.*?(?=^      - name: Verify X14 actual expanded Expert campaign)", text).group(0)
    for altered in (
            text.replace(block,"",1), text.replace(block,block+block,1),
            text.replace("--output \"$env:RUNNER_TEMP/required-expert-early-pair\"", "--output wrong",1),
            text.replace("throw 'Required Expert Early source verification failed'", "Write-Host ignored",1),
            text.replace(block,block.replace("        shell: pwsh","        if: false\n        shell: pwsh"),1),
            text + "\n      - name: Duplicate X11\n        shell: pwsh\n        run: |\n          $pilot = (Resolve-Path tools/x11_expert_hive_stage_smoke.gd).Path\n          & $env:GODOT_EDITOR --headless --path game --script $pilot\n"):
        assert altered != text
        try:
            required_expert_early_registry(altered, read_blocks(altered))
        except ValueError:
            pass
        else:
            raise AssertionError("altered required Expert Early accepted")


def self_test_required_pairs(text, steps):
    from benchmark_rc7_headless_pairs import PAIRS
    pairs = required_pair_registry(text, read_blocks(text))
    assert len(pairs) == 10 and {next(iter(names)) for _,names,_,_ in pairs} == {script for pair in PAIRS.values() for script,_ in pair}
    for _,names,command,eligible in pairs:
        assert eligible and len(names)==1
        script=next(iter(names))
        marker=next(marker for pair in PAIRS.values() for n,marker in pair if n==script)
        assert f'tools/{script}' in command and marker in command
    hive_block=re.search(r'(?ms)^      - name: Verify S13b2 and S13c.*?(?=^  windows-|\Z)',text).group(0)
    paced_block=re.search(r'(?ms)^      - name: Verify R38 and S16.*?(?=^  windows-|\Z)',text).group(0)
    bullet_block=re.search(r'(?ms)^      - name: Verify R34 and S13a.*?(?=^      - name: Verify private Core RC source editor entry and ordinary save isolation)',text).group(0)
    orbital_block=re.search(r'(?ms)^      - name: Verify C25r and C26r.*?(?=^      - name: Verify C27r C28r C29r C30r and L10)',text).group(0)
    mutations = [
        text.replace(orbital_block,'',1),
        text.replace(orbital_block,orbital_block+orbital_block,1),
        text.replace('--pair orbital-colony-qualification','--pair wrong',1),
        text.replace("throw 'Required orbital-colony-qualification source verification failed'","Write-Host ignored",1),
        text + "\n      - name: Duplicate C25r\n        shell: pwsh\n        run: |\n          $pilot = (Resolve-Path tools/c25r_orbital_qualification_smoke.gd).Path\n          & $env:GODOT_EDITOR --headless --path game --script $pilot\n",
        text + "\n      - name: Duplicate C26r\n        shell: pwsh\n        run: |\n          $pilot = (Resolve-Path tools/c26r_colony_qualification_smoke.gd).Path\n          & $env:GODOT_EDITOR --headless --path game --script $pilot\n",
        text.replace(bullet_block,'',1),
        text.replace(bullet_block,bullet_block+bullet_block,1),
        text.replace('--pair bullet-normal-hive','--pair wrong',1),
        text.replace('throw "Required R34 and S13a source verification failed"','Write-Host ignored',1),
        text.replace(bullet_block,bullet_block.replace('PYTHONIOENCODING: utf-8','PYTHONIOENCODING: ascii'),1),
        text + "\n      - name: Duplicate R34\n        shell: pwsh\n        run: |\n          $pilot = (Resolve-Path tools/r34_bullet_campaign_smoke.gd).Path\n          & $env:GODOT_EDITOR --headless --path game --script $pilot\n",
        text + "\n      - name: Duplicate S13a\n        shell: pwsh\n        run: |\n          $pilot = (Resolve-Path tools/s13a_hive_strategy_campaign_smoke.gd).Path\n          & $env:GODOT_EDITOR --headless --path game --script $pilot\n",
        text.replace(paced_block,'',1),
        text.replace(paced_block,paced_block+paced_block,1),
        text + "\n      - name: Duplicate paced Expert\n        shell: pwsh\n        run: |\n          $pilot = (Resolve-Path tools/s16_expert_strategy_campaign_smoke.gd).Path\n          & $env:GODOT_EDITOR --headless --path game --script $pilot\n",
        text.replace('--pair hive','--pair wrong',1),
        text.replace('--pair paced-expert','--pair wrong',1),
        text.replace(hive_block,'',1),
        text.replace(hive_block,hive_block+hive_block,1),
        text.replace('PYTHONIOENCODING: utf-8','PYTHONIOENCODING: ascii',1),
        text.replace("throw 'Required hive source verification failed'","Write-Host ignored",1),
        text.replace('        shell: pwsh\n        env:\n          HEAD_SHA:','        if: false\n        shell: pwsh\n        env:\n          HEAD_SHA:',1),
        text + "\n      - name: Duplicate\n        shell: pwsh\n        run: |\n          $pilot = (Resolve-Path tools/s13c_hive_equipment_demo_smoke.gd).Path\n          & $env:GODOT_EDITOR --headless --path game --script $pilot\n",
    ]
    for bad in mutations:
        assert bad != text
        try:
            required_pair_registry(bad,read_blocks(bad))
        except ValueError:
            pass
        else:
            raise AssertionError("altered required pair registry accepted")
    for native,companion in [("s13b2_hive_return_campaign_smoke.gd","s13c_hive_equipment_demo_smoke.gd"),("l02_encounter_lab_smoke.gd","l39_calibrated_lab_smoke.gd"),("r38_expert_pacing_smoke.gd","s16_expert_strategy_campaign_smoke.gd"),("r34_bullet_campaign_smoke.gd","s13a_hive_strategy_campaign_smoke.gd")]:
        selected,engine,full=plan(["tools/"+native],steps,lambda _:True)
        assert engine and full and not any(native in cmd or companion in cmd for _,cmd in selected)
        selected,engine,_=plan(["tools/"+companion],steps,lambda _:True)
        assert engine and any(companion in cmd for _,cmd in selected) and not any(native in cmd for _,cmd in selected)

    for script,companion in [("c25r_orbital_qualification_smoke.gd","c26r_colony_qualification_smoke.gd"),("c26r_colony_qualification_smoke.gd","c25r_orbital_qualification_smoke.gd")]:
        selected,engine,_=plan(["tools/"+script],steps,lambda _:True)
        assert engine and sum(script in cmd for _,cmd in selected)==1 and not any(companion in cmd for _,cmd in selected)
        command=next(cmd for _,cmd in selected if script in cmd)
        assert '--script $pilot 2>&1' in command and 'res://rc/private_core_entry.tscn' not in command


def rc7_native_registry(text: str):
    """The RC7 exported-pack campaign is a dedicated mandatory native gate.
    Admit only the exact independently runnable release step, never execute
    a second 24-flight native run in the short focused gate.
    """
    required = (
        "github.event.label.name == 'rc7-l42-cyclic-verify'",
        "runs-on: windows-latest",
        "ref: ${{ github.event.pull_request.head.sha || github.sha }}",
        "python tools/package_rc7_l42_cyclic.py",
        "python tools/rc7_generated_asset_gate.py",
    )
    if not all(token in text for token in required):
        raise ValueError("RC7 dedicated native gate missing exact release contract")
    matches = [(title,names,cmd) for title,names,cmd,_ in read_blocks(text)
               if RC7_NATIVE_SMOKE in names]
    if len(matches) != 1:
        raise ValueError("RC7 dedicated native campaign proof missing or duplicated")
    title,names,cmd=matches[0]
    required_proof = (
        "--headless --main-pack $pack --fixed-fps 60 --script $script",
        "^RC7 L42 actual four mode strategy clears=24 .*failures=0$",
        "$code -ne 0",
        "Exact RC7 full campaign verification failed",
    )
    if names != {RC7_NATIVE_SMOKE} or not all(token in cmd for token in required_proof):
        raise ValueError("RC7 dedicated native campaign assertions missing")
    # This entry is recognized only for native-only admission. It is not
    # runnable from the focused source checkout; the release workflow runs
    # the complete proof from its actual exported PCK.
    return [(title,names,cmd,True)]



def rc7_parallel_registry(text: str):
    """Recognize the separate exported-pack sector diagnostic.

    Registration makes the focused selector enforce its presence, but does
    not replace the original full campaign/progression gate.
    """
    required = (
        "github.event.label.name == 'rc7-parallel-minimum-probe'",
        "runs-on: windows-latest",
        "route: [orbital_defense, dead_colony, crimson_nebula, the_hive, event_horizon, final_armada]",
        "mode: [normal, expert, bullet, expert_bullet]",
        "needs: package",
        "python tools/package_rc7_l42_cyclic.py",
        "python tools/rc7_generated_asset_gate.py",
        "python tools/rc7_parallel_campaign_receipts.py --diagnostic-only",
        "github.event.label.name == 'rc7-parallel-candidate-probe'",
        "needs: [package, sector, progression]",
        "mode: [contracts, normal, expert, bullet, expert_bullet]",
        "d47503250c0d395c93528f2edd1a93363ba6acdbfc9c9bfec236115dd975b0dd",
        "--cases cases --progression progression",
        "combined-progression-*",
    )
    if not all(token in text for token in required):
        raise ValueError("RC7 parallel exported-sector diagnostic missing exact contract")
    matches = [(title, names, cmd) for title, names, cmd, _ in read_blocks(text)
               if RC7_PARALLEL_SMOKE in names]
    if len(matches) != 1:
        raise ValueError("RC7 parallel native sector proof missing or duplicated")
    title, names, cmd = matches[0]
    required_proof = (
        "--headless --main-pack $pack --fixed-fps 60 --script $script",
        "python tools/rc7_parallel_sector_receipt.py",
        "--exit-code $code",
        "Actual sector receipt failed",
        "$env:ZIP_SHA",
    )
    if names != {RC7_PARALLEL_SMOKE} or not all(token in cmd for token in required_proof):
        raise ValueError("RC7 parallel sector diagnostic assertions missing")
    progression = [(t, n, c) for t, n, c, _ in read_blocks(text)
                   if RC7_PROGRESSION_SMOKE in n]
    if len(progression) != 1 or progression[0][1] != {RC7_PROGRESSION_SMOKE}:
        raise ValueError("RC7 combined progression proof missing or duplicated")
    if not all(token in progression[0][2] for token in (
        "--headless --main-pack $pack --fixed-fps 60 --script $script -- $env:MODE $fixture",
        "python tools/rc7_parallel_progression_receipt.py",
        "--source $env:SOURCE --game-tree $env:GAME_TREE --archive-sha256 $env:ZIP_SHA",
        "Wrong historical fixture archive",
        "Actual progression receipt failed",
    )):
        raise ValueError("RC7 combined progression diagnostic assertions missing")
    # Standalone registry already registers this same progression script.
    return [(title, names, cmd, True)]



def rc7_progression_registry(text: str):
    """Recognize the independent actual progression contract probe."""
    required = (
        "github.event.label.name == 'rc7-parallel-progression-probe'",
        "runs-on: windows-latest",
        "mode: [contracts, normal, expert, bullet, expert_bullet]",
        "run-id: 52179212467",
        "Historical reference not qualified",
        "Wrong fixture source",
        "Invalid release ZIP",
    )
    if not all(token in text for token in required):
        raise ValueError("RC7 progression diagnostic missing exact fixture contract")
    matches = [(title, names, cmd) for title, names, cmd, _ in read_blocks(text)
               if RC7_PROGRESSION_SMOKE in names]
    if len(matches) != 1:
        raise ValueError("RC7 progression proof missing or duplicated")
    title, names, cmd = matches[0]
    required_proof = (
        "--headless --main-pack $pack --fixed-fps 60 --script $script -- $env:MODE $fixture",
        "Actual progression probe failed",
        "python tools/rc7_parallel_progression_receipt.py",
        "Actual progression receipt failed",
    )
    if names != {RC7_PROGRESSION_SMOKE} or not all(token in cmd for token in required_proof):
        raise ValueError("RC7 progression diagnostic assertions missing")
    return [(title, names, cmd, True)]


def check_results_reading_count(probe: str, workflow: str, registry_marker: str):
    """Bind the explicit Results assertion count to both admission checks.

    A source test adding assertions must update its declared count, the
    mandatory exported-menu marker and the focused registry together.
    Do not infer the count statically from conditional check() calls, and
    never relax the fixed count to a generic failures=0 marker.
    """
    declarations = re.findall(r"(?m)^const EXPECTED_RESULT_READING_CHECKS\s*:=\s*([1-9][0-9]*)$", probe)
    if len(declarations) != 1:
        raise ValueError("Results reading assertion count must be declared exactly once")
    expected = int(declarations[0])
    guard = "\n".join((
        "\tif checks!=EXPECTED_RESULT_READING_CHECKS:",
        "\t\tfailures+=1",
        '\t\tprinterr("RESULT READING FAIL exact assertion inventory expected=",EXPECTED_RESULT_READING_CHECKS," actual=",checks)',
    ))
    print_line = '\tprint("RESULT READING checks=",checks," failures=",failures)'
    exit_line = "\tquit(failures)"
    if (probe.count(guard) != 1 or probe.count(print_line) != 1 or probe.count(exit_line) != 1
            or not probe.index(guard) < probe.index(print_line) < probe.index(exit_line)):
        raise ValueError("Results reading explicit count must fail before its actual marker and exit")
    workflow_markers = re.findall(
        r"""(?m)^\s*grep -q '\^RESULT READING checks=([1-9][0-9]*) failures=0\$' "\$RUNNER_TEMP/results-reading\.log"$""", workflow)
    registry = re.fullmatch(r"RESULT READING checks=([1-9][0-9]*) failures=0", registry_marker)
    if len(workflow_markers) != 1 or registry is None:
        raise ValueError("Results reading requires one exact mandatory marker and registry marker")
    if int(workflow_markers[0]) != expected or int(registry[1]) != expected:
        raise ValueError(f"Results reading assertion count mismatch: probe={expected}, exported-menu={workflow_markers[0]}, focused-registry={registry[1]}")
    return expected


def self_test_results_reading_count(probe, workflow, marker):
    expected = check_results_reading_count(probe, workflow, marker)
    old = f"checks={expected}"
    wrong = f"checks={expected-6}"
    cases = (
        (probe, workflow.replace(old, wrong), marker),
        (probe, workflow, marker.replace(old, wrong)),
        (probe.replace(f"EXPECTED_RESULT_READING_CHECKS := {expected}", f"EXPECTED_RESULT_READING_CHECKS := {expected-6}"), workflow, marker),
        (probe.replace("\tif checks!=EXPECTED_RESULT_READING_CHECKS:", "\tif checks==EXPECTED_RESULT_READING_CHECKS:"), workflow, marker),
        (probe, workflow.replace(f"'^RESULT READING {old} failures=0$'", "'^RESULT READING checks=[0-9]+ failures=0$'"), marker),
        (probe, workflow+"\n"+next(line for line in workflow.splitlines() if f"RESULT READING {old}" in line)+"\n", marker),
    )
    for source, menu, registry in cases:
        try:
            check_results_reading_count(source, menu, registry)
        except ValueError:
            pass
        else:
            raise AssertionError("Mismatched Results reading cardinality did not fail closed")
    print(f"RESULT READ MARKER CONTRACT count={expected} negative_cases={len(cases)} failures=0")


def check_seed_input_count(probe: str, menu: str, native: str, registry_marker: str):
    """The actual display backend, not clipboard success, defines the inventory."""
    def declared(name):
        values = re.findall(r"(?m)^const " + name + r"\s*:=\s*([1-9][0-9]*)$", probe)
        if len(values) != 1:
            raise ValueError(f"Seed input count declaration must be unique: {name}")
        return int(values[0])

    headless = declared("EXPECTED_HEADLESS_SEED_CHECKS")
    graphical = declared("EXPECTED_NATIVE_SEED_CHECKS")
    guard = "\n".join((
        '\tvar expected:=EXPECTED_HEADLESS_SEED_CHECKS if DisplayServer.get_name()=="headless" else EXPECTED_NATIVE_SEED_CHECKS',
        "\tif checks!=expected:",
        "\t\tfailures+=1",
        '\t\tprinterr("LAB SEED INPUT FAIL exact assertion inventory expected=",expected," actual=",checks)',
    ))
    print_line = '\tprint("LAB SEED INPUT native_paste=",native_paste," checks=",checks," failures=",failures)'
    exit_line = "quit(failures)"
    if (probe.count(guard) != 1 or probe.count(print_line) != 1 or probe.count(exit_line) != 1
            or not probe.index(guard) < probe.index(print_line) < probe.index(exit_line)):
        raise ValueError("Seed input backend-specific count must fail before marker and exit")
    menu_markers = re.findall(
        r"""(?m)^\s*grep -q '\^LAB SEED INPUT native_paste=false checks=([1-9][0-9]*) failures=0\$' "\$p/probe\.log"$""", menu)
    native_markers = re.findall(
        r"""(?m)^\s*if \(\$code -ne 0 -or -not \(\$log \| Select-String '\^LAB SEED INPUT native_paste=true checks=([1-9][0-9]*) failures=0\$'\) -or \(\$log \| Select-String '\^SCRIPT ERROR:\|\^ERROR:'\)\) \{ throw 'Native typed and clipboard seed overflow proof failed' \}$""", native)
    registry = re.fullmatch(r"LAB SEED INPUT native_paste=false checks=([1-9][0-9]*) failures=0", registry_marker)
    if len(menu_markers) != 1 or len(native_markers) != 1 or registry is None:
        raise ValueError("Seed input requires unique exact headless/native workflow markers and focused registry marker")
    if int(menu_markers[0]) != headless or int(registry[1]) != headless or int(native_markers[0]) != graphical:
        raise ValueError("Seed input assertion count mismatch between source, required workflows and focused registry")
    return headless, graphical


def self_test_seed_input_count(probe, menu, native, marker):
    headless, graphical = check_seed_input_count(probe, menu, native, marker)
    h, g = f"checks={headless}", f"checks={graphical}"
    cases = (
        (probe, menu.replace(f"native_paste=false {h}", f"native_paste=false checks={headless+1}"), native, marker),
        (probe, menu, native.replace(f"native_paste=true {g}", f"native_paste=true checks={graphical+1}"), marker),
        (probe, menu, native, marker.replace(h, f"checks={headless+1}")),
        (probe.replace(f"EXPECTED_HEADLESS_SEED_CHECKS:={headless}", f"EXPECTED_HEADLESS_SEED_CHECKS:={headless+1}"), menu, native, marker),
        (probe.replace(f"EXPECTED_NATIVE_SEED_CHECKS:={graphical}", f"EXPECTED_NATIVE_SEED_CHECKS:={graphical+1}"), menu, native, marker),
        (probe.replace('if DisplayServer.get_name()=="headless" else', 'if not native_paste else'), menu, native, marker),
        (probe.replace("if checks!=expected:", "if checks==expected:"), menu, native, marker),
        (probe, menu.replace(f"native_paste=false {h}", "native_paste=false checks=[0-9]+"), native, marker),
        (probe, menu, native.replace(f"native_paste=true {g}", "native_paste=true checks=[0-9]+"), marker),
        (probe, menu+"\n"+next(line for line in menu.splitlines() if f"LAB SEED INPUT native_paste=false {h}" in line)+"\n", native, marker),
        (probe, menu, native+"\n"+next(line for line in native.splitlines() if f"LAB SEED INPUT native_paste=true {g}" in line)+"\n", marker),
    )
    for source, headless_workflow, native_workflow, registry in cases:
        try:
            check_seed_input_count(source, headless_workflow, native_workflow, registry)
        except ValueError:
            pass
        else:
            raise AssertionError("Mismatched seed input cardinality did not fail closed")
    print(f"SEED INPUT MARKER CONTRACT headless={headless} native={graphical} negative_cases={len(cases)} failures=0")


def check_fast_python_exit_guards(workflow: str) -> int:
    """Do not allow a later successful native process to mask an earlier failure."""
    blocks = re.findall(r"(?ms)^      - name: Validate exact head and select focused checks\n(.*?)(?=^      - name:|\Z)", workflow)
    if len(blocks) != 1 or "shell: pwsh" not in blocks[0]:
        raise ValueError("Exact focused selection PowerShell block missing or duplicate")
    lines = blocks[0].splitlines()
    commands = [(i, line) for i, line in enumerate(lines) if line.startswith("          python ")]
    required = "          python -m unittest discover -s tools -p test_verify_rc7_fit_source_inventory.py"
    if sum(command == required for _,command in commands) != 1:
        raise ValueError("Required fitting/roadmap inventory unit test missing or duplicate")
    for i, command in commands:
        if i+1 >= len(lines) or not re.fullmatch(r'          if \(\$LASTEXITCODE -ne 0\) \{ throw "[^"]+" \}', lines[i+1]):
            raise ValueError(f"Focused Python step missing immediate exit guard: {command.strip()}")
    return len(commands)


def self_test_fast_python_exit_guards(workflow: str):
    count = check_fast_python_exit_guards(workflow)
    guard = '          if ($LASTEXITCODE -ne 0) { throw "Required fitting and roadmap evidence inventory contract failed" }'
    command = '          python -m unittest discover -s tools -p test_verify_rc7_fit_source_inventory.py'
    cases = (
        workflow.replace(guard + "\n", ""),
        workflow.replace(guard, guard.replace("-ne", "-eq")),
        workflow.replace(command + "\n", ""),
        workflow.replace(command + "\n" + guard, command + "\n" + guard + "\n" + command + "\n" + guard),
    )
    for broken in cases:
        try:
            check_fast_python_exit_guards(broken)
        except ValueError:
            pass
        else:
            raise AssertionError("Ungated Python command did not fail closed")
    print(f"FAST PYTHON EXIT CONTRACT commands={count} negative_cases={len(cases)} failures=0")


def rc7_local_pack_registry(text: str, smoke: str, label: str, marker: str, extra: tuple[str, ...]):
    """Register a separately qualified exported-pack diagnostic, not a
    substitute for the full check. The focused runner cannot execute this
    native-export-only script and the dedicated labeled workflow must run.
    """
    required = (label, "runs-on: ubuntu-latest", "ref: ${{ github.event.pull_request.head.sha }}",
                "python tools/package_rc7_l42_cyclic.py", "--pack-only", *extra)
    if not all(token in text for token in required) or "actions/upload-artifact" in text:
        raise ValueError(f"RC7 local pack diagnostic contract missing: {smoke}")
    matches = [(title, names, cmd) for title, names, cmd, _ in read_blocks(text) if smoke in names]
    if len(matches) != 1 or matches[0][1] != {smoke}:
        raise ValueError(f"RC7 local pack proof missing or duplicated: {smoke}")
    title, names, cmd = matches[0]
    if not all(token in cmd for token in ("--headless --main-pack", "--script", marker, "failures=0", "SCRIPT ERROR:|^ERROR:")):
        raise ValueError(f"RC7 local pack assertions missing: {smoke}")
    return [(title, names, cmd, True)]


def additive_registry_only(before: str, after: str) -> bool:
    """Only whole new independently runnable test steps may avoid early full.

    Any removal, replacement, job/trigger/condition edit, or uncertain diff
    remains full-risk. This exception is essential: registering a newly
    authored focused test should not make every ordinary PR a checkpoint.
    """
    old = before.splitlines()
    new = after.splitlines()
    insertions = 0
    for opcode, i, j, a, b in difflib.SequenceMatcher(None, old, new, autojunk=False).get_opcodes():
        if opcode == "equal":
            continue
        if opcode != "insert":
            return False
        # The insertion belongs to an existing native job's steps, not
        # an aggregate, trigger, environment, or job condition.
        jobs = [k for k in range(i) if re.fullmatch(r"  windows-[A-Za-z0-9_-]+:", old[k])]
        if not jobs or old[jobs[-1]] == "  windows-full-playtest:" or "    steps:" not in old[jobs[-1]:i]:
            return False
        segment = new[a:b]
        while segment and not segment[0].strip():
            segment = segment[1:]
        while segment and not segment[-1].strip():
            segment = segment[:-1]
        if not segment:
            return False
        if (len(segment) < 4 or not segment[0].startswith("      - name: ")
                or segment[1] != "        shell: pwsh" or segment[2] != "        run: |"):
            return False
        if any(line.strip() and not line.startswith(" "*10) for line in segment[3:]):
            return False
        blocks = read_blocks("\n".join(segment)+"\n")
        if len(blocks) != 1 or not blocks[0][3]:
            return False
        insertions += 1
    return insertions > 0


ROUTE_SESSION = "game/profile/normal_campaign_session.gd"
ROUTE_OUTCOME = "game/profile/core_outcome.gd"


def _functions(source: str):
    matches = list(re.finditer(r"(?m)^(?:static )?func ([A-Za-z0-9_]+)\(", source))
    if not matches or len({m.group(1) for m in matches}) != len(matches):
        return None
    bodies = {m.group(1): source[m.start():(matches[i+1].start() if i+1<len(matches) else len(source))].rstrip()
              for i,m in enumerate(matches)}
    return source[:matches[0].start()].rstrip(), bodies


def route_authority_only(path: str, before: str, after: str) -> bool:
    """Narrow route-only exception; cannot bypass new schema, migration or serialization changes."""
    if path == ROUTE_OUTCOME:
        boundary = "\tvar gear: Dictionary = context.gear.duplicate()"
        capture = "static func capture("
        if any(s.count(boundary) != 1 or s.count(capture) != 1 for s in (before,after)):
            return False
        # All serialized payload construction, validators and persistence
        # helpers must remain byte-identical; only capture preconditions.
        return (before.split(capture)[0] == after.split(capture)[0]
                and before.split(boundary)[1] == after.split(boundary)[1])
    if path != ROUTE_SESSION:
        return False
    old, new = _functions(before), _functions(after)
    if old is None or new is None or old[0] != new[0]:
        return False
    left,right=old[1],new[1]
    changed={key for key in left.keys()|right.keys() if left.get(key)!=right.get(key)}
    # The current route-specific authority methods and capture preconditions.
    # Any change to record_evidence, save, migration, schema version, fields,
    # recovery or other unrelated behavior remains conservatively early full.
    allowed={"authorizes_strategy","authorizes_return","authorizes_demo",
             "authorizes_terminal_demo","authorizes_terminal_demo_bank","capture_terminal"}
    if not changed or not changed <= allowed or not changed <= right.keys():
        return False
    # Capture may change the authority call, not the existing serialized
    # strategy/rank evidence shape or save receipt assignment.
    if "capture_terminal" in changed:
        a,b=left.get("capture_terminal",""),right["capture_terminal"]
        for anchor in ("_strategy_evidence=", "_rank_evidence=", "_terminal_snapshot="):
            if [x.strip() for x in a.splitlines() if anchor in x] != [x.strip() for x in b.splitlines() if anchor in x]:
                return False
    return True


def plan(paths: list[str], steps, exists=lambda p: Path(p).exists(), additive_full=False, route_only=frozenset()):
    changed = set(paths)
    relevant = any(p.startswith(("game/", "tools/", ".github/workflows/")) for p in changed)
    if not relevant:
        return [], False, False
    wanted = set(BASE)
    full_required = any(p in CERTIFICATE_RISK or (p.startswith(RISK) and p not in route_only and
                        not (p == FULL.as_posix() and additive_full)) for p in changed)
    if any(p.startswith(("game/combat/strategy/", "game/combat/pressure/")) or p in (
            "game/combat/wave_director.gd", "game/combat/enemy_threats.gd",
            "game/combat/weapon_range.gd", "game/combat/sortie.gd") for p in changed):
        wanted.update(STRATEGY)
        wanted.update({"r48a_threat_source_smoke.gd", "r47_physical_pickups_smoke.gd"})
    if any(p.startswith("game/combat/") for p in changed) or changed.intersection({
            "tools/" + GP_CONTACT, "tools/cyclic_flight_live_smoke.gd",
            "game/rc/private_scope.gd"}):
        # The recurring-attack contact contract is also relevant to changes
        # outside the narrower strategy path selector; never silently defer it.
        matching = [(t,n,c,e) for t,n,c,e in steps if GP_CONTACT in n]
        if len(matching) != 1 or not matching[0][3]:
            raise ValueError("Required cyclic contact witness missing, duplicate or not independently runnable")
        wanted.add(GP_CONTACT)
    if any(p.startswith("game/combat/") for p in changed) or changed.intersection({
            "tools/" + GP_WELLWRIGHT, "tools/v09_wellwright_smoke.gd",
            "game/rc/private_scope.gd"}):
        matching = [(t,n,c,e) for t,n,c,e in steps if GP_WELLWRIGHT in n]
        if len(matching) != 1 or not matching[0][3]:
            raise ValueError("Required Wellwright contact witness missing, duplicate or not independently runnable")
        wanted.add(GP_WELLWRIGHT)
    if any(p.startswith(("game/ui/", "game/rc/")) for p in changed):
        wanted.update(UI)
    if any(p.startswith("game/art/") for p in changed):
        wanted.update(PRESENTATION)
    if changed.intersection({"game/rc/test_lab.gd", "game/rc/test_lab_menu.gd", "game/rc/encounter_lab.gd"}):
        wanted.add("l03_encounter_lab_ui_smoke.gd")
        wanted.add("l12_bullet_stress_smoke.gd")
        full_required = True
    if changed.intersection({"tools/l06_danger_source_audit.gd"}):
        wanted.add("l06_danger_source_audit.gd")
    if changed.intersection({"tools/l06_encounter_matrix.gd", "tools/l06_encounter_smoke_plan.json", "tools/encounter_balance_report.py", "tools/test_encounter_balance_report.py", "tools/l05_select_encounters.py", "tools/run_l06_shards.py"}):
        wanted.add("l06_encounter_matrix.gd")
    if "game/combat/intent_presentation.gd" in changed:
        wanted.add("r48a_threat_source_smoke.gd")
    if full_required or any(p.startswith("game/profile/") for p in changed):
        wanted.update(SAVE)
    registered = set().union(*(names for _, names, _, _ in steps))
    if wanted.intersection(STRATEGY):
        wanted.update(name for name in registered if re.fullmatch(r"s0[89]_[A-Za-z0-9_]+_smoke\.gd", name))
    if "tools/rc7_density_pool_manifest.gd" in changed:
        wanted.add("s09_rc7_density_pool_smoke.gd")
    native_only = set()
    for p in changed:
        if p.startswith("tools/") and (p.endswith("_smoke.gd") or Path(p).name in NATIVE_CHECKPOINT_ONLY):
            if not exists(p):
                full_required = True
                continue
            name = Path(p).name
            if name not in registered:
                raise ValueError(f"Changed smoke test not registered in full workflow: {p}")
            if name in NATIVE_CHECKPOINT_ONLY:
                # Refuse to defer a missing or unrecognized proof. This is
                # explicitly an earlier native checkpoint, never a skipped test.
                if not any(name in names and eligible for _,names,_,eligible in steps):
                    raise ValueError(f"Required comprehensive native check missing: {name}")
                native_only.add(name)
                full_required = True
            else:
                wanted.add(name)
    if changed.intersection({
            "tools/" + HANGAR_PROBE, "tools/r37_full_mode_ui_smoke.gd",
            "game/rc/campaign_fit_view.gd", "game/profile/expert_journey.gd",
            "game/ui/navigation.gd"}):
        if not any(HANGAR_PROBE in names and eligible for _,names,_,eligible in steps):
            raise ValueError("Required independent Hangar check missing")
        wanted.add(HANGAR_PROBE)
    if native_only:
        wanted.difference_update(native_only)
        wanted.update(SAVE)
    selected = []
    covered = set()
    for title, names, command, eligible in steps:
        if wanted & names and eligible:
            selected.append((title, command))
            covered.update(names)
    missing = wanted-covered
    if missing:
        # Basic/affected required tests must never silently disappear.
        # A registered changed test requiring a distribution is explicitly
        # escalated to a full checkpoint, not reported as a fast pass.
        for name in sorted(missing):
            if name in BASE or name in STRATEGY or name in UI or name in PRESENTATION or name in SAVE or name not in registered:
                raise ValueError(f"Required focused check missing or not independently runnable: {name}")
            full_required = True
    if not selected:
        raise ValueError("No actual focused test selected for code changes")
    return selected, True, full_required


def check_full_conditions(text: str):
    """Every native checkpoint job (including digits in its name) is gated."""
    starts = list(re.finditer(r"(?m)^  (windows-[A-Za-z0-9_-]+):\n", text))
    expected_jobs = {"windows-package", "windows-legacy", "windows-core",
                     "windows-core-authored-sources", "windows-core-mode-presentation", "windows-normal-core",
                     "windows-expert-early", "windows-expert-late", "windows-campaign", "windows-private-package",
                     "windows-expert-profiles", "windows-rc2-integration", "windows-rc2-lab-sources", "windows-bullet-normal",
                     "windows-bullet-expert", "windows-paced-expert", "windows-full-campaign",
                     "windows-rc3-orbital", "windows-rc3-colony", "windows-rc3-crimson-hive",
                     "windows-rc3-horizon-armada", "windows-rc3-armada", "windows-rc3-modes", "windows-full-playtest"}
    names = {m.group(1) for m in starts}
    if len(starts) != len(expected_jobs) or names != expected_jobs:
        raise ValueError(f"Full checkpoint job registry differs: {sorted(names ^ expected_jobs)}")
    expected = "github.event_name == 'workflow_dispatch' || contains(github.event.pull_request.labels.*.name, 'full-checkpoint') && (github.event.action != 'labeled' || github.event.label.name == 'full-checkpoint')"
    integrated = "(github.event.pull_request.head.repo.full_name == github.repository && contains(github.event.pull_request.labels.*.name, 'rc7-integrated-qualification') && (github.event.action != 'labeled' || github.event.label.name == 'rc7-integrated-qualification'))"
    expected_worker = f"({expected}) || {integrated}"
    for i, match in enumerate(starts):
        end = starts[i+1].start() if i+1 < len(starts) else len(text)
        block = text[match.end():end]
        condition = re.search(r"(?m)^    if: (.+)$", block)
        expected_condition = f"always() && ({expected_worker})" if match.group(1) == "windows-full-playtest" else expected_worker
        if not condition or condition.group(1) != "${{ " + expected_condition + " }}":
            raise ValueError("Full job not checkpoint-gated: " + match.group(1))
        if match.group(1) == "windows-full-playtest":
            if "always()" not in condition.group(1):
                raise ValueError("Full aggregate must fail closed even after a predecessor fails")
            dependencies = re.search(r"(?m)^    needs: \[([^\n]+)\]$", block)
            required = expected_jobs - {"windows-full-playtest"}
            if not dependencies or {x.strip() for x in dependencies.group(1).split(",")} != required:
                raise ValueError("Full aggregate missing exact native dependencies")
            envs = re.findall(r"(?m)^          ([A-Z0-9_]+): \$\{\{ needs\.([^ .]+)\.result \}\}$", block)
            if {n for _, n in envs} != required or len(envs) != len(required):
                raise ValueError("Full aggregate missing exact native results")
            loop = re.search(r"(?m)^          for result in (.+); do$", block)
            if not loop or set(re.findall(r'"\$([A-Z0-9_]+)"', loop.group(1))) != {v for v, _ in envs}:
                raise ValueError("Full aggregate missing result check")
            if 'test "$result" = success || exit 1' not in block:
                raise ValueError("Full aggregate must demand success")


def partition(selected):
    """Only independent, explicitly reviewed profile-isolated scripts run concurrently."""
    dirs = {}
    for _, command in selected:
        for directory in PROFILE_DIR.findall(command):
            dirs[directory.lower()] = dirs.get(directory.lower(),0) + 1
    concurrent = []
    serial = []
    for i, (title, command) in enumerate(selected):
        names = set(TOOL.findall(command))
        local_dirs = PROFILE_DIR.findall(command)
        isolated = (names and names <= PARALLEL_SCRIPTS and len(local_dirs)==1
                    and dirs[local_dirs[0].lower()]==1
                    and "--headless --path game" in command
                    and not re.search(r"(?i)STARFALL_CORE_CAPTURES|--display-driver|--rendering-driver|builds/|--export", command))
        (concurrent if isolated else serial).append((i,title,command))
    return serial, concurrent


def execute_step(item):
    i,title,command=item
    start=time.monotonic()
    with tempfile.TemporaryDirectory(prefix="starfall-fast-") as directory:
        script=Path(directory)/"check.ps1"
        script.write_text("$ErrorActionPreference = 'Stop'\n"+command+
                          "\nif ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }\n",encoding="utf-8")
        result=subprocess.run(["pwsh","-NoLogo","-NoProfile","-NonInteractive","-File",str(script)],
                              stdout=subprocess.PIPE, stderr=subprocess.STDOUT,encoding="utf-8",errors="replace")
    return i,title,result.returncode,result.stdout,time.monotonic()-start


def report_step(result,total):
    i,title,code,output,elapsed=result
    print(f"::group::{title}",flush=True)
    print(output, end="" if output.endswith("\n") else "\n",flush=True)
    label="passed" if not code else "failed"
    print(f"Focused check {i+1}/{total} {label} in {elapsed:.1f}s",flush=True)
    print("::endgroup::",flush=True)
    return code


def self_test(steps):
    assert not plan(["docs/design/note.md"], steps)[1]
    # All actual certificate authority changes require early complete
    # qualification, even if a caller mistakenly supplies a route-only path.
    for path in sorted(CERTIFICATE_RISK):
        assert Path(path).exists(), path
        result, engine, full = plan([path], steps, additive_full=True, route_only=frozenset({path}))
        assert engine and full and any("C16" in title for title,_ in result), path
    for path in ("tools/benchmark_rc7_certified_workers.py", "tools/benchmark_rc7_cert_topology_buckets.py",
                 "tools/rc7_cert_phase_report.py", "tools/rc7_certified_sources_generate.gd.notes",
                 "tools/hardening_pck_inventory.py.notes"):
        _, engine, full = plan([path], steps, lambda _: True)
        assert engine and not full, path
    print(f"CERTIFICATE SELECTOR exact_risk_paths={len(CERTIFICATE_RISK)} negative_paths=5 failures=0")
    result, engine, full = plan(["game/combat/strategy/test.gd"], steps)
    assert engine and not full
    assert any("S07" in title for title, _ in result)
    assert any("s09_rc7_density_pool_smoke.gd" in cmd for _, cmd in result)
    profile_checks, engine, full = plan(["tools/rc7_density_pool_manifest.gd"], steps)
    assert engine and not full and any("s09_rc7_density_pool_smoke.gd" in cmd for _, cmd in profile_checks)
    assert not any("r34_bullet_campaign_smoke.gd" in cmd for _, cmd in profile_checks)
    result, _, full = plan(["game/profile/save.gd"], steps)
    assert full and any("C16" in title for title, _ in result)
    hangar, engine, full = plan(["tools/r37_full_mode_ui_smoke.gd"], steps, lambda _: True)
    assert engine and full and any(HANGAR_PROBE in cmd for _,cmd in hangar)
    assert not any("r37_full_mode_ui_smoke.gd" in cmd for _,cmd in hangar)
    old_bullet, engine, full = plan(["tools/r36_full_bullet_authority_smoke.gd"], steps, lambda _: True)
    assert engine and full and any("c16_core_outcome_smoke.gd" in cmd for _,cmd in old_bullet)
    assert not any("r36_full_bullet_authority_smoke.gd" in cmd for _,cmd in old_bullet)
    four_sector, engine, full = plan(
        ["tools/s13b2_hive_return_campaign_smoke.gd", "tools/v14_horizon_sources_live_smoke.gd",
         "tools/rc7_density_pool_manifest.gd"], steps, lambda _: True)
    assert engine and full and any("s09_rc7_density_pool_smoke.gd" in cmd for _,cmd in four_sector)
    assert not any("s13b2_hive_return_campaign_smoke.gd" in cmd or
                   "v14_horizon_sources_live_smoke.gd" in cmd for _,cmd in four_sector)
    result, _, full = plan([".github/workflows/windows-playtest.yml"], steps)
    assert full and len(result) >= len(BASE)
    result, _, _ = plan(["tools/s07_commander_order_smoke.gd"], steps, lambda _: True)
    assert any("S07" in title for title, _ in result)
    try:
        plan(["tools/unregistered_smoke.gd"], steps, lambda _: True)
    except ValueError:
        pass
    else:
        raise AssertionError("unregistered new smoke did not fail closed")
    for path in ("game/combat/sortie.gd", "game/combat/weapon_range.gd",
                 "tools/" + GP_CONTACT, "tools/cyclic_flight_live_smoke.gd", "game/rc/private_scope.gd"):
        selected, engine, _ = plan([path], steps, lambda _: True)
        witnesses = [command for _, command in selected if GP_CONTACT in command]
        assert engine and len(witnesses) == 1
        assert "^GP CONTACT WITNESS failures=0$" in witnesses[0]
        assert "--script $pilot 2>&1" in witnesses[0]
        assert "res://rc/private_core_entry.tscn" not in witnesses[0]
    contact_block = [step for step in steps if GP_CONTACT in step[1]]
    assert len(contact_block) == 1
    for altered in ([step for step in steps if GP_CONTACT not in step[1]], steps + contact_block):
        try:
            plan(["game/combat/sortie.gd"], altered, lambda _: True)
        except ValueError:
            pass
        else:
            raise AssertionError("Missing or duplicate recurring-contact proof did not fail closed")
    for path in ("game/combat/sortie.gd", "game/combat/weapon_range.gd",
                 "tools/" + GP_WELLWRIGHT, "tools/v09_wellwright_smoke.gd",
                 "game/rc/private_scope.gd"):
        selected, engine, _ = plan([path], steps, lambda _: True)
        witnesses = [command for _, command in selected if GP_WELLWRIGHT in command]
        assert engine and len(witnesses) == 1
        assert "^GP WELLWRIGHT WITNESS failures=0$" in witnesses[0]
        assert "--script $pilot 2>&1" in witnesses[0]
        assert "res://rc/private_core_entry.tscn" not in witnesses[0]
    wellwright_block = [step for step in steps if GP_WELLWRIGHT in step[1]]
    assert len(wellwright_block) == 1
    for altered in ([step for step in steps if GP_WELLWRIGHT not in step[1]], steps + wellwright_block):
        try:
            plan(["game/combat/sortie.gd"], altered, lambda _: True)
        except ValueError:
            pass
        else:
            raise AssertionError("Missing or duplicate Wellwright contact proof did not fail closed")
    # Route-only eligibility is deliberately narrow; SAVE tests still run.
    a="extends RefCounted\nconst VERSION:=1\nfunc authorizes_demo():\n\treturn false\nfunc record_evidence():\n\treturn {}\n"
    assert route_authority_only(ROUTE_SESSION,a,a.replace("return false","return true"))
    assert not route_authority_only(ROUTE_SESSION,a,a.replace("VERSION:=1","VERSION:=2"))
    assert not route_authority_only(ROUTE_SESSION,a,a.replace("return {}","return {1:2}"))
    route_plan,_,full=plan([ROUTE_SESSION],steps,route_only={ROUTE_SESSION})
    assert not full and any("C16" in title for title,_ in route_plan)
    assert plan([ROUTE_SESSION],steps)[2]
    o="extends RefCounted\nstatic func capture(terminal):\n\tif false:return {}\n\tvar gear: Dictionary = context.gear.duplicate()\n\treturn gear\n"
    assert route_authority_only(ROUTE_OUTCOME,o,o.replace("if false","if true"))
    assert not route_authority_only(ROUTE_OUTCOME,o,o.replace("return gear","return {}"))
    # Only pure added native test steps avoid escalation. A gate edit,
    # removed assertion, partial block, or aggregate edit still requires full.
    before = ("jobs:\n  windows-package:\n    steps:\n"
              "      - name: Existing\n        shell: pwsh\n        run: |\n          Write-Host existing\n"
              "  windows-full-playtest:\n    steps:\n      - name: Aggregate\n")
    inserted = ("      - name: New focused\n        shell: pwsh\n        run: |\n"
                "          $pilot = (Resolve-Path tools/new_smoke.gd).Path\n"
                "          & $env:GODOT_EDITOR --headless --path game --script $pilot\n")
    after = before.replace("  windows-full-playtest:", inserted+"  windows-full-playtest:")
    assert additive_registry_only(before,after)
    assert not additive_registry_only(before,before.replace("Write-Host existing","Write-Host weakened"))
    assert not additive_registry_only(before,before.replace("    steps:","    if: false\n    steps:",1))
    assert not additive_registry_only(before,before+inserted)
    assert not plan([FULL.as_posix()],steps,additive_full=True)[2]
    assert plan([FULL.as_posix()],steps)[2]
    # Parallel classification is a fail-safe opt-in, not blanket
    # parallelization of native visual or shared profile tests.
    samples,_,_=plan(["game/combat/strategy/example.gd"],steps)
    serial,parallel=partition(samples)
    assert len(serial)+len(parallel)==len(samples) and len(parallel)>=2
    assert len({PROFILE_DIR.findall(z[2])[0].lower() for z in parallel})==len(parallel)
    duplicates=[samples[0],samples[0]]
    assert not partition(duplicates)[1]
    assert not partition([("Unknown","$env:APPDATA = Join-Path $env:RUNNER_TEMP 'x'\n& $env:GODOT_EDITOR --headless --path game --script tools/unknown.gd")])[1]
    for name in NATIVE_CHECKPOINT_ONLY:
        matching = [(t,n,c,e) for t,n,c,e in steps if name in n]
        if matching: # future tests need not be registered before their own card
            sel,engine,full = plan(["tools/"+name],steps,lambda _:True)
            assert engine and full and any("C16" in title for title,_ in sel)
            assert not any(name in command for _,command in sel)
        try:
            plan(["tools/"+name],[(t,n,c,e) for t,n,c,e in steps if name not in n],lambda _:True)
        except ValueError:
            pass
        else:
            raise AssertionError("missing native-only proof did not fail closed")
    from ci_label_triggers_check import main as verify_label_triggers
    verify_label_triggers()
    print("FAST SELECTOR self-test passed")


def main():
    # Windows hosted Python can inherit a legacy console code page even
    # though Godot emits UTF-8. Preserve real evidence (including arrows in
    # grouping labels) rather than crashing while printing passing output.
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(encoding="utf-8", errors="backslashreplace")
    parser = argparse.ArgumentParser()
    parser.add_argument("--self-test", action="store_true")
    parser.add_argument("--base")
    parser.add_argument("--head")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--plan", action="store_true")
    mode.add_argument("--run", action="store_true")
    args = parser.parse_args()
    full_text = FULL.read_text(encoding="utf-8")
    steps = read_blocks(full_text)
    steps += required_pair_registry(full_text, steps)
    steps += required_normal_tail_registry(full_text, steps)
    steps += required_expert_early_registry(full_text, steps)
    if RC7_NATIVE.exists():
        steps += rc7_native_registry(RC7_NATIVE.read_text(encoding="utf-8"))
    if RC7_PARALLEL.exists():
        steps += rc7_parallel_registry(RC7_PARALLEL.read_text(encoding="utf-8"))
    if RC7_PROGRESSION.exists():
        steps += rc7_progression_registry(RC7_PROGRESSION.read_text(encoding="utf-8"))
    results_specs = [(workflow,spec) for workflow,spec in RC7_LOCAL_SMOKES if spec[0] == "rc7_results_reading_probe.gd"]
    if len(results_specs) != 1:
        raise ValueError("Results reading focused registry must be unique")
    result_workflow,result_spec = results_specs[0]
    result_probe = Path("tools/rc7_results_reading_probe.gd").read_text(encoding="utf-8")
    result_menu = result_workflow.read_text(encoding="utf-8")
    check_results_reading_count(result_probe,result_menu,result_spec[2])
    if args.self_test:
        self_test_results_reading_count(result_probe,result_menu,result_spec[2])
    seed_specs = [(workflow,spec) for workflow,spec in RC7_LOCAL_SMOKES if spec[0] == "rc7_seed_input_probe.gd"]
    if len(seed_specs) != 1:
        raise ValueError("Seed input focused registry must be unique")
    seed_workflow,seed_spec = seed_specs[0]
    seed_probe = Path("tools/rc7_seed_input_probe.gd").read_text(encoding="utf-8")
    seed_menu = seed_workflow.read_text(encoding="utf-8")
    seed_native = Path(".github/workflows/rc7-native-lifecycle-benchmark.yml").read_text(encoding="utf-8")
    check_seed_input_count(seed_probe,seed_menu,seed_native,seed_spec[2])
    if args.self_test:
        self_test_seed_input_count(seed_probe,seed_menu,seed_native,seed_spec[2])
    for workflow, spec in RC7_LOCAL_SMOKES:
        if workflow.exists():
            steps += rc7_local_pack_registry(workflow.read_text(encoding="utf-8"), *spec)
    fast_workflow = Path(".github/workflows/windows-playtest.yml").read_text(encoding="utf-8")
    check_fast_python_exit_guards(fast_workflow)
    if args.self_test:
        self_test_fast_python_exit_guards(fast_workflow)
        assert sys.stdout.encoding.lower().replace("-", "") == "utf8"
        check_full_conditions(FULL.read_text(encoding="utf-8"))
        self_test_required_pairs(full_text, steps)
        self_test_required_normal_tail(full_text, steps)
        self_test_required_expert_early(full_text, steps)
        self_test(steps)
        return
    if not args.base or not args.head or not all(re.fullmatch(r"[a-f0-9]{40}", x) for x in (args.base,args.head)):
        raise ValueError("Exact base/head SHA required")
    if subprocess.check_output(["git","rev-parse","HEAD"],text=True).strip() != args.head:
        raise ValueError("Wrong fast-check head")
    paths = [p.decode("utf-8") for p in subprocess.check_output(
        ["git","diff","--name-only","--no-renames","-z",args.base,args.head]).split(b"\0") if p]
    additive_full = False
    if FULL.as_posix() in paths:
        previous = subprocess.run(["git","show",f"{args.base}:{FULL.as_posix()}"],
                                  capture_output=True,text=True,encoding="utf-8")
        if previous.returncode == 0:
            additive_full = additive_registry_only(previous.stdout,FULL.read_text(encoding="utf-8"))
    route_only=set()
    for path in (ROUTE_SESSION,ROUTE_OUTCOME):
        if path not in paths or not Path(path).exists():
            continue
        old = subprocess.run(["git","show",f"{args.base}:{path}"],capture_output=True,text=True,encoding="utf-8")
        if old.returncode == 0 and route_authority_only(path,old.stdout,Path(path).read_text(encoding="utf-8")):
            route_only.add(path)
    selected, engine, full = plan(paths, steps, additive_full=additive_full,route_only=route_only)
    print("Changed paths:", ", ".join(paths))
    print("Route-only authority (native batch eligible):", ", ".join(sorted(route_only)))
    print("Selected checks:", ", ".join(title for title, _ in selected))
    print("Comprehensive checks requiring exact early native checkpoint:", ", ".join(sorted(Path(p).name for p in paths if Path(p).name in NATIVE_CHECKPOINT_ONLY)))
    print(f"Fast scope: requires_godot={str(engine).lower()} full_required={str(full).lower()}")
    if args.plan:
        with open(os.environ["GITHUB_OUTPUT"], "a", encoding="utf-8") as file:
            file.write(f"requires_godot={str(engine).lower()}\nchecks={len(selected)}\nfull_required={str(full).lower()}\n")
        return
    if not args.run:
        raise ValueError("Choose --plan or --run")
    if engine and not os.getenv("GODOT_EDITOR"):
        raise ValueError("Pinned Godot editor not installed")
    start=time.monotonic()
    serial,parallel=partition(selected)
    workers=min(3,os.cpu_count() or 1)
    print(f"FAST scheduling serial={len(serial)} isolated={len(parallel)} workers={workers}",flush=True)
    # Native/UI or uncertain tests run alone; each isolated subprocess
    # uses its own explicit existing APPDATA and independent output.
    for item in serial:
        if report_step(execute_step(item),len(selected)):
            raise RuntimeError("Required serial focused check failed")
    # Start known heavier independently isolated tests early. Report
    # completed logs in original selected order, preserving live assertions.
    parallel.sort(key=lambda item: (0 if any(x in item[2] for x in ("tools/s09_strategy_grammar_smoke.gd","tools/r47_physical_pickups_smoke.gd")) or re.search(r"tools/s1[0-7][a-z0-9_]*_smoke\.gd",item[2]) else 1,item[0]))
    with ThreadPoolExecutor(max_workers=workers) as pool:
        results=list(pool.map(execute_step,parallel))
    failed=False
    for result in sorted(results,key=lambda r:r[0]):
        failed=bool(report_step(result,len(selected))) or failed
    if failed:
        raise RuntimeError("Required isolated focused check failed")
    print(f"FAST actual checks={len(selected)} failures=0 elapsed={time.monotonic()-start:.1f}s")


if __name__ == "__main__":
    main()
