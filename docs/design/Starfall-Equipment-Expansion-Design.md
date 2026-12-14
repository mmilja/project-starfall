# Starfall — Expert ranks and equipment specialization

**Dec 14 owner direction:** [Completion design](Starfall-Completion-Design.md) supersedes trial-first Expert unlock, marks/floor and fixed grants. Six-sector Expert NG+ after full Normal clear, same adaptive drop rates, cap15 distinct behavioral ranks; Normal cap10, hard shield cap3 all public modes. Use existing candidate profile tables only after actual measured Normal baseline, no separate mastery currency. [Completion PR plan](Starfall-Completion-PR-Plan.md) is the active queue.

**Supersession notice:** [Core Rules redesign](Starfall-Core-Rules-Design.md) now defines primary tier as recoverable single-ship survivability, no separate lives, passive collectible shield and adaptive loot curve. Protected Expert floor 10, fixed direct mastery grants, old life-loss references and timed Minimal normal utility ladders here are historical candidate assumptions to revise before implementation. Ranks 11–15 and 1–5 behavioral profile tables remain paper candidates; separate Expert/Bullet Hell modes and independent secondary/utility mastery paths remain. No additional health/automatic charge or hidden passive recharge. See [Core Rules revised sequencing](Starfall-Core-Rules-PR-Plan.md).

**Status: detailed design proposal, not implementation authorization.** Companion to [randomized budget and Bullet Hell design](Starfall-Systems-Expansion-Design.md) (sections 1–2 and 5) and [PR plan](Starfall-Systems-Expansion-PR-Plan.md). Existing public cap/rules and saved ownership unchanged. All new values are proposals for later controlled evaluation.

## 3. Expert ranks 11–15 — a genuine mastery reward

### 3.1 Where it belongs and how it unlocks

Skilled play reveals new firing behavior, not mandatory permanent stats. Campaign remains balanced around 8 with 9–10 headroom in separate P01 proposal (actual public cap today 3). One isolated Expert Loadout Trial gets 11–15 first, not standard Trials, campaign, Remix, Bullet Hell, shield rules or existing records. GF05 proves technical 1–10 Pulse/Spreader and GF06 real earning traces; Tier 6–10 Pulse collapsed unchanged Command Bastion to its first opening (~4.3s), vs roughly 21s and four openings for Spreader. Do not start expert implementation until B01 compared meaningful strong-power decisions and viable low-power option. Do not use additional ranks to fix boring encounters. Existing X04 was parked; this fully specifies it, but no implicit implementation approval.

Access: complete the corresponding ordinary trial once, no XP, repeated wins, perfect ordinary clears, paid currency or equipment ownership gate; an expert loaner is available even if module not owned. Fixed loadout, Tier 10 protected floor throughout expert attempt, identical legal inputs, health, secondary and shield per profile. Tier 10 must clear every segment; 11–15 reward additional precision, handling and recognition. Pilot Plasma Spreader chosen for flank role, not dominant center-boss path. Pulse as second isolated comparison after B01. Do not enable all expert primaries in one PR. No permanent power, extra lives, rank purchase or profile grind.

### 3.2 Earning and recovery ledger

Five sections, each with a single optional mastery mark earned by a real registered decision. Use versioned mark ID, legal proof event, relevant actor/attack ID, earliest/latest eligible boundary, failure reason, and optional alternate proof events; all alternatives consume the same ID. No marks for spawn, HUD warning, ordinary repeated kills, carrier farming, score thresholds, camping or repeating one beat. Marks grant +1; an accepted life-loss event costs at most one temporary rank, floor 10; absorbed/reflected/ignored contact and repeated overlaps within immunity do not charge a loss. Resolve damage then valid one-shot mark after the step; same surviving accepted hit/mark gives net zero above floor, at floor a valid +1 still applies, fatal step discards mark; existing victory/save semantics unchanged. Clean 10→15; one miss OR one accepted hit after a bank 14 at most, with prior bank assumed, one miss and one such hit 13 at most; two losses 13 if all marks earned after prior bank, 12 with a miss. Early floor hits do not erase future possibility. Recognition shows earned marks/current/peak rank plus clears, not a second currency. Retry begins at 10 with ledger empty and same setup; no repeated checkpoint farming.

| Mark | Anchored decision | Alternative / miss |
| --- | --- | --- |
| M1 | Resolve a reviewed safe-lane crossing after committed warning during the opening tranche before X | Early safe reposition with valid proof by crossing cutoff, or miss; don't require walking into hazard |
| M2 | Mandatory X at the route-calibrated X threshold: interrupt reinforcement send at the legal precommit event | Avoid committed volley then reach opening, same one credit max |
| M3 | During the tranche after X: choose one flank to intercept marked threat before opposite flank closes | Alternative pre-authored flank route preserves equivalent real decision; not arbitrary kills |
| M4 | Y at the route-calibrated Y threshold: preserve fair gap during paired flank attack and clear designated formation target | Legal dodge-first variant with same proof availability; mark expires at true boundary |
| M5 | Last reviewed anchor before the final calibrated threshold: two-part closing decision | Award before playable final segment, no credit by merely idling |

