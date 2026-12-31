# Next runtime track: eliminate an unused default-hull title dependency

## Scope and decision

Exact cumulative cycle 25 baseline `f9228b82edb94f5be9869e4607e6629eab85b38a`, game tree `5897e2180acefe8c4491aa557a865d309faa361f`. The default 256×256 Vanguard sprite is eagerly acquired by the fittings script, which is loaded for profile validation before a fitted ship exists. The original `fittings.tscn` itself references the same asset, so on an actual fitting panel or ship the texture is already resident. Substitute the original resource path and acquire that exact texture through the unchanged texture loader on an actual fitting request. Other styles, gear, appearance, preview, fitting and authority are unchanged. No altered asset, gameplay, damage, difficulty, source proof, persistence rule or mandatory test. This is a measured memory-residency improvement, **not an established Windows startup improvement**. No release or CI promotion in this preparation track.

## Matched real exported local tests

Official matching Godot `4.7.2.stable.official.ed1daf0bf`, headless Linux matching-editor exported cyclic PCK (noncertified fallback diagnostic). Real generated historical fixture SHA256 `183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b`. Baseline PCK SHA256 `c3fe54f8732ce53a1b8ddc8639e2e81ce183cdb0b4856ebc2ea7246d18a0fbf7`; experimental game tree `5ed2ced6127387d5c94fbbcafe78fd74e70ce074`, commit `32a6a728fca3f1ec5a4475366e2c21819004e4e6`, PCK SHA256 `26339fb5d652b334f6c8d657ef8f8272b653bb6e2e38b00614eb6a8d2996c4c0`. Both packages pass actual Normal launch and distinct Retry, `revision=20 q=2236 rank=3 Classic isolated=true retry=true`, no errors.

Counterbalanced actual title → Settings → Accessibility warning preview → Campaign → Normal Hangar, 22 checks per arm, 88/88 in four arms. Existing C1 art-residency witnesses retained (independently run final optional extension twice with 22/22 each and original no-argument invocation 19/19). Baseline retains default hull at title and Campaign overview. Candidate does not; opening the actual fitted ship acquires the original texture. Both arms show the exact same decoded image dimensions and RGBA SHA256: hull `2d4fe5fb084505bfd67f11d632052f9e56013bb1509ac104896089d9aef37689`, mount `3acf7970b61f4245b65df70642b45a35aab0e7a4552a3ed58739d1d789fa15ee`, warning art `dbdaff5a5310eb68096da7f610e6e96310e6e7703e43874d4cf60e0bd74f8a27`. Campaign and settings profiles unchanged during inspection. These are decoded asset hashes, not native screen raster or GPU-VRAM measurements.

| ABBA arm | Prior monitored title static bytes | Deferred bytes | Observed decrease |
| --- | ---: | ---: | ---: |
| paired baseline-first | 45,969,274 | 45,705,571 | 263,703 |
| paired candidate-first | 45,969,274 | 45,705,515 | 263,759 |
| final optional probe B/C | 45,972,281 | 45,708,366 | 263,915 |

About 0.252 MiB / 0.574% of measured title static memory; 262,144 of the bytes correspond to the decoded RGBA image itself. The paired Campaign+Hangar elapsed intervals including process frames were 103.636→79.669 ms and 75.836←74.694 ms; final optional probe 71.165→85.487 ms. Variation, not stable causal timing. The full original exported menu UI suite passed **7,936 checks / 0 failures**, all four scales and modes, sample comparison alternates 16, beams 16. No required gate changed.

Actual startup marker study, eight fresh and eight populated processes per study (four each per pack per condition), alternating B/C/C/B/C/B/B/C, fresh data/config/cache/home per launch, Dummy audio and actual idle-title marker observed while alive. Repeated populated fixtures remain byte-identical. First study shared the host with local UI work; the second ran after that UI probe completed. Headless median milliseconds, first 617.45→627.11 fresh and 617.37→685.69 populated; second 690.59→607.08 fresh and 677.52→596.52 populated. Different ordering outcomes/host contention make a causal wall-time claim unjustified; the exact startup resource residency decrease is independently stable. These are matching editor PCK observations, not the native executable, graphical first pixel, or physical Windows hardware target.

Reproduce the existing optional title probe with `PERF_FIXTURE` set to the pinned generated fixture and separate isolated app-data roots. Use `-- --check-default-hull-eager` on baseline and `-- --check-default-hull-lazy` on candidate. Omit both options to retain the original C1 assertion count. Continue native UI/visual proof and exact full qualification once integrated. Do not start a hosted test gate in advance of the prior integrated cycle backlog.

## Rejected signature experiments

The previous profiling identified canonical facts/JSON/SHA as a large runtime source-preparation component. Recreate eight actual authentic Final Armada roots using the existing untouched independent certified generator on the exact baseline pack. The generator independently verifies original and round-tripped graph, catalogs, canonical leaf facts, identity topology and re-encoding; `CERTIFIED DONE final_armada count=8` observed. Read each graph with its exact digest. Compare full sorted canonical JSON and SHA against the original generic oracle and indexed manifest signature. Sample graph, dynamic, authored base, encounter and receipts, strategy and its encounter/receipts, plus density, its encounter/receipts where present; 76 real scopes, 608 timed complete observations, zero canonical byte or digest mismatches.

Two diagnostic-only alternatives, never installed in game: (1) retain only static script-schema match metadata after the existing safely cached immutable names are confirmed; no facts/resources/results retained; (2) inline ordinary non-array, non-dictionary, non-Resource leaves in existing array/dictionary loops, preserving original lookup and evaluation order. Both continued to run the exact original native-style static leaf snapshot and generic fallback where appropriate. Counterbalanced baseline/candidate/candidate/baseline for the first alternative and candidate/baseline/baseline/candidate for the second.

| Alternative | Baseline µs | Alternative µs | Relative result | Both order groups |
| --- | ---: | ---: | ---: | --- |
| static schema match metadata | 4,424,013 | 4,453,776 | 0.67% slower | 1.30% slower; 0.08% slower |
| inline container leaves | 4,472,794 | 4,626,202 | 3.43% slower | 7.47% slower; 0.52% faster |

Reject both, well below a material 10% improvement in both orders. No signature, source-proof or cache changes were made in production source. Existing semantic validation, historical authority and root identities remain unchanged. The native startup target remains unmet; exact full certified 48-root proof, native graphical/layout evidence and Windows tests remain necessary at integration.
