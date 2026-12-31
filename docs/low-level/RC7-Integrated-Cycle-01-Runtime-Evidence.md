# RC7 integrated improvement cycle 01: runtime evidence

## Scope and baseline

The exact predecessor is `4a87ae86a04e05f486d9c02f7431a9eb97d4a413` (#580). No game rules, balance, encounter source, rank, receipts, saves, assets, controls, or proof gates are changed. This pass targets demonstrated unused resource residency at the title; it does not claim sub-second Windows readiness.

The authentic title eagerly loaded the Foundry warning-preview background through `rail_visual_preview.gd`, long before opening Accessibility, and the complete fittings PackedScene through `fit_preview.gd`, before opening any actual Hangar. Change only when the same original imported resources are loaded. The warning sample acquires its own texture on `_ready()` and releases it with its node. The real fitting preview loads the same original PackedScene at `_ready()` before instantiation. Existing fit logic, actual source/gear selection, display dimensions, visual settings, art, input, and scene layout are unchanged. The all-resources export still includes both exact assets.

## Matched actual exported evidence

Official matching engine `4.7.2.stable.official.ed1daf0bf`, Linux headless, same exact cyclic configuration, isolated generated historical profile fixture, noncertified local PCK path (not a Windows release or certified-source qualification). Baseline pack SHA-256 `74c7d54f12cff97147c74cf8ad6b3f3e9c0f871396920745494542a8aa8e1a0d`; candidate `6b4342f0b0c768c79b1b80eb13e5a58fd9ff3064cee3e5db4d5fc54fd43c6e6e`. Both actual main-scene launches observed the live `R01 PRIVATE CORE READY` and `RC7 TITLE FRAME READY: deferred combat offer` markers. Verbose baseline loads Foundry artwork, fittings PackedScene and mount bed before the ready marker; candidate does not load any of those before that marker. No script errors. Native visible-frame time is not measured by this diagnostic.

`tools/rc7_title_art_residency_probe.gd` enters the real isolated title with the generated fixture (`183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b`), enters Accessibility through the actual Settings action, expands the actual warning sample, returns, and opens the actual Normal Hangar. Paired predecessor/candidate passes each have 19 checks, zero failures. All three unused resources cached at title on predecessor, absent on candidate. Candidate loads actual warning art only on Accessibility and releases it on return, prior to fitting entry. The actual mounted hull and preview remain present and visible, with exact original loaded texture paths and decoded RGBA SHA-256 on both packs:

| Asset | Width × height | Decoded SHA-256 |
|---|---:|---|
| `art/dead_colony/foundry.svg` | 720 × 960 | `dbdaff5a5310eb68096da7f610e6e96310e6e7703e43874d4cf60e0bd74f8a27` |
| `art/vanguard/mount_bed.svg` | 72 × 62 | `3acf7970b61f4245b65df70642b45a35aab0e7a4552a3ed58739d1d789fa15ee` |
| `art/orbital/sprites/ships/vanguard.png` | 256 × 256 | `2d4fe5fb084505bfd67f11d632052f9e56013bb1509ac104896089d9aef37689` |

Two paired title static-memory monitor observations, before/after: 50,914,573→48,126,239 bytes and 50,919,657→48,131,323 bytes. Identical reduction 2,788,334 bytes (2.659 MiB / ~5.48%). This is Godot's monitored static bytes, not total process RSS or GPU VRAM. Decoded warning art alone is 2,764,800 bytes. No startup wall-time or Hangar timing claim because hosted concurrent work was not controlled.

The existing unmodified `rc7_campaign_tabs_smoke.gd` passed all 6,659 headless checks across fresh and populated profiles/four scales, comparison alternatives and beam cases, with zero failures/errors. Exact actual `--verify-rc7-l42-cyclic-entry` succeeded, revision 20, q2236, rank3, Classic, isolated and distinct Retry, no errors. Native graphical pixels and all exact integrated Windows/encounter gates are still required before merge.

## Additional audit and next priorities

The actual Boot's per-process-frame mode offer dispatch was timed independently after a real Normal Orbital entry, with its automatic listener disconnected only in a local diagnostic. First call (cold script) took 49,297 µs and cached the script. Next 19 actual calls on the same live nonvictorious Sortie took 1–3 µs except the immediate 13 µs call. There was no persistent costly reload; a speculative hot-path rewrite is not warranted. Delaying the one cold load until genuine final victory could shift a small first-flight stall, but requires natural terminal proof and is not included. The observed dominant architectural costs remain cold engine/script dependencies and certified sector preparation; do not make a blanket performance claim from individual static-residency savings. The current native Windows <1s target remains open.

Reproduce the optional residency probe against the matching exported cyclic PCK with isolated XDG data/config/cache directories and `PERF_FIXTURE` pointing to the generated ZIP's historical-profile.save. Append `-- --baseline` only for exact predecessor; omit for current candidate. This tool is diagnostic, not a replacement for existing verification. The physical Windows hardware/graphical player experience still needs human measurement.