Mark proof must be actual existing or authored event with exact actor/attack relationship. At least one near-term opportunity after a missed beat. Markers do not pause waves, require perfect health, ask player to leave harmless enemy alive or require special input/reflecting. M5 must be before final bounded playable 12–20-second payoff encounter or actual boss pattern segment, not a forced harmless wait. For each rank, an earned boost should be used in a real challenge after award. If last-rank play window disappears because late clear instant-kills boss, fix encounter or move mark earlier; don't add padding. No threat budget based on mark performance. Show earned/missed and reason in Results; no perfect no-hit requirement for reaching 15, optional no-hit recognition separate.

**Expert budget**: fixed authored trial first. Price its actual selected encounter templates using §2 rather than inherit any round number or scale based on power. For a Final Armada-shaped candidate the current reference is 23.25 BP, X Relay Wall at 4.75 (cost 10.75), Y Fleet Gate at 15.5 (cost 7.75), boss at 23.25. Opening M1 in Picket; M2/M3 are two distinct authored decisions during Relay; M4/M5 two decisions during Fleet with a meaningful payoff on final pattern. If actual route cannot support five distinct fair opportunities, select an appropriately authored Expert Trial and reprice; do not extend the existing finale artificially. Fixed pressure at Tier10 and 15, no automatic more pressure from high rank. Once varied director approved, every allowed seed preserves five earnable marks, payoff, warning lead, lane density/reachability, equivalent credits/drops/score ceilings and bounded pressure. Fixed rank10, legal rank15, misses/hit and both supported inputs/fields compared. Never cheap seeds granting consistently more marks; revise allowed pool. Separate exact version/seed/category/manifest records. A random expert catalog optional follow-up not required to validate fixed expert system.

### 3.3 Explicit expert rungs for all six existing primaries

Use verified/pending normal 10 as control. Spreader and Pulse 1–10 internal exist; the other four normal 4–10 tables are provisional in #129 and must win their own P01b review before expert work. The table below specifies paper changes relative to already approved preceding rung. Values are starting experiments. Preserve physical identity and constraints: no new projectile object types; peak living shots, 5s launch/split count, simultaneous hit budget and collision work at/under Tier10 +10% in same fixture unless a separately approved bounded change; existing damage/target eligibility and pierce caps preserved; rank must make a real tactical situation feel different, not merely a barely visible pixel. A high rung that is just strictly weaker is rejected. Compare no-hit throughput and handling across alt roles; do not make high tier mandatory. A tier change never rewrites live shot launch snapshots; cancel unlaunched staggered events and maintain cooldown. Actual GF05 broad probe T10 Pulse 192 launched / peak43 / halfwidth15px; Spreader236 / peak83 / halfwidth298.1px, engineering reference not performance claims.

| Rank | Plasma Spreader (first pilot) | Pulse Cannon (second) |
| --- | --- | --- |
| 11 | Outer forks at 165px instead of 180 on wide volleys; dense timing unchanged. Near flank sooner, no extra shots. | Every third center tail speed 800→880, same payload/range/cycle. Earlier single-line arrival. |
| 12 | Dense follow-up pair ±11°→±14°; preserve reach in moderate lanes, trade center stacking. | Every fourth eligible volley move center piercer into initial lead rather than add shot; existing eligible targets unchanged. |
| 13 | Move wide outer forks back to 195px on alternating wide volleys, others 165px; two depth layers with same count. | Short release .18s re-arms existing pair; follow-up timing 0/.025s, retain count/width/cooldown. |
| 14 | Stagger dense follow-up +.020s behind previous phase; first fan forces movement before covering escape, no cadence increase. | Time every sixth existing narrow follow-up +.035s after lead to bridge closing priority window, no added payload. |
| 15 | First wide volley after fresh re-entry ±33° outer instead of ±30°, modestly pull inner lanes in; rare full pattern, no repeating tap-fire buff. | After full narrow cycle demonstrated by uninterrupted legal shots, next otherwise-short center tail inherits long-range signature, rate limited; no third pierce. |

Other four expert candidates contingent upon normal profiles, one weapon at a time:

