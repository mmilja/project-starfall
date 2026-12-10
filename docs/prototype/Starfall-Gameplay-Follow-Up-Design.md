# Starfall gameplay follow-up: design

**Status:** Approved direction for staged comparisons after the current implementation work. This document does not add tasks to the active build queue, move the Phase O finish line, or authorize a public rollout. See the [PR sequence](Starfall-Gameplay-Follow-Up-PR-Plan.md), [reference analysis and worked examples](Starfall-Star-Defender-Design-Proposal.md), [wave audit](Starfall-Gameplay-Audit.md), and [existing M–O plan](../design/Project_Starfall_Phases_M_to_O_Implementation_Plan.md).

## 1. What a better run should feel like

The player should have a reason to change aim, position or timing from one wave to the next. Good play should move the encounter forward. If a surviving enemy is dangerous, resolving it can be the final decision; if it is harmless, the game should not ask for a lap around the field. Readable danger is the goal, not continuous damage. A deliberate breath between threats is fine. Removing the threat and leaving only a wait is not.

Star Defender 2 is the model for keeping familiar controls while changing what enemies ask of the player. Star Defender 3 informs equipment with different jobs. Strayfire makes crossing or breaking through feel like a deliberate choice; Starfall should preserve a dodge route without a shield. Retro Force shows the value of changing the useful position; use Starfall's fixed camera and existing field options rather than importing a second control scheme.

## 2. First wave changes

### Furnace Approach, Dead Colony

In the current authored wave the Rook arrives at the start; the rail warns at 21.5 s and the Wraith pass starts at 24.0 s. First candidate: warn at **17.5 s** and start the Wraith at **20.0 s**. Keep the 2.5 s spacing, 4.0 s warning lead, 0.8 s active window, existing gap and Rook, and clear reward. Compare a fast starter Rook kill, a Rook still alive through the crossing, and the same route on both inputs. In each, mark when the next decision becomes visible, when the gap remains reachable, and what still blocks the clear. If the fast case still drags, evaluate one further candidate at 13.5 s / 16.0 s only after ruling out a worse overlap. If the four-second shift makes the late case unfair, back it out. No sector-wide compression.

### Split Brood, The Hive

Keep this authored Hive change separate from Derelict Belt's wave-ending review. Share the clear-blocker evidence fields, not encounter code or release gates.

The player can interrupt either formation by destroying its coordinator, or keep it alive, avoid its order, and dismantle the group. On a confirmed coordinator defeat, only that group's eligible, living escorts enter a brief visible withdrawal. Mark them as disengaging and send them toward an exit rather than dropping them in place. Prototype a short, bounded exit and leave them shootable during it; only a real kill awards kill points. Disengaged escorts no longer gate the wave, but their exit path must not carry contact damage into the player or follow into the next wave. Preserve projectiles already emitted, surviving unrelated groups, required enemies, carrier/salvage rules, and the existing clear reward. An escort that is a required carrier, owned by another group, or already departing is not eligible. Trigger once by group and coordinator source, not a generic enemy death. The defuse-first route pays off without making the dodge-first route a mistake. Check each group independently, both coordinator kill orders, and the case where a late surviving hostile shot is still the next thing to dodge.

### Cut the Link, Hive Remix

Use the current Mine Layer carrier, Conductor, escorts and arming mine. Pulse is the comparison baseline. Threadbeam favors lining up on a priority target and may lose its ramp to a mine interception. Spreader favors formation coverage and lateral movement; its wider, slower volley should have a positioning cost when focusing one target. Ordinary projectiles and the beam can both defuse an eligible mine. Compare carrier-first and coordinator-first at equal tier with matched missile and shield states. Starter gear must support both a mine-intercept route and a readable avoidance route. Keep the carrier reward reachable whichever choice the player makes. Don't give a weapon an exclusive key or change enemy tuning until that comparison shows what's missing.

## 3. Equipment choices

Cut the Link is an evidence review, not a required code change. Use the existing Hangar descriptions and comparison pane once Phase L supplies them, and reuse the Phase O trial setup if available. The comparison can run on a verified existing build or fixture without new equipment, UI or production wiring. Only add a focused fixture if the existing setup cannot make the comparison reproducible.

The Hangar keeps existing unlocks, IDs, presets and three slots. Showcase one starter plus three useful alternatives per slot as a comparison size, not a cap or a demand for three branches on every weapon. A useful sidegrade changes the player's preferred position, target, or timing, names what it gives up, and leaves at least one setup where the starter is simpler. Start with the existing Pulse/Threadbeam/Spreader example. For a later wider comparison, use starter missiles against an aimed/tracking option, a lane/control option and an interception option; compare standard shield with mobility, reflection timing and sustained shielding. Use already-shipped modules before considering planned ones that have not landed. No catalogue expansion follows from this design.

## 4. Protected power and weapon tiers

### State and rules

One temporary effective weapon tier chooses the firing profile. The protected floor is the minimum tier a player can fall to in this sortie. It starts at 1, rises only at authored required clears and never decreases during the sortie. A player already at 4 when the floor goes from 1 to 2 still fires at 4; a player at 1 rises to 2. A hit accepted by the current life-loss rule removes at most one tier above the floor. Absorbed, reflected, invulnerable and ignored contacts don't count. Lives, damage and shield behavior remain independent. No lasting power from saves, retrying, repeated credits or spending time in a wave. Retry and new sectors both reset the tier and floor to 1 without disturbing permanent gear.

