# Phase G six-sector Windows campaign candidate

Match the full commit in Build.txt to the Windows playtest run and ZIP name. Extract the EXE and PCK together. Start at Combat run on the title and use Launch sortie in Sector Select. Bank each victory, choose the next sector and keep Pulse Cannon, Missile Burst and Standard Shield fitted throughout.

| Sector | Starter route |
| --- | --- |
| Orbital Defense | Collect the carrier recoveries. Destroy all three Iron Warden subsystems before the core. |
| Dead Colony | Cross the rail gap, bank the Rail Capacitor and destroy the Sentinel coil before the core. |
| Crimson Nebula | Escape the marked flank, destroy the Veil Frigate emitter and lead its exposed core. |
| The Hive | Disrupt the linked formation and destroy the Regent organ before the core. |
| Event Horizon | Cross the Anchor Bridge gap and destroy the Custodian regulator before the core. |
| Final Armada | Follow the escort order, clear Fleet Gate and fire into the Command Bastion core openings. |

After Results, check Glacier Stencil, relaunch and replay Orbital Defense. On an older profile compare each saved best, style and fitting before and after backfill. Interrupt the ending save, retry from Results and verify that completion and Glacier Stencil persist together.

## Candidate observations and Phase H backlog

Record the build, sector, input, effects settings and reproduction steps for any issue. Windows CI covers deterministic inputs. Human cue recognition, physical reference-PC frame intervals and production effort remain unmeasured. For H tuning, time active sector play separately from menus, observe first-time reads of overlapping warnings and compare the shorter finale with the campaign pacing target. See the [Phase F run sheet](Phase-F-run-sheet.md) for the earlier procedures.

The automated fresh route banked sector bests of 3450, 2250, 2300, 3700, 1600 and 1500 in campaign order. It kept the three Orbital carrier modules and the Rail Capacitor in inventory. An older four-clear save retained bests 120001–120004, Carbon Circuit and its fitted Reflection Lens. Ceramic Patrol and Heatbloom Titanium were backfilled. The final save failed once at an unavailable destination, then Results saved the ending on retry.

The candidate ZIP and the companion G06-campaign-frames artifact share the checkout SHA. The frames come from the Windows rendered sector regression drivers. Review wave nine, the Sentinel rail overlap, Crimson fire, Hive formation five, Anchor Bridge and Fleet Gate alongside the six boss warnings. During fixture development a keyboard Fleet Gate run lost one life after the preceding mouse-driven sector. The recorded starter route uses mouse steering there. Mixed-input handoff is a follow-up observation for H.

## H01 campaign pacing and onboarding

Godot 4.7.2, fixed 60 Hz. Start with isolated user data and run `tools/campaign_smoke.gd` from Title, then run it again with `-- --returning` against the same data. The first pilot keeps the starter fittings. The second selects earned utilities in Hangar and retains Pulse Cannon and Missile Burst. Each row measures the sortie simulation clock from launch to boss defeat. Title, fitting, selection, Results and pauses contribute zero to this clock. The scripted pilot has no scheduled reading or pause interval. Human menu dwell, pause time and active clear times have yet to be measured.

| Sector | Starter seconds | Returning seconds | Returning utility | Life losses (active seconds, starter / returning) | Banked score, both |
| --- | ---: | ---: | --- | --- | ---: |
| Orbital Defense | 203.45 | 203.45 | Reflection Lens | None | 3450 |
| Dead Colony | 236.23 | 235.82 | Engine Accelerator | Broken Conveyor 116.50 / 116.50, Sentinel 222.52 / 222.43 | 2250 |
| Crimson Nebula | 71.70 | 71.68 | Engine Accelerator | Escort Blind 28.05 / 28.03 | 2300 |
| The Hive | 37.80 | 37.80 | Reflection Lens | None | 3700 |
| Event Horizon | 59.27 | 59.27 | Engine Accelerator | None | 1600 |
| Final Armada | 39.15 | 38.95 | Engine Accelerator | None | 1500 |

All six scripted clears fall below the 300–600 second target. The pilot knows spawn lanes, aims and boss openings in advance. Keep the current encounter timings, health and pickup spacing pending first-time human routes. **Keep Final Armada short**: three combined formations lead directly into the Command Bastion and ending Results. The starter reached the Fleet Gate rail lane 3.13 seconds before discharge and returned for the curve with 0.72 seconds to spare. The Hive scripted clear was even shorter and merits a first-time timing of its own.

The starter banked Plasma Spreader, Engine Accelerator and Reflection Lens in Orbital and Rail Capacitor in Colony. Both pilots deliberately broke the Warden subsystems, Sentinel coil, Frigate emitter, Regent organ and Custodian regulator, skipping those boss rewards. Public Results saved each sector best and the finale unlocked Glacier Stencil. The returning route retained the earned inventory and launched with the selected utility. Reflection Lens extends the reflect window at the cost of higher hold drain. Accelerator improves travel time and changes where a fixed steering script meets a volley. An exploratory accelerator run lost a life in Orbital wave four and its keyboard pilot stalled in the fifth Hive formation. That attempt supplies no Hive clear time.

To reproduce the G06 input observation, run the same driver with `-- --older --mixed` on isolated data. Fly Horizon with mouse, then steer the Armada formations with keyboard. The strict contact-free check reports a loss at 14.12 seconds in **Relay Wall**, the formation before Fleet Gate. The pilot still reached both Fleet Gate openings (rail margin 3.38 seconds, curve margin 0.72 seconds) and cleared the boss. Standalone keyboard and mouse routes exercise the same openings. The observed loss gives no reason to widen the gate or change input priority.

For human review, time from launch to boss defeat, stopping for each pause. Record time in briefing, Hangar and Results separately. Before coaching, ask what opens the next sector, what a W pickup changes, which boss part to spare and which module will launch equipped. Record the answer and any first missed cue. Human comprehension, voluntary replay and reference-PC presented frame times remain open.