| Rank | Flare Cannon (distance split) | Crossline Cannon (alternating aim) | Warden Plasma Cannon (heavy center volley) | Threadbeam (focused precision) |
| --- | --- | --- | --- | --- |
| 11 | Existing 176/240 depth alternation shifts near split to 160px; far unchanged; same parent count | Replace one narrow pair per four with ±6° vs ±7°, preserving side alternation | Every fourth compact volley third follows after .025s instead of .035s; no extra projectile | Maintain last ramp on same target through ≤.04s occlusion only if no damage delivered and no other target contacted |
| 12 | Alternate outer angle ±20° vs ±19° for far split; near ±12° unchanged | Pair timing stagger by +.015s on second side after one cycle, preserve average cadence and warning next-side cue | Stagger normal third by .025s, keep compact one; more coherent opening response | Reach +4px beyond approved 10, half-cone narrows 2° to preserve focused targeting |
| 13 | Release .20s re-entry first split at 144px rather than 160; repeat rate limited by valid release and cooldown | Approved re-entry first angle ±6°, then wider ±18° second shot to alternate pressure, no burst | On verified .20s release re-entry, third delay .010s, no free reset | Same-target uninterrupted time ≥.6s unlocks a brief calibrated 5% terminal ceiling increase, only within encounter hit budget |
| 14 | Every fourth non-re-entry far parent split at 256px/±18° for delayed distant lane, no double split | Every sixth pair substitutes ±9° pair for wider pair (distinct midrange angle); retain narrow vs wide identity | Every fourth compact group center first then outer pair at .02s, actual muzzle snapshot, equal count and unit payload | Short same-target ramp reacquisition window .06s instead of .04s if no hit occurred, no transfer across targets/mine |
| 15 | Alternate one near wide fan (160px, ±19°) after full firing cycle, then far narrow split; show signature in cue | After full legal cycle, one indicated rapid narrow/wide alternating pair spacing .09/.13s preserving mean cadence and next side | On full legal sustained cycle, one compact synchronous three-shot burst followed by longer recovery; average count/payload unchanged | After uninterrupted same-target ramp +.8s, brief visibly focused terminal phase, max approved 10 output +10% subject to fixed-fixture budget; resets on release/loss/mine |

Treat these as comparison candidates rather than guarantees of benefit; if base T10 differs after review, redefine relative behavior and retain intended trade-offs. Flare retains one parent→two children only with immutable split payload. Crossline always alternates and communicates next side. Warden's three-unit payload and current boss advantage must not become a free extra heavy shot. Threadbeam never stacks target damage through reacquisition or bypasses mine interruption; keep actual per-hit/continuous accounting and use existing role not a generic tier damage multiplier. Replace tiny imperceptible changes with meaningful behavior bounded by target geometry and approved performance budget. A T15 player should recognize spectacular control and faster opportunity conversion, not render every other mechanic irrelevant.

### 3.4 UI, records and measurement

Briefing shows fixed gear, objectives, starting floor, Retry repeat and cap; explain Tier 10 protected / 11–15 temporary. HUD example “Weapon 12 • Protected 10” plus named current behavior and five marks via text/icon shape, not color/audio alone. Mark-feedback never obscures hostile telegraph; no excessive flash. Results shows earned/missed marks, peak/effective rank, lives/clear, and exact rule/seed when varied. Rewards initially local completion symbol/record, not needed for salvage, equipment or normal ranking; no unlock-by-grinding. Gear, shields and settings from immutable launch state; Hold/Toggle, remaps, focus and fresh input, high contrast/mute/175% and both layouts only verified.

Data: ExpertRule {id, version, eligible_primary, entry_rank=10, floor=10, cap=15, budget_profile, shield_rule, authored_marks}; ExpertLaunchSnapshot {trial_id,ruleset_version,field,loadout,seed,manifest}; transient effective rank, consumed mark IDs, pending credit and peak on sortie state. Use existing replay/outcome transaction for eventual separately namespaced records; no save migration until approved exposure. Test all adjacent firing signatures and ordinary 1–10 unchanged, save failure/back/no profile mutation for fixtures, deterministic gain/loss/hit/pickup ties, bounded memory/collision work, normal gear/trials/mastery/boss unchanged. Exact Windows evidence plus physical readability and human repeat interest; exploratory sample cannot establish percentile. Aim expert learners clear at 10, skilled players reach 12–14 frequently enough to notice, 15 plausible near-clean feat rather than grind. If T10 run needs an upgrade to survive, or high tiers skip encounters that measure mastery, revise encounter before expanding.

## 4. Additional weapon and equipment ladders

### 4.1 Goals, current roster and boundaries

