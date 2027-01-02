# Primary projectile sweep bounds

Local candidate for [the cycle 15 runtime follow-up](Starfall-Measurable-Cycle-15-Runtime-Closure.md). Native qualification remains outstanding. [Paired measurements and raw log hashes](Starfall-Primary-Sweep-Evidence.json) cover the two Final Armada approaches.

## Decision

[Sortie](../../game/combat/sortie.gd) prepares one rectangle per live enemy immediately before advancing an ordinary primary volley with at least eight existing shots. This threshold limits setup work for sparse volleys. A [LiveEnemy](../../game/combat/wave_director.gd) holds only the rectangle. [WeaponRange](../../game/combat/weapon_range.gd) tests inclusive intersection with each projectile's swept rectangle. For an ordinary circular target moving linearly between its two sampled positions, every possible contact lies inside the target's swept rectangle expanded by the radius. One extra playfield pixel allows for endpoint rounding. Touching and overlapping bounds run the original exact test.

The original ordered live array remains authoritative. No sorting, candidate list, damage or firing changes. Plates and Bulwark screens retain the full path. Practice, terminal, sliced, dart and secondary contacts bypass rejection. Mines retain their ordered scan. The first resolved contact disables the bounds before any callbacks, removal or recursive pierce. The volley ends with bounds disabled even when nothing hits.

## Evidence

Original main `82edaa09c37fc37ae0d6e860f99ca1b4a133a6ea`, game tree `06ba44259e5b59a47ce38ec7a23dc92ed341d8af`. The publication base after documentation PR #608 is `f84fdd250e2073d755b289eff0420a4f5f21b022`, with identical game and tools. Candidate game tree `cd61174c55ad7ab57bf351478308c6edb995bebe`. Official Godot `4.7.2.stable.official.ed1daf0bf`, Linux headless, Dummy audio, isolated matching-editor fallback exports. Both exports passed revision 20 Normal entry with Q2236, primary tier 3, Classic field and distinct Retry.

| Arm | PCK SHA-256 |
| --- | --- |
| A original | `7089ee26451a4445d087d7193ad13be738573e4f5429c4e181bece4afb31b100` |
| B candidate | `517e166ade092a746650188ff70d226ae9562cc1391d369d0f281c9104acaf22` |

The [unchanged C14 pilot](../../tools/rc7_measured_c14_frame_attribution.gd) enters Campaign, replay, Hangar and Launch and flies at 60 Hz until natural terminal mount. Each total sums ship, Sortie and fitting callback elapsed time over a full approach. Wall time includes scheduling noise. Pilot decisions, initial source preparation, rendering and input latency are outside these intervals. The first two pairs overlapped some other local work. Pairs 3–4 ran sequentially without competing benchmark arms. Individual tail samples varied.

| Mode | Steps per run | Original, 4 runs | Candidate, 4 runs | Reduction | Median of run p95 values |
| --- | ---: | ---: | ---: | ---: | ---: |
| Bullet Hell | 21,042 | 21.407 s | 19.102 s | 10.77% | 426 → 384 µs |
| Expert Bullet Hell | 22,695 | 23.700 s | 20.774 s | 12.34% | 441 → 370 µs |

All eight paired totals improved, ranging from 5.52% to 15.84%. Bullet Hell pair 3 had a higher p99 (561 → 582 µs). No universal tail improvement is claimed.

All timing pairs matched exact full C14 outcomes, intermediate digest vectors, five accepted contacts, pickups, Q, primary tier, receipts, source, terminal state and unchanged profiles. Separate [every-step observer](../../tools/rc7_primary_sweep_trace.gd) pairs also matched within each mode, including raw serials, actor motion, ordered hit and kill events, projectile geometry, pierce history and controls. Expert Bullet Hell retained the known variation between observer and timing runs (`bb1d8577…` vs `7fbb5f13…`). Each original matched its corresponding candidate. These are distinct traces. No identities were normalized or equal-clock comparisons changed.

## Reproduction

Use absolute paths and set `GODOT`, `FIXTURE`, `A`, `B` and an empty `LOGS` directory. Build both game trees independently with `python3 tools/package_rc7_l42_cyclic.py --godot "$GODOT" --output-dir "$OUT" --pack-only`. Extract the existing `historical-profile.save` from `tools/fixtures/rc7-l42-historical-progression.zip` (SHA-256 `183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b`). Use the candidate checkout's tools for both packs, with fresh directories for each invocation.

```sh
probe() {
    p=$(mktemp -d)
    mkdir -p "$p/home" "$p/data" "$p/config" "$p/cache"
    HOME="$p/home" XDG_DATA_HOME="$p/data" XDG_CONFIG_HOME="$p/config" \
    XDG_CACHE_HOME="$p/cache" PERF_FIXTURE="$FIXTURE" C14_OBSERVER=0 C14_RAW_PREFIX=0 \
      "$GODOT" --headless --audio-driver Dummy --main-pack "$1" \
      --script "$PWD/tools/$2.gd" -- "$3" > "$LOGS/$4-$3.log" 2>&1
}
```

Run `probe "$A" rc7_measured_c14_frame_attribution BulletCampaign A1` and its counterparts for `$B` and `ExpertBulletCampaign`. Number pairs 1 through 4. Use BA, AB, BA, AB order for Bullet Hell and AB, BA, AB, BA for Expert Bullet Hell. Separately run `rc7_primary_sweep_trace` once per pack and mode with prefixes `trace-A` and `trace-B`. Compare using `python3 tools/rc7_primary_sweep_report.py "$LOGS"`. Preserve every original failure. Investigate any mismatch before considering adoption.

The focused candidate check `tools/rc7_primary_sweep_smoke.gd` exercises both paths, including ties, grazing contacts, zero travel, moving targets, slices, plate, Bulwark, mine, terminal, removal and callback mutation. The source and exported runs each passed 123 checks across 17 cases. Original cyclic contract/live checks, S09c1 primary signatures (8), S09c3 split and heavy signatures (8) V05 Bulwark (3), X03 Expert Spreader (5 ranks, 12 controls) and exported Campaign tabs (7,938 checks) passed. For each mode the reporter rejected nine separate alterations to real trace fields covering the trace digest, sample vector, state digest, source, last state, contacts, pickups, tick count and profile integrity.

## Rejected startup experiment

A separate disposable metadata index deferred loading the six authored encounters. Eight isolated Normal launches used the exported private entry, Campaign, Hangar and Launch, fresh AB/BA and populated BA/AB. The same live Q2236, tier 3, source, receipt and generated save bytes matched. Median process-to-stage observations in milliseconds were 667→503 for title, 701→529 for Campaign, 767→583 for Hangar and 5,098→5,032 for the first live sortie. Launch's longest process-frame interval increased in three pairs and two cumulative launches got slower. An initial active-sortie exit reported a leak and was excluded. The measured probe used the nonbanking return, checked the profile again and retired the scene before shutdown. Fresh profiles create the canonical new campaign save. The experiment shifted work and did not establish full catalog validation parity. It is excluded.

The [standalone Windows renderer comparison](RC7-Native-Title-Timing.md) still requires a verified native package, matching device and renderer. Local graphical initialization was unavailable. No renderer defaults, assets, progression, qualification gates or release settings changed. Physical startup under one second and input-to-display improvement remain unverified.
