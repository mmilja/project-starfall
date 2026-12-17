# RC4 Q01: initial post-RC3 baseline

This is evidence capture, not a balance change or a human playtest.

## Pinned Windows evidence

[Full checkpoint 49931448400](https://github.com/mmilja/project-starfall/actions/runs/49931448400) ran commit `25ba8ebe84dea55631616f5377a7d5bcece800f4`. Its source tree matches starting main `7df0e72d695bb8a5343e223e254bd4573163d306`. The current Test Lab ran all 24 mode/sector combinations at their expected entry ranks. A separate campaign diagnostic cleared all 24 combinations with 20 genuine inter-sector rank transitions. Each mode has six sectors in each column.

| Mode | Expected-entry Lab: accepted contacts / boss time | Campaign carryover: accepted contacts / boss time |
|---|---:|---:|
| Normal | 1 / 3.85–8.98 s | 1 / 3.85–8.98 s |
| Expert | 0 / 4.58–15.12 s | 0 / 4.58–15.12 s |
| Expert Bullet Hell | 0 / 4.58–15.23 s | 0 / 4.53–15.12 s |
| Bullet Hell | 0 / 3.85–8.98 s | 1 / 3.83–8.98 s |

All 48 scripted runs cleared, with three total accepted contacts. The shortest sector clear was 136.533 s and the longest uninterrupted quiet window was 4.000 s. The campaign's largest matched Normal/Bullet or Expert/Expert Bullet duration difference was 11.5%. These are observations from the existing careful pilot, not human difficulty or fairness claims.

## Measurement plan

- Five of six Normal campaign bosses lasted under five seconds. The Hive was also under five seconds in both Expert variants. Treat that as a reason to compare part and exposure timing, not a reason to apply global HP multipliers.
- Keep the current fixed seed/gear/input as a control. Add paired low, expected, high and cap-entry rows on the same source; record gear and input explicitly. Keep genuine carryover results separate from Lab ranks.
- Record first boss exposure, first accepted damage or part loss, distinct opening windows and active hazard occupancy. Compare against the frozen RC2 S01 observer; do not compare unrelated seed recipes as if matched.
- No changes to campaign, save, unlock, damage or release rules in Q01. Use the complete baseline to select Q02 durability comparisons.

## Reproduce the expanded matrix

Import the exact source with Godot 4.7.2. Run the existing strategic Lab pilot with `--fixed-fps 60`, `--path game`, `--script <absolute path to tools/s19_strategy_rank_matrix_smoke.gd>` and the private entry scene `res://rc/private_core_entry.tscn`. Pass diagnostic flags after `--`:

- Pulse Cannon: `--rc4-baseline --strategy-matrix-full --strategy-matrix-mode=M --rc4-route=R`. Run modes 0–3 and sectors 0–5, each with a fresh isolated data directory. Each shard records eight rows: four entry ranks by two inputs. Omit the route flag to run a whole mode.
- Plasma Spreader: `--rc4-baseline --rc4-gear=plasma_spreader` for one expected-entry row per mode/sector, alternating inputs exactly as the expected-entry comparison selects them.
- Summarize completed logs with `python tools/q01_summarize_baseline.py pulse-*.log --alternate plasma.log --historical docs/prototype/RC3-S01-Baseline.md --output q01-summary.md`. This rejects incomplete or duplicate cases, engine errors, and rank/input/gear pairs with different encounter receipts.

No new exhaustive test runs on every PR. The existing native S19 representative gate remains in its original form; the expanded matrix is opt-in. The frozen RC2 samples and current Lab samples use identical input/rank classes and numeric seed-root schedule, but the strategic source and authentic mode domains changed, so the comparison is descriptive rather than a controlled health experiment.
## Expanded Q01 measurements

Pulse Cannon control: low, expected, high and cap-entry ranks, both inputs, same source within each mode/sector.
Opening windows count observed core exposure transitions; part damage and destruction are actual damage events.
Hazard occupancy counts ticks with live hostile projectiles or an active wave rail; it is not a fairness metric.

| Mode | Rank | Clears | Deaths | Timeouts | Contacts | Median boss seconds (clears) | Clears with ≤1 opening |
|---|---|---:|---:|---:|---:|---:|---:|
| Normal | low | 12 | 0 | 0 | 2 | 4.35 | 12 |
| Normal | expected | 12 | 0 | 0 | 2 | 4.35 | 12 |
| Normal | high | 12 | 0 | 0 | 2 | 4.35 | 12 |
| Normal | rare | 12 | 0 | 0 | 2 | 4.23 | 12 |
| Expert | low | 12 | 0 | 0 | 0 | 10.06 | 2 |
| Expert | expected | 12 | 0 | 0 | 0 | 10.03 | 2 |
| Expert | high | 12 | 0 | 0 | 0 | 10.03 | 2 |
| Expert | rare | 12 | 0 | 0 | 0 | 5.08 | 8 |
| Bullet Hell | low | 12 | 0 | 0 | 1 | 4.35 | 12 |
| Bullet Hell | expected | 12 | 0 | 0 | 2 | 4.33 | 12 |
| Bullet Hell | high | 12 | 0 | 0 | 2 | 4.33 | 12 |
| Bullet Hell | rare | 12 | 0 | 0 | 1 | 4.20 | 12 |
| Expert Bullet Hell | low | 12 | 0 | 0 | 0 | 10.04 | 2 |
| Expert Bullet Hell | expected | 12 | 0 | 0 | 0 | 10.01 | 2 |
| Expert Bullet Hell | high | 12 | 0 | 0 | 0 | 10.01 | 2 |
| Expert Bullet Hell | rare | 12 | 0 | 0 | 0 | 5.07 | 8 |

### Frozen RC2 comparison

Same sector, mode, entry rank and input classes. Source and authentic mode domains changed, so these are descriptive before/after observations, not the effect of an isolated balance change.

| Mode | RC2 → current clears / 48 | Accepted contacts | Median seconds on paired clears |
|---|---:|---:|---:|
| Normal | 48 → 48 | 0 → 8 | 164.37 → 168.91 |
| Expert | 48 → 48 | 0 → 0 | 172.69 → 171.10 |
| Bullet Hell | 48 → 48 | 3 → 6 | 164.22 → 160.78 |
| Expert Bullet Hell | 48 → 48 | 0 → 0 | 180.25 → 185.45 |

Expected-entry gear pairs use the same seed, input and encounter source.

| Mode | Primary | Clears / six | Contacts | Median boss seconds (clears) |
|---|---|---:|---:|---:|
| Normal | pulse_cannon | 6 | 1 | 4.38 |
| Normal | plasma_spreader | 6 | 1 | 23.96 |
| Expert | pulse_cannon | 6 | 0 | 9.96 |
| Expert | plasma_spreader | 5 | 0 | 129.15 |
| Bullet Hell | pulse_cannon | 6 | 1 | 4.37 |
| Bullet Hell | plasma_spreader | 6 | 1 | 27.27 |
| Expert Bullet Hell | pulse_cannon | 6 | 0 | 9.97 |
| Expert Bullet Hell | plasma_spreader | 5 | 0 | 129.15 |

### Calibration decisions for Q02

- All 192 Pulse Cannon rows cleared, including 48 low entries with recovery collected. The pilot accepted 14 contacts; the shortest sector was 134.033 seconds and maximum quiet was 4.000 seconds. All 96 Normal and Bullet Hell boss clears took at most one observed core opening.
- The pilot's median of per-run median times from first accepted hit to ordinary-enemy defeat was 0.117 seconds in each mode. That is not time-to-kill from entry and omits enemies that never took a hit. For Q02, compare 1×/1.5×/2× on Rook lanes and Hive escort/coordinator formations first, using actual source and paired rank/input. Measure time from first hit, threats that survive to their first shot, and low-rank clear/recovery; leave Scout fragility, cadence, drops and boss HP alone in that experiment.
- The Plasma Spreader timed out in **Orbital Defense** at expected rank 8 in Expert and Expert Bullet Hell after the actual source settled. The same routes cleared with Pulse Cannon. Its 129.15-second median across the five cleared Expert bosses is a diagnostic warning, not a nerf/buff prescription: the careful pilot's firing policy can favor Pulse. Reproduce the spreader's targeting/opening behavior before increasing Orbital boss health.
- Keep carryover separate from fixed-rank Lab runs. The 24 existing Windows campaign rows independently demonstrate the real 20 transitions. Do not treat this suite as a player-clear or fun test.