Primary tier depth is already a separate proposal: original real ranks 1–3, internal Pulse/Spreader 4–10 from GF05, four other explicit paper ladders in [next review design §5.5](Starfall-Next-Review-Design.md), expert 11–15 in §3. Player power climbs during sortie and falls to a protected floor on actual accepted life loss. Do not copy primary's rapid rank ladder into secondary or utility by merely increasing count/damage/defense. Additional weapon progression should support different kinds of mastery: a player who gets good at a delayed shot should learn to use its timing, not eventually turn it into the same instant-shot missile as another option. We propose **five behavioral specialization ranks per secondary/utility, with two branch paths chosen in Hangar before launch**. This gives many meaningful configuration/skill combinations without a permanent stat grind. Primary tiers remain 1–10/11–15; secondary and utility ranks 1–5 with their own less frequent milestones and bounded behavior. Stock option remains viable, always shown.

Verified catalog at main: primaries pulse_cannon, plasma_spreader, warden_plasma_cannon, flare_cannon, threadbeam, crossline_cannon. Secondaries missile_burst, sweep_disc, warden_missile_rack, relay_pod, rail_capacitor, interceptor_pod, signal_dart, anchor_shot. Utilities standard_shield, vector_lens, engine_accelerator, reflection_lens, warden_shield_core, induction_coil, flux_regulator, quick_charge_cell. Existing module_catalog.gd defines recovery/unlock sources and trade-offs; no new module IDs required. Stable saved loadouts/gear/cosmetics/reward IDs and legacy challenge compatibility retained.

### 4.2 Rank model: mastery of equipment, not another damage treadmill

Primary T/F independent. Define per equipped slot S/U effective rank r, protected specialization floor f, cap5, immutable path at launch (A or B), temporary earned-event ledger. Choose stock starting effect, and preselect a style in Hangar; rank1 identical for both paths and existing gear. At rank2 improve a particular handling feature (small universal first step, no capacity or payload change); at rank3 branch signature starts (A favors precision/commitment, B favors coverage/timing or alternative role), ranks4/5 deepen that behavior. Player still uses same physical secondary button or approved utility action; no new ability button or mid-combat decision menu. Branch cannot be swapped during sortie; Retry restores path and rank1. Path is optional preset metadata only; no permanent rank progression saved. An old preset without path stays Stock (reviewed default A only if user explicitly picks). Fixed trial/loaner can lock Stock/path/rank in immutable launch, no persistent ownership grant. In a no-shield route a challenge-only utility does not gain meaningless ranks.

**Opportunity design:** all seed variants with same rule have exact four eligible milestones per active slot. For secondary, S2 guaranteed at first actual teaching/gate milestone, S3 optional mastery proof on designated legal action at first landmark (e.g. deliberate priority/crossing during a known opportunity with charge available; successful normal aim/move alternative earns equally), S4 guaranteed at second boundary, S5 optional proof before final boss with meaningful use thereafter. Utility analogous U2/U3/U4/U5 milestone IDs, but can earn U3/U5 by resolving declared movement/timing decision with stock behavior rather than require active defense or exact gear. Avoid requiring a secondary fire to obtain a rank when stock charges depleted; proof tied to a real safe move, chosen interruption or target-priority action, not weapon identity alone. **Both slot ledgers are independently once-only and do not share or consume the primary credit budget.** Four potential +1 each (2 guaranteed, 2 optional), model floor 1 until first guaranteed, then floor2; second guaranteed raises floor3. On nonfatal accepted life-loss only primary loses one rank by default; secondary/utility rank retention is deliberate since limited charges/context make their opportunity scarce, but compare a variant losing at most one temporary specialization rank in the slot above floor (never subtract from all three simultaneously). If rank tier penalties feel too forgiving do not stack life/T/S/U punishment; test one designated loss rule explicitly and preserve earning parity. Stage assignment advances after accepted event settlement/clear, no per-kill or time grind; floor protects earned rung if adopted. No ranks restored by spending charge, damage or merely waiting, no cap/extra score from duplicate events. Expert mode may enter fixed specialization rank3 or 5 only by explicit rule with all profiles matched; primary Tier15 does not imply max secondary/utility. Bullet Hell multipliers do not grant more mastery events.

Example normal sortie: S/U start1/1; first fixed gate gives2/2; completed optional secondary proof S3 but missed utility remains2; mid gate S4/U3; late both optional S5/U4. Player who misses both still reaches three in each, with stock or rank1 path always viable. If power/defense already too complex, first prototype only S2–5 for one secondary and keep utility fixed; add U later after human feedback. UI shows Primary 8 · Protected 6, Secondary “Rack 3 / Narrow lock”, Utility “Steering 2 / Glide” in concise context; not three full bars obscuring warnings. Briefing shows next named milestone and branch, Hangar compares role and path benefits/trade-offs.

