# Starfall — eight utility redesigns for the passive-shield game

**Dec 14 locked decision:** [Completion design](Starfall-Completion-Design.md) hard shield cap3 applies to every public utility/mode; cap4 experimental reserve remains only rejected comparison evidence (E12/E16), not a public role. Maximize genuinely distinct compatible equipment; stable ownership/IDs and explicitly announced legacy reflection challenges preserved. E17r in [completion PR plan](Starfall-Completion-PR-Plan.md) selects proven cap3-compatible roles.

**Design proposal, not implementation authorization.** Companion to [Core Rules](Starfall-Core-Rules-Design.md) and [Playability PR plan](Starfall-Playability-PR-Plan.md). No active shield in ordinary CoreV1, no recharge, no lives; passive stack picked up and consumed before tier loss. Former rechargeable equipment needs useful horizontal roles, not renamed auto-defense. Keep all eight stable utility IDs/acquisition, old functions available only in explicitly announced compatible legacy reflection challenges. This replaces obsolete timed Minimal Normal utility ladders in [equipment expansion](Starfall-Equipment-Expansion-Design.md). Parameters are paper candidates, subject to paired balance evidence.

## 1. Distinct tool roles without a third combat button

Normal inputs left primary/right secondary; utility passive, no additional input, extra life, charge refill, manual shield activation, reflect or regeneration. A utility alters a bounded aspect of the player's own movement, primary pattern geometry, secondary travel, pickup handling or finite shield storage. It never changes wave budget, drop probability, pity, actual attack warning, enemy behavior or automatic damage. Accessibility options remain free, no module required to read telegraphs. Only one utility equipped. Starting utility must be usable, all starter routes complete without specialty. Choose path in Hangar before launch; actual rank1 effect based on equipped module. No permanent rank power. Separate R1–5 milestone/optional mastery ledger as existing X05 proposal, independent of primary tier-health; Core accepted hit only affects rank/shield, not specialty ranks. No extra permanent health/slot or rank saved. Legacy presets/records and banked ownership preserved; new path selected explicitly and resets rank on new run.

Verified current module_catalog.gd: standard_shield starter rechargeable; engine_accelerator +25% steering + standard shield; reflection_lens 180ms window shorter hold; vector_lens 80ms aim-directed reflect; warden_shield_core longer hold/slower recharge; induction_coil doubled returns/costlier absorption; flux_regulator 8-energy timed refund; quick_charge_cell shorter recharge 80-energy. Current WeaponRange falling pickup speed200, pickup sprite/collision radius14 plus ship contact radius. Actual secondary forms and charge counts in existing design remain unchanged by default. Normal naming below working display names (stable IDs unchanged); show Legacy version in compatibility replays where old roles retained.

| Stable ID / working new name | Distinct new role | Acquisition retained |
| --- | --- | --- |
| standard_shield / Standard Rig | accessible all-round pickup collection; starter has baseline controls and no active protection | starter |
| engine_accelerator / Engine Accelerator | faster straight steering or fine control while firing | Orbital Needle recovery |
| reflection_lens / Focus Lens | own primary pattern width for precision versus coverage; never auto-aim or reflect in Normal | Orbital Relay recovery |
| vector_lens / Vector Lens | predictable small heading bias for shots while moving, lead/trail alternative; no homing | Event Horizon Remix Drift Pylon recovery |
| warden_shield_core / Shield Carrier Core | finite storage/handling of collected passive shield only; no extra starting charge | Iron Warden intact shield core salvage |
| induction_coil / Induction Coil | timing of compatible existing secondary projectile travel; not damage bonus | Foundry Sentinel intact coil salvage |
| flux_regulator / Flux Regulator | weapon upgrade pickup fall timing, recovery choice without probability/extra token | Gravity Custodian intact regulator salvage |
| quick_charge_cell / Supply Cell | finite missile pickup collection, not passive recharge/capacity increase | bank Crimson and Hive remixes |

This is a distinct 8-job catalog, compared individually before rollout. Some effects risky or too subtle; reject or reauthor if no actual alternative tactical use. No automatic transfer of old rechargeable shield effects to normal. Workload modular; evaluate each in isolation and selected strongest pairs, especially Warden + Interceptor, Flux + high-tier pity, Focus + primary profile.

