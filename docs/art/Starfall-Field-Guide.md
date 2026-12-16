# Starfall field guide

**Historical Legacy/prototype guide.** The controls, tier caps, Wide option, active shield and route names illustrated below predate current Core. Do not treat them as current player instructions. The latest visual source of truth is the [unified art direction bible](Starfall-Art-Direction-Bible.md); current gameplay/progression and presentation revisions are defined in the [RC3–RC5 follow-up](../design/Starfall-RC3-RC5-Playtest-Followup-Design.md). Update these explainer illustrations with the corresponding current presentation/asset work rather than silently mixing generations.

A visual quick-start for the current prototype. These diagrams explain game rules; they aren't screenshots or a public release announcement. See the [Windows candidate index](../Windows-Candidates.md) for what was verified on each downloadable build.

## 1. Pick a sortie

![Six original sectors in order, with Remix branches, optional Derelict Belt and Loadout Trials](field-guide/01-campaign-route.svg)

Start at **Combat Run**, select a sector, then launch from its briefing. Clear the originals in order: **Orbital Defense → Dead Colony → Crimson Nebula → The Hive → Event Horizon → Final Armada**. A banked original victory opens that sector's Remix; optional Remix mastery isn't required to advance. A banked Dead Colony victory also opens **Derelict Belt**.

**Hold the Line**, **Thread the Gap** and **Return Fire** are short Loadout Trials. Use owned gear or try the trial's loaner; loaner access doesn't change the saved active build. Trial results are separate from campaign progress.

## 2. Know what carries over

![Fit permanent equipment, start the run at primary Tier 1, then bank eligible rewards on victory](field-guide/02-weapon-progression.svg)

Your **Hangar loadout** carries across sorties. Your **primary tier** is earned in the sortie and begins at Tier 1 on normal launches. An eligible reward isn't durable until the victory saves. If the save fails, use **Retry Save** rather than leaving before recovery. Standard campaign primary power has three tiers; the deeper Pulse Cannon and Plasma Spreader profiles are internal pilots.

Try the weapon that suits the decision, not just the damage number. **Pulse Cannon** favors a clean center opening, **Plasma Spreader** reaches across a formation, and **Threadbeam** rewards keeping an eligible priority target lined up. A marked salvage source can make target order matter. For example, breaking the **Veil Frigate** emitter makes a core opening easier to use; leaving it intact preserves the **Flare Cannon** recovery opportunity. Either way, victory still advances the campaign.

**Default controls:** mouse or A/D or ←/→ to steer; left click or Space for primary; middle click or X for secondary; right click or Shift for the active shield. Tap the shield to reflect eligible shots; hold to absorb. Esc pauses. **Options** shows the binds you actually use and offers primary **Hold** or **Toggle**, reduced effects, and display options. **Wide** is available where the route supports it. The proposed right-click secondary binding is not the shipped default.

## 3. Read the ship, not only the overlay

![Normal and jammed Rook have identical danger geometry and a physical tell; a jammer hides only the optional prediction](field-guide/03-jammed-threats.svg)

A normal Rook provides an extra prediction before an attack. A jammed Rook's antenna and broken-signal presentation explain why that extra help is absent. Its physical attack tell remains, as do the markers you need to read dangerous edges and safe gaps. Jamming doesn't alter the timing or geometry of the shot, and an untagged enemy keeps its normal cues. If an encounter's danger has already committed, stopping its source doesn't necessarily erase it.

## 4. Compare the shield rules

![The three shield rules and current versus proposed mouse controls](field-guide/04-shield-controls.svg)

The proposed two-button primary/secondary defaults require a separate rule and compatibility decision. All three safe routes worked in the internal shield test; it did not choose the most enjoyable rule. Preserve saved binds and reflection-dependent goals while reviewing the campaign policy. See [next design review](../design/Starfall-Next-Review-Design.md).

## 5. Understand the finale finding

![GF06 fixed-tier Command Bastion times for Pulse and Spreader](field-guide/05-finale-evidence.svg)

The internal progression pilot reached Tier 10 on the all-collect clean path, Tier 9 with one miss and Tier 7 with the same miss plus two accepted contacts. All twenty natural entries defeated the actual boss in the scripted comparison. The fixed comparison exposed a substantial weapon disparity: the concentrated Pulse path uses one opening while Spreader takes about four. This makes local boss balance the next useful design decision, not a basis for a public tier rollout. See [GF06 evidence](../prototype/GF06/Finale-progression.md).

## What is internal

- **Shield comparison:** same authored Bullet Hell pattern and fixed power under **Current**, **One Hit** and **None**. The One Hit rule spends its charge on an absorb or a reflect; it's not a campaign shield change. The comparison isn't a public mode or a decision to remove the standard shield.
- **Weapon progression:** the protected floor and deeper tier experiments are separate from regular sorties. The floor is meant to preserve earned recovery after a hit; mastery can retain temporary power above it. The Final Armada internal pilot separates the tiers players can earn from how the boss plays at an injected tier. Scripted runs establish mechanics and reproducibility, not what players find fun.
- **Not part of this guide:** randomized waves and expert tiers beyond ten haven't been adopted into the standard campaign.

[Phases M–O design](../design/Project_Starfall_Phases_M_to_O_Design.md) · [Gameplay follow-up design](../prototype/Starfall-Gameplay-Follow-Up-Design.md) · [Art studies and atlases](../art/)