**Global invariants:** no rank auto-refill, capacity growth, extra stored charge, invulnerability, secondary auto-fire or extra lives. Existing actual charge budgets 1/2 stay. Per-charge damage to one target stays ≤stock maximum unless a scoped design explicitly changes it after B01; extra eligible-target coverage bounded by same projectile count/target eligibility and no cross-slot multiplicative stacking. Per-launch snapshots (rank/path, angle, speed, payload, target eligibility, delay, geometry, lifespan and one-hit tracking), launched object retains them after rank change or rebind. Rank transitions never reset charge/cooldown or duplicate existing mark. Sidegrade restrictions must confer demonstrable handling/choice benefit with real targets; reject strict downgrades and globally dominant profiles. Preserve no-shield safety: Interceptor clears eligible nearby bolts as a finite secondary, not an always-on shield.

### 4.3 Secondary ladders in detail

Current source: sortie.gd uses 680 px/s missiles, 3 damage, Missile Burst ±6° and center, one charge per three missiles. Rail pierces one ordinary enemy, stops on boss; sweep disc uses actual curved 510px outward and return routes, 740 speed and one damage per enemy, stops on boss. Relay Pod anchors 44px ahead, .55s delay then three ±.055rad/center missiles. Rack chooses exposed visible target in forward half-plane at launch; homing retains target and doesn't invent re-target. Interceptor sweeps up to four shieldable bolts ≤160 px and 45° half angle at activation. Signal Dart marks eligible target 2s and next qualifying hit +3; exactly one mark. Anchor Shot places line 510 ahead, half-length76, arm .30s, active2.10s, first eligible crossing 4 damage, not contact at arming. Some values vary by actual module/target; production stock not changed by proposals. All rank values below are provisional profile parameters measured against these actual stock mechanics.

**Missile Burst (starter, 2 charges).** Role: immediate broad burst, choose narrow priority or wider formation. All ranks three missiles, payload3 each, same duration/charge, ordinary eligible hit rules.
| Rank | A Precision fan | B Coverage fan |
| --- | --- | --- |
| 1 | stock -6/0/+6° at680 | same |
| 2 | center speed720, outers680 | same first handling step |
| 3 | angles -4/0/+4°, tighter convergence useful against compact opening | -9/0/+9°, covers separated flanks but less center overlap |
| 4 | center760, outers700; same count, shorter opportunity conversion | -12/0/+12°, outers720 so lateral coverage reached sooner |
| 5 | compact ±3° plus center800, deliberate narrow opening; no damage bonus | alternate left/right biased fan ±14° / center offset3° based on snapshotted chosen aim side, no extra center projectile |

B5 direction is indicated before launch (aim sign/control already available, if ambiguous choose symmetric ±14° instead); cannot alter shot midflight. A branch trade-off narrower coverage; B cannot repeatedly stack all missiles into center. Test precise core vs two separated ordinary threats at equal stock charge.

**Sweep Disc (1 charge).** Role asymmetric outward/return path, persistent coverage as movement carries enemies across arcs. Stock forward510, outward right bow42, return left curve100 plus offset36, speed740. Each rank same one-hit-per-enemy serial exclusion and boss stop.
| Rank | A Fast near pass | B Deep flank sweep |
| --- | --- | --- |
| 1 | Stock | Stock |
| 2 | Speed780; identical paths | same |
| 3 | Forward460, bow42/return100; shorter cycle catches near targets sooner, loses deep reach | 540 forward, outward bow52, return100; wider/distant |
| 4 | speed820, shorten return offset to28; controlled compact return | return bow120, slower speed740 to dwell on wide approach, later return |
| 5 | forward420, bow36, return90, speed840; fast crossing at close range | forward570, bow62, return132, speed740; long visibly distinct sweep with delayed payoff |

No second hit on return to same serial, no re-target, no out-of-bounds hit; total legal targets bounded by actual path; reject if wide branch dominates all lanes. Match close moving Needle vs far formation, and terminal stop.

**Warden Missile Rack (1 charge).** Role high-commitment selected-target tracking; not free auto-aim at any unseen threat. Existing selection among visible/exposed forward targets and no new target when original lost.
| Rank | A Fast narrow lock | B Patient tracking |
| --- | --- | --- |
| 1 | Stock full forward eligible target; speed680 | stock |
| 2 | Improve initial projectile travel to720; same target/eligibility | same |
| 3 | Lock candidates ±30° from aim, guidance applied immediately; initial760, reduced off-axis auto-targeting to gain faster convergence on intended target | allow original wide forward selection, first .08s flies straight, then guidance; initial760 provides early reach but lose late close target turn |
| 4 | ±25°, speed800, never steer toward unselected target | initial800 then after .12s guidance, broaden useful delayed approach without instant severe turn; target locked at launch |
| 5 | ±20°, speed840 and capped turn convergence faster than stock reference only where stock instant direction means actual measurable benefit comes from travel/selection; if no benefit reject | initial840, delay .16s, cap guidance turn against abrupt edge reversal and preserve same payload/range; aim-line commitment, not second target |

