# Optional mode presentation source and live proof experiment

Cycle 7 `windows-core-mode-presentation` occupied 533.5s, including five
original source and live V21/V22 proof commands totalling 346.632s:

| Existing command | C7 observed step duration |
|---|---:|
| V21 Bullet density source | 25.430s |
| V21 Bullet live cadence | 66.525s |
| V22 Hybrid density source | 43.068s |
| V22 Hybrid live tactics | 104.948s |
| V22 Hybrid live cadence | 106.661s |

All five full normalized native stdout records from [cycle 6 full Windows
job 164106027061](https://github.com/mmilja/project-starfall/actions/runs/53000747499/job/164106027061)
and [cycle 7 job 164119211988](https://github.com/mmilja/project-starfall/actions/runs/53004662484/job/164119211988)
were byte-identical. Each original command already has a distinct APPDATA.
The two source-only scripts independently prove their own source inventory
without loading a save; all live scripts independently initialize their own
generated Lab profile, commit no ordinary save and retain every live source,
return, control and clearance assertion. V22 tactics and cadence each call
`CurrentLab.fresh()`, not each other's result. The proposed optional lanes
are V22 tactics → V22 source → V21 source (173.446s observed serial sums)
and V22 cadence → V21 cadence (173.186s). These are scheduling estimates, not
actual concurrent time measurements or a throughput claim.

The experiment retains the exact original fixed-fps and scene flags: the
two source-only commands still omit both, the three live commands include
both. It checks all original completion/error markers plus the exact six
roots/routes per live command, 18 actual paid full clears, 18 intentional
bounded partials, continuous rank/settlement and exact physical source slot,
commit, time and budget witness. Native promotion requires two material
counterbalanced serial/parallel wins, every full original raw log SHA
identical across all four arms, no removed tests and unchanged workflow
job names. No hosted optional workflow is launched during the required
qualification backlog. Three synthetic tests cover exact commands, lane
inventory, mutated live evidence and raw-log parity.

Local one-arm feasibility on exact C17 source `da401e12c2d490316c54b30e60ecf444d7ab6461`,
Godot 4.7.2.stable.official.ed1daf0bf, clean isolated Linux source import:
all five original commands completed exit 0, all markers and all structured
physical evidence passed, and every full Linux console log was byte-identical
to the normalized C7 native log. Two-lane wall time was 171.112s. This is a
single local arm, not a time-controlled serial/native comparison. The raw
receipt retains every command log hash and measured process duration.
