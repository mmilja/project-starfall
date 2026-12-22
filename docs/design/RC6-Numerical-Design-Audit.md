# Project Starfall — RC6 numerical design audit

**Baseline:** RC5, commit `0225e0172e02ad55fd7d80a6d2338b7a4711b11c` (includes PR #408). **Scope:** current Core, Classic, six original sectors, Normal / Expert / Bullet Hell / Expert Bullet Hell. **Status:** design/audit only; proposed implementation is not yet a change to game rules. No manual playtest was required or performed.

## 1. Executive conclusion

RC5 is a good visual baseline; do not throw away RC4’s mechanics. The remaining opportunity is to make the decisions already in the game economically and tactically meaningful. Four audits reviewed current source, exact profile tables, and historical measured diagnostics. We found two strong concrete targets (the Engine Accelerator B path's lack of a speed advantage, and two outdated equipment acquisition descriptions), several worthwhile mechanical hypotheses, but no basis for a blanket increase in enemy health, universal DPS buff, new weapon roster, or a new lives system.

| Priority | Finding | Evidence class | Recommendation |
|---|---|---|---|
| P0 | Engine Accelerator B is never faster than A in any rank/state; at R5 firing speed is 1.10× versus A's 1.35× | Current source | Give B a genuine transit-versus-firing tradeoff |
| P0 | Sweep Disc and Signal Dart descriptions refer to obsolete carrier locations | Current source mismatch | Align presentation with authoritative current campaign source |
| P1 | Several primary tiers improve aim/geometry without increasing payload; Warden T15 can lower theoretical sustained DPS | Current profile arithmetic | Identify dead upgrades vs meaningful geometry changes; address demonstrable regressions without flattening identities |
| P1 | Rail B’s higher velocity rarely compensates for its delay over the playable length | Analytical proxy | Demonstrate a timing niche or shorten lead |
| P1 | Scripted RC4 campaigns overwhelmingly clear, with six accepted contacts over 72 sampled runs | Historical matched diagnostics | Compare simple center-hold vs purposeful target priority, pressure and boss decisions; do not treat pass rates as human difficulty |
| P1 | Expected tiers are late-game 10/15, but actual no-hit/low-rank distributions and carryover tails are unknown | Current finite source/odds + historical diagnostics | Model probability distributions and contact/collection sensitivity rather than balancing around T20/30 |
| P2 | Secondary charge value is asymmetric; wide/piercing/defensive utility can be invisible in single-target DPS | Current profiles | Compare matched encounter outcomes per charge; preserve distinct roles and limited stocks |
| P2 | First full clear cannot yield all optional mutually exclusive orbital recoveries | Current acquisition rules | Keep replay purpose, make the route visible and indicate bank-on-clear state |

### Evidence conventions

**Source:** exact authored constants or branch rules at the pinned commit. **Analytical:** calculations from source with explicit assumptions, not runtime contact counts. **Historical automation:** measured prior diagnostics, useful as a reference but not a fresh measurement of RC5; historical PR/doc citation is mandatory. **Proposal:** candidate change or target pending automated validation and subsequent owner direction. Human enjoyment, perceptual readability, input comfort and felt difficulty remain unverified; do not infer them from threat counts or scripted clears.

All numerical probes proposed below are deterministic offline/isolated automated work. Preserve Classic, no active shield, no lives or protected floor, shield cap 3, rank loss on unshielded hit above 1 and death at rank 1, contiguous campaign authority, finite physical drops, private nonbanking Test Lab, fresh public retries, fixed sector-anchored HP rather than live player-tier scaling, and separate modes. Keep the approved Ceramic Patrol visuals, permanent equipment rules, no automatic public release.

## 2. Weapon ladders — six primaries, 20 Normal / 30 Expert tiers

### 2.1 What we measured from source

The goal is stronger visible/mechanical progression without turning six weapons into copies of each other. Distinguish:
- launch payload/time (parent shells, and separate accounting for fork/penetration/beam);
- contact geometry (lane coverage, opening width, travel time, target movement, range);
- achieved damage against a specified actor, not just emitted damage;
- utility in a constrained boss opening versus long uninterrupted exposure;
- single-target and multi-target value, and usable firing while steering.
Do not add all theoretical child payloads to a single-target number unless they can actually hit that same target; do not credit beam ramp if tracking is broken.

| Primary | Earliest source-derived potential | Normal expected/high progression | Late Expert potential / issue |
|---|---|---|---|
| Pulse Cannon | T1/2/3: 8/16/24 nominal parent damage/s | T4 34.78, T5 37.68, T6–9 38.37 within 460 px (35.97 farther away), T10–15 38.37 full range; T11–15 geometry/timing, not added sustained payload | T30 ~58.91 nominal with crossing tail and .116 s cadence. Validate distance-sensitive gains, not just rank number |
| Plasma Spreader | T1/2/3 12/16/20 parent payload/s | T10–15 ~31.16 (7⅙ per .230s, before fork), T15 re-entry behavior | T30 ~45.30 parent payload/s before fork. Wide fan is meant to trade narrow contact for group control |
| Warden Plasma | T1/2/3 12/24/36 | T4 36; T5–6 38.30; T7–9 40; T10–14 41.86 nominal | T15 synchronous commitment every 8 launches adds .035 s relative to .215 ordinary interval: ~41.03/s, ~2% less than T14 in ideal stationary contact. Earlier delivery may repay it; verify short opening and long hold |
| Flare Cannon | T1/2/3 4/5/6.67 parents/s, each payload 1 | T4–6 6.67, T7–9 7.14, T10–15 7.41 parents/s, before split | T19–27 every fourth sustained parent payload2; T28–30 all parents payload2. T30 9.52 parents/s = 19.05 parent damage/s before split. Count actual forks separately |
| Crossline | T1–6 8 parent shots/s, alternating lanes; T1→T3 angles 9→15° | T7–9 8.47, T10 ~9.09 shots/s, geometry changes | At 360 px, T1 offset ~63 px, T3 ~102 px; against a centered radius-24 static target both can miss. This is a geometry/counterplay issue, not evidence that T3 has lower overall value |
| Threadbeam | T1/2/3 sustained ideal 14/28/42 | T4–7 42; T8–9 46.2; T10–15 48.3. T5 tightens aim (loses 42° graze); T9 loses 39° graze but adds partial same-target grace | T17 49.56, T20 51.66, T23 53.76, T25 56.28, T28 58.8, T30 62.16 ideal sustained tracking |

These estimates deliberately use defined exposure and geometry. Equal sustained throughput at adjacent tiers is not enough to call a tier useless. A later tier that covers a different lane, improves travel time, or retains lock can be more useful even without raw damage growth. Conversely, a pure visual change is not the meaningful mechanical upgrade the owner asked for. Where an upgrade exchanges one benefit for another, the dossier must name the use case and reproduce an objective gain.

### 2.2 Existing checks and missing comparisons

RC4 #358 checked 1,800 matched Warden firing-control cases; stock had ten tap wins (up to 2.6%) that were removed. #359 preserved held/tap parity in 1,800 matched projectile cases, a final 360-case Crossline recheck, and 180 beam cases. These are historical targeted findings, not proof for every future loadout. Preserve responsive held-fire parity. Existing C06–C10 and T03–T09 checks cover actual weapon profiles and rank caps; q03c/q03d compare emissions, q03b measures fixed targets. None by themselves establish that every mechanical tier adds value across useful encounter geometries.

RC6 design: build a per-rank record (180 rows, six × 30), including actual held cadence and cost of release, primary payload, generated children, accepted contacts and damage; record visual milestone separately. For a fixed fixture compare neighboring tiers with same target/hull/input, static narrow/large and paired targets, lane crossing, distance and steering sweeps, short/long vulnerable windows. Match simulation clock and source; separate projectile launch counts from accepted damage. Report raw ratios and absolute values, not a synthetic global weapon power rating. Each T2–30 must either improve a relevant objective in at least one reproducible use case or be explicitly classified as a deliberate tradeoff for review. Where held throughput regresses >1% in a matched long window, check actual contacts and short-window utility; candidate tolerance is an investigation trigger, not a blanket requirement that every scenario improve.

Preserve weapon distinctiveness: Pulse general-purpose, Spreader formation coverage, Warden high commitment, Flare delayed split, Threadbeam tracking, Crossline lane alternation. Do not worsen low-tier recovery or adjust drop rate before the rank-distribution work. No extra weapon families, evolution system or new balance cap in this pass.

### 2.3 Complete source-calculated rate ledger (nominal parent payload/s, before accepted contacts)

Values rounded to two decimals. Beam is ideal sustained same-target tracking; all other columns are infinite-stream nominal parent payload over elapsed firing time, with periodic states averaged; no extra pierce contacts or split children. Pulse T6–9 rate assumes within short tail range. The table is not a DPS leaderboard or newly measured Godot output.

| T | Pulse | Spreader | Warden | Flare | Crossline | Threadbeam |
|---:|---:|---:|---:|---:|---:|---:|
| 1 | 8.00 | 12.00 | 12.00 | 4.00 | 8.00 | 14.00 |
| 2 | 16.00 | 16.00 | 24.00 | 5.00 | 8.00 | 28.00 |
| 3 | 24.00 | 20.00 | 36.00 | 6.67 | 8.00 | 42.00 |
| 4 | 34.78 | 20.41 | 36.00 | 6.67 | 8.00 | 42.00 |
| 5 | 37.68 | 23.13 | 38.30 | 6.67 | 8.00 | 42.00 |
| 6 | 38.37 | 23.61 | 38.30 | 6.67 | 8.00 | 42.00 |
| 7 | 38.37 | 23.61 | 40.00 | 7.14 | 8.47 | 42.00 |
| 8 | 38.37 | 26.24 | 40.00 | 7.14 | 8.47 | 46.20 |
| 9 | 38.37 | 26.24 | 40.00 | 7.14 | 8.47 | 46.20 |
| 10 | 38.37 | 31.16 | 41.86 | 7.41 | 9.09 | 48.30 |
| 11 | 38.37 | 31.16 | 41.86 | 7.41 | 9.09 | 48.30 |
| 12 | 38.37 | 31.16 | 41.86 | 7.41 | 9.09 | 48.30 |
| 13 | 38.37 | 31.16 | 41.86 | 7.41 | 9.09 | 48.30 |
| 14 | 38.37 | 31.16 | 41.86 | 7.41 | 9.09 | 48.30 |
| 15 | 38.37 | 31.16 | 41.03 | 7.41 | 9.09 | 48.30 |
| 16 | 38.37 | 31.16 | 41.03 | 7.41 | 9.09 | 48.30 |
| 17 | 38.37 | 31.16 | 41.03 | 7.41 | 9.09 | 49.56 |
| 18 | 38.37 | 31.16 | 41.03 | 7.41 | 9.09 | 49.56 |
| 19 | 40.17 | 32.61 | 41.60 | 9.26 | 10.23 | 49.56 |
| 20 | 42.95 | 34.88 | 44.24 | 10.00 | 10.88 | 51.66 |
| 21 | 42.95 | 34.88 | 44.24 | 10.00 | 10.88 | 51.66 |
| 22 | 42.95 | 34.88 | 44.24 | 10.00 | 10.88 | 51.66 |
| 23 | 42.95 | 34.88 | 45.45 | 10.00 | 10.88 | 53.76 |
| 24 | 44.87 | 37.98 | 46.06 | 10.00 | 15.15 | 53.76 |
| 25 | 47.81 | 39.84 | 48.10 | 10.87 | 16.00 | 56.28 |
| 26 | 47.81 | 39.84 | 48.10 | 10.87 | 16.00 | 56.28 |
| 27 | 50.55 | 39.84 | 48.10 | 10.87 | 16.68 | 56.28 |
| 28 | 54.64 | 43.09 | 48.52 | 17.39 | 20.43 | 58.80 |
| 29 | 56.01 | 43.09 | 48.99 | 17.39 | 21.65 | 58.80 |
| 30 | 58.91 | 45.30 | 51.28 | 19.05 | 22.73 | 62.16 |

Held-only profile-equivalent neighbors in source: Pulse T12→13 and T25→26; Spreader T14→15; Warden T12→13 and T25→26; Flare T12→13 and T23→24; Crossline T12→13 and T22→23. These primarily change re-entry; a steady-fire-only fixture necessarily misses their intended benefit. Include honest disengage/re-engage vs rapid taps, and validate that the upgrade improves a legitimate case without rewarding spamming input.

Late-tier cliffs: Flare T27→28 ~10.87→17.39 (+60%, unconditional parent payload2), Crossline T23→24 ~10.88→15.15 (+39%, changed payload). These are rare-rank pacing candidates; not reasons to flatten or cap high tiers. Lower ranks and intended 8–10/13–15 frontiers have priority. Source includes `game/shared/extended_flare_profile.gd`, `crossline_rank_profile.gd`, `extended_crossline_profile.gd`, `pulse_cannon.gd` and family-specific ordinary/extended profiles. Existing q03 series is the runtime reference for acceptance, not this arithmetic alone.

## 3. Encounter pressure, selected durability and bosses

### 3.1 Current sector baselines

| Sector | Normal / Expert entry tier | Selected Normal frontline Rook HP | Normal / Bullet core HP (parts HP) | Expert / Expert Bullet core HP (parts HP) |
|---|---:|---:|---|---|
| Orbital Defense | 3 / 8 | 8 | 30 (8,8,8) | 32 (6,6) |
| Dead Colony | 6 / 11 | 9 | 24 (6,6) | 60 (7,7) |
| Crimson Nebula | 8 / 13 | 9 | 24 (6) | 48 (6,6) |
| The Hive | 8 / 14 | 9 | 36 (4,5) | 44 (7,7) |
| Event Horizon | 9 / 14 | 9 | 36 (5) | 68 (7,8) |
| Final Armada | 9 / 14 | 9 | 36 (3,3,3) | 72 (8,8) |

Current authenticated campaign configurations, not older practice defaults. Selected frontline Rooks only; do not assume all Rooks or all enemies share these hull values. Low-rank boss recovery is one source-bound offer maximum on destruction of an exposed non-core part when below the authored expected rank; separate from ordinary recovery pity. Nonmonotone raw boss HP is not inherently wrong: openings, components and attacks matter. Examples of authored intact/open windows (seconds): Normal Colony 1.4, Crimson 1.2, Hive 2.0, Armada 0.95 with mount intact; Expert Colony 1.12, Crimson/Horizon 1.45, Hive 1.5, Armada 1.6.

### 3.2 Does the fixed durability ladder reward weapon progression?

Historical Q03b controlled-target mean (three distances × two radii × held/release) gave Pulse DPS T3/6/8/9 = 22.50 / 28.86 / 28.90 / 29.15; Spreader = 3.75 / 4.08 / 4.12 / 4.12. This preceded Q03d and must be remeasured, but shows why single-target HP and raw firepower are not equivalent.

| Controlled firing-time proxy, HP ÷ observed mean narrow-target DPS | Orbital | Colony | Crimson | Hive | Horizon | Armada |
|---|---:|---:|---:|---:|---:|---:|
| Pulse | .356s | .312s | .311s | .311s | .309s | .309s |
| Spreader | 2.133s | 2.206s | 2.184s | 2.184s | 2.184s | 2.184s |

This proxy excludes flight time, movement, integer volleys, shields, pierce and crowd coverage. The +12.5% selected frontline HP step is slower than Pulse's gain; Spreader's narrow-target firing time rises slightly, consistent with the need to assess its group value. No global HP increase. More accurate design objective: later sectors should challenge the player through behavior/composition while rank gains remain rewarding.

Current theoretical Pulse all-contact parent rates T3 24/s and T6–9 ~38.37/s within tail range imply ideal continuous 8/24=.333s and 9/38.37=.235s; these are damage-only lower-bound proxies, not observed kill times. Compare both ordinary and boss openings at actual range, actual contact, and authentic starting and carried weapon ranks.

### 3.3 Paid pressure and mode relationship

Quarter-point integer costs (4q = 1 BP); historical Q03 Normal totals precede Q03b’s additional 9-HP actor tariffs, so they are not current exact totals. The S13b2 actual Hive proof independently asserts 1128q on its fixture. RC3 S16–S18 reported these other-mode totals for four sampled roots per sector; Normal-only later tuning does not establish a fresh RC5 census.

| Sector | Normal Q03 historical q | Expert RC3 q | Bullet RC3 q | Expert Bullet RC3 q | Effective selected 3× Rook cadence slots Bullet / Expert Bullet (current source) |
|---|---:|---:|---:|---:|---:|
| Orbital | 720 | 765 | 875 | 1090 | 3 / 1 |
| Colony | 839 | 862 | 1033 | 1338 | 3 / 2 |
| Crimson | 830 | 871 | 1180 | 1644 | 2 / 1 |
| Hive | 1126 (current sampled 1128) | 1196 | 1542 | 2114 | 2 / 2 |
| Horizon | 1354 | 1428 | 1891 | 2566 | 3 / 2 |
| Armada | 1473 | 1560 | 1896 | 2444 | 3 / 1 |

Authored base Rook cadence 2.4s, scoped fast cadence .8s (3×, same .6s warning); dictionary precedence replaces some cadence rules with volatile or Expert defensive/evasive behavior. This is a designed substitution, not automatically a bug. Live bullets depend on emitter survival, warning windows and concurrency. The Boss phase is separate from pre-boss spend. Do not equate paid q with bullet count or human difficulty. RC3 Bullet matches stage durations within .091s, Expert Bullet within .124s of corresponding base modes, both inside .15s intended pairing. RC6 should re-establish exact current manifest totals from compiler and actual launches rather than arbitrarily multiply budgets.

### 3.4 Historical RC4 outcomes, not fresh RC5 runs

Q14 documented 72 scripted clears (12 per sector), 24/24 lower-entry clears, only six accepted contacts. Source uses one controlled root per mode/sector, three starting bands, default loadout, careful policy, alternating input by row family. This validates recoverability/paid pacing, not comparative difficulty or human experience.

| Sector | Observed full duration range s | Max preboss quiet s | Boss duration range s | Accepted contacts |
|---|---:|---:|---:|---:|
| Orbital | 144.483–168.050 | 2.967 | 15.117–16.233 | 0 |
| Colony | 173.517–192.150 | 4.000 | 10.367–12.783 | 3 |
| Crimson | 163.867–199.567 | 3.783 | 8.250–19.800 | 0 |
| Hive | 172.167–193.617 | 2.767 | 8.550–24.933 | 0 |
| Horizon | 222.567–262.917 | 4.000 | 9.417–16.850 | 3 |
| Armada | 156.083–177.950 | 2.983 | 14.233–14.733 | 0 |

Historical boss choice probes already demonstrated:
- Orbital T1 component-first 26.983s vs core-only 69s; calibrated Normal expected-rank 16.233s / two openings instead of 8.983s / one.
- Hive low T4 organ-first 4.8s vs ~24.9s core-first; Armada T5 mount-first ~4.6–4.8s vs ~15s. Shorter fights reward intentional interruption; don't simply remove that payoff.
- Crimson tested 24→36 HP: only .383s longer, no extra attack cycle. Horizon 48 instead of 36 extended to 33.133s without additional curves after regulator gone. Both rejected, because more HP without new choices is padding.
- Expert Orbital had timing-specific Spreader difficulty (one matched pilot at 32.65s versus a reactive-only policy unable to damage core in 120s); evidence of weapon/window interaction, not proof of unfairness.
- #337 S13b2 already proves Normal Hive leader-first permits one designated escort retreat followed by reinforced trio; escort-first removes later reinforcement. Do not implement this mechanic again. The open question is whether purposeful targeting is objectively useful versus simple center-hold.

### 3.5 Proposed comparison

First use 24 mode/sector rows × three ranks × two fixed roots × three scripted strategies = 432 isolated route cases, Pulse as baseline, parallel sector shards. Reuse Q14/S19 and do not replace contiguous-campaign release proofs. Three rank bands: low max(1, authored entry − 2), expected entry, high max(entry+2, intended frontier 10/15) for comparability with Q14. Record the attained tier separately. Policies (not human models): held-center, deterministic source/target-priority, and careful avoidance; if center survives only by shields or cannot progress, record rather than hiding the result. Add other primary/loadout comparisons only in affected fixtures; avoid an unnecessary Cartesian explosion.

Log source signature and seed, settled q and gate IDs, actor first-hit→defeat and actual HP, number of alive actors that fire / eligible actors, emitted shots, active threat count p50/p90/max, sampled threatened horizontal lanes and legal escape, admitted contacts and rank changes, quiet intervals, time spent attacking versus recovering, actual boss wall time, openings, destroyed parts and retained hazards. Separate spawn count from threat simultaneity and low-value projectiles. Later mode design should not add 2–3× global density blindly: compare source-constrained cadence, formation order, simultaneous lanes and interruption value. Only reprice a changed authored packet under unchanged hard legality. Never pad length with idle survivors; preserve >=120s route clear and <=4s preboss quiet checks, exact paid settlement, defense/demonstration roles and source-visible cues. Candidate tuning should be one knob at a time (earlier cue with same reaction interval, route/formation substitution, selective HP or cadence). Compare identical roots and ranks before admitting the change.

## 4. Equipment value and specializations

### 4.1 Secondary snapshot: current R1 stock → R5 A / R5 B

The values below come from current rank profiles, superseding older proposals. Velocities and reach in pixels/s and pixels. Rank paths do not change capacity or payload; practical contact value depends on timing, exposure and eligible target. Stock remains Stock, not automatically a freely ranked variant.

| Secondary | Capacity; per charge maximum/condition | R1 Stock | R5 A | R5 B |
|---|---|---|---|---|
| Missile Burst | 2; 9 (3 × 3) | ±6°, 680 | ±3°, center800 outer700 | ±14°, 720 |
| Sweep Disc | 1; 3/contact, distinct eligible enemies, stops on boss | reach510 / outward42 / return100 / offset36 / speed740 | 420 / 36 / 90 / 28 / 840 | 570 / 62 / 132 / 36 / 740 |
| Warden Missile Rack | 1; 3, eligible lock | 680, 90° half-angle, instant | 840, 20°, instant | 840, 90°, .16s delay, TAU rad/s turn |
| Relay Pod | 2; 9 (3 × 3) | 44 anchor, .55s delay, .055 rad spread | 22, .30s, .045 | 84, .70s, .130 |
| Rail Capacitor | 1; up to 6 on two eligible ordinary targets, 3 boss | 680 | 960, no lead | 1080, .12s lead |
| Interceptor Pod | 1; 0 damage, up to 4 eligible existing bolts | 160, ±45° | 225, ±25° | 140, ±75° |
| Signal Dart | 2; 0 launch damage, max +3 via eligible follow-up | 680, 2s mark | 960, 1.6s | 660, 2.8s |
| Anchor Shot | 2; 4 on first eligible crossing | distance510 / halfwidth76 / arm .30s / active2.10s | 340 / 54 / .16 / 1.6 | 620 / 100 / .45 / 2.5 |

Paper stored potential: Burst/Relay 18, Anchor 8, Dart 6, Rack 3, Rail 6 ordinary or 3 boss, Disc target dependent, Interceptor four bolts. This does not imply a universal order. Tracking can make Rack less wasteful, a deployed Pod can deny a lane, and a prevented hit can be worth a tier. Explicitly test whether those niches are large enough rather than copying Burst's payload to everything.

Rail B's .12s lead is frozen origin/heading, not retargeting. At R5, time A=d/960 versus B=.12+d/1080, crossover 1036.8px (outside Classic vertical reach); at R4 1296px, R3 721.6px. At 400px, A .417s vs B .490s. B could still align a crossing target; test. If it has no distinct benefit, candidate shorten R5 B lead to .035–.055s (crossover302–475px), preserve actual launch snapshot, charge and eligibility; match R3/R4 progression separately. Do not silently add tracking/piercing.

### 4.2 Utility paths and fit

| Utility | Current R5 A / B or restriction | Design question |
|---|---|---|
| Standard Rig | A +8px weapon / +2 ammo & score; B +2 weapon / +8 ammo & score; neither shield | Is rank vs ability collection a meaningful opportunity? |
| Engine Accelerator | A 1.35× always; B 1.32× transit / 1.10× firing | A is equal/faster at every authored rank/state; B lacks a measurable speed upside |
| Focus Lens | A .80 factor / B 1.15, limited angular spacing, no cadence/damage | Measure narrow focus and group coverage, not raw DPS |
| Vector Lens | A +6° / B −6° with actual motion only, min ratio .1, no stationary/edge bias | Compare deliberate movement windows and actual contact |
| Warden Shield Core/Carrier | B shield reach +8px only; cap3 remains | Does it avoid detours to obtain current physical pickup? |
| Induction Coil | A 816px/s range544 / B612 range736 (stock bounded reference 680/640) | At 500px travel .613/.817s; compare faster short bolt vs actual longer reach, stock secondaries only |
| Flux Regulator | A weapon pickup fall140 / B245; base200 | 500px descent 3.571/2.041/2.50s, opportunity/expiry tradeoff |
| Quick Charge Cell/Supply | A ammo fall135 / B245 with +4px snapshot reach | 500px descent 3.704/2.041s; slower pickup not automatically better, expiry may matter |

Engine current A R1–5 = 1.25,1.27,1.30,1.32,1.35 at all times. B transit = 1.25,1.27,1.28,1.30,1.32; B firing = 1.25,1.27,1.20,1.15,1.10. At R5 A is +2.27% faster than B transit, +22.73% faster than B firing. Low speed could feel precise to some players, but B lacks a measurable upside in authored steering speed. Candidate repair: B transit at R3/4/5 1.34/1.39/1.45, with existing firing curve 1.20/1.15/1.10; preserve R1/2 and A. R5 B would be +7.41% above A when not firing and 18.52% below while firing (relative to A). These are proposed tuning points, not chosen human comfort settings. Validate steering across keyboard/mouse Hold/Toggle, straight paths and edge clamps; ensure rapid tap/Toggle doesn't obtain unfair transit while maintaining firing output.

E17r fit matrix: 6 primary × 8 secondary × 8 utility × 3 secondary paths × 3 utility paths = 3,456 theoretical combinations, 2,112 admitted, 1,344 rejected. Focus/Vector exclude Threadbeam; Induction permits stock Burst/Rack/Rail/Dart only; shield carrier path B only. Compatibility proof is not balance proof. Keep incompatible combinations rejected. Rank1 Stock does not consume path proofs; specialization grows through actual existing proofs, not automatically by picking it in the Hangar.

Produce a source-backed manifest at each R1–5, including expected repeat stock rows, admissible path/fit, charges, payload, spread/travel/delay, eligibility, source rank proof, and suppression; verify actual runtime snapshot. Compare secondary stock/A/B R1/R3/R5 under matched static and crossing targets, armor/exposed part, open/short boss windows, shieldable clusters, ammo opportunities, plus no-use control. Report achieved payload per charge, eligible bolt prevention and actual subsequent contacts, wasted charges, time/opportunity cost, and conditional niche. Utility comparisons: matched source/drop timing and pickup interception (including clear expiry), off-priority movement time, Focus/Vector group vs narrow target, steering lane changes, Induction stock-only contacts. Do not optimize human score based solely on a controlled fixture.

## 5. Campaign progression and recovery economy

### 5.1 Fixed authored tiers, finite opportunities and mode carry

| Sector | Normal/Bullet entry → expected finish | Expert/Expert Bullet entry → expected finish | Source-derived Normal / Expert rank opportunities |
|---|---|---|---:|
| Orbital | 3 → 8 | 8 → 11 | 19 / 21 |
| Colony | 6 → 8 | 11 → 12 | 17 / 19 |
| Crimson | 8 → 9 | 13 → 14 | 15 / 17 |
| Hive | 8 → 9 | 14 → 15 | 17 / 19 |
| Horizon | 9 → 10 | 14 → 15 | 17 / 19 |
| Armada | 9 → 10 | 14 → 15 | 15 / 17 |

Opportunity counts are derived from older source slots (14,11,5,6,4,3), plus one eligible independent real actor on every other added packet (9,12,20,22,25,23 additions), preserving rebase count. Expert adds two each. Bullet modes retain finite corresponding rank tokens; increased attack pressure need not award more tokens. Validate actual variants against `tools/t02_source_reachability_smoke.gd`; published one-root T02 late theoretical upper ranks 26/33 (entry plus unique opportunities) corroborate this derivation, but do not establish that the player obtains those ranks.

Current contiguous continuation: entry = max(authored floor, previous clear's actual rank); cap 20/30; shield stock resets to zero and secondary stock to its 1/2 capacity. Earned higher rank carries only with real linked campaign proof. Standalone replay uses authored entry, retries keep authentic incoming rank and reroll seed, and no new permanent route unlock authority from standalone. A hit can reduce below the authored starting rank to T1; at T1 with no shield the next accepted hit ends the run. No protected floor in a sortie, no hidden extra lives.

### 5.2 Adaptive pickup probability

Base 25%, factor 1.5^deficit rounded to basis points, upper bound 85%, fading surplus floor. Deficit = current authored expected rank at source minus actual current rank. The source target is not automatically sector finish target; use actual token trajectory in a full calculation.

| deficit | +4+ | +3 | +2 | +1 | 0 | −1 | −2 | −3 | −4 | −5 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Base eligible offer chance | 85% | 84.38% | 56.25% | 37.5% | 25% | 16.67% | 11.11% | 7.41% | 4.94% | 3.29% |

At T19 vs target10: .65%; T29 vs target15: .09%; at hard cap zero. Pity after two eligible misses only when two or more ranks behind; one pending pickup suppresses simultaneous offers. Pity resets on offer, not successful collection; missing or expiring an offer cannot be modeled as a free collected rank. Boss-part recovery is separate and finite, one offer maximum, on actual destroyed component when below terminal expected rank, no ordinary pity. Source/drop RNG namespaces independent of manifest seed planning. Shields and ammo remain distinct physical sources.

A reliable probability estimate needs actual chronology, not multiplying the nominal drop rate by a token count. The current record includes ideal reachability T02 and selected rare-seed T10 proof; C03 historical paper model used the old caps 10/15; Q14 ranks are starting test bands, not rank distribution. None tells how often a player naturally reaches T10 or T15, particularly when preserving higher carryover. Do not equate mathematically possible T20/30 with ordinary balance expectation. Keep 20 / 30 caps as valuable rare ceilings and do not implement weapon evolution in RC6.

Proposed offline model: compile every mode/sector with at least 16 fixed roots (384 manifests), extract actual rank-target token sequence, eligible actor, timing, expected rank, source signature, variants and gaps, and separate boss offers. For each rank state track pity, pending/expiry, shield/contact state and route-source authorization; simulate deterministic draws with independent loot namespace or probability dynamic programming (state transitions must reproduce source). Compare explicit collection assumptions 50/75/100% and no-hit, one spaced/unshielded, multiple spaced/clustered contact schedules. The schedules are scenarios, not empirical probabilities. Include conditional scenario where boss is reached and separate overall fatal route outcomes; do not make silent assumptions about collecting every upgrade. Propagate actual modeled exit-rank distribution to next sector via authenticated entry rule; no cross-standalone unlock. Report P10/P50/P90 ending rank, below target probability, chance at/above 10/15, cap probability, offer/collection loss, time between eligible tokens and recovery gap; separate mode/rank bands.

Only if the output shows starvation or excessive early saturation, propose one local change: move existing eligible source within same paid sector, alter target trajectory, or compare modest adaptive curve change against current 25%/1.5 parameters. Preserve finite token counts unless a separate justified decision approves a change, actual kill origin, pending/pity/expiry, terminal recovery separation, immutable difficulty source and no adaptive HP. Goal is credible recovery from bad stretches with no compulsory grind, while mastery has meaningful upside. Absolute target percentiles should be decided from this model and later human evidence, not invented as pass/fail thresholds today.

### 5.3 Permanent recovery roadmap (guaranteed Normal route)

Three starters: Pulse Cannon, Missile Burst, Standard Shield/Rig. Nineteen recoverable modules across the six originals. Recovery means encounter actual signature first where demo-qualified, destroy a carrier or select an eligible intact boss part, physically collect the capsule where applicable, then finish the sector to bank it. Never grant ownership via display or Test Lab. Capsule colors/symbols in RC5 are temporary accepted presentation, not new rewards.

| Sector | Field recovery | Boss recovery |
|---|---|---|
| Orbital (7 recoverables) | Plasma Spreader (marked Rook); Engine Accelerator (Needle); Reflection/Focus Lens (Relay); Crossline Cannon (Bastion lane) | Choose one surviving/demo-qualified part: Warden Plasma Cannon, Warden Missile Rack, Warden Shield Core |
| Colony (4) | Sweep Disc (later Gantry right Rook); Anchor Shot (Gantry tail); Rail Capacitor (wave-two carrier) | Induction Coil |
| Crimson (2) | Threadbeam (Split Signal Rook after early beam signature) | Flare Cannon |
| Hive (3) | Interceptor Pod (Feeding Lane center); Quick Charge Cell (Queen's Corridor heavy) | Relay Pod |
| Horizon (2) | Vector Lens (Lens Array west) | Flux Regulator |
| Armada (1) | Signal Dart (later relief source) | No catalog boss recovery |

Theoretical first all-clear max = 17 recovered + 3 starters = 20/22 owned, because Orbital offers three mutually exclusive boss salvage options; completing all 22 requires at least two additional Orbital boss clears. This is a legitimate replay reason; no mandatory grind to finish campaign. Do not promise all 19 sources in each mode: added reward bindings/signature demo rules are Normal-specific; some legacy/base sources may exist elsewhere. Mode unlock authority remains: contiguous Normal through Final Armada opens Expert and Bullet separately, full Expert unlocks Expert Bullet. Each mode's records remain isolated; already unlocked standalone sectors do not mint new campaign authority. Test Lab pre-owns/loans all gear but deliberately allows physical capsule inspection and cannot bank it.

**Verified presentation defects:** `game/profile/module_catalog.gd` still describes Sweep Disc on Approach Rook and Signal Dart in Picket Line; authoritative `game/combat/core_sector_rewards.gd` relocates the former to `p04_relay_gantry/p04_gantry_right` and latter to `r23_2_3/r23_2_3_relief` after demonstration. Fix wording using actual current source. Also give Hangar a visual recovery roadmap grouped by sector with icon, owned / available / not-yet-reachable, and boss choice marker. Do not expose future secret detail beyond intended design, invent new loot, bank on pickup alone, or treat Lab loan as acquired. If a capsule is seen/missed, a concise run-result status can explain why it wasn't banked using actual existing receipts; no new persistent “seen” state unless separately justified.

## 6. Sources and audit reproducibility

Baseline tree `4ece5c225a97fcd576e6c56022da5832037de24b` at commit above. Read current sources in `game/shared/` weapon/secondary/utility profile families and `game/profile/core_fit_contract.gd`; exact presentation labels and hit behavior must trace to actual runtime source. Key areas:

- `game/profile/campaign_rank_carry.gd`, `normal_campaign_session.gd`, `expert_campaign_records.gd`, `full_bullet_records.gd`, `module_catalog.gd`; `game/combat/adaptive_recovery.gd`, `recovery_profile.gd`, `terminal_recovery.gd`, `core_sector_rewards.gd`, `terminal_encounter.gd`, `sortie.gd`.
- `game/combat/pressure/rc2_integrated_recovery.gd`, `rc2_dynamic_library.gd`, `manifest_recovery.gd`, `game/combat/orbital_recovery_pilot.gd`, `expert_orbital_recovery.gd`; `game/combat/strategy/campaign_strategy_recipe.gd`, `strategy_grammar.gd`, `return_reserve.gd`.
- `tools/q03b_weapon_reference.gd`, `q03c_projectile_cadence_probe.gd`, `q03c_threadbeam_cadence_probe.gd`, `q03d_projectile_cadence_probe.gd`, C06–C10 and T03–T09 actual profile fixtures; `tools/e01`–`e17r` actual secondary/utility/fit checks; `tools/s13b2_hive_return_campaign_smoke.gd`, `q14_rc4_sector_calibration_matrix.gd`, `s19_strategy_rank_matrix_smoke.gd`, `q05_bullet_emissions.gd`, Q07–Q13 boss fixtures.
- `tools/t02_source_reachability_smoke.gd`, `t10_physical_rare_rank_smoke.gd`, `s09d1_normal_rank_carry_smoke.gd`, S12c Crimson demo and S11c Colony demo.
- Historical reports: `docs/prototype/RC4-Q03b-Orbital-Anchored-Durability.md`, `RC4-Q14-Balance-Checkpoint.md`, RC4 Q08–Q13 boss reports, RC3 S16–S18 strategy reports. Traceable PRs: [#337](https://github.com/mmilja/project-starfall/pull/337) Hive return; [#354](https://github.com/mmilja/project-starfall/pull/354) baseline; [#355](https://github.com/mmilja/project-starfall/pull/355) durability experiment; [#356](https://github.com/mmilja/project-starfall/pull/356) pressure ramp; [#358](https://github.com/mmilja/project-starfall/pull/358) hold parity; [#359](https://github.com/mmilja/project-starfall/pull/359) tier behavior; [#363](https://github.com/mmilja/project-starfall/pull/363) recovery; [#364](https://github.com/mmilja/project-starfall/pull/364) Iron Warden; [#369](https://github.com/mmilja/project-starfall/pull/369) Armada; [#370](https://github.com/mmilja/project-starfall/pull/370) 72-case calibration.

No new Godot gameplay runs were necessary to produce this initial source audit. Proposed quantitative verification creates the missing comparisons with pinned Godot 4.7.2, fixed roots, matched launch/loadout, separate isolated saves, actual source receipts, clearly labeled models and raw run records. See [RC6 implementation plan](RC6-Numerical-Implementation-Plan.md) for dependency order, intervention rules and CI gates.
