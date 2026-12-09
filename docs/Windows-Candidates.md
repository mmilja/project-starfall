# Windows candidates and evidence

Use this page to pick a build and see what it has actually proved. Update it when a new phase candidate is verified. Record the PR, exact build source SHA, run, artifact, inner ZIP SHA-256 and which validation is still open. Do not equate a green Actions run or an artifact labeled “candidate” with a release.

## Current recommended playtest build: Phase I05

| Item | Evidence |
| --- | --- |
| Candidate | [Windows x86-64 artifact 16220452807](https://github.com/mmilja/project-starfall/actions/runs/48165674526/artifacts/16220452807), from [Windows run 48165674526](https://github.com/mmilja/project-starfall/actions/runs/48165674526) and [PR #62](https://github.com/mmilja/project-starfall/pull/62). GitHub may require sign-in. |
| Exact build source | `95634565ba8eeb5570f8676733d6873bdf78539e` (the tested PR head, not the merge commit). Match the source in **Build.txt**. |
| Inner ZIP SHA-256 | `ac3f79750b34206d03a0009afd717bf5adeb4de378c505f056c568409d67abba`. Compare the extracted download's inner ZIP against its sidecar before unpacking it. |
| Automated | Windows verified the extracted build, original campaign and both shipped remixes, including fresh and migrated profiles, rewards, save recovery and presets. [Rendered remix evidence](https://github.com/mmilja/project-starfall/actions/runs/48165674526/artifacts/16219062935). |
| Human playtests | Five exploratory sessions still unrecorded in the [I05 run sheet](prototype/I05/Run-sheet.md). Rendered cues do not establish that people noticed or understood them. |
| Physical display and frame time | No verified reference-PC measurements recorded for this candidate. Follow the [I05 physical capture procedure](prototype/I05/Performance.md). Hosted CI is not evidence of physical display fit or a 60 FPS pass. |
| Redistribution | Project-asset redistribution rights are still unconfirmed in the [H05 handoff](prototype/H05/Handoff.md#distribution-inventory). Technical verification and attribution do not settle this. |

GitHub reported the I05 artifact expires on **8 March 2027 at 21:29 UTC**. After expiry, rebuild from the listed source using the matching exporter and run verification again; record the new archive and digest rather than treating it as the original.

## Other evidence, not replacements for the I05 candidate

- **J01:** [PR #66](https://github.com/mmilja/project-starfall/pull/66) passed [Windows CI](https://github.com/mmilja/project-starfall/actions/runs/48212775331) on `1c91a8d8abc673a55d72c99f122ad942f5cc6a6a`. Its [renders](https://github.com/mmilja/project-starfall/actions/runs/48212775331/artifacts/16241067390) show the internal Rail Tender and Drift Pylon fixtures. This did not open the Phase J remix routes or replace the I05 handoff.
- **H05:** The [historical handoff](prototype/H05/Handoff.md) tested a separately pinned H04 archive from `08146507e894302f5eff68a4b84877039940b6fc`. Keep that evidence with that build. Do not reuse its observations, artifacts or checksum as I05 evidence.