## 2. Rank and specialization rules

Utility R1 module's new base effect (not legacy active), R2 small handling improvement, R3/R4/R5 preselected A/B path deepens distinct role. Use X05 two guaranteed meaningful milestones plus two optional real mastery opportunities; fixed number across comparable manifest/rule, no rank per kill or time. One stable proof/event per token; miss doesn't block next gate. Both paths selectable pre-launch, no mid-wave menu or extra button. Rank1 baseline shared by both branches, stock version explicit when presence of profile could be confusing. Legacy mode keeps prior utility behavior and objective. Any new path selection stored in preset only, not rank or charges. Utility proof actual safe movement or priority choice independent of utility action so starter viable. No automatic rank because player reaches high primary T.

Table values are absolute modifiers from unmodified candidate Core module/rank profile; do not combine utility and other slot percentages multiplicatively. Use approved compatibility table per primary/secondary and apply explicit final bounds. If combination already at cap, show truthful no additional effect or reject/suggest compatible choice; never quietly increase damage. At R3 branch can narrow one feature or extend another, test actual choice, not promise upgrade if strict downgrade. Limit all pickups by existing authored expiry/clear, no spawn or health added.

### 2.1 Standard Rig (standard_shield)

Goal general collection reach and low cognitive overhead, not starter rechargeable shield. R1 actual stock collection radius and falling speed. Passive shields apply equally to all loadouts independent of rig. R2 ordinary weapon/missile/score radius +2 logical px (draw visibly consistent collection cue), shield remains stock so Warden retains shield-specific role. Path A recovery focus, Path B supply/score. Same physical charge caps.
| Rank | A: recovery focus | B: supply focus |
| --- | --- | --- |
| 1 | stock radius14 + hull radius | same |
| 2 | eligible nonshield pickup radius+2 | same |
| 3 | weapon pickup +4 px; missile/score +2 | missile/score +4; weapon +2 |
| 4 | weapon +6; missile/score +2 | missile/score +6; weapon +2 |
| 5 | weapon +8; missile/score +2 | missile/score +8; weapon +2 |

No durable carrier pickup condition changed; gear recovery source/claim remains actual existing event. Never auto-collect from unsafe lane or through world edge. Does not change weapon pity/drops. Test whether longer pickup reach is legible and actually enables choice without automatic reward. If bonus dominates Quick Cell/Flux, reduce bonus or retain truly stock utility as neutral viable baseline.

### 2.2 Engine Accelerator (engine_accelerator)

Goal choose speed vs precision with **straight predictable** horizontal movement. R1 retains real +25% steering; no special shield. R2 top speed +27%, no curve/inertia. Path A direct higher cap; Path B controlled aim while firing optional (release fire to move full speed, Hold/Toggle must clearly state). No added motion input, auto dodge or invulnerability.
| Rank | A: rapid steering | B: deliberate steering |
| --- | --- | --- |
| 1 | +25% | +25% |
| 2 | +27% | +27% |
| 3 | +30% | +28% unfired; while primary active cap +20% |
| 4 | +32% | +30% unfired; active cap +15% |
| 5 | +35% | +32% unfired; active cap +10% |

B candidate may help fine keyboard placement but slows crossing, could be strictly worse; adopt only if real human control/placement benefit vs stock and no toggled-fire trapping. If rejected choose simpler selectable speed/precision profile rather than curved motion. Steering bounds unchanged; no mandatory speed gear to cross any gap. Mouse never teleports; if active firing slows movement label in briefing/practice. Releasing/toggling primary restores full cap on next actual input, no acceleration curve. Test low/high routes, both inputs/remaps, held fire pause/retry.

### 2.3 Focus Lens (reflection_lens)

Goal change player's own existing primary coverage: narrower precise core/priority line vs wider dispersed group. No enemy intent cue assistance, reflection or extra damage. R1 width .95 of selected rank stock (Pulse/Warden muzzle spacing, Spreader fan angle, Flare only split angle, Crossline angle, Threadbeam targeting half-cone only if real eligible intersection remains correct), R2 .93. A further narrows; B widens to catch more off-axis, less stacking center. No changing shot count/rate/payload/range or GF05 pierce. Each primary author numeric absolute allowed width/cone range, clamp to real meaning and indicate next-side cue for Crossline. Threadbeam mine blocking/actual target/ramp reset unchanged; incompatible pair explicitly unavailable until approved.
| Rank | A: focus | B: spread |
| --- | --- | --- |
| 1 | 95% width | same |
| 2 | 93% | same |
| 3 | 90% | 105% |
| 4 | 85% | 110% |
| 5 | 80% | 115% |

