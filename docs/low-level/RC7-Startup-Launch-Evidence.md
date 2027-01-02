# RC7 startup and launch timing after PR #609

[Baseline main](https://github.com/mmilja/project-starfall/commit/776a16476630526ebb772677288ecabb227fd420) is 776a16476630526ebb772677288ecabb227fd420, tree c99066a2d01d0562874b8aa403105c68a0dd61f5 and game tree cd61174c55ad7ab57bf351478308c6edb995bebe. Both local arms include the primary sweep optimization from PR #609.

## Hosted Windows baseline

The standalone certified EXE, separately launched in disposable profiles with Dummy audio, reached the idle title marker at 4,250ms median fresh (4,250 / 4,375 / 4,250ms) and 4,390ms populated (4,406 / 4,359 / 4,390ms). The headless run observed 1,297 / 1,187 / 1,188ms. The first headless marker was observed after process exit and the other two were observed live. The workflow therefore has no qualifying three-sample headless median. The optional same-EXE renderer comparison was disabled. [Exact #609 native-entry job](https://github.com/mmilja/project-starfall/actions/runs/53234759015/job/164856014166).

On that job, both certified and intentionally damaged packages entered the actual Final Armada flow under the graphical matching editor using the exported packs. Launch measurements begin at the recorded action and end at the ready scene. All 16 certified and 16 fallback transitions passed.

| Mode | Certified launch | Original fallback launch |
| --- | ---: | ---: |
| Normal | 2,960 ms | 4,911 ms |
| Expert | 2,084 ms | 5,930 ms |
| Bullet Hell | 2,642 ms | 8,002 ms |
| Expert Bullet Hell | 2,978 ms | 10,424 ms |

The earlier C5 instrumented Windows run observed automatic OpenGL failure and ANGLE software fallback. It measured profile work at 20–21ms and title construction at 238–251ms, compared with a 3.8–3.9s difference between graphical and headless startup. The #609 live observations show a similarly large difference between modes. A native render-floor comparison with the same EXE would quantify how much persists with no game content or autoloads. Asset import and certified source generation occur during packaging, before either title benchmark starts. Runtime source materialization occurs chiefly on Launch and Retry, where the certified package still runs the admission checks. [Earlier phase timing and renderer evidence](RC7-Integrated-Cycle-14-Evidence.md) and [runtime closure](RC7-C25-Runtime-Closure.md).

## Packaged Linux diagnostic

One isolated Windows Desktop PCK export from the exact game tree was compared with a re-export from the same imported project with the same private entry/version settings. The only preset change was setting script_export_mode=1, which saves the existing binary tokens without compression. Both packs ran on the official Godot 4.7.2 editor executable using --main-pack and Dummy audio. The graphical arm used Mesa 25.0.7 llvmpipe through a disposable Xorg dummy display. Each sample started a new process and used a disposable fresh or digest-pinned generated populated profile. The OS file cache was shared. The standalone title samples used the same markers and live observation checks as [the native startup tool](../../tools/rc7_native_boot_measurement.py).

The inventory had 2,842 entries in both arms. 2,578 entries were byte-identical. The other 264 were GDSC version 101 script payloads. The original payloads decompressed with Zstandard to the exact token bytes in the uncompressed export. Pack size increased from 14,899,004 to 19,222,380 bytes (29.0%). The diagnostic [sample receipt](RC7-Startup-Launch-Evidence.json) records the pack digests, intermediate timings and log digests.

| Process start to live title marker | Original median | Uncompressed median | Original samples | Uncompressed samples |
| --- | ---: | ---: | --- | --- |
| Graphical, fresh | 2,051 ms | 1,849 ms | 2,357 / 1,745 | 1,825 / 1,872 |
| Graphical, populated | 1,732 ms | 1,850 ms | 1,861 / 1,603 | 1,749 / 1,951 |
| Headless, fresh | 935 ms | 877 ms | 984 / 885 | 1,024 / 730 |
| Headless, populated | 942 ms | 867 ms | 1,043 / 840 | 757 / 977 |

The synthetic title used the renderer probe's minimal Control with the same display/rendering sections and no game content. It took 1,102 ms graphical and 163 ms headless, with three samples each. The matched fresh graphical game title took 2,051ms with the original pack. The synthetic result includes process initiation, renderer work and a minimal scene, so it gives an observed floor for this software display. The time between title markers also includes rendering, scheduling and log-observation variation. These samples cannot partition Windows driver overhead or establish physical Windows startup time. [Renderer probe](../../tools/rc7_render_floor_probe.py).

## Cumulative journey

The probe entered the configured private main scene and activated the actual visible Campaign, Normal Campaign Hangar, and Launch buttons. It measured cumulative process-to-stage times, without artificial think time between screens. The generated populated fixture SHA-256 was 183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b. Every successful journey kept the source signature, exact receipts and live source references, rank 3, Q 2236, Classic field and bank root 05dd. It returned without banking and checked both in-memory profiles and the expected campaign save bytes. The local probe recognized the software display's exact unsupported V-Sync message and rejected other warnings, script errors and leaks.

| Cumulative wall time, ms | Original fresh | Uncompressed fresh | Original populated | Uncompressed populated |
| --- | ---: | ---: | ---: | ---: |
| Title | 2,023 | 2,077 | 1,855 | 1,765 |
| Campaign | 2,080 | 2,124 | 1,908 | 1,825 |
| Hangar | 2,465 | 2,484 | 2,206 | 2,118 |
| Launch | 8,498 | 8,364 | 7,992 | 7,844 |
| Longest frame gap during Launch (median of run maxima) | 5,961 | 5,789 | 5,689 | 5,656 |

Keep compressed scripts. Median cumulative Launch improved by 134ms fresh and 148ms populated, under 2% in each group. One fresh uncompressed journey took 9.22s, longer than either fresh original journey. The two graphical startup profile groups moved in opposite directions, and the package grew by 4.32MB. This result does not justify a production preset change. The earlier encounter metadata experiment also stays excluded because its earlier title work shifted time to Launch and failed to establish exact validation parity. [Prior sweep and startup investigation](Starfall-Primary-Sweep.md).

The remaining checks are the optional same-EXE renderer comparison and an actual physical Windows measurement of the default player configuration. Enable rc7-render-timing before the single intended integrated native qualification so the existing workflow captures the renderer comparison without scheduling a second package build. Retain launch/Retry measurements with certified and fallback witnesses and compare the cumulative journey and visible gaps before promoting a change. The under-one-second goal remains unverified. [Optional workflow and verification](../../.github/workflows/rc7-certified-native-entry.yml).
