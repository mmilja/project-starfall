# Optional authored sector live proof lane experiment

Cycle 7 `windows-core-authored-sources` took 529.9s. Six actual four-mode
sector source checks contributed approximately 338.4s:

| Original live command | C7 observed step duration |
|---|---:|
| V10 Orbital Picket | 65.7s |
| V11 Colony industrial | 46.3s |
| V12 Crimson Ghostwing | 50.3s |
| V13 Hive Brood | 58.7s |
| V14 Horizon sources | 56.9s |
| V15 Armada sources | 60.5s |

All six full normalized native stdout records from [cycle 6 full Windows
job 164106027634](https://github.com/mmilja/project-starfall/actions/runs/53000747499/job/164106027634)
and [cycle 7 job 164119212017](https://github.com/mmilja/project-starfall/actions/runs/53004662484/job/164119212017)
were byte-identical. Every original script already uses a distinct APPDATA
and invokes `CurrentLab.fresh()` independently. These six scripts do not
consume each other's profile, source result, or save. The other source and
receipt checks, including the separate V20 live six-sector Expert command,
remain untouched. Two optional lanes (V10 → V11 → V14 and
V15 → V13 → V12) represent ~168.838s / ~169.577s measured serial step sums.
This is a lane feasibility estimate, not a measured concurrent speedup.

The optional experiment retains all six original fixed-FPS/scene commands,
original full completion and error markers, independent fresh profiles,
and every original per-sector source assertion. It separately verifies
exact four-mode roots, route, starting rank, paid budget and settlement,
24 physical full clears, four original bounded Orbital centerline controls,
all actual visible-role and commitment summaries, and every full raw log
hash in two counterbalanced serial/parallel native pairs. Three guard tests
cover exact commands, lane partition, altered physical rows and source
summaries, and altered raw logs. No hosted optional workflow is launched
during the qualification backlog. Native production promotion requires
two material matched wins and all original required jobs untouched.

R40c's long ordinary extracted Core native package proof was also audited:
it intentionally uses one migrated legacy profile and one real native
process with all 24+24 nonbanking Lab, capture and original-byte-preservation
assertions. Splitting that chronological physical proof would not preserve
the same contract and is not proposed.

Local one-arm feasibility on exact C17 source
`1487f0de6911cea84651625e3afb7657b80aba94`, game tree
`59414da6099e0e45def93aac4c6bce169fd612c3`, Godot
4.7.2.stable.official.ed1daf0bf, clean isolated Linux source import:
all six original processes exit 0, all markers and all structured original
28 rows pass. Five complete logs match normalized C7 native stdout exactly;
V12 matches every original output byte through its success marker, followed
only by a Linux shutdown trailer (38 leaked ObjectDB instances, 12
resources still in use, already accepted by the existing resource-exit
exception). The raw hash still includes this trailer; no native raw
difference is hidden. Observed two-lane wall time 179.237s, single local arm
only. No matched serial/native speed claim. Detached receipt SHA-256
`92fe3a9d6e780de77655077213c42f3a5d54c176850f0f763ecc7833d8559b91`.
