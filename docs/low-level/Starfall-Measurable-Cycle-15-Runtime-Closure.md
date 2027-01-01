# Measurable cycle 15: runtime closure audit and next verification boundary

## Evidence identity

Scope: read-only audit of exact cumulative C14 source d33d63151e911f223ea1eaf37c1f57cf2579b1ba. No newly executed timing experiment or production source change in this track. A reset removed preceding local artifacts; the durable C14 report, evidence JSON, and optional probes remain available from the repository. The following three source blobs are identical in the C13 initial source ceb2c9f7f017a150a5a6400243772db280c6414f and cumulative C14, verified by fetching each exact ref:

- game/shared/pulse_cannon.gd: 7f43a744ee2fb989f203b8970db1e644810fcdcb
- game/combat/weapon_range.gd: 490632567d2d83e0ae5b5895008ccb225127c687
- game/combat/wave_director.gd: 9502607870df609a1c1eb16e044b16ee0a3433dd

The C14 results are thus applicable as prior measurements of those unchanged source paths, not as a fresh C15 run.

## Decision and remaining runtime gap

C12 measured the already-present certified source path against actual same-source fallback: Normal Orbital approximately 1.5–1.85 seconds vs 3.06–3.55 seconds; Expert Bullet Hell Final Armada about 2.18–2.48 vs 9.79–10.15 seconds in matching local headless trials. This is not a new speedup or a claim about physical Windows startup. C13 repeated retirement checks found no accumulating generated encounter graph/scene retention after warm-up; the large initial static counter change was not causally attributed to the inspected caches.

C14 measured the primary projectile parent scope at 48.5% and 49.1% of measured Sortie wall scope in two long real dense routes, with the high-frequency contact body unwrapped. The heavy nested observer perturbed measurement; no new optimization can be justified by comparing its durations to the original. The actual original BH trajectory matched all arms; EBH intermediate serial provenance did not. The ultimate contacts, pickups, source/receipt and terminal outcomes matched. The observed original EBH repeat also produced a different rich intermediate hash.

A bounded future performance experiment is warranted only if the following verification conditions can be satisfied:
- First isolate original baseline variability, retaining serial identity, actual source/receipt/rank and raw actor/projectile/contact state; do not normalize identities for acceptance.
- Examine the repeated actor scanning/contact geometry in weapon_range.gd:159–215, especially the iteration at 167–189, and the profiled vs legacy stream dispatch in pulse_cannon.gd:231–261. A conservative broad phase could reject provably disjoint segments, but its cost and parity are unmeasured. The current path deliberately handles substep motion, defensive panels/Bulwark, mine and terminal ordering, and recursive pierce. Any candidate must preserve inclusive contacts, exact earliest-accepted order and all current constraints; no approximate or skipped checks.
- Use matching original/candidate exported packs, identical source roots, same original gameplay pilot, fixed-step trajectory and all original negative controls. First measure isolated contact hot path in counterbalanced order, then reproduce all existing actual long-route cases with exact authoritative serial/geometry/contact/pickup/source/rank/receipt parity. Do not adopt a tiny, host-dependent gain or treat a wrapper profile as proof of production acceleration.
- Repeat on the actual native Windows graphical path with matching pack and physical machine measurements before asserting improvement to the user's sub-second startup/responsiveness target.

## Serial provenance: bounded investigation target

wave_director.gd:1018–1052 allocates entrant serials directly in scheduled spawn iteration order. Three paths sort upcoming entries (_spawn_before): lines 1509–1512, 2006–2021 and 2033–2036. The comparator at 2065–2066 compares scheduled time then ID. Earlier C14 diagnostic demonstrated raw swaps at a same authored pose/health in a short actual Expert Bullet Hell prefix and one subsequent hostile source serial difference. Isolated exact-engine comparison did not support a simple StringName intern-order hypothesis. This is not evidence that the comparator is defective.

To reproduce the existing bounded original-prefix witness, use the matching C14 original exported PCK and the pinned generated fixture (SHA-256 183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b). Use two separate fresh HOME/XDG directories with identical fixture bytes, no modified source, run:

    PERF_FIXTURE=/path/to/historical-profile.save C14_OBSERVER=0 C14_RAW_PREFIX=1 godot --headless --audio-driver Dummy --main-pack BASE.pck --script tools/rc7_measured_c14_frame_attribution.gd -- ExpertBulletCampaign

Compare full raw actor/source samples rather than only terminal outcome. If order varies, next capture actual scheduled ordered pairs (at_seconds, id) immediately before each of the three sorts and actual serial/ID at append, in a disposable diagnostic, not shipped source. Attribute the first divergence before proposing an order change; compare successive original repeats and separately validate observation overhead and parity. A prefix with equal serials does not falsify a sporadic later divergence, and differing serials are not acceptable full parity.

## Outcome

No change adopted in this C15 track. The prior objective evidence provides a concrete remaining hotspot and an authoritative-parity prerequisite, not a basis for a speculative modification. Existing required verification and gameplay authority remain intact. Human responsiveness and actual native renderer cost remain external validation gaps.
