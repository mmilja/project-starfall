# RC7 bounded exact pair-distance sample reuse

This change builds on the bounded exact pose cache. It reuses only the pure per-tick Euclidean distances of the two visible sampled poses. Invisible pairs use positive infinity, which cannot satisfy the original strict comparison against the sum of collision radii, even if the radius sum overflows to infinity. **The threshold, consecutive-tick count, and all legality, source, and receipt decisions remain recomputed for the current wave and radii on every call.**

The full binary key is generated directly from live ordered route point values, travel durations, start seconds, and actual overlapping tick bounds; mutable sample arrays and resource IDs are not used as keys or as proof authority. Cached arrays are detached when saved or returned to the caller. At most 512 arrays with at most 1,024 ticks each (4 MiB raw distance payload, plus keys/containers) are kept. Pairs with larger inputs still compute the same uncached distances.

## Verification

Godot 4.7.2 stable official locally: 564 exact independent distance checks, including original path sampling, invisible samples, equivalent distinct resources, mutation of miss/hit returns, reversed pair, changed tick range, tiny coordinate/duration/start mutations, oversize bypass and eviction. Radius-boundary fixtures verify that a previously reused distance becomes an overlap when live radius increases: no cached approval. The existing 22 ingress and 500 seeded route-pair cases passed.

All eight Final Armada entry/Retry roots across all four modes matched exact base and strategy manifests, receipt digests, source signatures and total budgets, compared with the pose-cache candidate. Directional headless aggregate source compile 66.63 → 44.37s (previous #502 124.58s). By mode entry/Retry root pairs: Normal 3.64/3.60 → 2.76/2.77s; Expert 6.00/6.54 → 4.44/4.68s; BH 10.55/10.06 → 6.32/6.47s; EBH 13.33/12.92 → 8.80/8.12s. The shared cloud computer sustained concurrent work; directional measurements are not player-hardware or native Windows assertions. Full native and source parity verification remains required before integration.

Real pinned-profile Final Armada Bullet Hell replay passed title, Hangar, launch, pause/resume, Retry, return, and unchanged career state. Entry tier 9 and both admitted root/signature pairs matched. Launch 15.79 → 10.00s and Retry 17.47 → 10.20s from the pose-cache candidate (initial #502 28.78/29.47s). This is local headless entry timing; Windows native independent parity and visual/UI checks remain required.
