# High-level decisions and restrictions

**Decision snapshot: 27 December 2026.** This register contains product-level decisions: strategic direction, scope, player experience boundaries and publication policy. Stable IDs are referenced across the documentation. System-level design decisions and technical implementation decisions belong at their own levels, not in this register.

## Decision hierarchy

- **High-level** (this page): why we build it, what is allowed, and which constraints govern the whole project.
- **[Mid-level decisions](../mid-level/Decisions-and-Restrictions.md)**: how system mechanics behave and interact. They must satisfy applicable high-level decisions.
- **[Low-level decisions](../low-level/Decisions-and-Restrictions.md)**: technical choices, verification rules and implementation restrictions. They must satisfy both higher levels.

A lower-level decision may refine a higher-level one but cannot contradict or silently relax it. Decisions can exist without a parent when they do not conflict with any higher contract. Approved product/system restrictions require an explicit replacement decision before they change; routine implementation choices may be revised within those boundaries, documenting rationale and tests.

## Approved product decisions and restrictions

| ID | Decision / restriction | Applies to | Why and detailed source |
| --- | --- | --- | --- |
| D-01 | **Prove the six-sector vertical slice first.** No new sector, universe or branching-map implementation until the core gameplay is validated through human playtesting. | Product scope | Avoid multiplying balance and maintenance cost. [RC7 combat design](../design/RC7-Combat-Vertical-Slice-Design.md), [playtest](../design/RC7-Human-Playtest-Brief.md). |
| D-02 | **Current Core is Classic.** No Wide layout or obsolete alternative gameplay loop. Preserve historical fixtures/records where needed, not as current player options. | Playfield and migration | One consistent experience. [Core-only retirement](../design/Starfall-RC2-Core-Only-Retirement.md). |
| D-06 | **At least 24 distinct actual nonboss models.** No recolored duplicate, floating label, placeholder geometry or size alone counts as a recognizable new type. Every danger must have a physical source and a readable commitment/counter. | Enemy design and art | Behavior and silhouette communicate the decision. [RC7 roster](../design/RC7-V23-Production-Roster-and-Recognition.md), [art bible](../art/Starfall-Art-Direction-Bible.md). |
| D-09 | **Four campaign modes, separate records.** Normal is tactical priority; Expert adds bounded strategy; Bullet Hell adds projectile pressure; Expert Bullet Hell combines both. ×2 is an isolated nonbanking stress profile, not a fifth campaign. | Mode authority | Comparable difficulty without duplicated progress. [Bullet design](../design/Starfall-Bullet-Hell-Campaign-Design.md), [Expert Bullet hybrid](../design/RC7-V22-Expert-Bullet-Hybrid.md), [stress methodology](../design/L12-Bullet-Stress-Calibrating-Difficulty.md). |
| D-10 | **Generated-only non-engine media.** No third-party artwork, music, recordings or samples in shipped game media. Prove each actually shipped media source is project-generated and reviewed; report any exception. Engine dependencies and notices are separate. | Art, audio and publishing | Consistent identity and traceable provenance. [Art policy](../art/README.md), [release receipts](../Windows-Candidates.md). |
| D-12 | **Only approved, verified release identities are published.** Preserve previous released bytes and save isolation. Do not equate an archived build, green unrelated CI, or a proposed change with publication. | Release | Reproducible downloads and no profile contamination. [Windows candidates](../Windows-Candidates.md). |

## Goals and proposals

| ID | Goal or proposal | Status / acceptance |
| --- | --- | --- |
| G-01 | Engaging, readable six-sector gameplay | Open: owner human playtest before campaign expansion, with meaningful target priorities, distinct fittings and responsive controls. |
| P-02 | Larger branching sector map and themed regions/universes. | Deferred until G-01; no campaign-length padding to claim progress. |

The other current goals and proposals are listed with their owning system/technical level: [mid-level](../mid-level/Decisions-and-Restrictions.md) and [low-level](../low-level/Decisions-and-Restrictions.md).

## Change policy

For a revised decision, retain its stable ID or explicitly link to its replacement. Record scope, status, date, how it follows parent decisions, and the reason and evidence. Keep historical evidence immutable. See the [documentation standard](../Documentation-Standard.md).
