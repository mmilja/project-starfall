# Cycle two: identical geometry, less repeated work

Source verification remains independent and live. The optimization changes no contact geometry, authored routes, warning times, channel limit, witness ordering, overlap threshold, pricing or game behavior. It never caches a legal/illegal verdict.

The per-packet ingress proof now samples each actor's exact original time-relative positions and visibility once for the counted and revealed windows. Ordered source pairs use the same integer tick bounds, exact radius comparison and 15-consecutive-tick rejection. Ambush reveal and raw counted arrivals remain distinct. Unbounded, malformed or nonfinite inputs use the unchanged original implementation instead of allocating a cache. The old sampler remains callable for targeted comparison.

Static conservative witness validation retains all existing identity, cue, channel, field, speed, reaction and quantization checks, with each tick's ordered envelope list allocated once. The existing witness search uses its identical sorted grid, ordered neighbors, distance comparisons, and parent selection while precomputing invariant neighbor bounds. A generated witness still passes independent validation.

Matching Godot 4.7.2 cyclic candidate pack passed 22 directly matched old/new ingress assertions (14/15 ticks, exact radius, visible/invisible, reveal, no counted actors, mutated live geometry, bounded fallback) and the existing L27 moving-witness mutation audit. Six-route exact original/candidate source and receipt manifest parity and existing verification-integrity checks are mandatory, as are the final integrated full Windows checks. Actual Windows performance is measured after the cycle-two integration; no FPS claim.
