# RC7 effects polish cycle 03 — keep real equipment state readable

## Scope and restrictions

Prepared against effects cycle 02 candidate `58a53d3c791165369331ad4f03616aac440b27da` (#561). Original Ceramic Patrol projectile silhouettes, palettes, attack geometry, timing, guidance, collision, damage, charge costs, source authority and progression remain unchanged. No new media or release. No changes to C01/C02 branches.

## Evidence-led audit

Three existing secondary renderers conflated meaningful state with optional decoration: all had a distinct live state marker inside the `if not reduced` branch. Low Effects and Reduced Flash therefore removed information, not merely spectacle.

- **Warden Rack:** keep its existing steady half/full guidance-phase crossbar in Low and Reduced Flash as well as Standard. Half means the real launch guidance delay has not elapsed; full means it has elapsed, not a promise of target lock. The decorative exhaust remains omitted in reduced modes. The renderer reads the same immutable live shot delay and actual heading, now through a shared presentation helper.
- **Sweep Disc:** retain the existing small muted inner arc whose signed offset distinguishes the actual outbound/return leg. It is not a new collision shape or trajectory indicator. Use the existing authored `POINTS_PER_LEG` constant instead of repeating 17 in the draw call; route progression is unchanged.
- **Relay Pod:** keep the existing small steady charge arc in Low and Reduced Flash, using only the actual fuse fraction. It starts empty, progresses as the real fuse moves, and stops progressing while paused. No new flash, ring, sound, charge or timing.
- The other primary, beam and secondary renderers were inspected. No additional safely justified change: friendly beam lock/grace already distinguishes solid and broken lines, and the other optional trails/filaments do not remove an important gameplay state. No speculative balance or decorative expansion.

Prior exact verified Windows native lifecycle artifact `18219911978`, commit `cc24fc2d65ff119a5862bffcd19ccdb427bd4dfc`, reviewed screenshots `native-ui/flight-hud-100.png`, `native-ui/flight-hud-contrast-175.png`, and `normal-final_armada/candidate/captures/early-sector.png`. They confirm small HUD/ship presentation but contain no active paid secondary state, so do **not** prove these marker changes visually. The last capture shows a conspicuous generic purple ambush fog disk; defer that separate audit rather than modify warning or reveal semantics in this cycle. C01/C02 final native pixel evidence was not available at the time of this audit.

## Verification to run on exact integration

Existing registered full Windows tests E02, E03 and E04 retain all original assertions. Added assertions consume the same actual paid runtime object used by renderer mapping, not fabricated art state:

- E03 actual B5 Rack checks the 2.8px waiting bar, real initial 150ms straight phase, and 5.6px full guidance bar when the already-authorized delay expires. Original immutable identity, trajectory, charge and reacquisition restrictions remain tested.
- E02 actual paid disc observes both route legs while executing its original swept contact tests and checks real heading-relative marker position. Original speed, rank, one-charge, collision and bounded-return assertions remain intact.
- E04 actual paid B4 Relay Pod checks empty, half-full at 325ms, and unchanged arc while actually paused. Existing exact 650ms fuse, immutable anchor/snapshot and one-launch/three-projectile assertions remain.

These new assertions and candidate were prepared through the repository connector while the local cloud filesystem was read-only/offline. They have not been executed against this exact head locally. Native C03 secondary-state screenshots are not claimed; do not infer a readability measurement from source inspection. Existing C02 independent graphical proof must not be replaced. Exact focused and full CI qualification, including all retained tests, is required before merge. The owner-requested development track pauses additional stacked patches after this draft pending predecessor integration and verification.