Stock steering currently snaps direction toward locked target per step, so “faster tracking” cannot improve turn over instantaneous stock: improvement is flight speed/intentional selection, not fictitious faster turn. B branch must demonstrate real travel/angle advantage and less obstruction cost; reject if delayed guidance only hurts. Test nearer wrong enemy vs intended aligned marked target, target destruction/loss, no invisible priority, actual boss exposed part and no retarget. Same one charge and damage.

**Relay Pod (2 charges).** Role delayed planned location; stock anchor44 ahead, .55s delay, three close ±.055rad and center. No launch damage; snapshot origin and direction.
| Rank | A Quick deployment | B Set-and-cover |
| --- | --- | --- |
| 1 | Stock | stock |
| 2 | Delay .50s | same |
| 3 | Anchor34 ahead, .42s delay, close spread unchanged; quick near response | anchor60, .60s delay, spread ±.085rad; more space and earlier downrange placement but longer commitment |
| 4 | anchor28, .36s delay | anchor72, .65s delay, ±.105rad; more flank reach |
| 5 | anchor22, .30s delay, narrower ±.045rad focus | anchor84, .70s delay, ±.13rad; pre-place broad intercept |

Three missiles only, payload stock, no extra pod. Keep pod fully readable while moving; rank does not change set pod, pause doesn't tick. Match moving safe approach and existing formation vs immediate Burst.

**Rail Capacitor (1 charge).** Role precise line piercing one ordinary enemy; same max two ordinary contacts or first boss contact, stops on ineligible/protected/armor and never penetrates boss.
| Rank | A Rapid line | B Deliberate alignment |
| --- | --- | --- |
| 1 | stock 680 straight | stock |
| 2 | speed740 | same |
| 3 | speed820, same line | deliberate 0.06s launch lead from snapshot origin, speed880; timing predictability and reach after slight setup |
| 4 | speed900 | .09s lead, 960 speed; longer plan, earlier arrival downrange |
| 5 | speed960, no increased eligible pierce | .12s lead, 1080 speed; longer range timing trade (same max physical range) |

B's longer setup must create an actual useful planned arrival vs A rather than narrower timing only; cue exact projected line during setup, no charge refund and cancel logic follows accepted launch snapshot. No extra piercing, hits through blocked armor, carrier or mine bypass. Validate moving two enemies, same enemy ignored after pierce, boss first and field bounds.

**Interceptor Pod (1 charge).** Role finite emergency/intentional bolt clearance, not shield. Stock nearest up to4 shieldable bolts in 160 range and 45° half-cone; no rails/unblockable/physical contact and no later arrivals post activation. Use no recurring charge. 
| Rank | A Reach zone | B Wide cone |
| --- | --- | --- |
| 1 | stock | stock |
| 2 | 170px radius, same 45° | same |
| 3 | 190px radius, 35° half-angle, max4 | 150px radius, 55°, max4 |
| 4 | 210px /30°, max4 | 145px /65°, max4 |
| 5 | 225px /25°, max4 | 140px /75°, max4 |

Activation snapshot and nearest-distance tie order; no arbitrary cancellation of marked curve reflection objective, no unblockable shot. A lets anticipatory clear farther narrow lane, B protects close broad cluster at expense of reach. Each still one charge and no passive regen; compare no active shield path unaffected.

**Signal Dart (2 charges).** Role one marked eligible target followed by intentional primary contact; current duration2s, +3 to qualifying hit, one mark, no boss-part bleed. Damage cap +3 unchanged.
| Rank | A Snap mark | B Patient mark |
| --- | --- | --- |
| 1 | stock 2s mark, normal shot | stock |
| 2 | dart speed740 instead of680 | same |
| 3 | speed820, mark 1.8s, faster priority conversion | speed700, mark2.3s; extra setup for reposition |
| 4 | speed900, mark1.7s with truthful countdown | speed680, mark2.5s, target remains same |
| 5 | speed960, mark1.6s, precise brief opening | speed660, mark2.8s allows alternate flank approach |

No mark stacks, refresh abuse or regrant on duplicate hit. Wrong target doesn't consume another mark, expiry real, no conversion of secondary-only contact into primary bonus; repeated marks replace existing as current rule, capped damage. Test mark on an eligible exposed part, exact same-step ordering, missed/expired and actual primary follow-up.

**Anchor Shot (2 charges).** Role stationary line for predicting movement, first eligible crossing4. Stock distance510, half-width76, .30s arm, 2.10s active. No hit for body already in contact at arming until leaves and re-enters.
| Rank | A Close reaction line | B Planned interception |
| --- | --- | --- |
| 1 | stock | stock |
| 2 | arm .27s, same distance/length/active | same |
| 3 | distance440, half-width64, arm .22s, active1.9s | distance560, half-width88, arm .35s, active2.2s |
| 4 | distance390, half-width60, arm .20s, active1.75s | distance590, half-width94, arm .40s, active2.35s |
| 5 | distance340, half-width54, arm .16s, active1.6s | distance620, half-width100, arm .45s, active2.5s |