B exchanges stock precision for wider role once earned. Snapshot actual approved angle/spacing with tier per launch. No strict upgrade if geometry causes whiffs; compare compact boss vs flank formation, stock role vs Lens. Do not let wider Pulse become Spreader or precision Spreader dominate Warden/Pulse. Use absolute pair profile rather than raw percentages applied twice. At maximum allowed geometry Lens may be incompatible or moderate within approved bounds, not bypass.

### 2.4 Vector Lens (vector_lens)

Distinct from Focus: shift existing shot heading a small predictable amount from actual horizontal movement, letting player lead a flank during reposition or cover the side leaving. Show own next-shot direction cue (not enemy warning), no target magnetism/auto aim or steering curve. Actual lateral velocity sign from approved straight movement; ignore micro-motion below 10% stock speed, stationary shot normal. R1 ±2° lead snap at launch, R2 ±3°. R3 branch lead vs trail; explicit small angular cap.
| Rank | A: moving shot leads | B: covers trailing side |
| --- | --- | --- |
| 1 | +2° direction of movement | same |
| 2 | +3° | same |
| 3 | +4° | −4° |
| 4 | +5° | −5° |
| 5 | +6° | −6° |

No in-flight retarget, angle change after steering/tier loss, or extra shot. Existing alternating Crossline side remains clear; launch combines bounded bias with scheduled side. Flare children inherit actual launch heading. Initial Threadbeam compatibility excluded until tracking/ramp approved; never alter direction continuously as stealth auto aim. Stronger steering doesn't increase angle beyond profile; Engine occupies same utility slot. If biased projectile aim feels unpredictable, reject/review rather than force mechanics into all gear. Test lateral crossing and stationary center, rank transition, physical keyboard/mouse, no auto target, same damage.

### 2.5 Shield Carrier Core (warden_shield_core)

Optional finite shield stewardship without starting shield or recharge. All modules base shield cap3 proposal; no cap change elsewhere. R1 actual standard cap3, shield item radius14 plus hull, shields still passive. R2 shield pickup radius+2. A optional one additional **storage slot** cap4 from rank3 (not new shield), trade-off retrieval radius smaller than B; requires explicit user approval because high-tier health already large. B cap3 easier finite pickup handling. No extra opportunities, shield odds, refund spent, decay or timed drain, no enlarged collision hull.
| Rank | A: reserve space (experimental) | B: pickup handling |
| --- | --- | --- |
| 1 | cap3; normal radius | cap3; normal radius |
| 2 | cap3; shield radius+2 | same |
| 3 | cap4; radius standard (new slot empty) | cap3; radius+4 |
| 4 | cap4; radius+1 | cap3; radius+6 |
| 5 | cap4; radius+2 | cap3; radius+8 |

If cap4 too strong or no physical opportunity to use it, abandon A and choose finite pickup travel variant, not additional charge. Same fixed normal shield tokens, no recharge, collecting at cap follows approved expiry, stack reset at launch and Retry. Legacy Warden active hold/recharge unchanged under announced compatible challenge. Check T1 with shields and T10/high stack, actual hit buffer and Interceptor pairing. Distinguish item radius from hull-only shield absorption. Extra slot max one if approved; no +rank grants charge, higher storage may be irrelevant if pilot has two shield tokens; don't increase shield supply to justify it.

### 2.6 Induction Coil (induction_coil)

Tune compatible offensive secondary **travel timing**, not raw power or stored capacity. Existing Missile Burst/Rack/Rail/Signal Dart projectile speed680, distinct charge counts, all retain actual damage/eligibility and unique peer effects. Eligible ordinary moving-shot forms only, initial exclude Interceptor instantaneous and stationary Anchor/Relay/Sweep when not mechanically compatible. R1 travel 103% approved stock/path profile within absolute cap and same allowed distance, R2 105%. A quicker commitment, shorter effective maximum travel; B slower, more distance (useful long-lane shot, trade close opening). Existing profile may field-limit range; no out-of-world, extended trajectory outside arena, new pierce/mark/damage or new missile.
| Rank | A: quick strike | B: range planning |
| --- | --- | --- |
| 1 | speed103%, range100% | same |
| 2 | speed105%, range100% | same |
| 3 | speed110%, range95% | speed97%, range105% |
| 4 | speed115%, range90% | speed94%, range110% |
| 5 | speed120%, range85% | speed90%, range115% |

