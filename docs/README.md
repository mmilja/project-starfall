# Starfall documentation

Start here instead of browsing every historical phase. This index distinguishes the current gameplay contract, operational instructions, and evidence from older design experiments.

| I want to… | Start here |
| --- | --- |
| Download and play | [Windows releases and exact evidence](Windows-Candidates.md), [human playtest brief](design/RC7-Human-Playtest-Brief.md) |
| Understand what the game is now | [Current gameplay and design decisions](design/CURRENT.md), [known issues and open goals](design/CURRENT.md#known-issues-and-open-goals) |
| Understand what changed in RC7 | [Six-sector design](design/RC7-Combat-Vertical-Slice-Design.md), [implementation plan](design/RC7-Vertical-Slice-Implementation-Plan.md), [cyclical flight paths](design/RC7-Cyclic-Flight-Paths.md) |
| Review visuals and audio | [Art and audio index](art/README.md) |
| Check balance and regression measurements | [Evidence index](design/evidence/README.md), [Encounter Lab methodology](design/Encounter-Lab-Automated-Balance-Plan.md) |
| Review recent performance, UI and audiovisual engineering | [Performance, UI and CI cycle register](low-level/RC7-Performance-UI-Cycle-Register.md), [audio, effects and UI cycle register](low-level/RC7-Audio-Effects-UI-Polish-Register.md), [25 integrated improvement cycles](low-level/Starfall-25-Integrated-Cycle-Register.md), [15 measurable improvement cycles](low-level/Starfall-15-Measurable-Cycle-Register.md#final-hosted-qualification-and-merge) |
| Trace launch through a saved result | [Runtime map](low-level/README.md#runtime-map) |
| Contribute or run tests | [Contribution guide](../CONTRIBUTING.md), [test and evidence types](low-level/README.md#test-and-evidence-types), [CI checkpoint policy](prototype/CI-Five-PR-Checkpoint-Policy.md) |
| Read the independent project, runtime and balance reviews | [Review archive for 1 January 2027](design/evidence/2027-01-01-independent-reviews.md) |
| Find an earlier phase, task, or test run | [Prototype and historical index](prototype/README.md) |

## Documentation by level

| Level | Purpose | Entry point |
| --- | --- | --- |
| High-level | Vision, scope, approved decisions and restrictions | [High-level](high-level/README.md) · [Product decisions](high-level/Decisions-and-Restrictions.md) |
| Mid-level | Player-visible system contracts and acceptance | [Mid-level](mid-level/README.md) · [System decisions](mid-level/Decisions-and-Restrictions.md) |
| Low-level | Code, implementation plans, tests, interfaces and operational checks | [Low-level](low-level/README.md) · [Technical decisions](low-level/Decisions-and-Restrictions.md) |
| Evidence and history | Exact measured results and superseded phase records | [Evidence](design/evidence/README.md) · [Historical records](prototype/README.md) |

Use the [documentation standard](Documentation-Standard.md) for tone, terminology, decision traceability and document structure. Existing reports retain their original file paths to preserve links; the four entry points are the logical groups.

## How to read the history

The main branch contains several kinds of Markdown: approved design contracts, proposals, implementation plans, historical phase reports and empirical evidence. A plan describes intent, not proof of implementation. A passing test is not a human playtest. A prepared candidate is not a published download.

When documents disagree, first use the current decision index and the exact implementation/test source it points to. Later explicit decisions supersede older proposals. Keep old reports in place with their original data and source identities. Do not silently rewrite old criteria to match later results.

For a new change, update the relevant existing current page, link its PR/receipt and label any future proposal **not implemented**. Add a new document when it serves a distinct purpose; avoid duplicating whole contracts or raw results.
