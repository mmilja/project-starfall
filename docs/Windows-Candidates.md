# Windows candidates and evidence

Use this page to pick a build and see what it has actually proved. Update it when a new phase candidate is verified. Record the PR, exact build source SHA, run, artifact, inner ZIP SHA-256 and which validation is still open. Do not equate a green Actions run or an artifact labeled “candidate” with a release.

## Phase M candidate: M06

The [M06 run sheet](prototype/M06/Run-sheet.md), [performance checklist](prototype/M06/Performance.md) and [Windows workflow](https://github.com/mmilja/project-starfall/actions/workflows/windows-playtest.yml) define the final Phase M technical candidate and validation. Match the M06 PR's exact successful run, source SHA (not squash merge SHA), artifact and inner ZIP sidecar. M06 acceptance identifiers will be recorded on that PR after exact-head verification; never substitute an older build or infer a passed gate from this index. Physical reference-PC, human sessions and asset-rights gates remain open.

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

**Open.** Complete this check on the exact candidate proposed for public release. The [Windows export preset](../game/export_presets.cfg#L8-L10) currently selects all project resources. The [archive verifier](../tools/check_windows_candidate.py) checks the files in the outer ZIP; that inventory does not enumerate the resources inside `ProjectStarfall.pck`.

1. Record the candidate source SHA, artifact ID, and inner ZIP SHA-256. Enumerate the contents of the actual `ProjectStarfall.pck` from that artifact, not just files referenced by public scenes. Retain the full list with the candidate evidence.
2. Map each shipped art, audio, font, or other asset family to its source, creator or provider, redistribution permission or applicable terms, and required notice. Group files only if their source and terms match. Start with the [Orbital manifest](../assets/catalogs/orbital-defense/asset_manifest.json), [Dead Colony provenance](../game/art/dead_colony/PROVENANCE.md), [Crimson provenance](../game/art/crimson_nebula/PROVENANCE.md), [Vanguard kit notes](../game/art/vanguard/README.md), and [I05 credits](prototype/I05/Credits.txt). Prioritize later-sector and remix assets and imported style kits where the packaged credits are collective rather than file-specific.
3. Reconcile project assets separately from Godot's packaged license and third-party notices. Mark unknown permissions as unresolved. Credits and a recorded source explain where something came from; they do not fill an empty permission entry. Confirm the result with the project owner before public distribution.
4. Review unused or fixture-only assets exposed by the inventory. If anything is removed, replaced, or excluded from the export, rebuild and verify launch and affected screens, scenes, sounds and fixtures. Capture the new SHA, checksum, complete inventory and notice set. Leave the gate open until missing items are resolved or absent from the candidate.

This check does not change the current playtest, polish PR, or implementation order.

## Other historical evidence, not replacements for the latest candidate

- **J01:** [PR #66](https://github.com/mmilja/project-starfall/pull/66) passed [Windows CI](https://github.com/mmilja/project-starfall/actions/runs/48212775331) on `1c91a8d8abc673a55d72c99f122ad942f5cc6a6a`. Its [renders](https://github.com/mmilja/project-starfall/actions/runs/48212775331/artifacts/16241067390) show the internal Rail Tender and Drift Pylon fixtures. This did not open the Phase J remix routes or replace the I05 handoff.
- **H05:** The [historical handoff](prototype/H05/Handoff.md) tested a separately pinned H04 archive from `08146507e894302f5eff68a4b84877039940b6fc`. Keep that evidence with that build. Do not reuse its observations, artifacts or checksum as I05 evidence.
