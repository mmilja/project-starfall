# RC7 historical progression reference

`rc7-l42-historical-progression.zip` is an immutable **generated test fixture**, not a player save or a runtime asset. It is the exact artifact of one actual isolated, sequential 24-sector test on the published RC7 L42 cyclic game. It exists to validate the progression schema without rerunning that historical test for each parallel benchmark. Its 20 historical contiguous links must never be reported as 20 newly flown transitions.

- Reference workflow [52179212467](https://github.com/mmilja/project-starfall/actions/runs/52179212467), artifact 18008646898.
- Game source `ce59c95793b1e68ed25870a6572e30959dd8ca00`, historical test workflow source `04a417a9032812b97bee85357cd4a07aa49edf4e`.
- ZIP SHA-256 `d47503250c0d395c93528f2edd1a93363ba6acdbfc9c9bfec236115dd975b0dd`.
- `historical-profile.save`: `183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b`.
- `campaign.log`: `6caa01ff41268c817da2185aad0add16bf135345876aaa1f724e521ed3ece8bc`; 24 actual clears, 20 actual historical contiguous links, zero failures, maximum paired delta 0.221, worst quiet 5.933 seconds.

The combined opt-in diagnostic checks this ZIP's exact digest, uses an isolated profile, validates the historical data through the production validators, and performs four fresh actual Continue/Retry transitions against the same freshly exported PCK as the 24 sector tests. Do not copy this fixture into a player profile or package it with the game. The existing serial release verifier remains required while the parallel candidate is not yet qualified.