Absolute per-pair caps chosen against immutable secondary path data; no multiplicative 840×1.2 beyond reviewed actual bound, no extending Rack lock or Signal duration, Rail hits same max two ordinary contacts or first boss. For stock streams with no explicit lifetime, first define actual field-bounded travel eligibility so range meaningful; B rejected if slower projectile can't use additional range, reauthor useful scheduled arrival instead. At most one charge spends on real press, no cooldown/charge regen or extra shot. Moving target, early sector, narrow opening and actual role difference, no stronger boss mandatory secondary. Legacy doubled reflection only compatible challenge, never turns passive shield into attack.

### 2.7 Flux Regulator (flux_regulator)

Manage weapon upgrade object's fall timing, not its probability, expected E, amount, pity or spawn count. Existing FallingPickup moves straight down 200 px/s. R1 weapon pickup fall190, radius stock; R2 180. A slower descent to give wider reach/choice (later recovery and possible expiry at gate), B quicker recovery at imminent risk but shorter collection window. No magnet, auto pickup, pause, duplication, altered safe placement or lifespan extension beyond approved packet clear.
| Rank | A: deliberate retrieval | B: fast delivery |
| --- | --- | --- |
| 1 | 190 px/s | same |
| 2 | 180 | same |
| 3 | 170 | 215 |
| 4 | 155 | 230 |
| 5 | 140 | 245 |

Weapon drop remains one physical +1 item, no instant health; chance identical at equal T/E and seed regardless of utility; one active pending enforced. Pickup speed snapshotted at spawn, rank changes do not teleport current item. Show actual item countdown/falling motion. If slower pickup can expire before reachable clear, verify every nominated placement under both; no mandatory award lost just because module selected, no gate wait, no gear/loot re-roll. A helps wider timing, delays needed recovery. B helps critical T1 near lane, sacrifices collection margin. Miss resets pity as normal. If no trade-off comparable to Standard Rig radius, refine actual route example/reject dominance. Legacy timed reflect refund still only named legacy challenge.

### 2.8 Supply Cell (quick_charge_cell)

Pick up existing finite missile refills deliberately, not recharge automatically or increase capacity. R1 missile pickup fall190, radius stock; R2 180. A wider collection window with slower descent; B quicker near-lane reload plus small collection reach, shorter time and no weapon/shield bonus. Each actual missile pickup grants existing capped +1 charge, no free charge from missed attack, repeated kill, idle or movement.
| Rank | A: wider collection timing | B: quick grab |
| --- | --- | --- |
| 1 | 190 px/s, normal radius | same |
| 2 | 180 | same |
| 3 | 165, normal radius | 215, radius+2 px |
| 4 | 150, normal radius | 230, radius+3 |
| 5 | 135, normal radius | 245, radius+4 |

No weapon recovery timing (Flux role), cooldown refresh (shots finite) or shield pickup effect. Same cap1 or2 per actual module, spent charge only real fresh launch, no persistent stockpile. At cap choose existing approved pickup policy, no new normalized score. Test low charge immediately before actual boss refill/crossing, missing/collecting and late gate, Sweep/Interceptor/Rack cap1 and Burst/Signal/Anchor/Relay cap2, real usefulness vs Standard Rig. If variant only weakens stock or universally dominates simpler handling, reauthor.

## 3. Combined equipment and migration

Every core normal route remains viable with stock utility, approved primary/secondary and no shields. A utility optional handling, not eight mandatory counters. Warden cap4 especially sensitive because weapon tier also hit buffer: compare full stack + T10 and Interceptor, high-tier boss tank vs dodge, actual scarcity. No passively protecting users from being at T1, no drop probability modifier (including Flux); duration/reach only if physical pickup still visible. No alternate active shield battery in normal. 

