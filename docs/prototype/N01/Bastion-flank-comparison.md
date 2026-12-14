# N01 — matched first flank opening comparison

[Completion PR plan N01](../../design/Starfall-Completion-PR-Plan.md) follows the [C11 measured hold](../C11/Bastion-core-comparison.md). This is an **internal, rejected balance candidate**. No public boss, rank, controls, reward, loadout, or campaign changes. C11's stock and previously rejected shorter-opening comparison remain unchanged.

## Controlled change and setup

The first core window retains its full 3.10–5.50 seconds. Only the exposed first core center moves from (360,338) to (300,338), directly over the existing Ambush bolt lane. The private core marker and actual collision target share that center. A non-hittable preview identifies the next flank while sealed and a mount/outline connects the marker to the hull; subsequent windows return to stock center. Existing 24 core HP, three parts, exposure duration, bolt origins, attacks, committed timing, warning, contact radius and salvage are untouched. The comparison can only be requested by the internal C11 Core fixture, for Pulse or Spreader with zero secondary stock. It is intentionally not generalized to Anchor or other gear with swept-part semantics.

100 actual 60 Hz scripted rows on Godot 4.7.2: 2 primaries × 2 real input paths × T1/T8/T10 × 8 strategies, plus four actual S2 commit controls. For each rank, compare stock and rejected short-window centered controls, shifted core center-only and actual wait-then-cross following the existing Ambush bolt passage, and stationary prefire at x276/300/324/360. Prefire probes are adversarial tests of available ordinary fire, not matched firing-duty improvements over the open-only C11 control. Both candidate strategies and controls start without charges or secondary ammo; S2 control collects two actual physical shields before the same encounter. No test damage, auto health gain, profile banking or altered hostile clock. Trace records actual damage windows, emitted families, remaining parts, accepted contacts and tier/shield stock. See [all rows](Matched-flank-traces.csv).

## Measured results (local Godot 4.7.2)

| Primary / tier | Stock centered tick | Prior short first tick | Offset, wait-then-cross tick | Offset, stationary prefire at x276 / x324 |
| --- | ---: | ---: | ---: | --- |
| Pulse T1 | 612 | 912 | 612 | timeout / timeout |
| Pulse T8 | 258 | 562 | 257 | 280 / 275 (both one opening, no contacts) |
| Pulse T10 | 257 | 554 | 257 | 280 / 275 (both one opening, no contacts) |
| Spreader T1 | 1311 | 1626 | 1311 | timeout / timeout |
| Spreader T8 | 1306 | 1622 | 1306 | 1212 / timeout |
| Spreader T10 | 1263 | 1579 | 1263 | 1933 / timeout |

Table is the keyboard route; both input paths are separately recorded in the CSV. All twelve weapon/rank/input combinations have a safe actual clear. Wait-then-cross preserves Spreader's stock centered completion time instead of the prior shortened-window tax. However, the existing Ambush bolt has already passed by the time the core opens. At high Pulse ranks both safe edges can prefire and win in one opening, and after following the bolt T8/T10 both win at tick 257. Across all four weapon/input combinations the best safe high-rank comparison lacked the proposed meaningful gain criterion; eight stationary high-Pulse probes bypassed the intended decision. At T1, holding x300 causes actual fatal contact; at higher rank it spends one tier. All four S2 paid-by-pickup controls absorbed the intended real hit. No claimed human fun or balance sign-off.

**Measured hold:** no safe-route failures, zero best-safe Spreader extra openings, eight stationary high-Pulse bypasses, four high-gain holds, four S2 absorptions. The core displacement alone does not resolve the boss design because a fixed safe edge remains and the danger resolves before the opening. Do not select this variant or the rejected C11 shortening, or inflate global HP or threat budget. Next separate local comparison should test a meaningful existing support/target interaction that creates opportunity without forcing a low-rank hit, or an announced safe crossing that matters during an available opening. Preserve both baseline and this evidence. Continue independent Normal pacing/progression work rather than claim this hold is resolved. Physical/human/rights gates remain separate.

Exact final local rerun reproduced all 100 JSON trace rows, including measured hold counts. Adjacent C11, C24 and E16 Godot 4.7.2 checks passed. C11/N01 reported numeric resources-in-use teardown warnings only; no script/runtime test error, all exits zero. Windows gate remains required.

Run after import: `godot --headless --path game --fixed-fps 60 --script "$PWD/tools/n01_bastion_flank_smoke.gd"`. The smoke requires 100 rows, zero structural failures, and the measured hold counts. It does not declare the candidate balanced.