Award regular credits by unique sortie, wave and credit identity. Settle accepted damage, eligible ordinary credits, and then the absolute floor; a skipped mid-wave beat can bank at actual clear. A clean-only bonus invalidated by that hit is not eligible. A fatal hit grants no tier credit or floor, even if an existing simultaneous boss-core kill still resolves as victory or a salvage offer. At cap, keep the current capped pickup reward policy; test that a designed automatic grant does not mint extra score by accident. Separate missile charge, reserve and refills from rank. Already-fired projectiles, including later splits, retain their launch behavior.

### Pilot, then a deeper ladder only if warranted

**Floor-only pilot:** Orbital Defense with the current three firing tiers. Start at floor 1, award floor 2 after Bastion Lane, and consider floor 3 after Center Flanks only if floor 2 has too little effect. Keep offers identical between controls. Compare clear rates and the actual difference in usable firing patterns, especially after two accepted hits plus a deliberate missed pickup. A third accepted hit is a separate defeat case. An expanded-ladder Orbital variant may compare the earlier 2/3/4 floor schedule, but it does not carry into Final Armada.

**Deeper-ladder pilot:** Use Pulse and Plasma Spreader only, isolated from the campaign. Preserve their live profiles at 1–3 as calibration anchors; the alternative first-three rung examples in the reference doc are not part of this first pass. Add behavior profiles rather than extending a pellet-count formula or indexing the old three-entry Flare table. First author these distinct rungs, then tune magnitudes in matched runs:

| Tier | Pulse Cannon | Plasma Spreader |
| --- | --- | --- |
| 4 | Group the straight shots into a tighter cadence. | Split the outside shots after a short flight; preserve the central fan. |
| 5 | End every third volley with a short center follow-up. | Stagger an extra outer pair every third volley. |
| 6 | Shift the short pause inside each volley to a longer pause between volleys. | Tighten the inner pair while keeping the coverage of the outer arc. |
| 7 | Send the center lead faster than its followers. | Give the outer shots longer lane coverage by slowing their travel. |
| 8 | Every fourth volley gives the center shot one pierce against an eligible small target. | Every fourth volley adds a shallow flank pair. |
| 9 | After releasing fire briefly, open the next burst with two close shots. | After releasing fire briefly, open with a tighter fan that still carries the outer pair. |
| 10 | Every third burst gets a longer-range straight follow-up. | Alternate broad sweep and denser narrow fan. |

Pulse should still reward lining up; Spreader should still reward moving to cover space. No new damage-only rungs. Define bounded cadence, range/lifetime, per-shot payload and screen clutter limits for each prototype. A live shot retains speed, damage, path and split properties after rank changes. Threadbeam, Flare, secondaries and utilities stay on their present rules in this pilot. A later rollout could give each weapon its own behavior profiles under one shared temporary rank, including secondaries without extra ammo; that is a later scope decision.

### Finale credit budget and test

Keep sector resets. Final Armada currently starts at Tier 1 with a missile refill on Relay Wall and no pre-boss weapon reward. The prototype offers two automatic +1 credits (meaningful required beat and real wave clear) and one visible optional +1 on each of Picket Line, Relay Wall and Fleet Gate. The clearance floors are 2, 4 and 6. Don't spawn another enemy, make a threat fire, delay a fast clear, hide a pickup in the only safe gap, or remove the missile refill. An unoffered optional pickup on a valid fast route is a placement failure, not a player miss.

At successive clears the paper traces are **4/7/10** clean, **4/6/9** with the Relay pickup missed, and **4/5/7** with that miss and two accepted hits. All three are above floor without a boost. Two hits plus all three optional misses yields **3/4/6** with the floor vs **3/4/5** without. The last clear is a reliable late recovery chance, not guaranteed Tier 8. Balance target **8**, demonstrate a readable clear at **6–7**, leave **10** as headroom. Compare identical Command Bastion setups at fixed tiers independently from natural entry, then check the battered one-life route from normal entry. Record offers, collections, losses, floor changes, first touch and time at 10, boss entry, remaining lives, and openings used. No prevalence or fun claim from paper traces.

### Feedback and readability

At clear, show one short “Tier 7 · 6 protected” message or “Tier 4 unchanged · 2 protected.” Show which firing feature changed when relevant. On hit, show the actual new tier or “Tier 6 protected” along with distinct damage feedback; don't hide the life loss. No reliance on audio, flash or color alone. Reuse Phase M conventions, check 175% UI and reduced effects at the smallest supported view, and never bury a live safe gap with reward text.

## 5. Shield trial and future boundaries

Phase O owns this comparison. O01 provides the fixed launch/Retry snapshot and rule selector; O02 owns the actual shield behavior variants in the fixture. The gameplay pilots reuse the results rather than implementing a second trial or a second set of shield variants.

The rechargeable campaign shield and its gear stay unchanged. Phase O already calls for the same internal Bullet Hell fixture under **current / one-hit / none**. In the one-hit rule, a valid reflect or absorption both spend the charge; reflect still returns the projectile. No passive recharge during the comparison pattern and no second save from same-step contacts. Reset on Retry. Hold loadout, weapon rank, emitter schedule and geometry constant. The same readable left-to-right gap must have a no-shield route on both inputs. Prefer the one-hit comparison before a shield pickup; only consider a visible fixed pickup if no-shield results warrant it. Random drops and changes to the campaign shield aren't included.

Expert ranks **11–15** are an optional, separately scoped challenge idea, not a campaign expectation or a dependency of the shield trial. If it earns a later review, try five signaled, once-only mastery opportunities on authored beats, without grinding, permanent power or damage gates in the campaign. Authored wave variants are also parked: later compare a small hand-built variation such as escort entry flank, preserve the same variant on Retry, and keep rewards and escape routes fair. Prove the base waves first.
