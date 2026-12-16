# Optional weapon evolution and the future item economy

**Parked design only.** Owner decision, December 15: the player should eventually be able to choose between continuing linear upgrades and evolution, but evolution is not in the current implementation queue. RC2 implements the separate linear Normal 1–20 and Expert 1–30 ladders. This proposal is neither an implementation plan nor an authorization to change production behavior. The owner also explicitly identified a necessary redesign of drops, upgrades and sidegrades if evolution is pursued.

## 1. Player fantasy and meaningful sacrifice

An unusually successful pilot can keep the powerful, relatively forgiving weapon they have earned, or voluntarily exchange that current strength and rank-health protection for a form with a higher potential ceiling. The new form starts at local tier 1. Its starter firing pattern is more powerful than the original weapon's starter, but must be weaker than the weapon being surrendered. With no passive shield, a hit at local tier 1 is fatal. Climbing back up is the challenge and the reward. Evolution never happens automatically.

The owner's illustrative example was base weapon tier 1 = 1 damage, tier 10 = 35; evolved weapon tier 1 = 3, tier 10 = 100. These numbers communicate the idea, not a balance curve. Use actual damage over an encounter (including cadence, travel/split timing and access to targets), not displayed projectile damage alone. Relative design comparison:

| State | Immediate power | Protection | Future potential |
|---|---|---|---|
| Original form at tier 1 | Starter | Fatal on next unshielded hit | Ordinary progression |
| Original form at tier 10 | Strong and familiar | Nine unshielded tier losses before fatal | Keep unlocking ordinary tiers |
| Continue at tier 11 | A little stronger than tier 10 | Ten rank losses before fatal | Reach ordinary tier 20/30 |
| Evolve to form II, tier 1 | Stronger than original tier 1, substantially weaker than surrendered tier 10 | Fatal on next unshielded hit | Rebuild a distinct, higher-potential form |
| Form II at tier 10 | Above ordinary high-tier potential in its own role | Nine rank losses before fatal | Retain form or consider form III in Expert |

A high-rank linear weapon remains a real alternative, never a fake choice. A cautious pilot earns meaningful power and still completes every sector. A master who deliberately takes the reset gets a distinct encounter experience and eventual power, not a mandatory unlock.

## 2. Scope and evolving forms

Proposed rather than locked policy: a Normal/Bullet Hell run may evolve once (form I → II); an Expert/Expert Bullet Hell run may evolve twice (I → II → III). The existing linear 20/30 option persists. A catalyst is available at actual tier 10 or later; a pilot can continue the linear ladder, decline evolution, or elect to evolve at the next eligible opportunity. Once evolved, local rank 1–10 unlocks the form-specific behavior. Form II/III are not additional health bars; no loss can reduce rank below one or demote into a previous form as a free escape.

- Form I keeps the actual 20/30 linear ladder. Form II has a separate local rank 1–10 ladder; Expert may elect form III at form-II tier 10. Candidate: make the form-II endpoint genuinely worth more than a comparable ordinary high rank in the weapon's particular role (e.g. roughly 10–25% more useful output in a best-fit encounter, not global mandatory DPS). Form I still has a stronger immediate buffer and sometimes a better matchup. Form III is another distinct power/commitment choice rather than a damage multiplier.
- Evolution in the current campaign is temporary. Proposed: retain earned form across genuine sector continuation in that same run; it disappears on a fresh campaign or standalone start. Do not copy earned forms permanently into the profile, nor convert a replay to an unlocking campaign. Since existing sectors reset temporary weapon tier to a sector-specific entry, evolved form starts must be separately designed and calibrated. Never convert “Normal sector starts tier 9” into free form-II tier 9 after a tier-1 reset; that would bypass the sacrifice. Candidate: carry the form and capped local rank achieved at the previous sector boundary; assign a lower form-specific sector starting rank that cannot exceed earned progression. A fresh standalone starts the ordinary authored tier, even if a form was seen previously.
- Weapon sidegrade selection is a separate choice. Evolutions modify the selected weapon's own identity, never let one primary transform into another or grant ownership of a sidegrade. Secondary/utility ranking and finite charges are independent; proposed to preserve them inside the sector instead of silently resetting all equipment. Preserve passive shields initially as separately earned physical charges, though the evolution resets the entire rank-health buffer. Decide later whether a catalyst should cost a shield, only if playtest proves it is too safe. Do not consume unintended extra lives.
- No evolution unlock eligibility, clear-time score bonus, farming incentive, leaderboard parity or permanent progression requirement before real testing. Existing records stay separate by mode/origin. Store the form and actual local rank in a new explicitly versioned run snapshot only if a future implementation is approved; existing saves must continue to migrate without fabricating form progress.

