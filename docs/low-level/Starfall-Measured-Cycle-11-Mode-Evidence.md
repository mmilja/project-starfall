# Measured cycle 11: same firing policy across modes and actual pilot counters

**Status:** Optional diagnostic evidence on the unqualified C10 cumulative candidate. No production, tuning, balancing or required gate changes. Not a Windows release qualification.

## Scope and method

Exact parent `2e7ac46196b2b6d8ec31f05a1944623778c4a2e0`, tree `8aaf62f116ee613f1685620932c65e5f786eb5d8`, game tree `d9e7211fc23a9e1ba411221d01476455a02081af`. Eleven isolated matching Godot 4.7.2 stable official Linux headless private Core Lab full-source Orbital Defense route runs, root 2101 and actual revision 20. Normal, Bullet Hell, and Bullet Hell ×2 start at the actual authored T3; Expert and Expert Bullet Hell at T8. The same geometry-aware `n04_priority` pilot uses the existing continuous-primary boss option across these cases, keeping the complete 18-tick (300ms at 60Hz) input FIFO. Standard Shield Stock and Missile Burst Stock remain fitted, with no secondary activations. No injected HP, rank, shield, charge, drop, ownership or damage. All approaches and actual bosses arise from real fixed-step flight; no banked progression, profile mutation or boss-only state shortcut. Actual observed primary held ticks and actual volley callbacks are captured separately from physical enemy projectile sources and accepted damage, not treated as an accuracy statistic.

Normal and the Expert modes are distinct authored domains. Regular BH and BH×2 share the numbered BH root through actual seed derivation, but are different certified pressure sources. All BH×2 primary/counter rows share their exact source signature, certificate and Q; the regular BH counter rows likewise. Forecast adds 0.3s to the existing projectile-flight-time target prediction, without changing, bypassing or shortening the command delay. The separate reaction-aware diagnostic adjusts visible projectile avoidance using a 1.0-second observation horizon and estimates candidate movement availability after 0.3 seconds (rather than assuming immediate movement). It is an approximate visible motion heuristic, not perfect future command or RNG knowledge; previously queued movement can differ from its current-position assumption. This does not change the actual ship's movement or delay. Dodge correction counters represent candidate target requests, not guaranteed final applied ship steering or avoided hits.

The initial eight ordinary/forecast runs were repeated from the exact C10 cumulative checkout. The first launch was made before a shallow local ref update succeeded; although its game tree was identical, its older cumulative documentation/tool head is excluded. All eight final exact-head rows reproduced the preliminary JSON byte-for-byte. The final optional script adds three subsequent controls, with the original eight decisions unchanged and extra dodge counter fields defaulting to zero/empty for their earlier archived rows. All eleven archived exact-head processes exited 0 with no warnings/errors. The 1,200 simulated-second observation ceiling remains a possible alive censor, never a defeat or real-time process timeout. No row in this sample censored.

## Actual outcomes

| Mode / primary / policy | Authored start → end T | Stage | Total seconds | Accepted hits / shield absorbed | Settled / total Q |
|---|---|---|---:|---|---:|
| Normal Pulse continuous | 3 → 6 | clear | 292.117 | 5 / 1 | 2236 / 2236 |
| BH Pulse continuous | 3 → 1 | defeat | 38.900 | 3 / 0 | 266 / 2708 |
| BH×2 Pulse continuous | 3 → 1 | defeat | 39.117 | 3 / 0 | 283 / 2909 |
| BH×2 Pulse forecast | 3 → 1 | defeat | 46.683 | 3 / 0 | 283 / 2909 |
| BH×2 Plasma continuous | 3 → 1 | defeat | 65.917 | 3 / 0 | 283 / 2909 |
| BH×2 Crossline continuous | 3 → 1 | defeat | 114.883 | 3 / 0 | 283 / 2909 |
| Expert Pulse continuous | 8 → 13 | clear | 250.583 | 0 / 0 | 2283 / 2283 |
| Expert BH Pulse continuous | 8 → 12 | clear | 290.350 | 5 / 1 | 3209 / 3209 |
| BH Pulse forecast | 3 → 8 | clear | 293.967 | 2 / 1 | 2708 / 2708 |
| BH Pulse reaction-aware dodge | 3 → 1 | defeat | 78.867 | 3 / 0 | 266 / 2708 |
| BH×2 Pulse reaction-aware dodge | 3 → 1 | defeat | 61.400 | 3 / 0 | 283 / 2909 |

