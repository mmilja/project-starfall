# Measured cycle 10: matched boss firing policy and Expert mode witnesses

**Status:** Optional diagnostic evidence on the unqualified C9 cumulative candidate. No production, tuning, balancing or required gate changes. Not a Windows release qualification.

## Scope and method

Exact parent `334c6a0d1e10fd8cab1910d7b96d60da5b978bc8`, tree `9d7e044e2647fda3c07a532705311cd3ff538641`, game tree `d9e7211fc23a9e1ba411221d01476455a02081af`. The previous C8 cumulative game tree differs in the bound Controls focus reveal and isolated Lab Results Repeat caption only. Rather than presume unchanged gameplay, this audit repeats the three selected C9 ordinary boss cases on the actual current-tree build and verifies every common receipt field (excluding the study-local cohort index) against the archived C9 records.

Eight isolated actual Godot 4.7.2 stable official Linux headless private Core Lab full-source route executions, revision 20. The existing geometry-aware `n04_priority` pilot uses real authored starting tiers and a fixed 18-tick (300ms at 60Hz) input FIFO. Standard Shield Stock and Missile Burst Stock remain fitted; no secondary commands are generated. No injected HP, rank, shield, charge, drop, ownership or damage. All approaches and actual bosses arise from real fixed-step flight; no banked progression, profile mutation, or boss-only state shortcut. The actual natural entry, full-route contact/physical pickup resource ledger, exact source certificates, and actual boss HP, contact, phase, component, recovery and terminal settlement receipts are reconciled.

Three independently paired Normal Colony, Normal Crimson and regular Bullet Hell Horizon sources compare the actual ordinary open-only primary pilot to the existing test-only `hold_boss_primary` option, which maintains the primary request during the boss's closed and open phases. All commands still go through the full 18-tick delay, and the original movement/aim selection and threat-avoidance path remains unmodified. The pair shares identical actual boss entry time, resource state, HP, fit, source certificate, and all prior accepted contact/physical pickup records. No ordinary-mode or live gameplay behavior changed. The Expert and Expert Bullet Hell Orbital cases use the continuous-primary pilot as additional natural mode witnesses; their sources are separate authored domains, not identical encounter seeds. The 1,200 simulated-second observation ceiling is an alive censor, never a defeat or real-time process timeout.

This evaluates the existing legitimate hold-fire policy, not a physical player accuracy or primary-projectile hit ratio. It retains all physical damage rules, including component exposure, authored part HP and recovery. No claims are made about unsupported human reaction quality or full-campaign fairness.

## Results

| Source / primary | Boss policy | Actual entry → end tier | Total / boss seconds | All / boss hits | Entry HP → ending HP | Outcome |
|---|---|---|---:|---|---|---|
| Colony Normal Pulse (start T6) | open-only | 7 → 7 | 1200 / 865.167 | 4 / 0 | [98,20,20] → [70,0,0] | alive censor |
| Colony Normal Pulse (start T6) | continuous | 7 → 7 | 363.900 / 29.067 | 4 / 0 | [98,20,20] → [0,0,0] | clear |
| Crimson Normal Plasma (start T8) | open-only | 6 → 7 | 1200 / 348.533 | 12 / 0 | [163,26] → [79,0] | alive censor |
| Crimson Normal Plasma (start T8) | continuous | 6 → 7 | 1086.583 / 235.117 | 12 / 0 | [163,26] → [0,0] | clear |
| Horizon BH Pulse (start T9) | open-only | 8 → 8 | 1200 / 748.167 | 9 / 0 | [104,20] → [83,0] | alive censor |
| Horizon BH Pulse (start T9) | continuous | 8 → 8 | 473.850 / 22.017 | 9 / 0 | [104,20] → [0,0] | clear |
| Orbital Expert Pulse (start T8) | continuous | 13 → 13 | 250.583 / 13.833 | 0 / 0 | [130,16,16] → [0,0,0] | clear |
| Orbital Expert BH Pulse (start T8) | continuous | 12 → 12 | 290.350 / 13.417 | 5 / 0 | [130,16,16] → [0,0,0] | clear |