## 3. Changes required to the item economy

The current economy has physical rank pickups, passive shield and finite secondary-ammo pickups, permanent equipment capsules from named enemies and actual boss salvage. Evolution must not dilute ordinary recovery or steal equipment ownership opportunities. Establish four distinct pickup meanings and show them visually:

| Item category | What it does | Eligibility/provenance | Persistence |
|---|---|---|---|
| Rank upgrade | Increment current local rank by one, improves actual firing and rank-health buffer | Existing source-specific adaptive kill tokens; recovery odds use expected rank and current local state; physical collection only | Temporary, never an equipment grant |
| Evolution catalyst | Offers a deliberate form choice at an eligible rank; never directly raises tier or deals damage | Separate finite named, already-priced milestone/marked actor opportunity, one candidate per authorized form transition, actual kill and physical collection. May be deterministic after satisfying skill/rank conditions, rather than a second arbitrary rare lottery. | Consumed by accepted choice, expires if declined/missed/defeated; no storage outside current attempt/campaign unless explicitly designed |
| Equipment capsule / boss salvage | Permanent selectable primary, secondary or utility sidegrade, not raw strength | Real marked actor kill + physical collection, or actual intact selected boss part; already-owned suppression; bank only on real victory | Permanent ownership; never auto-equipped |
| Shield / ammo / score | Passive one-hit charges (max 3), finite secondary-ammo, score-only pickup | Existing physical authored opportunities, no active battery, no hidden extra life | Temporary; no catalyst or rank conversion |

Do not add catalyst to a random weighted pool that replaces rank or shield recovery. A pilot who chooses evolution is vulnerable and needs meaningful recovery opportunities. Catalyst availability should be an earned, finite choice, separately priced/identified and notified at a safe checkpoint, rather than an RNG tax on basic weapon upgrades. Keep item origins exact enemy position and all categories collectable in Classic geometry. Use independent seeded namespaces for catalyst opportunity and normal rank rolls (same root reproducible internally; user-facing Retry rerolls). No reward duplication, no free catalyst after a death, no free upgrade when the rank is already capped, no automatic inventory, no extra score for the chance to evolve.

### Adaptive rank drop redesign

Current rank-based odds compare expected sector rank against the effective current tier. After a form reset, comparing local rank 1 directly to a late-sector expected 10/15 would trigger a huge catch-up/pity stream and remove the risk of evolution. Comparing only the form's high potential level would do the opposite and strand a fragile pilot at tier 1. Future design must explicitly separate **survival rank** (local tier) from **power-equivalent rank** (actual expected weapon output). Calibrate per form/weapon/sector, not by arbitrary damage on the profile screen.

Suggested candidate: blend survival deficit and actual power deficit, e.g. 60% local-rank deficit and 40% power-equivalent deficit at an evolved rank; keep the existing adaptive formula unmodified in form I. Clamp below-target catch-up/pity to an authored recovery trajectory with enough physically collectable opportunities, not a special free recovery grant. Restrict any forced pity to genuine deficit and finite missed eligible opportunities; no forcing upgrades merely for being evolved or for above-target skill. Use separate RNG key namespaces and deterministic integer thresholds. Control for pickups that are pending, missed or taken after a hit. Calibrate no-evolution routes first; an evolution path must never be necessary to clear or obtain a permanent sidegrade.

### Evolution opportunity timing and UI