Four genuine clears, seven actual fatal defeats, zero alive censors. Both Expert/E-BH rows exactly reproduce the C10 same-policy earlier receipts, excluding the study-local label. They are distinct authored mode sources and do not imply one mode is easier. Both normal and regular-BH forecast clear cases resolved the entire certified source and actual terminal. All four boss entries have physical primary held for every observed boss sample (1499, 830, 805 and 1486 ticks, respectively), and genuine boss volley callbacks (420, 333, 323, 594). No boss accepted contact or intact gear salvage occurred in these four clear cases.

All seven fatal rows end at T1, zero shields, exactly three accepted unshielded contacts, no physical pickup accepted, and before the boss. The ordinary regular BH Pulse fatal contacts are three actual sourced incoming bolts in the third packet. All five stress arms likewise resolve only the first two paid packets. Plasma's third contact is an enemy contact; Crossline's three contacts are enemy contact events, rather than raw hostile bolt hits. The primary cannon was physically firing during the observed route, not blocked by the initial input delay beyond its expected early samples.

The strongest matched regular-BH result is the forecast-only Pulse counter. The ordinary same-source pilot is defeated at 38.900s, having resolved 266/2708 Q; predicting 0.3 seconds farther ahead while retaining the exact same 300ms command model genuinely clears at 293.967s, only two accepted contacts (one absorbed shield), T8, 2708/2708 Q. It remains a single deterministic source/fit/policy counterexample, not proof all ordinary BH routes are balanced. The exact same lead on derived BH×2 Pulse still fails at 46.683s, 283/2909 Q. The additional visible reaction-aware dodge heuristic delays the regular BH defeat to 78.867s (570 target revisions), and stress defeat to 61.400s (359 target revisions), but neither progresses beyond the first two paid packets or collects a pickup. These controls demonstrate that longer survival or fewer/greater raw hit counts cannot be interpreted as progress without actual settled Q, and that prediction policy is a significant confound separate from the configured reaction lag.

Across eleven executions: 33 actual accepted contacts (three shield absorbed), zero accepted boss-stage contacts, 1,423 sourced hostile bolt records, 26,488 actual primary volley callbacks including 1,670 boss-stage volleys, 774 actual boss-part damage records, 10 non-core components destroyed, 10 deterministic part recovery opportunities and no physical terminal recovery offer (draws rejected or zero chance), 94 settled paid packets. Totals include repeated/paired source and mode examples and must not be used as population statistics. They also do not count every visible hazard as a projectile or use volley count as accuracy.

This study provides one feasible regular-BH success and several genuine stress defeats with authored T3 weapons at 300ms, but does **not** establish the requested 50–60% weakest-level failure band across all weapons, seeds, enemy groupings or sectors. It neither claims all Normal/BH runs succeed nor that all BH×2 encounters should fail. No production or global health/rate/ceiling adjustment is justified by these limited pilot results. Future qualification design should preserve all original policy results, explicitly include the actual predictive counter, sample more source seeds/primaries/sector entry tiers and measure genuine source progression, pickup access and clear/defeat outcomes instead of raw contacts alone.

## Replay

From repository root, import with the pinned editor and unique isolated HOME/XDG directories per case. Cohorts 0–10:

    godot --headless --path game --script tools/measured_cycle11_mode_probe.gd res://rc/private_core_entry.tscn -- --cohort=0

Supply an absolute script path if needed. One actual `MODE_ROW` and `MODE_COMPLETE` line and process exit 0 per case. Exact final archive SHA-256 `d8218ac5dcce8ae332fbb283f0f126be3ded8f8b2f0d9a4a01dab2eb15631ddd`:

    mkdir -p "$OUT"
    tar -xJf docs/design/evidence/measured-cycle11/Mode-Receipts.tar.xz -C "$OUT"
    PYTHONDONTWRITEBYTECODE=1 python tools/measured_cycle11_mode_report.py --logs "$OUT"
    PYTHONDONTWRITEBYTECODE=1 python -m unittest discover -s tools -p 'test_measured_cycle11_mode_report.py' -v

Four unittest methods cover complete archive replay, exact C10 Expert and Expert-BH same-policy historical receipts, 34 altered-row controls (including visible ETA/steering receipt validation), and mismatched stress source rejection. Full-route physical pickup/contact conservation, actual sourced bolt contact IDs, paid source budget receipt progression, and terminal component/recovery evidence are independently validated. These are replay checks, not extra actual engine executions.
