# Windows candidates and evidence

Use this page to pick a build and see what it has actually proved. Update it when a new phase candidate is verified. Record the PR, exact build source SHA, run, artifact, inner ZIP SHA-256 and which validation is still open. Do not equate a green Actions run or an artifact labeled “candidate” with a release.

## Current published Windows playtest: RC7-L42-Cyclic

[Download the Windows x86-64 ZIP](https://github.com/mmilja/project-starfall/releases/download/rc7-l42-cyclic-ce59c95793b1/ProjectStarfall-RC7-L42-Cyclic-ce59c95793b1-Windows-x86_64.zip) from the [GitHub prerelease](https://github.com/mmilja/project-starfall/releases/tag/rc7-l42-cyclic-ce59c95793b1) (release ID 500012412). Extract the complete ZIP and open `ProjectStarfall.exe`. This candidate uses a separate RC7 L42 Cyclic profile; ordinary Core and earlier saves remain unchanged.

| Item | Exact evidence |
| --- | --- |
| Source | `ce59c95793b1e68ed25870a6572e30959dd8ca00` (game tree `f88ae3b0e51aadf80b2a043db747ed433ea604e8`), [PR #481](https://github.com/mmilja/project-starfall/pull/481). |
| ZIP SHA-256 | `b73f51841bb8866d486579fd8d903c3868c482139110fe54f0a77e290f3dd6aa` (actual public download independently verified). |
| Native qualification | [Run 52143252783](https://github.com/mmilja/project-starfall/actions/runs/52143252783), [artifact 18000033631](https://github.com/mmilja/project-starfall/actions/runs/52143252783/artifacts/18000033631): 24/24 actual exported full-sector clears, 20 progression links, 48 exact source proofs; native launch, Retry, soundtrack and transition checks passed. [Qualification details](design/RC7-L42-Cyclic-Windows-Qualification.md). |
| Full / focused | [21/21 full Windows jobs](https://github.com/mmilja/project-starfall/actions/runs/52143252883); [focused Windows gate](https://github.com/mmilja/project-starfall/actions/runs/52143232883). |
| Generated-only art/audio | [Source review](art/RC7-L42-Audio-Generated-Asset-Review.json) and [exact origin receipt](art/RC7-L42-Cyclic-Generated-Origin-Receipt.json): all 1,055 imported media match reviewed project-generated sources. Godot notices included. [Publication run](https://github.com/mmilja/project-starfall/actions/runs/52172192513) independently reproduced the inventory and receipt. |
| Open | Frozen 300 ms isolated benchmark: Normal 419/432 clear, Bullet Hell 421/432, ×2 414/432 (16 defeats, two unfinished). The agreed 50–60% stress target is not met. Human enjoyment, difficulty, readability, sound comfort and reference-PC performance remain open. |

## January 2 verified technical candidate (no new public release)

The fresh current-main L42 Cyclic build is available as an [Actions artifact](https://github.com/mmilja/project-starfall/actions/runs/53304217117/artifacts/18468713592) (GitHub sign-in required). Extract the artifact and then the inner Windows x86-64 ZIP before running `ProjectStarfall.exe`. The current public prerelease above has not changed.

| Item | Exact evidence |
| --- | --- |
| Tested source | [PR #613](https://github.com/mmilja/project-starfall/pull/613) head `e44e41f5fce33720a03ad10702b6b2272910050e`, tree `dcd55522b06723565091f23921c78883affad112`, game tree `cd61174c55ad7ab57bf351478308c6edb995bebe`. Merge `49269fc67fea68899fa76c9a08c9539d5aab9c3e` exactly matches. |
| Inner archive | `ProjectStarfall-RC7-L42-Cyclic-e44e41f5fce3-Windows-x86_64.zip`, 53,627,216 bytes, SHA-256 `657cd68647c91255dca058975cd491088373c54a386a24314d0625192ec6f49f` (independently downloaded and checked). |
| Technical qualification | [Run 53304217117](https://github.com/mmilja/project-starfall/actions/runs/53304217117): 25/25 jobs passed, 48 roots (1,769,608 graph bytes), actual native isolated entry and Retry, 24/24 real four-mode clears, 20 progression links, soundtrack 13 tracks/10 variants and live sector/flagship transitions. |
| Generated-only media | Exact archive origin receipt checks all passed for 1,055 imported media. Included engine notices, PCK/EXE SHA-256 and exact build identities verified independently. |
| Existing engineering qualification | [#609](https://github.com/mmilja/project-starfall/pull/609) qualified the unchanged game tree with 43/43 required jobs. Subsequent #610–#613 were documentation/diagnostics and focused fast checks. |
| Open | [Playtest run sheet](design/evidence/2027-01-02-windows-playtest-plan.md). Human balance, enjoyment, readability, audio comfort and native reference-PC responsiveness are still unqualified. The stress target is not met. |

The old and new L42 Cyclic builds share the same save identity under one Windows account. Back up the existing L42 Cyclic save before a fresh-profile comparison. Extraction directories alone do not isolate saves.

## Previous published Windows playtest: RC7-L41

[Download the Windows x86-64 ZIP](https://github.com/mmilja/project-starfall/releases/download/rc7-l41-ebc3faa2be23/ProjectStarfall-RC7-L41-ebc3faa2be23-Windows-x86_64.zip) from the [GitHub prerelease](https://github.com/mmilja/project-starfall/releases/tag/rc7-l41-ebc3faa2be23) (release ID 498740402). Extract both executable and PCK together; the build uses a separate RC7 L41 profile. Ordinary Core remains unchanged.

| Item | Exact evidence |
| --- | --- |
| Source | `ebc3faa2be23e74a3cb98a80e0e2528148ac440d` (game tree `520dee42a9473bf0c188e7f64ce25b0f94f2c07f`), PR #476 |
| ZIP SHA-256 | `394097b9fb6ff73648688ecea9dbdbd5955c90f3df7745844817c187ee734394` |
| Native qualification | [Run 51973088412](https://github.com/mmilja/project-starfall/actions/runs/51973088412), [artifact 17928513465](https://github.com/mmilja/project-starfall/actions/runs/51973088412/artifacts/17928513465): 24/24 real four-mode full campaign clears, 20 progression links, zero failures, verified extracted native entry and 48 source proofs. |
| Full / focused | [21/21 full Windows jobs](https://github.com/mmilja/project-starfall/actions/runs/51973088466); [focused Windows gate](https://github.com/mmilja/project-starfall/actions/runs/51973061062). |
| Generated-only art/audio | [Source review](art/RC7-Generated-Asset-Review.json) and [exact origin receipt](art/RC7-L41-Generated-Origin-Receipt.json); all 1,042 shipped media imports match reviewed project-generated originals/derivatives. Godot notices included. Independent recomputation matches CI inventory. [Publication run](https://github.com/mmilja/project-starfall/actions/runs/51991771820) rechecked the identical ZIP and origin gate. |
| Open | L41 300 ms automated benchmark 1,296/1,296 clears; the target of 50–60% defeats per starting-rank primary in Bullet Hell ×2 remains unmet. Human difficulty, readability, audio comfort and reference-PC performance remain open. This is not a stable release or balance sign-off. |

## Later engineering source qualification (no new public download)

The L42 Cyclic download above remains the public playtest. [PR #607](https://github.com/mmilja/project-starfall/pull/607) qualified the later engineering source. See the [C13–15 closure](low-level/Starfall-15-Measurable-Cycle-Register.md#final-hosted-qualification-and-merge) for exact runs and [current build identities](design/CURRENT.md#current-build-identities-and-evidence) to choose the correct entry point.

Both the published and later certified L42 Cyclic Windows exports use `%APPDATA%/Godot/app_userdata/Project Starfall RC7 L42 Cyclic/` under the same Windows profile. They share settings and campaign saves even when extracted to different folders. Ordinary Core uses a separate profile. See the [packaging script](../tools/package_rc7_l42_cyclic.py) and [save paths](../game/rc/private_scope.gd).

## Earlier private Core engineering candidates

RC2 final owner build was pinned to main `1924ac30c25d4e27b737a50be1029f05cb8d437a` (accepted PR #291), SHA-256 `b6bab0987c08faf3dce654cba18963dcdc2c9e8154f46182aa59c5e99cf6912e`, with the exact native 15-job gate and three evidence artifacts. Its executable was provided to the owner privately, not as a GitHub release. The RC3 candidate follows its [historical owner run sheet](prototype/RC3-Core/Run-sheet.md). Its exact build identity is in the delivered ZIP's Build.txt and checksum; native verification and the owner playtest are separate. GitHub CI proof artifacts contain captures/logs, not an ordinary downloadable public game release.

RC5 assembly and owner verification use the [RC5 run sheet](prototype/RC5-Core/Run-sheet.md). Verify the exact archive commit and checksum when the owner build is delivered; do not infer delivery, public availability, physical performance or rights clearance from this source change.

The GF06 and older links below are historic technical candidates with retired rules, not current Core runs.

## Historical verified technical candidate: GF06 (A–O and GF01–GF06)

| Item | Evidence |
| --- | --- |
| Candidate | [Windows x86-64 artifact 16698526414](https://github.com/mmilja/project-starfall/actions/runs/49165606681/artifacts/16698526414), [Windows run 49165606681](https://github.com/mmilja/project-starfall/actions/runs/49165606681), [PR #127](https://github.com/mmilja/project-starfall/pull/127). Sign in to GitHub if required. |
| Exact source | `44ce6ad00725230f4299546ca7b847591c15c7b0` (tested head, not the squash merge). The archive still bears the O04 packaging label. |
| Inner ZIP SHA-256 | `f94aed96237592592be2739b11812870d2ef3125c80668300318940534cc5c88` |
| Technical | All applicable exact-head Windows checks passed, including original/remix progression, public trial and Belt regressions, internal GF04/GF05 probes and GF06 twenty natural/sixteen fixed-tier flights. [GF06 evidence](prototype/GF06/Finale-progression.md) documents the remaining boss-balance issue. |
| Native cues | [GF06 finale progression](https://github.com/mmilja/project-starfall/actions/runs/49165606681/artifacts/16697239137); [GF05 weapon profiles](https://github.com/mmilja/project-starfall/actions/runs/49158571738/artifacts/16695390924) are from the earlier exact GF05 head, not the same archive. |
| Still internal | Shield-rule comparison and protected/deeper weapon tiers and Final Armada earning; no public progression rollout. |
| Open | Five neutral human sessions, physical reference-PC/display measurements and shipped PCK asset-rights inventory. Use [O04 run sheet](prototype/O04/Run-sheet.md), [physical checklist](prototype/O04/Performance.md) and [release inventory](#release-check-inventory-the-shipped-game-pack). |

GitHub reports the GF06 archive is available and expires **13 March 2027 at 21:22 UTC**. After expiry, rebuild from the listed tested source and verify a new checksum; do not identify a different archive as this one. This remains a technical candidate.

## Earlier Phase O candidate: O04

[Windows package artifact 16687762720](https://github.com/mmilja/project-starfall/actions/runs/49141577239/artifacts/16687762720) from [PR #122](https://github.com/mmilja/project-starfall/pull/122), exact tested head `a33a99e04e1c56c9c2ebdc0840fa4d4a6382542d`. Inner ZIP SHA-256: `b3a8c19d34a34b832c6d98d68a9f310b7ffef5644d3c63b3076d6dc7b07fd28f`. Final exact Windows gate passed the three public Trials and prior Belt/original/remix/settings regressions after the keyboard-navigation correction. [Native trial visuals](https://github.com/mmilja/project-starfall/actions/runs/49141577239/artifacts/16688270722). Human, physical and rights gates remain open.

## Earlier Phase N candidate: N05

[Windows package artifact 16682674209](https://github.com/mmilja/project-starfall/actions/runs/49129784213/artifacts/16682674209) from [PR #118](https://github.com/mmilja/project-starfall/pull/118), tested head `645fb0affa5bedd763a47c6e38b8209456845bf6`. Inner ZIP SHA-256 `3e7b31427b55dea5f7622bb0d2d2b6183934d024cde39de332e981da40abe7c8`. All applicable Windows checks passed, including eight public Belt flights and fitted replay. [Native Belt captures](https://github.com/mmilja/project-starfall/actions/runs/49129784213/artifacts/16682687603). Physical reference-PC, human sessions and asset rights remain open.

## Earlier Phase M candidate: M06

[Windows package artifact 16676901092](https://github.com/mmilja/project-starfall/actions/runs/49114413321/artifacts/16676901092) from [PR #112](https://github.com/mmilja/project-starfall/pull/112), tested head `ce4e2185c815703ef332d8c00f32ac734eb1370e`. Inner ZIP SHA-256 `0c3b5632bd96f3a7ff2f177972be429a2ddfd35945c978f362a5e501720e2039`. All applicable Windows checks passed, including 24 original and 24 remix field/input flights and objective coverage. [Native accessibility captures](https://github.com/mmilja/project-starfall/actions/runs/49114413321/artifacts/16676860678). See the [M06 run sheet](prototype/M06/Run-sheet.md) and [performance checklist](prototype/M06/Performance.md); physical reference-PC, human sessions and asset-rights gates remain open.

## Verified Phase M intermediate: M05a

[Windows package artifact 16676380056](https://github.com/mmilja/project-starfall/actions/runs/49112195646/artifacts/16676380056) from [PR #110](https://github.com/mmilja/project-starfall/pull/110), exact head `75cdc6d9fba9f11f693f5e1ee20405966da08ae4`. Inner ZIP SHA-256: `e6e09d188c4ec324d48a4423ab5df7c1521f8a930946d0a94a41b918ba605fae`. The archive still bears the earlier L04 label. [Native extracted accessibility captures](https://github.com/mmilja/project-starfall/actions/runs/49112195646/artifacts/16675860559) include 175% Options, Classic/Wide standard and Low overlap, and pending/saved/replayed/destroyed-emitter Results. This is not the final Phase M candidate.

## Earlier verified named candidate: L04

| Item | Evidence |
| --- | --- |
| Candidate | [Windows x86-64 artifact 16672009254](https://github.com/mmilja/project-starfall/actions/runs/49104422701/artifacts/16672009254), [Windows run 49104422701](https://github.com/mmilja/project-starfall/actions/runs/49104422701), [PR #105](https://github.com/mmilja/project-starfall/pull/105). |
| Tested source | `232513aefea78fbe0d31e399c8f9fc50d604fb24` (tested PR head, not merge commit). |
| Inner ZIP SHA-256 | `c754acd6e15dd12646330beffc92fccb8ee5c5b208b7f6b40c413dd419c1c4df` |
| Technical acceptance | Six actual mastery objectives on a single earlier migrated-profile lineage; both livery thresholds, failed bank/Retry Save, independent original/remix records, original finale, recovered fitted modules, saved preset and cold reopen. All applicable exact-head Windows checks passed. |
| Rendered evidence | [Full and reduced extracted-build mastery visuals](https://github.com/mmilja/project-starfall/actions/runs/49104422701/artifacts/16672495794). |
| Open | Five exploratory sessions, physical reference-PC measurements and asset redistribution rights. See [L04 run sheet](prototype/L04/Run-sheet.md). |

## Earlier verified intermediate build: L03 (before L04 packaging)

| Item | Evidence |
| --- | --- |
| Candidate | [Windows artifact 16670692039](https://github.com/mmilja/project-starfall/actions/runs/49100002300/artifacts/16670692039), [Windows run 49100002300](https://github.com/mmilja/project-starfall/actions/runs/49100002300), [PR #104](https://github.com/mmilja/project-starfall/pull/104). |
| Exact build source | `e2548ec1f03cc9dddbbd71f0d01a5a051f7a19cf` (tested PR head, not merge commit). |
| Inner ZIP SHA-256 | `71cbad23f6176dda6e06315ccc8f7c6b765a46df6caa6dc37e1653ad9fd5be2a` |
| Label caveat | The archive still bears the K05 packaging label; its exact source includes L01–L03. Do not confuse it with the original K05 candidate. |
| Automated | Third/sixth objective on public flights with earlier seeded records, failed bank/Retry Save, cold reopen, fitted launch, all ten hulls, Hangar comparison and presets, Dead Colony and Crimson handoff. [L03 rendered Hangar](https://github.com/mmilja/project-starfall/actions/runs/49100002300/artifacts/16670049138). Same-profile six-objective chain remains for L04. |
| Open | Human goal/cue recognition, physical reference-PC measurements, asset permissions. |

The named L04 candidate above has its own exact-head workflow, artifact and checksum, distinct from this L03 intermediate build.

## Earlier named K05 six-remix playtest

The [K05 run sheet](prototype/K05/Run-sheet.md) records both remix cue branches and the separate original Final Armada starter payoff. [PR #101](https://github.com/mmilja/project-starfall/pull/101) records its exact build source, Windows run, artifact and inner ZIP checksum after packaging. The same source is embedded in Build.txt and the archive filename. Human cue review, physical reference-PC measurements and redistribution review remain open.

## Earlier named I05 playtest build

| Item | Evidence |
| --- | --- |
| Candidate | [Windows x86-64 artifact 16220452807](https://github.com/mmilja/project-starfall/actions/runs/48165674526/artifacts/16220452807), from [Windows run 48165674526](https://github.com/mmilja/project-starfall/actions/runs/48165674526) and [PR #62](https://github.com/mmilja/project-starfall/pull/62). GitHub may require sign-in. |
| Exact build source | `95634565ba8eeb5570f8676733d6873bdf78539e` (the tested PR head, not the merge commit). Match the source in **Build.txt**. |
| Inner ZIP SHA-256 | `ac3f79750b34206d03a0009afd717bf5adeb4de378c505f056c568409d67abba`. Compare the extracted download's inner ZIP against its sidecar before unpacking it. |
| Automated | Windows verified the extracted build, original campaign and both shipped remixes, including fresh and migrated profiles, rewards, save recovery and presets. [Rendered remix evidence](https://github.com/mmilja/project-starfall/actions/runs/48165674526/artifacts/16219062935). |
| Human playtests | Five exploratory sessions still unrecorded in the [I05 run sheet](prototype/I05/Run-sheet.md). Rendered cues do not establish that people noticed or understood them. |
| Physical display and frame time | No verified reference-PC measurements recorded for this candidate. Follow the [I05 physical capture procedure](prototype/I05/Performance.md). Hosted CI is not evidence of physical display fit or a 60 FPS pass. |
| Redistribution | Project-asset redistribution rights are still unconfirmed in the [H05 handoff](prototype/H05/Handoff.md#distribution-inventory). See the [shipped game-pack release check](#release-check-inventory-the-shipped-game-pack). Technical verification and attribution do not settle this. |

GitHub reported the I05 artifact expires on **8 March 2027 at 21:29 UTC**. After expiry, rebuild from the listed source using the matching exporter and run verification again; record the new archive and digest rather than treating it as the original.

## Release check: inventory the shipped game pack

**Required for every future candidate.** RC7-L42-Cyclic and the earlier RC7-L41 have completed the exact generated-only inventory checks above. Complete this check on each new candidate proposed for public release. The [Windows export preset](../game/export_presets.cfg#L8-L10) currently selects all project resources. The [native packaging verifier](../tools/package_rc7_l42_cyclic.py) checks the outer ZIP and extracted entry; the [PCK inventory verifier](../tools/rc7_l42_pck_inventory.py) enumerates the resources inside `ProjectStarfall.pck`.

1. Record the candidate source SHA, artifact ID, and inner ZIP SHA-256. Enumerate the contents of the actual `ProjectStarfall.pck` from that artifact, not just files referenced by public scenes. Retain the full list with the candidate evidence.
2. Map each shipped art, audio, font, or other asset family to its source, creator or provider, redistribution permission or applicable terms, and required notice. Group files only if their source and terms match. Start with the [Orbital manifest](../assets/catalogs/orbital-defense/asset_manifest.json), [Dead Colony provenance](../game/art/dead_colony/PROVENANCE.md), [Crimson provenance](../game/art/crimson_nebula/PROVENANCE.md), [Vanguard kit notes](../game/art/vanguard/README.md), and [I05 credits](prototype/I05/Credits.txt). Prioritize later-sector and remix assets and imported style kits where the packaged credits are collective rather than file-specific.
3. Reconcile project assets separately from Godot's packaged license and third-party notices. Mark unknown permissions as unresolved. Credits and a recorded source explain where something came from; they do not fill an empty permission entry. Confirm the result with the project owner before public distribution.
4. Review unused or fixture-only assets exposed by the inventory. If anything is removed, replaced, or excluded from the export, rebuild and verify launch and affected screens, scenes, sounds and fixtures. Capture the new SHA, checksum, complete inventory and notice set. Leave the gate open until missing items are resolved or absent from the candidate.

This check does not change the current playtest, polish PR, or implementation order.

## Other historical evidence, not replacements for the latest candidate

- **J01:** [PR #66](https://github.com/mmilja/project-starfall/pull/66) passed [Windows CI](https://github.com/mmilja/project-starfall/actions/runs/48212775331) on `1c91a8d8abc673a55d72c99f122ad942f5cc6a6a`. Its [renders](https://github.com/mmilja/project-starfall/actions/runs/48212775331/artifacts/16241067390) show the internal Rail Tender and Drift Pylon fixtures. This did not open the Phase J remix routes or replace the I05 handoff.
- **H05:** The [historical handoff](prototype/H05/Handoff.md) tested a separately pinned H04 archive from `08146507e894302f5eff68a4b84877039940b6fc`. Keep that evidence with that build. Do not reuse its observations, artifacts or checksum as I05 evidence.