A faster near/tighter lane, B farther broad/long planning; no homing, no duplicate targets, no mine/guard bypass and no active hit at launch. Require line entirely or meaningfully in valid field, preserve exact draw/collision endpoints. Ranks cannot alter previously placed line. Compare fast near pass and scheduled long crossing.

### 4.4 Utility ladders & shield decision

Current shield-dependent items have real different behavior under Current; None proposed ordinary baseline but not selected/public. Never give players a fictional utility effect in None. Keep stable IDs and challenge compatibility as in #129. Below is a detailed ladder for **selected Minimal timed one-hit** (one valid absorb/reflect spends charge, no passive recharge, base 120ms of 350ms armed window and .5s missed-tap re-arm proposal); these ladders are contingent on that rule or explicit legacy challenge use. For plain one-hit indefinite hold, timed-window rows are incompatible: retain Stock challenge-only until approved useful role. If None wins, all shield-exclusive items become clearly challenge-use-only in legacy compatible selectable challenge; standard no-defense and Engine Accelerator remain meaningful normal options. We also give concrete candidate non-shield redesign families for these utility IDs, to review separately rather than silently convert a purchased/earned module. None is not a shield with invisible charge.

**Minimal/legacy path design** (rank1 stock selected rule; rank2 universal small handling step; ranks3–5 caps). All rank rules keep one charge, return eligibility and minimum reaction readability, no passive recharge, no extra shield saves. Legacy Current remains exact unless explicitly offered as separate specialization trial with its own profile; don't reuse minimal numbers in Current or change existing masteries automatically.

| Utility role | Rank2 | Path A ranks3 /4 /5 | Path B ranks3 /4 /5 |
| --- | --- | --- | --- |
| standard_shield (basic single-charge timing) | reflect arm 130ms | precision reflect 140/150/160ms; total arm 330/320/310ms | absorb arm 380/410/440ms; reflect120/115/110ms |
| reflection_lens (stock longer 180ms; same charge) | reflect185ms | focus reflect 190/200/210ms, total arm320/310/300 | balanced 180/175/170ms reflect, total arm390/420/450ms |
| vector_lens (80ms aimed return; same charge) | 85ms aimed | aim window90/95/100ms, total arm300/290/280ms | precision return travel/line visibility improves; window80/80/80ms, total arm360/380/400ms, returned bolt max travel 5/10/15% longer if bounded and proven |
| warden_shield_core (longer arm, no second save) | arm 420ms if timed Minimal stock350 | 460/500/540ms total arm, reflect110/100/90ms | 400/400/400ms arm, reflect140/150/160ms; shorter absorption vs A |
| induction_coil (doubled eligible return damage) | 90ms reflect (if Minimal selected coil starts 80ms) | 95/100/105ms, total arm280/270/260ms; no extra return damage | 80ms unchanged while arm320/340/360ms; doubled return stays, no second contact |
| flux_regulator (one conditional authored recovery after intentional reflect, only if refill approved) | recovery offer shown earlier at next authored beat, cap1 | marker availability window +.20/.35/.50s, no free charge, still collect or miss | offer offset toward safe movement corridor with travel distance 90/75/60% of reference, smaller pickup radius 95/90/85%, no second refill |
| quick_charge_cell (short re-arm after missed tap; no passive energy) | missed-tap cooldown .45s | .40/.35/.30s cooldown, total arm300/290/280ms | .48/.46/.44s cooldown, total arm380/400/420ms |
| engine_accelerator (+25% steering) | handling variant +27% cap with predictable straight steering | +30/32/35% top speed, no acceleration curve; tighter timing risk | keep +25% top speed, improve keyboard reversal/low-speed precision only if actual starting controls have latency; else selectable accuracy-focused speed +22/+20/+18% with validated fine placement benefit, never force slower movement |

Flux meaningful only if one specific authored refill chosen by shield design; no recovery event invented midwave, no same-step refund or mark. Engine Accelerator normal None keeps its movement role and no shield promise; existing straight steering may already be immediate, so path B may not be a progression at all; compare actual positioning and refuse strict downgrade. For all utilities, cap charge1 even with skill, no greater return payload per tier except pre-existing Induction double, no invulnerability, no hidden extra absorb, and no global stat buff. Conditional trial utility ladder may explicitly start with older Current stock but will need separate compatible rank parameters; do not overwrite existing Current behavior in authored challenges.