Do not pop a modal over a dense live attack. A marked eligible catalyst may fall from its real source. Collecting it marks evolution available; visibly offer the choice at a safe wave boundary with frozen controls and no time counted as active combat. Options: continue current linear weapon (retain rank and all resources), or evolve (show current → local rank 1, immediate effective firepower change, higher potential and next-hit warning if no shield). Default focus on “continue”, deliberate confirmation on “evolve”; never choose automatically, never require this menu every ordinary rank pickup. Candidate expiry: use the collected catalyst by the next meaningful safe gate, then expire; no storing for a risk-free reset immediately before continuing to a stronger sector entry. Reserve enough remaining authored paid encounters/physical rank opportunities to make the trade viable. No catalyst after a boss is effectively won.

UI must show weapon form visually and textually in every view: e.g. Pulse Mk II · Tier 1/10 · Critical, with separate form badge (not a misleading global Tier 11 health readout). Real firing preview in Hangar/Extras, no free permanent ownership. Make item silhouette, sound, text and high-contrast/reduced effects readable; controls and hull hitbox remain stable. Provide explicit comparison of current output versus evolved initial output and future potential, not a single misleading “+% upgrade.”

## 4. Sidegrade and equipment changes

Every primary should have a distinctive evolved role rather than simply double damage. Candidate identity preservation:
- Pulse: ordered precision and narrow sustained tail; evolved weakness is coverage, not raw output.
- Spreader: stronger overlapping fan and alternating fork depths; still less concentrated, less efficient on isolated armored targets.
- Warden: committed heavy narrow bursts with clearly telegraphed timing, not a freely firing machine gun.
- Flare: one parent with a single powerful fork, chosen for geometry; no recursive splitting or hidden AoE.
- Crossline: next alternating lane is readable and intentional; form changes actual rhythm/angles, not random tracking.
- Threadbeam: sustained precise target lock, greater potential only on actual continuous contact; no invisible aim assist or free hold across targets.

Reevaluate existing primary and secondary sidegrade usefulness, not just quantity. At all three comparison states (ordinary expected tier, newly evolved tier 1, evolved mature form), measure distinct viable routes and tradeoffs. Existing owned equipment stays permanent, form choice does not consume modules. Secondary or utility paths should counter different encounter demands, not create automatic tier recovery loops. The existing Shield Carrier Core cannot add an extra life, Vector Lens cannot aim for the player, and Interceptor remains finite paid bolt removal. If future form-specific utility synergy is desirable, design it explicitly and cap it; avoid a single optimal “evolution safety” build.

## 5. Questions for a future decision, not active implementation

- Whether form progression persists through same-run sector retries and how carryover local rank is bounded. Maintain genuine campaign unlock continuity but do not grant an advantage that removes the deliberate reset.
- Exact catalyst source windows: test fixed milestone eligibility versus skill-earned one-time actor opportunity. Do not decide a random percentage before representative runs.
- Whether form II/III endpoint should beat the linear endpoint by output, geometry, utility synergy or a combination. Ensure choosing safety remains valid on every sector and the evolved choice is attractive but not mandatory.
- Whether passive shield stacks are preserved on evolution (recommended initial candidate) or one shield is a deliberate extra cost. Distinguish lost rank health from separately collected shield charges.
- Whether a local high rank resets to 1 after the second evolution, or form III requires higher mastery beyond local tier 10. Compare actual campaign economy and runway before setting the rule.

## 6. Evaluation before committing to implementation

Compare matched seeded actual scenarios at the milestone: continue versus evolve, with equal player skill/input and enemy source. Measure pre/post damage delivery and threat exposure, time to recover to local ranks 3, 5 and 10, physical offers/collections, damage/fatal rates, retained shields, actual choice and completion of each route. Include clean expert play, ordinary errors, multiple consecutive hits and early/late catalyst misses. Ensure both branches complete the campaign without mandatory grinding, and the linear path cannot be invalidated by balance targeted at evolved weapons. Test choice transaction, no simultaneous reward duplication, Retry reroll and frozen Retry Save replay, death/pending capsule behavior, current form rank loss, independent secondary/utility paths, real mode entitlement, separate records and visual/input clarity. Human fun and perceived fairness are playtest requirements, not inferred from automated clears.

This proposal is explicitly outside RC2 implementation. No production cap, drop, equipment, save or UI behavior changes until the owner later approves a reconciled design and implementation plan after the linear ladders are playable.
