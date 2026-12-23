# V23 — Cross-sector production roster and recognition audit

This is a census of actual authenticated production-source actors in all six sectors and all four modes. Each route is mounted through the same current no-save Lab authority, exact seeded manifest, expected entry rank and careful diagnostic pilot. The observer only reads actual live actors and settled receipts; distinguishes model from low-level Behavior enum; validates actual model key, compatible behavior, connected source identity (including true paid return/convoy), and selected Ceramic Patrol texture. It counts only sources observed entering the field, not file or fixture names.

**All 24 real nonboss models have authored and actually visible production appearances.** All 24 sector/mode flights clear, the exact source and return reserve settle, no career state or equipment is written, zero failures. Their actual anchors below supersede the earlier provisional first-sector columns. The roster therefore has 24 genuine models, not 24 behavior enums (several share the TARGET implementation and the Brood Carrier uses the Courier base). Finite behavior evidence is also drawn from the model-specific source and before/after interruption fixtures delivered in V04–V15 and earlier S-series gates; a visible source is not proof every player sees its attack. For example, the careful pilot kills many of the specialized models before their first commitment. This is a genuine remaining human difficulty/encounter-pacing question for V24/V25, rather than a reason to count imaginary extra types.

| Model | Planned | Visible | Actual size px | Actual sector(s) | Distinct behavior/counter evidence |
|---|---:|---:|---|---|---|
| barge | 4 | 4 | 48 | Colony | S05 finite pod release, V06/V11 |
| bastion | 53 | 53 | 51–90 | Orbital, Colony, Crimson, Hive, Horizon, Armada | S03 heavy lane; V20/V22 recurring armor open/commit |
| broadside | 8 | 8 | 57.6–82.8 | Armada | S03 side volley; V09b/V15 |
| brood_carrier | 12 | 12 | 44.8–64.4 | Hive | V08 and V13 paid finite convoy release |
| bulwark | 8 | 8 | 44 | Armada | V05 and V15 directional protection/window |
| coordinator | 114 | 98 | 40.8–58.65 | Orbital, Colony, Crimson, Hive, Armada | S05, S07 finite orders/cancel, V13/V15 |
| courier | 34 | 28 | 51 | Armada | S05 paid reinforcement release, V15 |
| dreadnought | 12 | 12 | 57.6–82.8 | Armada | V09/V15 fitted center/fan/center |
| escort | 225 | 224 | 40.8–51 | Orbital, Colony, Crimson, Hive, Horizon, Armada | S05 formation withdraw; actual paired return tests V10–V15 |
| ghostwing | 12 | 12 | 28.8–41.4 | Crimson | V07 and V12 anchored lateral shot |
| grappler | 8 | 8 | 33.6–48.3 | Horizon | S05 tether interruption/tail, V09b/V14 |
| guard | 34 | 34 | 40.8–58.65 | Armada | S05 actual guard opening/V15 |
| lens | 128 | 126 | 48–69 | Horizon, Armada | S05 physical lens curve, R22/V14 sector source |
| mender | 4 | 4 | 40 | Colony | S05 bounded repair, V06/V11 |
| mine | 4 | 4 | 33.6–48.3 | Colony | S05 physical finite mine, V06/V11 arming defuse |
| needle | 146 | 144 | 43.2–54 | Orbital, Colony, Crimson, Hive, Horizon, Armada | S03 fixed dive motion/contact; S04 evasion |
| picket | 8 | 8 | 28.8–36 | Orbital | V04 and V10 actual warning/one muzzle |
| pylon | 8 | 8 | 38.4–55.2 | Horizon | S05 drift, V09b/V14 physical finite pulse |
| rail | 4 | 4 | 48–55.2 | Colony | V06/V11 physical lane projection, interrupt/commit |
| relay | 74 | 71 | 51–61 | Orbital, Colony, Crimson, Hive, Armada | S05 linked protection and one recovery capsule |
| rook | 1144 | 1015 | 28–77.05 | Orbital, Colony, Crimson, Hive, Horizon, Armada | S03 actual paired volley; V21/V22 finite cadence |
| scout | 8 | 8 | 32 | Horizon | S03 patrol; V14 actual Horizon service-contact |
| wellwright | 8 | 8 | 68–78.2 | Horizon | V09/V14 two physical opposed lens ports |
| wraith | 206 | 206 | 51–54 | Orbital, Colony, Crimson, Hive, Horizon, Armada | S03 actual sweep contact; S04 bounded lateral |

## Color-independent recognition

The [prior full 24-hull art sheet](../art/RC7-24-Hull-Recognition.png) is inspected together with the actual production draw sizes above. All 276 unique pairs are tested at common 40 px and at each model's observed minimum source draw size on a shared 96 px canvas, using alpha-mask overlap and premultiplied grayscale comparison. The largest common-size silhouette intersection-over-union is 0.770 (Dreadnought/Bulwark); the largest actual-minimum-size overlap is 0.751 (Bastion/Dreadnought), with zero duplicate-outline guards across 276 comparisons. 0.88 is only a conservative heuristic for near duplicates, not a human recognition threshold. No recolor-based category is counted.

The closest silhouette cluster still warrants a focused human recognition check: Dreadnought's triple forward emitter and broad rear, Bastion's compact rectangular self-armor plate, and Bulwark's unmistakably asymmetric outer shielding collar are different physical/functional cues. At smallest sampled sizes Bulwark is 44 px, Dreadnought 57.6 px, Bastion 51 or 90 px. Brood Carrier/Courier have 0.721 actual-size overlap, but the Carrier has twin wide cargo bays while Courier has a narrow angular envelope. Coordinator/Lens has a visible antenna spine versus a circular mounted field aperture. The latter pair and heavy artillery group are flagged for unlabeled real motion checks. We cannot honestly guarantee that players never misidentify a pair before human review. No new art or gameplay was changed in this card because the existing approved silhouettes already have distinct visible hardware.

## CI and release

Register the six actual production source shards in separate existing parallel Windows jobs, each asserting its explicit model list and four clears. Their union is 24/24. This avoids lengthening the existing sequential old-campaign jobs. Keep V09 pixel/hash proof and all per-role physical commitment/counter fixtures; add the pairwise quick art proof. No new scope, secret data, timeouts, legacy switches or public release. The diagnostic script supports unsharded runs with an explicit 24-model union assertion. Final native qualification remains required.