**If None wins and normal equipment should be broadened:** preserve original challenge versions and IDs; propose opt-in route-specific non-defense configurations as variants, not silent conversion. Normal starter remains no active defense. Utility roles should avoid new input dependency: they change aim handling, existing secondary geometry/placement, cue clarity of own weapon, or recovery accessibility, not lethal danger prediction from jammer, armor, recharge or passive healing. Paper candidates to compare one at a time:
| Existing stable ID | Proposed normal non-shield role | Level 1 → 5 exercise / constraints |
| --- | --- | --- |
| reflection_lens | deliberate weapon aiming precision, visualized own firing line | stock-compatible precision cue, then optional narrower approved secondary fan path; rank2/3/4/5 gentle -1/-2/-3/-4° outer angle only for eligible fan, no payload/range; unusable for unrelated secondary, show compatible list |
| vector_lens | aim-linked directional calibration for compatible placed/arc secondary | rank1 stock; rank2/3/4/5 selectable initial aim offset ±3/5/7/9° before firing from existing steering aim only; no extra control action, extra travel or pierce; reject if unintuitive |
| warden_shield_core | deliberate heavy-shot launch stability (non-protective) | rank1 stock; 2–5 reduce existing delayed pod/placement timing by .02/.04/.06/.08s only with compatible module, trade shorter placement distance, not damage or extra charge |
| induction_coil | controlled narrow high-commitment shot geometry | ranks2–5 optional shorter effective range 95/90/85/80% and narrower spread with quicker initial flight at 105/110/115/120% within approved profile caps; no added damage, not stack with rank path without pair review |
| flux_regulator | optional authored recovery pickup handling | ranks2–5 pickup collect radius +2/+4/+6/+8px only for existing recovery item (not salvage/mode-specific marks), no new items or chance; compare detour choices, no auto pickup through danger |
| quick_charge_cell | quicker non-damaging setup after existing cancelled/unused action | ranks2–5 reduce only approved missed placement or nonconsuming re-arm setup 5/10/15/20%, never refill missile charge; if no meaningful action exists, remain challenge-only |
| engine_accelerator | existing faster steering | use reviewed movement ladder above, no shield benefit |
| standard_shield | no-active-defense starter | no illusory power ladder, transparent Stock compatibility; player can choose approved earned normal utility |

These are alternative role proposals, not promised full universal loadout migration. They may overlap with secondary branch perks: do not stack raw speed/spread modifiers multiplicatively. A utility profile is an immutable **choice modifier within a declared approved compatible pair**, capped at absolute per-module bounds; if pair conflicts or one path already achieves the bound, show actual result and offer an alternate compatible utility. Prove a normal use case distinct from corresponding secondary's own path before approving. Accessibility options remain free, never lock readable threat tells behind equipment; no offset that secretly changes player movement or control. If several proposed variants don't add a distinct meaningful trade-off, keep fewer normal utilities and preserve challenge-only choices. This is a more honest design than seven hidden buffs, and must be reviewed before converting existing gear.

### 4.5 Combined balance and implementation model

Do not multiply primary tier, secondary damage modifier, utility modifier and expert level into a damage explosion. Primary, secondary and utility are independent opportunity ledgers; no challenge rank = permanent equipment upgrade. Rank table rows are immutable named profiles with explicit per-launch parameters, actual eligibility and capped effect. Each slot can have one chosen path. For a compatible pair apply declared absolute parameters in an ordered composition function once (not stacking several percentages); compute and display real resulting current profile and explain incompatibility. Current stock route or authored challenge remains available. Requirements for a selected rollout: all currently eligible source equipment either supported with truthful behavior or explicitly not active under rule, with an approved compatible selection/loaner; no deletion of ownership. Old saves should launch equivalent Stock when no specialization field present; profile stores only chosen path/version (if needed), not rank. RunState separate ledgers reset, once-only mastery, cap/floor and immutable in-flight props; existing primary gain/loss and atomic victory transaction unchanged.

Measure stock vs rank2–5 both branches against actual named situations (near/far, center/flank, early/late, intervention/dodge, one-life with missed opportunity). At same primary tier and charge compare use success, setup effort, timing, actual damage, relevant targets, hazard clears, time and ability to continue when secondary empty; all new geometry must be visible and consistent, nonblocking for ordinary route. Stock path must finish. Compare alternative gear trade-off; no forced special mechanism solely to enter next gate. Compare low/target/peak primary and extreme paired secondary/utility, no global power creep or required reflect in None. Initial 2× and 10× theoretical pressure mode cannot increase any per-gate credit. If specialization makes certain seeds systematically easy, refine legal pattern choice across all gear; never react during a run. Keep warnings and control labels accessible at max UI, shape not color only. No auto action on held focus/Retry, immutable launched data, no overdraw charges and exact order of score/life/mark/save. Separate PR per module or compatible group under reviewed shared ledger. See X05 cards.