Three ordinary references alive-censored at the 20-minute overall boundary. Their three matched continuous-primary counterparts all genuinely cleared. They respectively reduced the observed censored boss duration of 865.167, 348.533 and 748.167 seconds to actual boss victories in 29.067, 235.117 and 22.017 seconds. No pair changed accepted approach contact totals, actual entry rank/resources, physical source or accepted boss-stage contact count. C9 previously established the same legitimate policy sensitivity on Normal Horizon; this extends that finding across a different boss model, a moving boss and regular Bullet Hell. Reproduced older ordinary rows are retained; they have not been relabelled as defeats and are not overwritten or removed.

Colony's actual support destruction offered the 37.5% deterministic temporary part recovery in each policy and each missed the physical pickup. The continuous-fire clear did not depend on extra rank. Crimson both offered and physically collected the 84.38% recovery token from the actual emitter defeat center; continuous fire changed birth timing/origin naturally and achieved a real clear with the same T7 ending rank. The regular BH Horizon both correctly rejected the actual 56.25% deterministic recovery draw; the continuous-fire clear did not depend on a promoted rank. Expert and Expert BH Orbital each reached a genuinely higher tier through the full approach, settled all source Q and destroyed all actual boss components. They do not represent all Expert weapon/sector combinations.

All eight processes were clean, exit 0. Totals: five genuine clears, three alive censors, no fatal defeats, 55 accepted approach contacts, zero accepted boss-stage contacts, 994 actual boss-part damage records, 12 non-core components destroyed, 172 sourced physical hostile boss bolt commitments with two exact curve-to-bolt commitments, 10 deterministic part recovery opportunities and four physical births (two collected, two missed). The four births include repeated source controls. No intact eligible module was confirmed from any selected boss; all cleared boss components were destroyed. No career banking is claimed.

This is strong matched evidence that the open-only test pilot can materially underrepresent an otherwise legal continuous-fire strategy even at the intended 300ms reaction time. It is not evidence that the game's ordinary human fire cadence should change, and no global balance or boss HP adjustment follows from these selected finite seeds. Future qualification design should preserve the original baseline receipts and explicitly evaluate the continuous-fire alternative at the same actual authored starting tier and source, rather than take open-only censors as balance failures. No automated test policy was promoted, no candidate source was weakened, and no mandatory gates were changed.

## Replay

From repository root, import with the pinned editor and unique isolated HOME/XDG directories per case. Cohorts 0–7:

    godot --headless --path game --script tools/measured_cycle10_boss_fire_probe.gd res://rc/private_core_entry.tscn -- --cohort=0

Supply an absolute script path if needed. One actual `FIRE_POLICY_ROW` and `FIRE_POLICY_COMPLETE` line and process exit 0 are required per case. Archived exact process receipts SHA-256 `18f40820ce6f6dfc9875ce9b131741234c616230c493e50fb33820948e33bf2d`:

    mkdir -p "$OUT"
    tar -xJf docs/design/evidence/measured-cycle10/Boss-Fire-Receipts.tar.xz -C "$OUT"
    PYTHONDONTWRITEBYTECODE=1 python tools/measured_cycle10_boss_fire_report.py --logs "$OUT"
    PYTHONDONTWRITEBYTECODE=1 python -m unittest discover -s tools -p 'test_measured_cycle10_boss_fire_report.py' -v

Four unittest methods cover complete archive replay, all three exact older C9 ordinary reference receipt rows on the current game tree, matching actual preboss states and preboss contact/pickup records, 28 mutated receipt controls, and a mismatched source rejection; deterministic part chance and physical birth/collection independently recompute. These are replay checks, not additional actual engine executions.
