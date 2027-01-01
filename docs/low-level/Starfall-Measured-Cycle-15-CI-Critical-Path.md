# Measured Cycle 15: CI critical-path comparison

## Scope and method

C14 integration base `d33d63151e911f223ea1eaf37c1f57cf2579b1ba`, tree `26e618beed64ef65e7c659a1aa027cc476e69dc4`. Read 50 actual decoded GitHub job logs: 24 full Windows jobs and one certified native entry in each of #605 and #606. #605 exact head `68dbf9fe2e5e3fd2d22a1f1b38674637b8ec08e8` (game `d9e7211fc23a9e1ba411221d01476455a02081af`), #606 exact head `c9db7b0a8f2ed8dd0ceed86df7048f9757a68b59` (game `6b8a0050a444ef72ce1ba5ff594ef84d48f50d89`). Different game trees/runners, no causal estimate. The two full workflow runs were 53080841812 and 53083002571; native certificates 53080841828 and 53083002430. The #606 normal UI shutdown failure happened in a separate native lifecycle workflow; do not infer overall qualification from these 50 successful job logs. Same-head retry excluded.

For each log, subtract its first timestamped line from its final timestamped line. Start offset is relative to the earliest observed log in the full + certificate group for each PR. This is an observed scheduling/start offset, not queued-at timestamp or CPU duration. Connector metadata does not expose a queue timestamp. All durations in seconds.

## Results

| Measure | #605 | #606 | Difference |
|---|---:|---:|---:|
| Group observed window | 957.697 | 994.393 | +36.696 |
| Native certificate job elapsed | 957.458 | 994.393 | +36.935 |
| Certificate package step (consecutive step boundaries) | 454.164 | 484.310 | +30.146 |
| Four-mode certified/fallback proof step | 479.780 | 488.213 | +8.433 |
| Actual generator time (log marker) | 378.92 | 384.78 | +5.86 |
| Internal package total | 450.274 | 468.459 | +18.185 |
| Full aggregate completion offset | 911.982 | 988.135 | +76.153 |
| Sum of 23 full worker observed elapsed times | 9257.797 | 8332.301 | -925.496 |
| Latest worker start offset | 473.993 | 489.959 | +15.966 |

Both certificate jobs 164369971798 and 164376891272 actually reported 48 roots, 1,769,608 graph bytes, two workers, and success of 16 certified plus 16 original fallback transitions across four modes. The certificate job remained closest to the qualification boundary. More efficient individual workers did not translate into shorter overall time. The full aggregate tail was Horizon/Armada on both runs: execution essentially unchanged (499.903 vs 499.284 seconds) but start offset +77.530 seconds. Core authored sources executed 180.155 seconds faster but started 455.682 seconds later. Legacy execution stayed within 2.298 seconds but start offset moved 364.357 seconds earlier. The critical-path gain requires measuring runner allocation and the native cert package/proof steps; it cannot be claimed from individual worker timing alone.

## Matched worker receipt table

| Worker | #605 job ID | #606 job ID | #605 offset | #606 offset | #605 elapsed | #606 elapsed |
|---|---:|---:|---:|---:|---:|---:|
| windows-core | 164369972039 | 164376891765 | 0.000 | 0.081 | 399.075 | 360.196 |
| windows-paced-expert | 164369972253 | 164376892020 | 0.560 | 54.225 | 166.812 | 269.660 |
| windows-package | 164369972257 | 164376892377 | 0.607 | 244.847 | 564.208 | 417.803 |
| windows-core-authored-sources | 164369972316 | 164376892530 | 0.180 | 455.862 | 529.505 | 349.350 |
| windows-legacy | 164369972321 | 164376892126 | 426.384 | 62.027 | 451.872 | 449.574 |
| windows-normal-core | 164369972342 | 164376892299 | 1.243 | 310.188 | 397.439 | 386.755 |
| windows-core-mode-presentation | 164369972366 | 164376892585 | 269.750 | 394.666 | 506.814 | 496.172 |
| windows-expert-late | 164369972400 | 164376892549 | 58.571 | 420.448 | 412.629 | 286.689 |
| windows-expert-early | 164369972408 | 164376892583 | 403.605 | 489.959 | 413.888 | 290.265 |
| windows-bullet-normal | 164369972413 | 164376892453 | 1.249 | 77.502 | 382.135 | 379.545 |
| windows-bullet-expert | 164369972417 | 164376892394 | 143.107 | 309.499 | 320.838 | 231.303 |
| windows-rc2-integration | 164369972427 | 164376892369 | 171.253 | 61.419 | 433.723 | 257.776 |
| windows-full-campaign | 164369972441 | 164376892460 | 294.607 | 89.856 | 511.812 | 490.166 |
| windows-private-package | 164369972447 | 164376892602 | 244.542 | 380.245 | 369.950 | 283.292 |
| windows-rc3-armada | 164369972481 | 164376892529 | 448.758 | 327.727 | 354.192 | 353.345 |
| windows-campaign | 164369972489 | 164376892420 | 382.740 | 246.281 | 205.789 | 144.677 |
| windows-rc2-lab-sources | 164369972490 | 164376892320 | 402.067 | 82.809 | 385.413 | 368.517 |
| windows-expert-profiles | 164369972516 | 164376892300 | 423.080 | 69.627 | 412.707 | 416.413 |
| windows-rc3-colony | 164369972517 | 164376892638 | 304.260 | 381.309 | 541.221 | 395.512 |
| windows-rc3-orbital | 164369972520 | 164376892426 | 387.406 | 364.120 | 494.736 | 498.405 |
| windows-rc3-horizon-armada | 164369972524 | 164376892702 | 405.351 | 482.881 | 499.903 | 499.284 |
| windows-rc3-crimson-hive | 164369972607 | 164376892666 | 468.536 | 461.410 | 263.194 | 344.299 |
| windows-rc3-modes | 164369972624 | 164376892443 | 473.993 | 322.976 | 239.942 | 363.303 |

## Decision and follow-up

Retain all 43 job requirements, including all 24 full Windows checks, original source/pilot assertions, and all 48 source roots and 32 actual transitions. Do not waive strict errors or assume successful assertions excuse process teardown failure. No workflow, test, or runtime changes are adopted from this audit. Preserve actual exact-head rerun and investigate repeated shutdown failure independently. The next credible pacing target is cert generation plus native four-mode proof; earlier evidence did not justify speculative worker count change or test reduction. A faster native proof implementation must retain all original process, source, profile, receipt and negative controls and demonstrate matched repeat on comparable runners. Do not label same-group elapsed time as a queue measurement or claim that a faster individual job causes end-to-end benefit.