For approved module compare R1–5 both branches, role-specific route and actual terminal low rank/no shield, high rank, missed pickup, short/long opening, moving vs stationary and keyboard/mouse. Use common manifest/loot sample internal, public Retry fresh. Pair primary/secondary path with utility through declarative single absolute parameter composition, no multiplicative buffs/caps/payload/duplicate. Explicit compatible pairs; invalid selection shows reason and offers player-picked approved alternate or explicit loaner, never delete owned module or secretly change gear. If new display names chosen, tell player previous name in Hangar, stable ownership/preset ID. Retain all actual acquisition conditions; challenge-only original IDs keep real use until new path reviewed.

Legacy challenge: Return Fire, Return Path and Prism Veil require actual reflected projectile. Keep explicit compatible temporary Legacy rule and Shift/middle active input with actual relevant module, preserve banked goal/cosmetic. Proposed named compatibility replay through existing briefing/trial, Classic preferred, no normal reflect. Alternatively review versioned equivalent challenge later (e.g. actual target-opening condition with new Focus/Vector role); don't claim passive absorb proves reflect or automatically grant former objective. Thread/Saffron old no-life condition version new no unshielded damage as in Core. Old saved utility selected when entering normal requires explicit explanation and user choice, no silent replacement. Presets can bind both mode-compatible named configuration values, not rank.

UI Hangar lists new name/role, legacy label when relevant, Stock/branch preview, one-line benefit/trade-off plus actual numerical geometry/speed/cap, acquisition event, compatibility. Briefing shows valid active utility and automatic nature, no key. HUD compact only when it affects actual action/item (e.g. shield cargo 1/4 if chosen, pickup cue ring or direction guide, "Steering +30%"), no extra panels obstruct hazards, no specialized readability behind gear. Incoming enemy warnings remain same irrespective of utility/jammer.

## 4. Conditional PR cards and checks

U01 design/evidence lock (reuse CR06a): approve specific normal jobs, values/cap, path eligibility and Legacy reflect; audit stable IDs/all existing gear unlock descriptions and reflect cosmetics; inventory actual primary/secondary firing/steering/WeaponRange pickups. Reject inconsequential or strictly worse profile, preserve records.

U02 shared utility profile/branch ledger internal (reuse X05d): one versioned utility profile, own 1–5 ledger two guaranteed/optional mastery events, immutable path/rank snapshots, zero primary heal and no autocharge, use actual collection and selected weapon controls; fixed mode legacy exact, no saved rank. Implement Starter Standard Rig first and Engine Accelerator comparison if independently approved; tests actual radius/velocity/steering endpoints, no extra drop rolls or capacity, held input/pause/Retry, branch state and old profile/path compatibility.
   
U03–U08 individual reviewed module PRs: Focus Lens and Vector Lens (geometry/bias, actual eligible shots, immutable launch, target eligibility, no stealth auto aim); Warden Shield Carrier (cap candidate and finite pickup no automatic charge, hit ordering, no enlarged collision); Induction Coil (actual travel/field and charge/target eligibility, bounded absolute compatibility); Flux (real weapon pickup spawn/fall/expiry and identical chance/pity/token, no free heal); Supply (actual missile collection and unchanged caps, no passive recharge). Six focused PRs after shared engine, optional branch can be rejected without other modules; Engine-specific profile may be one separate small PR if not combined with U02. Compare each actual named strategy, low and high ranks and current/legacy objective, all utility combinations with selected starter and role pair, no excessive damage/write/score. Core primary and secondary profiles must be approved before dependent utilities, no duplicate P01b/X05 per-weapon work.
   
U09 approval-based compatibility & exposure (within CR06b/c and CR07, not second migration): complete normal utility availability list, real new descriptions, new names/IDs mapping, actual route rewards and mode-specific explicit selection, legacy reflect/goal/cosmetic, old presets and backup/failed-save/cold reopen. If not all eight approved usable, show challenge-only availability and coherent reduced normal roster rather than hide dead effect. Full actual original/remix/Belt/Trial steps, starter viable, named gear acquisitions, one-life tier1, max rank/stack, no automatic shield action, 175% mute/low/high contrast and actual physical Classic. Exact-head Windows gate, human ability to distinguish choices and willingness to vary gear, no claim of subjective fun from scripts. No release without asset-rights/performance/playtest evidence.
