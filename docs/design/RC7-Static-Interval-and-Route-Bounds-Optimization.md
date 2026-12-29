# RC7 exact static intervals and route-sample bounds

The ongoing responsiveness pass preserves gameplay, pressure budgets, every live source check and all independent source/receipt verification. No admission or legality result is cached. These changes replace redundant geometric arithmetic only.

## Implementation

Static envelopes have half-open intervals `[start, end)`. Duplicate identity still means a nonempty interval intersection. Adjacent start/end boundaries divide time into intervals with exactly the same ordered active sources. Every such interval receives the original independent-channel and closure checks. Author insertion order determines the unsafe-tick diagnostic, just as before. Witness segments keep the original ordered constraints and the exact floating-point interpolation and inclusion checks; stationary coordinates are checked once per constant active interval, while moving positions still use every original tick.

Count-ingress checks keep exact per-call sampled poses. Pairs with fewer than 15 simultaneous ticks or no visible samples cannot trigger the 15-consecutive-visible-ticks failure. Sampled visible bounding boxes reject only pairs separated by more than the summed collision radius **plus one conservative extra pixel**. All near pairs preserve the exact strict distance and overlap test. Unsupported or malformed inputs still use the original fallback. No persistent geometry or verdict cache is introduced.

## Local evidence (headless Godot 4.7.2 stable official)

- 321 deterministic static cases: 142 accepted, exact baseline diagnostic digest `c490ecbbe4455b2df03232f388ec1511e5236fc3e561c045b9ee9a53d598dc61`. Includes invalid/reversed/missing/empty intervals, duplicate IDs and adjacent endpoints, identical first-tick ties, author-order concurrent failure, reaction threshold, floating corridor edge, stationary/moving transitions. Synthetic proof wall time 848.5 → 28.8 ms.
- Existing moving-witness mutation test passed, including impossible corridors, reaction, speed, closure concurrency and mutated returned copies. The original 22 ingress boundary/reveal/mutation cases passed. A further 500 seeded route-pair fixtures (484 accepted) passed comparison with the callable original sampler; baseline/candidate aggregate optimized-path fixture timings 222.4 → 186.8 ms.
- Exact Final Armada source compilation: eight distinct certified roots (Normal, Expert, Bullet Hell, Expert Bullet Hell, entry and Retry), all unchanged base and strategy manifests and receipts, exact source signatures and total budgets. Aggregate 124.58 → 93.32 s. Individual root times in seconds: Normal 6.21/6.55 → 4.75/4.65; Expert 10.51/10.21 → 7.30/8.21; Bullet Hell 19.91/21.46 → 13.88/16.35; Expert Bullet Hell 24.82/24.91 → 19.49/18.69. These local runs were not isolated from concurrent CPU work and are directional, not a native Windows or player-hardware performance claim.

A lazy route control-point broad phase was also tested. Its microbenchmark was faster but its actual full Armada compilation was slower than the simpler bounds implementation in this environment; it was not adopted. Further measurements should use the existing independent Windows native lifecycle and 48-root proof checkpoints. All required CI and release rules remain unchanged.
