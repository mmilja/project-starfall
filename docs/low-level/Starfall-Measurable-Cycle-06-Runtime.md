# Measurable cycle 06: reject two further runtime optimizations

## Decision and scope

No production change is justified. The exact unqualified C5 cumulative parent is `c5bc8e81c72ea89a2525bda41c43650b8aaae6f9`, tree `005e3b0ccfd25064789be6abe7e515cb80dc252b`, game tree `9603c620880fcefcf998a6c32e22f8cbf8f869f4`. Matched Godot 4.7.2 stable official `ed1daf0bf`, local pack checksum `52edfabb06001845359bb5bc9ddb2ed65c8977e12605bab3f9f2923f5eb46325`. Actual exported Normal launch and distinct Retry confirmed revision=20, q=2236, rank=3, Classic, isolated=true, retry=true. Investigated the dominant source signature traversal and actual repeated menu layout; prior rank/cache, backdrop, trial and pickup experiments were not recycled. All production code, resources, rendering, balance, authority and gates remain unchanged. These are local Linux headless diagnostics, not native Windows startup or hardware-frame claims.

## 1. Same-call static resource leaf memo: reject mixed whole-scope timing

The investigator used only the existing exact static leaf fact filter. Repeated references to the exact same eligible resource identity within one synchronous traversal reuse a leaf fact dictionary; every top-level invocation gets a fresh memo. No authority, verdict or cross-invocation fact cache. The existing generic and optimized canonical serialization are the two original oracles, and all exclusion rules remain identical in the diagnostic callback. CI's independent seven-digest envelope tooling experiment is separate, not accumulated with this candidate.

The actual current Normal title, Campaign, Hangar and Launch paths open all six routes; original source and receipt checks remain in the base capture tool. Four real signature scopes per admitted sortie, 24 actual scope rows, agree byte-for-byte across original generic, original fast and candidate implementations, totaling 10,890,775 canonical bytes. The exact witness SHA excluding timing fields was `c080e480df10e1997ce6301b9673109c50f88e8c2fe998a148d5627cfcfdb428`. All 192 actual measured arm endpoint digests agree over 576 timed signature calls (three per arm). Identity/mutation negative controls additionally confirm one alias hit, two distinct leaf identities, and changed digest after editing an individual leaf between calls, while the independent duplicate is unchanged. Generated fixture, user save and both profiles unchanged; zero assertion failures.

| Scope (six routes per row) | Canonical bytes | Hits / misses | ABBA A→B ms | BAAB A→B ms |
| --- | ---: | ---: | ---: | ---: |
| Full manifest | 7,646,967 | 8,226 / 2,316 | 1258.13→1123.08 | 1241.30→1158.03 |
| Encounter | 1,423,919 | 0 / 2,178 | 215.61→207.59 | 199.21→205.34 |
| Base | 1,799,310 | 124 / 2,245 | 275.67→309.13 | 273.39→282.57 |
| Receipts | 20,579 | 0 / 0 | 3.52→3.76 | 3.51→3.61 |
| Combined | 10,890,775 | 8,350 / 6,739 | 1752.92→1643.56 | 1717.40→1649.56 |

Each timing cell is the mean of the two same-implementation timing arms, summed over six scope rows (three invocations per arm). It measures serialization and digest together; this isn't an end-to-end startup measurement. Full manifest alone improved by 6.7–10.7%, but base and receipts slowed and total reduction was only 3.95–6.24%. The cost and complexity of touching a high-authority exact traversal are not justified by this finding. Keep the existing implementation entirely unchanged; no claim that repeated aliases are a production bug.

## 2. Menu wrapping replay: reject tiny absolute opportunity

Instrumented the actual existing `UiScale.wrap_text` path to time its existing computation and record text, width, font size, font identity and exact output. No changed wrap algorithm or UI layout. Local-only diagnostic commit `7dc4cc50b1895acd19f77afd0430c04413fcc81b`, game tree `f0dfdecb202da9f9089ce0b3e90fd91585ecb35a`, pack SHA `f61b18f8d177e5509e6c664951c225987fed8128790a1d38679b32b56e1f475f`. This was never promoted. That pack passed real exported Normal Launch/Retry and the actual existing campaign tabs smoke test: **7,936 checks, zero failures**, 16 alternate and 16 beam comparisons. Recorded 2,758 wrap calls; all used the exact fallback FontFile. Entire recorded wrap time including obtaining button theme, metadata and setting text was 35.310ms in the full journey. Trace canonical SHA ignoring elapsed fields (UTF-8 sorted compact JSON) `02c32ec8c75137493e2914f0680a9d38faf12866dc7f242a4f9e1a5041eb12ad`.

Optional CPU-only diagnostic replays every recorded row using the exact same wrapping algorithm and fallback font. Candidate holds 32 most recently inserted exact text/font-size/width keys for one replay, not an actual persistent font/layout cache. Original and candidate every output match trace and each other; exact output SHA `222a9ab36ed792a2c88844915b3469438f4e897c5a6d6fe2ccfca456615f0c66`. Hits 2,387/2,758. Across eight ABBA/BAAB arms, 30 repetitions each, all 661,920 timed output rows matched. Original arm times in µs: 416315, 322721, 321116, 335979. Candidate: 232363, 199672, 204250, 201706. ABBA 12.317→7.201ms per whole recorded trajectory; BAAB 10.952→6.766ms. Total mean 11.634→6.983ms (~4.65ms reduction across 2,758 actual calls, not per transition). This diagnoses that the wrapping computation is not a material menu bottleneck in the observed path; adding production cache invalidation for font/theme changes is unjustified. Replay does not claim complete button/node creation cost or actual menu latency benefit.

## Reproduction (optional tools only)

Use the existing generated profile fixture from `tools/fixtures/rc7-l42-historical-progression.zip` (`historical-profile.save`, SHA-256 `183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b`), set PERF_FIXTURE, and isolate HOME/XDG directories for each process. Use existing pack-only exporter and matching engine. For the wrap trace, create a temporary checkout of the exact parent. Insert the following lines only at the beginning of and after the assignment to `button.text` in `game/ui/ui_scale.gd:wrap_text`, respectively:

```gdscript
var started := Time.get_ticks_usec()
# existing wrap_text body unchanged
var elapsed := Time.get_ticks_usec() - started
if OS.has_environment("STARFALL_WRAP_TRACE"):
    print("WRAP TRACE " + JSON.stringify({"text": String(button.get_meta("unwrapped_text")), "width": width, "font_size": font_size, "fallback": is_same(font, ThemeDB.fallback_font), "font_class": font.get_class(), "font_path": font.resource_path, "output": button.text, "elapsed_us": elapsed}))
```

Build only the temporary diagnostic pack using the same pack-only exporter; never publish that instrumentation. Run the existing smoke through actual exported UI, then replay its log against the original exact pack:

```sh
godot --headless --fixed-fps 60 --main-pack BASE.pck --script tools/rc7_measured_c06_leaf_alias_benchmark.gd
STARFALL_WRAP_TRACE=1 godot --headless --fixed-fps 60 --main-pack TEMPORARY.pck --script tools/rc7_campaign_tabs_smoke.gd > actual-wrap.log 2>&1
godot --headless --main-pack BASE.pck --script tools/rc7_measured_c06_wrap_trajectory_benchmark.gd -- actual-wrap.log
```

No new mandatory checks, production modifications, native startup measurements, or qualification claims.
