# RC6 N03: equipment profile and actual-contact evidence

Pinned game baseline RC5 0225e01, Godot 4.7.2. Three optional adapters produce 551 unique rows (203 profile/intercept, 252 selected paid secondary contacts, 96 pickup contacts). Actual distinct paid cases use controlled fixture ranks from admitted ledger facts, not claimed human campaign progression. Strict independently specified expected IDs and raw log receipts pass. No production changes. The 3,456 candidate fit combinations remain 2,112 admitted/1,344 rejected in existing E17r, not evidence that each admissible combination performs equally.

## Secondary results

The seven damage/mark secondaries at Stock/A/B and ranks 1/3/5 were tested with identical center, side pair, lateral crossing, and vertical crossing ordinary targets; no-use control at each case, one actual paid input, no bank, 4s observation. Interceptor has separate actual bolt-cluster comparisons at ranks 1/5, including heavy-bolt preservation. Reported damage is after eligible collision, subtracting the one controlled primary hit for Signal Dart; the latter records conditional +3 bonus separately, not standalone damage. These are fixture outcomes, not human-fight probabilities or universal balance scores.

| Example at R5 | Observed outcome | Implication |
|---|---|---|
| Rack A | 3 damage in all four fixtures; side/crossing contact when Burst misses | Tracking payoff is real; don't buff Rack because theoretical max 3 < Burst 9 |
| Rail A/B | Center 3 each, first hit .400/.483s. Vertical target .600/.650s | A is faster in immediate responses. Existing E05 actual early A-only and late B-only timings prove niche at 500px crossing; retain B unless a wider comparison overturns this |
| Relay A/B | Center A 9 vs B 3; lateral crossing A 0 vs B 3 | Quick/narrow vs delayed/wide role demonstrated |
| Sweep A/B | A center 3 vs B 0; B lateral and vertical crossing 3 vs A 0 | Discs serve distinct lane/time choices |
| Interceptor A/B | Each R5 clears 3 distinct eligible existing bolts (A far/narrow, B lateral/wide), heavy preserved, exactly one charge; rank1 clears central 1 | No extra capacity or blanket damage change warranted |
| Anchor | Stock vertical crossing 4, ranked A/B none in this particular trajectory (A later than active window, B earlier than arm time) | Use placement-specific E08 tests; no conclusion of universal inferiority from this fixture |

Exact boss/armor eligibility, frozen launch, delayed windows, marks, and one-charge safeguards also remain covered by preexisting E01–E08/E17r actual checks (full #409 green). The new contact matrix does not model a human pilot deciding when to fire or measure win rates.

## Utility results

Actual selected-fit pickup collision from 500px above, fixed or late arrival (100px lateral gap closed linearly from 2.8–3.2s), no actual wave-expiry inference; 2.5/4.5s are observation deadlines. Physical collect/reach effects use existing actual pickup methods; no gear bank.

| R5 relevant pickup | Stationary A / B | Late-arrival A / B |
|---|---|---|
| Flux weapon | 3.400s / 1.950s | 3.400s / missed |
| Supply ammo | 3.517s / 1.933s | 3.517s / missed |

A slower item remains available when the ship deliberately arrives later; faster B pays off immediately for a prepared ship. Preserve these actual tradeoffs. Standard Rig and Shield Carrier radius witnesses remain measured in existing E09/E12/E17r; no shield-cap increase.

Engine Accelerator B has a different issue: actual admitted ledger yields R3/4/5 transit 1.28/1.30/1.32 and firing 1.20/1.15/1.10 while A is 1.30/1.32/1.35 in both states. This confirms B never outruns A in either state at these ranks. N07 should test proposed meaningful transit advantage and actual movement/firing interplay, including rapid release or Toggle, before changing. Do not equate faster motion to human comfort. Existing exact fit exclusions remain unchanged.

## Reproduce

Run `tools/rc6_evidence.py run --card N03` on `tools/rc6_equipment_balance.gd`, `tools/n03_secondary_contact_matrix.gd`, and `tools/n03_utility_pickup_matrix.gd`, using separately captured receipts and an expected ID set for the declared matrices. All three diagnostics are optional (no required CI expansion), each asserts completion and save isolation. Do not assign new balance targets from paper payload ceilings. N07 is the supported concrete change; N10 should retain demonstrated niches unless further matched boss or route evidence reveals a specific defect.
