# N01b signal jammer cue inventory
Spawn-authored `jammed_intent` affects presentation only, never spawn, path, damage, clocks, visibility, clear or reward. A visible tagged ship gets a steady antenna silhouette and broken-signal icon (including High Contrast, Low, Reduced Flash and muted sound). It is not targetable. Hidden ambushes do not disclose the marker. Nearby normal ships keep their own overlays. No global setting, no public encounter enabled.

| Enemy / signal | Optional HUD prediction suppressed on tagged owner | Physical or essential tell retained |
| --- | --- | --- |
| Rook | Long projected lane | Paired charged barrels aligned with the actual two vertical bolt origins; same 0.6s lead |
| Needle | None until an equivalent trajectory tell is verified | Dive path and wing/heading marks |
| Wraith and ambush | None | Entry-direction arrow, physical reveal and safe exit direction |
| Relay | None | Protection link and protected-body ring explain invulnerable targets |
| Bastion | None | Unblockable boundaries/label, armor and core opening |
| Mender | None | Charge and repair target link; needed to understand what is repaired |
| Mine Layer | None | Placement, fuse arc, actual active-column boundaries |
| Broadside | None | Locked barrel, lane boundary; sole reliable dodge geometry |
| Rail Tender | None | Interruptible charge link, committed hazard and safe gap |
| Drift Pylon | None | Charge/escort link, curve shape and landing marker |
| Screen Guard | None | Physical plate and exposed opening |
| Reinforcement Courier | Projected connection from ship to signal point | Signal beacon, local charge, warned escort entry; interruptible versus committed remains readable |
| Grappler | None | Exposed anchor, sweep envelope, marked gap and actual live tether |
| Salvage Barge | Projected connector to entry | Physical mounted/ejected pod, ordered entry diamond, escort barrel tell |
| Target / Conductor escort | None | Body/required carrier and announced firing order where relevant |

For every cue used by the six original bosses (Iron Warden warning/armor, Foundry Sentinel rail/coil/core, Veil Frigate beacon/covered/open, Brood Regent announced order and core, Gravity Custodian curve/landing/open, Command Bastion ambush/rail/curve/open): preserve the complete existing warning and danger geometry. Terminal encounters are not spawn-authored jammer variants; do not strip a unique boss tell or invent a jammer on a boss. Existing actual original boss and salvage checks remain the regression.

Local Godot 4.7.2 verification: one ordinary and one tagged Rook use the same source, actual geometry, bolt origins, timing and contact; both inputs escape after the same lead on both fields. Mixed normal/tagged pair keeps the untagged overlay. All 15 behavior kinds actually encountered across matched isolated authored waves, 14 distinct cases in each field; every simulated snapshot of position, health, attack time, visibility, controller commitment, bolts, mines, shield/life and clear matched between normal and tagged variants. Optional suppression allowlist checked independently from required-cue preservation. Native exact candidate captures normal and tagged Rook, mixed/high-contrast variant and Courier/Grappler/Barge cue examples. Pause/Retry preserves authored tag and no global state. No human cue comprehension claim; later N02 teaches one familiar Rook alone and N05 repeats on the combined candidate.
